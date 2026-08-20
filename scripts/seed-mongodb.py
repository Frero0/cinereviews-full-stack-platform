#!/usr/bin/env python3
"""Build the CineReviews MongoDB collections from the original public CSVs."""

from __future__ import annotations

import argparse
import csv
import re
from datetime import datetime
from pathlib import Path
from typing import Any, Iterable

from pymongo import ASCENDING, DESCENDING, MongoClient, UpdateOne


def optional_text(value: str | None) -> str | None:
    if value is None:
        return None
    normalized = value.strip()
    return normalized or None


def parse_boolean(value: str | None) -> bool | None:
    normalized = optional_text(value)
    if normalized is None:
        return None
    return normalized.lower() in {"true", "1", "yes"}


def parse_integer(value: str | None) -> int | None:
    normalized = optional_text(value)
    return int(normalized) if normalized is not None else None


def parse_date(value: str | None) -> datetime | None:
    normalized = optional_text(value)
    return datetime.strptime(normalized, "%Y-%m-%d") if normalized else None


def normalize_score(value: str | None) -> float | None:
    score = optional_text(value)
    if score is None:
        return None

    if "/" in score:
        try:
            numerator, denominator = map(float, score.split("/", maxsplit=1))
        except ValueError:
            return None
        if denominator == 0:
            return None
        return min((numerator / denominator) * 10, 10)

    if re.fullmatch(r"\d+(?:\.\d+)?", score):
        return min(float(score), 10)

    letter_scores = {
        "A+": 10.0,
        "A": 9.5,
        "B+": 8.5,
        "B": 8.0,
        "C+": 6.5,
        "C": 6.0,
        "D": 4.0,
        "E": 2.0,
        "F": 0.0,
    }
    return letter_scores.get(score.upper())


def iter_review_documents(
    reviews_path: Path, movie_titles: dict[str, str]
) -> Iterable[dict[str, Any]]:
    current_link: str | None = None
    current_reviews: list[dict[str, Any]] = []
    seen_reviews: set[tuple[str | None, ...]] = set()

    with reviews_path.open(encoding="utf-8", newline="") as source:
        for row in csv.DictReader(source):
            link = row["rotten_tomatoes_link"]
            if current_link is not None and link != current_link:
                title = movie_titles.get(current_link)
                if title and current_reviews:
                    yield {
                        "movie_title": title,
                        "rotten_tomatoes_link": current_link,
                        "reviews": current_reviews,
                    }
                current_reviews = []
                seen_reviews = set()

            current_link = link
            duplicate_key = (
                optional_text(row.get("critic_name")),
                optional_text(row.get("publisher_name")),
                optional_text(row.get("review_type")),
                optional_text(row.get("review_score")),
                optional_text(row.get("review_date")),
                optional_text(row.get("review_content")),
            )
            if duplicate_key in seen_reviews:
                continue
            seen_reviews.add(duplicate_key)

            current_reviews.append(
                {
                    "critic_name": optional_text(row.get("critic_name")),
                    "top_critic": parse_boolean(row.get("top_critic")),
                    "publisher_name": optional_text(row.get("publisher_name")),
                    "review_type": optional_text(row.get("review_type")),
                    "review_score": normalize_score(row.get("review_score")),
                    "review_date": parse_date(row.get("review_date")),
                    "review_content": optional_text(row.get("review_content")),
                }
            )

    if current_link is not None:
        title = movie_titles.get(current_link)
        if title and current_reviews:
            yield {
                "movie_title": title,
                "rotten_tomatoes_link": current_link,
                "reviews": current_reviews,
            }


def load_movie_titles(path: Path) -> dict[str, str]:
    with path.open(encoding="utf-8", newline="") as source:
        return {
            row["rotten_tomatoes_link"]: row["movie_title"]
            for row in csv.DictReader(source)
            if optional_text(row.get("rotten_tomatoes_link"))
            and optional_text(row.get("movie_title"))
        }


def seed_reviews(database: Any, movies_path: Path, reviews_path: Path) -> None:
    collection = database["Reviews"]
    collection.drop()
    collection.create_index([("movie_title", ASCENDING)], unique=True)
    movie_titles = load_movie_titles(movies_path)
    batch: list[UpdateOne] = []

    for document in iter_review_documents(reviews_path, movie_titles):
        batch.append(
            UpdateOne(
                {"movie_title": document["movie_title"]},
                {
                    "$setOnInsert": {
                        "movie_title": document["movie_title"],
                        "rotten_tomatoes_link": document["rotten_tomatoes_link"],
                    },
                    "$push": {"reviews": {"$each": document["reviews"]}},
                },
                upsert=True,
            )
        )
        if len(batch) == 250:
            collection.bulk_write(batch, ordered=False)
            batch.clear()

    if batch:
        collection.bulk_write(batch, ordered=False)

    collection.create_index([("reviews.review_date", DESCENDING)])
    collection.create_index([("reviews.critic_name", ASCENDING)])


def seed_oscars(database: Any, path: Path) -> None:
    collection = database["Oscars"]
    collection.drop()
    grouped: dict[str, list[dict[str, Any]]] = {}
    seen: set[tuple[str, str | None, str]] = set()

    with path.open(encoding="utf-8", newline="") as source:
        for row in csv.DictReader(source):
            film = optional_text(row.get("film"))
            category = optional_text(row.get("category"))
            name = optional_text(row.get("name"))
            if film is None:
                continue

            duplicate_key = (category or "", name, film)
            if duplicate_key in seen:
                continue
            seen.add(duplicate_key)

            grouped.setdefault(film, []).append(
                {
                    "year_film": parse_integer(row.get("year_film")),
                    "year_ceremony": parse_integer(row.get("year_ceremony")),
                    "ceremony": parse_integer(row.get("ceremony")),
                    "category": category,
                    "name": name,
                    "film": film,
                    "winner": parse_boolean(row.get("winner")),
                }
            )

    documents = [
        {"movie_title": film, "oscars": oscars}
        for film, oscars in grouped.items()
    ]
    if documents:
        collection.insert_many(documents, ordered=False)

    collection.create_index([("movie_title", ASCENDING)], unique=True)
    collection.create_index([("oscars.category", ASCENDING)])
    collection.create_index([("oscars.year_film", DESCENDING)])
    collection.create_index([("oscars.winner", ASCENDING)])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--mongo-uri", default="mongodb://localhost:27017")
    parser.add_argument("--database", default="RT_reviews_oscars")
    parser.add_argument("--movies", type=Path, required=True)
    parser.add_argument("--reviews", type=Path, required=True)
    parser.add_argument("--oscars", type=Path, required=True)
    args = parser.parse_args()

    with MongoClient(args.mongo_uri) as client:
        database = client[args.database]
        seed_reviews(database, args.movies, args.reviews)
        seed_oscars(database, args.oscars)
        print(
            {
                "review_documents": database.Reviews.count_documents({}),
                "reviews": next(
                    database.Reviews.aggregate(
                        [
                            {"$project": {"count": {"$size": "$reviews"}}},
                            {"$group": {"_id": None, "count": {"$sum": "$count"}}},
                        ]
                    )
                )["count"],
                "oscar_documents": database.Oscars.count_documents({}),
                "oscar_entries": next(
                    database.Oscars.aggregate(
                        [
                            {"$project": {"count": {"$size": "$oscars"}}},
                            {"$group": {"_id": None, "count": {"$sum": "$count"}}},
                        ]
                    )
                )["count"],
            }
        )


if __name__ == "__main__":
    main()
