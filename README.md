# CineReviews Full-Stack Platform

[![Project tests](https://github.com/Frero0/cinereviews-full-stack-platform/actions/workflows/tests.yml/badge.svg)](https://github.com/Frero0/cinereviews-full-stack-platform/actions/workflows/tests.yml)

University project developed for the **Web Technologies** course at the University of Turin during the third year of the Computer Science degree.

CineReviews is a full-stack film-discovery platform built around a star architecture. An Express web gateway renders the interface and communicates with two independent backend services: a Spring Boot broker for the relational movie catalogue and an Express broker for document-oriented reviews and Academy Awards data. PostgreSQL and MongoDB form the two persistence nodes at the opposite end of the architecture.

![CineReviews home page](docs/assets/home.png)

## Project overview

The application brings several aspects of film discovery into one interface:

- browse and filter a catalogue of more than 900,000 films;
- inspect film metadata, releases, genres, countries, languages, studios, themes, cast and crew;
- explore actors and their film appearances;
- read professional reviews imported from Rotten Tomatoes data;
- browse Academy Award nominations and winners;
- compare popular genres, countries, actors, films and critics through interactive charts;
- search films and actors from the global navigation;
- read cinema news collected from public RSS feeds;
- join film- or actor-specific chat rooms powered by Socket.IO;
- inspect the REST APIs through Swagger UI.

The interface is rendered server-side with Handlebars and enhanced with responsive layouts, local Bootstrap assets, Chart.js visualizations and client-side filtering. A small demonstration dataset is built into the web application so that its main page remains presentable when the backend services are unavailable.

## Architecture

```mermaid
flowchart TD
    Browser[Web browser]
    Web[Express web gateway<br/>Handlebars + Socket.IO<br/>port 3000]
    SQL[Spring Boot SQL broker<br/>port 8080]
    NoSQL[Express NoSQL broker<br/>port 3001]
    PostgreSQL[(PostgreSQL<br/>movie catalogue)]
    MongoDB[(MongoDB<br/>reviews and awards)]

    Browser <--> Web
    Web --> SQL
    Web --> NoSQL
    SQL --> PostgreSQL
    NoSQL --> MongoDB
```

The Express gateway is the centre of the star. It does not access either database directly; every data request passes through the corresponding backend broker.

| Component | Technology | Port | Responsibility |
| --- | --- | ---: | --- |
| Web gateway | Node.js, Express, Handlebars, Socket.IO | `3000` | Pages, search, charts, chat and API composition |
| SQL broker | Java 21, Spring Boot, Spring Data JPA | `8080` | Relational catalogue queries and pagination |
| NoSQL broker | Node.js, Express, MongoDB driver | `3001` | Reviews, critics and Academy Awards queries |
| Catalogue database | PostgreSQL 17 | `5432` | Films and normalized catalogue relationships |
| Document database | MongoDB 8 | `27017` | Nested reviews and Oscar records |

This separation keeps the mostly static film catalogue in a normalized relational model while representing review and award records as nested documents.

## Data model

The PostgreSQL schema centres on `movies` and connects it to actors, crew members, releases, genres, countries, languages, studios and themes through normalized association tables.

MongoDB contains two collections:

- `Reviews` groups professional reviews by film title;
- `Oscars` groups nominations and wins by film title.

The latest full reconstruction produced:

| Data | Records |
| --- | ---: |
| Movies | 937,475 |
| Actors | 1,600,665 |
| Actor–movie associations | 5,786,889 |
| Crew members | 1,147,403 |
| Releases | 1,330,683 |
| Professional reviews | 1,010,416 |
| Oscar nominations and wins | 10,867 |

The generated databases and source CSV files are intentionally excluded from version control. Reproducible download and import scripts are provided instead.

## Repository structure

```text
.
├── apps/
│   └── web/                     Express gateway and Handlebars interface
├── services/
│   ├── sql-broker/              Spring Boot and PostgreSQL service
│   └── nosql-broker/            Express and MongoDB service
├── data-pipeline/               Original cleaning and analysis notebooks
├── database-tools/              Database views and development utilities
├── scripts/
│   ├── download-data.py         Selective public-dataset downloader
│   ├── seed-postgres.sql        Relational catalogue reconstruction
│   ├── seed-mongodb.py          Reviews and awards reconstruction
│   └── start.sh                 Starts all three application services
├── docs/assets/                 Interface previews
├── .github/workflows/tests.yml  Automatic Node.js and Java tests
├── docker-compose.yml           PostgreSQL and MongoDB containers
├── requirements-data.txt        Python data-pipeline dependencies
└── README.md
```

Generated dependency folders, IDE settings, build output, downloaded datasets and database files are excluded through the root `.gitignore`.

## Requirements

- Docker Desktop or Docker Engine with Docker Compose
- Node.js 22 or newer
- JDK 21
- Python 3.10 or newer
- approximately 5 GB of free disk space for the required CSV files, databases and build dependencies

The Gradle Wrapper is included, so a separate Gradle installation is not required.

## Quick interface preview

The web gateway can show its built-in preview content without the databases:

```bash
cd apps/web
npm ci
npm start
```

Open [http://localhost:3000](http://localhost:3000). This mode is intended only for a quick look at the interface; the complete catalogue, details, reviews, awards and statistics require the full setup below.

## Full data setup

Clone the repository and enter its directory:

```bash
git clone https://github.com/Frero0/cinereviews-full-stack-platform.git
cd cinereviews-full-stack-platform
```

Create the local environment file and replace the empty password with a unique value:

```bash
cp .env.example .env
```

The `.env` file is ignored by Git. Never commit database passwords or other credentials.

### 1. Install the application dependencies

```bash
npm ci --prefix apps/web
npm ci --prefix services/nosql-broker
```

Create a Python virtual environment for the data tools:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-data.txt
```

### 2. Download the public datasets

```bash
python scripts/download-data.py
```

The downloader retrieves only the CSV files required by the project and places them under `data/`. It deliberately avoids the much larger optional Letterboxd image archive. Kaggle may request authentication if anonymous downloads are unavailable in the current environment.

The reconstruction uses:

- [Letterboxd Movies Dataset](https://www.kaggle.com/datasets/gsimonx37/letterboxd) for the relational catalogue;
- [Rotten Tomatoes Movies and Critic Reviews](https://www.kaggle.com/datasets/stefanoleone992/rotten-tomatoes-movies-and-critic-reviews-dataset) for professional reviews;
- [The Oscar Award](https://www.kaggle.com/datasets/unanimad/the-oscar-award) for Academy Award data.

Each dataset remains subject to the terms published by its provider and is not redistributed in this repository.

### 3. Start PostgreSQL and MongoDB

```bash
docker compose up -d
docker compose ps
```

The first command creates persistent Docker volumes and mounts `data/letterboxd` read-only inside the PostgreSQL container.

### 4. Create and populate the PostgreSQL schema

Start the SQL broker once with schema creation enabled:

```bash
set -a
source .env
set +a
cd services/sql-broker
SPRING_JPA_HIBERNATE_DDL_AUTO=create ./gradlew bootRun
```

Leave it running. In a second terminal, from the repository root, import the catalogue:

```bash
docker compose exec -T postgres \
  psql -U postgres -d movies -v data_dir=/datasets/letterboxd -f - \
  < scripts/seed-postgres.sql
```

The import normalizes catalogue values, preserves many-to-many relationships, removes invalid source rows and creates indexes used by the application queries. On later runs the SQL broker uses `validate` by default and does not recreate the populated schema.

### 5. Populate MongoDB

With the Python virtual environment active, run:

```bash
python scripts/seed-mongodb.py \
  --movies data/rotten-tomatoes/rotten_tomatoes_movies.csv \
  --reviews data/rotten-tomatoes/rotten_tomatoes_critic_reviews.csv \
  --oscars data/oscars/the_oscar_award.csv
```

The script rebuilds both collections, normalizes review scores, removes exact duplicates, groups nested records and creates the required indexes.

## Run the complete application

After the initial import, stop any individually running service and execute:

```bash
./scripts/start.sh
```

The script starts both brokers and the web gateway. Keep the terminal open and visit:

- application: [http://localhost:3000](http://localhost:3000)
- gateway API documentation: [http://localhost:3000/api-docs](http://localhost:3000/api-docs)
- NoSQL API documentation: [http://localhost:3001/api-docs](http://localhost:3001/api-docs)

Press `Ctrl+C` to stop the application services. The database containers remain available between sessions and can be stopped with:

```bash
docker compose stop
```

## Using CineReviews

From the home page:

1. open **Movies** to browse the catalogue and apply title, year, rating, genre, country, language and duration filters;
2. select a film to inspect its metadata, releases, cast, crew, reviews and awards;
3. open **People** to browse actors and their filmographies;
4. use **Reviews** and **Awards** for the document-oriented data;
5. open **Insights** to compare the catalogue through tables and interactive charts;
6. use the navigation search to find a film or actor directly;
7. open **Community**, select a valid film or actor and join the related real-time chat room.

The chat is local to the running server and does not require an external account.

## Tests

Run the gateway checks and smoke tests:

```bash
cd apps/web
npm run check
npm test
```

Run the NoSQL broker checks and API-contract tests:

```bash
cd services/nosql-broker
npm run check
npm test
```

Run the Spring Boot unit tests:

```bash
cd services/sql-broker
./gradlew test
```

The same test groups run automatically on GitHub Actions after every push to `main` and for every pull request.

## Data analysis

The `data-pipeline/` directory preserves the notebooks prepared for the original coursework. They cover source cleaning, relational import preparation, review and Oscar transformations, actor enrichment and exploratory/geospatial analysis.

The scripts under `scripts/` provide the reproducible command-line path used by the current repository. They replace notebook-state assumptions with explicit inputs, deterministic transformations and database indexes.

## Design scope

CineReviews is an educational full-stack system rather than a production streaming or social platform. It demonstrates service separation, heterogeneous persistence, REST communication, server-side rendering, data visualization and real-time rooms on one local machine.

The project does not provide user accounts, durable chat history, personalized recommendations, content moderation or a production deployment configuration. News availability depends on public RSS providers, and external poster URLs may change independently of the application.

## Academic context

This repository presents the CineReviews project work contributed, organized and maintained by Federico Santorsola for the University of Turin course *Web Technologies*. Its central objective was to implement a complete web system in which one frontend server communicates with two specialized backend servers connected to relational and non-relational databases.

The repository preserves the original multi-service concept while making the data reconstruction, local execution and automated verification reproducible for independent review.

No project-wide open-source license has been selected for the original source code.

## Author

Federico Santorsola
