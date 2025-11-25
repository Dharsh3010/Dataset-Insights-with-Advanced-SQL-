/* 1) Count the total number of records in each table */
-- Total rows per table
SELECT 'movie' AS table_name, COUNT(*) AS total_rows FROM movie
UNION ALL
SELECT 'genre', COUNT(*) FROM genre
UNION ALL
SELECT 'director_mapping', COUNT(*) FROM director_mapping
UNION ALL
SELECT 'role_mapping', COUNT(*) FROM role_mapping
UNION ALL
SELECT 'names', COUNT(*) FROM names
UNION ALL
SELECT 'ratings', COUNT(*) FROM ratings;

/* 2) Identify which columns in the movie table contain NULL values (per-column counts) */
SELECT
  SUM(title IS NULL)        AS title_nulls,
  SUM(year IS NULL)         AS year_nulls,
  SUM(date_published IS NULL) AS date_published_nulls,
  SUM(duration IS NULL)     AS duration_nulls,
  SUM(country IS NULL)      AS country_nulls,
  SUM(worlwide_gross_income IS NULL) AS worlwide_gross_income_nulls,
  SUM(languages IS NULL)    AS languages_nulls,
  SUM(production_company IS NULL) AS production_company_nulls
FROM movie;

/* 3) Total number of movies released each year, and month-wise trend */
-- Count movies per year
SELECT year, COUNT(*) AS movies_in_year
FROM movie
GROUP BY year
ORDER BY year;

-- Count movies per year and month (month derived from date_published)
SELECT
  YEAR(date_published) AS year,
  MONTH(date_published) AS month,
  COUNT(*) AS movies_in_month
FROM movie
WHERE date_published IS NOT NULL
GROUP BY YEAR(date_published), MONTH(date_published)
ORDER BY YEAR(date_published), MONTH(date_published);

/* 4) How many movies were produced in either the USA or India in the year 2019? */
SELECT COUNT(*) AS usa_or_india_2019
FROM movie
WHERE year = 2019 AND (country LIKE '%USA%' OR country LIKE '%India%');

/* 5) List unique genres and count how many movies belong exclusively to one genre */
-- Unique genres
SELECT DISTINCT genre FROM genre ORDER BY genre;

-- Movies that belong to exactly one genre (exclusive)
SELECT g.genre, COUNT(*) AS movies_exclusive_to_genre
FROM genre g
JOIN (
    SELECT movie_id
    FROM genre
    GROUP BY movie_id
    HAVING COUNT(*) = 1
) AS single_genre_movies ON g.movie_id = single_genre_movies.movie_id
GROUP BY g.genre
ORDER BY movies_exclusive_to_genre DESC;

/* 6) Which genre has the highest total number of movies produced? */
SELECT genre, COUNT(*) AS movie_count
FROM genre
GROUP BY genre
ORDER BY movie_count DESC
LIMIT 1;

/* 7) Calculate the average movie duration for each genre */
-- Join movie & genre, average duration per genre

SELECT g.genre, AVG(m.duration) 
FROM movie m, genre g
WHERE m.id = g.movie_id
GROUP BY g.genre;

/* 8) Identify actors/actresses who have appeared in more than three movies with an average rating below 5 */
-- We interpret category in role_mapping as actor/actress when category = 'actor' or 'actress' (case-insensitive)
SELECT n.id, n.name, COUNT(DISTINCT r.movie_id) AS low_rated_movie_count, AVG(rt.avg_rating) AS avg_of_avg_ratings
FROM names n
JOIN role_mapping r ON n.id = r.name_id
JOIN ratings rt ON r.movie_id = rt.movie_id
WHERE (LOWER(r.category) IN ('actor','actress','cast','acting') OR r.category IS NULL)
  AND rt.avg_rating < 5
GROUP BY n.id, n.name
HAVING COUNT(DISTINCT r.movie_id) > 3
ORDER BY low_rated_movie_count DESC;

/* 9) Find min and max for each column in ratings table except movie_id */
SELECT 
  MIN(avg_rating) AS min_avg_rating, MAX(avg_rating) AS max_avg_rating,
  MIN(total_votes) AS min_total_votes, MAX(total_votes) AS max_total_votes,
  MIN(median_rating) AS min_median_rating, MAX(median_rating) AS max_median_rating
FROM ratings;

/* 10) Top 10 movies based on average rating */

SELECT m.title, r.avg_rating
FROM movie m, ratings r
WHERE m.id = r.movie_id
ORDER BY r.avg_rating DESC
LIMIT 10;

/* 11) Summarize ratings by grouping movies based on their median_rating */
SELECT median_rating, COUNT(*) AS movies_with_median, AVG(avg_rating) AS avg_of_avg_rating, AVG(total_votes) AS avg_votes
FROM ratings
GROUP BY median_rating
ORDER BY median_rating DESC;

/* 12) How many movies released in March 2017 in the USA within a specific genre had more than 1,000 votes?
   We'll parameterize - replace 'GENRE_NAME' with the genre of interest. */
-- Example for genre = 'Drama' (replace as needed)
SELECT COUNT(DISTINCT m.id) AS march2017_usa_genre_over_1000_votes
FROM movie m
JOIN genre g ON m.id = g.movie_id
JOIN ratings r ON m.id = r.movie_id
WHERE YEAR(m.date_published) = 2017
  AND MONTH(m.date_published) = 3
  AND m.country LIKE '%USA%'
  AND g.genre = 'Drama'
  AND r.total_votes > 1000;

/* 13) Find movies from each genre that begin with the word "The" and have avg_rating > 8 */
SELECT m.title, r.avg_rating
FROM movie m, ratings r, genre g
WHERE m.id=r.movie_id AND m.id=g.movie_id
  AND m.title LIKE 'The %' AND r.avg_rating > 8;

/* 14) Of movies released between 2018-04-01 and 2019-04-01, how many received a median rating of 8? */
SELECT COUNT(*)
FROM movie m, ratings r
WHERE m.id=r.movie_id
  AND m.date_published BETWEEN '2018-04-01' AND '2019-04-01'
  AND r.median_rating=8;

/* 15) Do German movies receive more votes on average than Italian movies? */
SELECT country_group, AVG(total_votes) AS avg_votes
FROM (
  SELECT m.id, 
         CASE
            WHEN m.country LIKE '%Germany%' THEN 'Germany'
            WHEN m.country LIKE '%Italy%' THEN 'Italy'
            ELSE 'Other'
         END AS country_group,
         r.total_votes
  FROM movie m
  JOIN ratings r ON m.id = r.movie_id
  WHERE m.country LIKE '%Germany%' OR m.country LIKE '%Italy%'
) sub
WHERE country_group IN ('Germany','Italy')
GROUP BY country_group;

/* 16) Identify columns in names table that contain NULL values (per-column counts) */
SELECT
  SUM(name IS NULL) AS name_nulls,
  SUM(height IS NULL) AS height_nulls,
  SUM(date_of_birth IS NULL) AS dob_nulls,
  SUM(known_for_movies IS NULL) AS known_for_movies_nulls
FROM names;

/* 17) Who are the top two actors whose movies have a median rating of 8 or higher?
   We'll rank actors by number of movies with median_rating >=8, then by avg_rating. */
SELECT n.id, n.name, COUNT(DISTINCT r.movie_id) AS movies_with_median_ge8, AVG(rt.avg_rating) AS avg_rating
FROM names n
JOIN role_mapping r ON n.id = r.name_id
JOIN ratings rt ON r.movie_id = rt.movie_id
WHERE rt.median_rating >= 8
  AND (LOWER(r.category) IN ('actor','actress','cast','acting') OR r.category IS NULL)
GROUP BY n.id, n.name
ORDER BY movies_with_median_ge8 DESC, avg_rating DESC
LIMIT 2;

/* 18) Top three production companies based on total votes their movies received */
SELECT m.production_company, SUM(r.total_votes) AS total_votes_sum, COUNT(*) as movie_count
FROM movie m
JOIN ratings r ON m.id = r.movie_id
WHERE m.production_company IS NOT NULL
GROUP BY m.production_company
ORDER BY total_votes_sum DESC
LIMIT 3;

/* 19) How many directors have worked on more than three movies? */
SELECT COUNT(*) AS directors_with_more_than_3_movies
FROM (
  SELECT name_id, COUNT(*) AS movies_count
  FROM director_mapping
  GROUP BY name_id
  HAVING COUNT(*) > 3
) sub;

/* 20) Calculate the average height of actors and actresses separately */
-- Here we assume role_mapping.category contains 'actor'/'actress'
SELECT r.category, AVG(n.height)
FROM names n, role_mapping r
WHERE n.id=r.name_id AND r.category IN ('actor','actress')
GROUP BY r.category;

/* 21) List the 10 oldest movies in the dataset along with title, country, and director */
-- Oldest by year (and date_published)
SELECT m.id, m.title, m.year, m.country, n.name AS director_name
FROM movie m
LEFT JOIN director_mapping dm ON m.id = dm.movie_id
LEFT JOIN names n ON dm.name_id = n.id
ORDER BY COALESCE(m.date_published, STR_TO_DATE(CONCAT(m.year,'-01-01'), '%Y-%m-%d')) ASC
LIMIT 10;

/* 22) List the top 5 movies with the highest total votes, along with their genres */
SELECT m.id, m.title, r.total_votes, GROUP_CONCAT(DISTINCT g.genre ORDER BY g.genre SEPARATOR ', ') AS genres
FROM ratings r
JOIN movie m ON r.movie_id = m.id
LEFT JOIN genre g ON m.id = g.movie_id
GROUP BY m.id, m.title, r.total_votes
ORDER BY r.total_votes DESC
LIMIT 5;

/* 23) Identify the movie with the longest duration, along with its genre and production company */
SELECT m.id, m.title, m.duration, m.production_company, GROUP_CONCAT(DISTINCT g.genre SEPARATOR ', ') AS genres
FROM movie m
LEFT JOIN genre g ON m.id = g.movie_id
WHERE m.duration = (SELECT MAX(duration) FROM movie WHERE duration IS NOT NULL)
GROUP BY m.id, m.title, m.duration, m.production_company;

/* 24) Determine the total number of votes for each movie released in 2018 */
SELECT m.id, m.title, COALESCE(r.total_votes,0) AS total_votes
FROM movie m
LEFT JOIN ratings r ON m.id = r.movie_id
WHERE m.year = 2018
ORDER BY total_votes DESC;

/* 25) What is the most common language in which movies were produced? */
-- languages column may contain comma-separated values. We'll approximate by splitting on ',' where supported.
-- MySQL approach (simple heuristic): find the language token that appears most often using LIKE (approximate)

SELECT languages, COUNT(*) 
FROM movie
WHERE languages IS NOT NULL
GROUP BY languages
ORDER BY COUNT(*) DESC
LIMIT 1;

/* End of SQL file */