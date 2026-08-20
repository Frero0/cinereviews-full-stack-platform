\set ON_ERROR_STOP on

BEGIN;

TRUNCATE TABLE
    actors_movies,
    countries_movies,
    crew_movies,
    genres_movies,
    languages_movies,
    releases_movies,
    studios_movies,
    themes_movies,
    actors,
    countries,
    crew,
    genres,
    languages,
    releases,
    studios,
    themes,
    movies
CASCADE;

DROP TABLE IF EXISTS
    seed_movies,
    seed_actors,
    seed_countries,
    seed_crew,
    seed_genres,
    seed_languages,
    seed_posters,
    seed_releases,
    seed_studios,
    seed_themes;

CREATE UNLOGGED TABLE seed_movies (
    source_order bigserial,
    id integer,
    name text,
    date integer,
    tagline text,
    description text,
    minute integer,
    rating double precision
);

CREATE UNLOGGED TABLE seed_actors (
    source_order bigserial,
    movie_id integer,
    name text,
    role text
);

CREATE UNLOGGED TABLE seed_countries (
    source_order bigserial,
    movie_id integer,
    country text
);

CREATE UNLOGGED TABLE seed_crew (
    source_order bigserial,
    movie_id integer,
    role text,
    name text
);

CREATE UNLOGGED TABLE seed_genres (
    source_order bigserial,
    movie_id integer,
    genre text
);

CREATE UNLOGGED TABLE seed_languages (
    source_order bigserial,
    movie_id integer,
    type text,
    language text
);

CREATE UNLOGGED TABLE seed_posters (
    source_order bigserial,
    movie_id integer,
    link text
);

CREATE UNLOGGED TABLE seed_releases (
    source_order bigserial,
    movie_id integer,
    country text,
    date date,
    type text,
    rating text
);

CREATE UNLOGGED TABLE seed_studios (
    source_order bigserial,
    movie_id integer,
    studio text
);

CREATE UNLOGGED TABLE seed_themes (
    source_order bigserial,
    movie_id integer,
    theme text
);

COMMIT;

\set movies_csv :data_dir '/movies.csv'
\set actors_csv :data_dir '/actors.csv'
\set countries_csv :data_dir '/countries.csv'
\set crew_csv :data_dir '/crew.csv'
\set genres_csv :data_dir '/genres.csv'
\set languages_csv :data_dir '/languages.csv'
\set posters_csv :data_dir '/posters.csv'
\set releases_csv :data_dir '/releases.csv'
\set studios_csv :data_dir '/studios.csv'
\set themes_csv :data_dir '/themes.csv'

COPY seed_movies (id, name, date, tagline, description, minute, rating) FROM :'movies_csv' WITH (FORMAT csv, HEADER true);
COPY seed_actors (movie_id, name, role) FROM :'actors_csv' WITH (FORMAT csv, HEADER true);
COPY seed_countries (movie_id, country) FROM :'countries_csv' WITH (FORMAT csv, HEADER true);
COPY seed_crew (movie_id, role, name) FROM :'crew_csv' WITH (FORMAT csv, HEADER true);
COPY seed_genres (movie_id, genre) FROM :'genres_csv' WITH (FORMAT csv, HEADER true);
COPY seed_languages (movie_id, type, language) FROM :'languages_csv' WITH (FORMAT csv, HEADER true);
COPY seed_posters (movie_id, link) FROM :'posters_csv' WITH (FORMAT csv, HEADER true);
COPY seed_releases (movie_id, country, date, type, rating) FROM :'releases_csv' WITH (FORMAT csv, HEADER true);
COPY seed_studios (movie_id, studio) FROM :'studios_csv' WITH (FORMAT csv, HEADER true);
COPY seed_themes (movie_id, theme) FROM :'themes_csv' WITH (FORMAT csv, HEADER true);

BEGIN;

-- Preserve the explicit repairs recorded in the original cleaning notebook.
UPDATE seed_movies SET name = 'NONE' WHERE id = 1287515 AND name IS NULL;
UPDATE seed_movies SET name = 'The Find' WHERE id = 1840338 AND name IS NULL;
INSERT INTO seed_crew (movie_id, role, name)
SELECT 1840338, 'Director', 'Daniel Dahlstrom'
WHERE EXISTS (SELECT 1 FROM seed_movies WHERE id = 1840338)
  AND NOT EXISTS (
      SELECT 1 FROM seed_crew
      WHERE movie_id = 1840338 AND name = 'Daniel Dahlstrom'
  );

DELETE FROM seed_movies
WHERE id IN (1617643, 1646521, 1648186, 1725370, 1741482, 1883229, 1894772)
   OR name IS NULL;

CREATE INDEX seed_posters_movie_idx ON seed_posters (movie_id, source_order);

INSERT INTO movies (id, name, date, tagline, description, minute, rating, poster)
SELECT DISTINCT ON (m.name, m.date, m.description, m.minute, m.rating)
       m.id,
       m.name,
       m.date,
       m.tagline,
       m.description,
       m.minute,
       m.rating,
       p.link
FROM seed_movies m
LEFT JOIN LATERAL (
    SELECT link
    FROM seed_posters
    WHERE movie_id = m.id AND link IS NOT NULL
    ORDER BY source_order
    LIMIT 1
) p ON true
ORDER BY m.name, m.date, m.description, m.minute, m.rating, m.source_order;

CREATE INDEX seed_actors_movie_idx ON seed_actors (movie_id);
CREATE INDEX seed_countries_movie_idx ON seed_countries (movie_id);
CREATE INDEX seed_crew_movie_idx ON seed_crew (movie_id);
CREATE INDEX seed_genres_movie_idx ON seed_genres (movie_id);
CREATE INDEX seed_languages_movie_idx ON seed_languages (movie_id);
CREATE INDEX seed_releases_movie_idx ON seed_releases (movie_id);
CREATE INDEX seed_studios_movie_idx ON seed_studios (movie_id);
CREATE INDEX seed_themes_movie_idx ON seed_themes (movie_id);

WITH values_in_order AS (
    SELECT name, min(source_order) AS first_seen
    FROM seed_actors
    WHERE name IS NOT NULL
    GROUP BY name
)
INSERT INTO actors (id, name)
SELECT row_number() OVER (ORDER BY first_seen), name
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS actors_name_seed_idx ON actors (name);

INSERT INTO actors_movies (actor_id, movie_id)
SELECT DISTINCT a.id, s.movie_id
FROM seed_actors s
JOIN actors a ON a.name = s.name
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT country, min(source_order) AS first_seen
    FROM seed_countries
    WHERE country IS NOT NULL
    GROUP BY country
)
INSERT INTO countries (id, country)
SELECT row_number() OVER (ORDER BY first_seen), country
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS countries_name_seed_idx ON countries (country);

INSERT INTO countries_movies (country_id, movie_id)
SELECT DISTINCT c.id, s.movie_id
FROM seed_countries s
JOIN countries c ON c.country = s.country
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT name, min(source_order) AS first_seen
    FROM seed_crew
    WHERE name IS NOT NULL
    GROUP BY name
)
INSERT INTO crew (id, name)
SELECT row_number() OVER (ORDER BY first_seen), name
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS crew_name_seed_idx ON crew (name);

INSERT INTO crew_movies (crew_id, movie_id)
SELECT DISTINCT c.id, s.movie_id
FROM seed_crew s
JOIN crew c ON c.name = s.name
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT genre, min(source_order) AS first_seen
    FROM seed_genres
    WHERE genre IS NOT NULL
    GROUP BY genre
)
INSERT INTO genres (id, genre)
SELECT row_number() OVER (ORDER BY first_seen), genre
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS genres_name_seed_idx ON genres (genre);

INSERT INTO genres_movies (genre_id, movie_id)
SELECT DISTINCT g.id, s.movie_id
FROM seed_genres s
JOIN genres g ON g.genre = s.genre
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT language, min(source_order) AS first_seen
    FROM seed_languages
    WHERE language IS NOT NULL
    GROUP BY language
)
INSERT INTO languages (id, language)
SELECT row_number() OVER (ORDER BY first_seen), language
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS languages_name_seed_idx ON languages (language);

INSERT INTO languages_movies (language_id, movie_id)
SELECT DISTINCT l.id, s.movie_id
FROM seed_languages s
JOIN languages l ON l.language = s.language
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT studio, min(source_order) AS first_seen
    FROM seed_studios
    WHERE studio IS NOT NULL
    GROUP BY studio
)
INSERT INTO studios (id, studio)
SELECT row_number() OVER (ORDER BY first_seen), studio
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS studios_name_seed_idx ON studios (studio);

INSERT INTO studios_movies (studio_id, movie_id)
SELECT DISTINCT st.id, s.movie_id
FROM seed_studios s
JOIN studios st ON st.studio = s.studio
JOIN movies m ON m.id = s.movie_id;

WITH values_in_order AS (
    SELECT theme, min(source_order) AS first_seen
    FROM seed_themes
    WHERE theme IS NOT NULL
    GROUP BY theme
)
INSERT INTO themes (id, theme)
SELECT row_number() OVER (ORDER BY first_seen), theme
FROM values_in_order;

CREATE UNIQUE INDEX IF NOT EXISTS themes_name_seed_idx ON themes (theme);

INSERT INTO themes_movies (theme_id, movie_id)
SELECT DISTINCT t.id, s.movie_id
FROM seed_themes s
JOIN themes t ON t.theme = s.theme
JOIN movies m ON m.id = s.movie_id;

INSERT INTO releases (id, country, date, type, rating)
SELECT row_number() OVER (ORDER BY s.source_order),
       s.country,
       s.date,
       s.type,
       s.rating
FROM seed_releases s
JOIN movies m ON m.id = s.movie_id;

INSERT INTO releases_movies (release_id, movie_id)
SELECT r.id, s.movie_id
FROM (
    SELECT source_order,
           movie_id,
           row_number() OVER (ORDER BY source_order) AS id
    FROM seed_releases
    WHERE movie_id IN (SELECT id FROM movies)
) s
JOIN releases r ON r.id = s.id;

CREATE INDEX IF NOT EXISTS movies_rating_idx ON movies (rating DESC NULLS LAST);
CREATE INDEX IF NOT EXISTS movies_date_idx ON movies (date DESC NULLS LAST);
CREATE INDEX IF NOT EXISTS movies_lower_name_idx ON movies (lower(name));
CREATE INDEX IF NOT EXISTS actors_lower_name_idx ON actors (lower(name));
CREATE INDEX IF NOT EXISTS actors_movies_actor_idx ON actors_movies (actor_id);
CREATE INDEX IF NOT EXISTS actors_movies_movie_idx ON actors_movies (movie_id);
CREATE INDEX IF NOT EXISTS countries_movies_country_idx ON countries_movies (country_id);
CREATE INDEX IF NOT EXISTS countries_movies_movie_idx ON countries_movies (movie_id);
CREATE INDEX IF NOT EXISTS crew_movies_crew_idx ON crew_movies (crew_id);
CREATE INDEX IF NOT EXISTS crew_movies_movie_idx ON crew_movies (movie_id);
CREATE INDEX IF NOT EXISTS genres_movies_genre_idx ON genres_movies (genre_id);
CREATE INDEX IF NOT EXISTS genres_movies_movie_idx ON genres_movies (movie_id);
CREATE INDEX IF NOT EXISTS languages_movies_language_idx ON languages_movies (language_id);
CREATE INDEX IF NOT EXISTS languages_movies_movie_idx ON languages_movies (movie_id);
CREATE INDEX IF NOT EXISTS releases_movies_release_idx ON releases_movies (release_id);
CREATE INDEX IF NOT EXISTS releases_movies_movie_idx ON releases_movies (movie_id);
CREATE INDEX IF NOT EXISTS studios_movies_studio_idx ON studios_movies (studio_id);
CREATE INDEX IF NOT EXISTS studios_movies_movie_idx ON studios_movies (movie_id);
CREATE INDEX IF NOT EXISTS themes_movies_theme_idx ON themes_movies (theme_id);
CREATE INDEX IF NOT EXISTS themes_movies_movie_idx ON themes_movies (movie_id);

DROP TABLE
    seed_movies,
    seed_actors,
    seed_countries,
    seed_crew,
    seed_genres,
    seed_languages,
    seed_posters,
    seed_releases,
    seed_studios,
    seed_themes;

ANALYZE;

COMMIT;
