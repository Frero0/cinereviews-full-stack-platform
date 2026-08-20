#!/usr/bin/env python3
"""Download only the public CSV files required to rebuild CineReviews."""

from pathlib import Path

import kagglehub


ROOT = Path(__file__).resolve().parents[1]
DATASETS = {
    "letterboxd": (
        "gsimonx37/letterboxd",
        [
            "movies.csv",
            "actors.csv",
            "countries.csv",
            "crew.csv",
            "genres.csv",
            "languages.csv",
            "posters.csv",
            "releases.csv",
            "studios.csv",
            "themes.csv",
        ],
    ),
    "rotten-tomatoes": (
        "stefanoleone992/rotten-tomatoes-movies-and-critic-reviews-dataset",
        [
            "rotten_tomatoes_movies.csv",
            "rotten_tomatoes_critic_reviews.csv",
        ],
    ),
    "oscars": ("unanimad/the-oscar-award", ["the_oscar_award.csv"]),
}


def main() -> None:
    for directory, (handle, files) in DATASETS.items():
        output = ROOT / "data" / directory
        output.mkdir(parents=True, exist_ok=True)
        for filename in files:
            print(f"Downloading {handle}/{filename}")
            kagglehub.dataset_download(handle, path=filename, output_dir=str(output))

    print(f"Data downloaded under {ROOT / 'data'}")


if __name__ == "__main__":
    main()
