-- =====================================================================
-- Netflix Analytics | analysis.sql
-- 22 business questions answered in MySQL. Each query starts with a
-- header line "-- Qn: question" (notebook 04 reads this file by header).
-- =====================================================================
USE netflix_analytics;

-- Q1: Which genres are watched the most?
SELECT m.genre_primary,
       COUNT(*) AS total_watches
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY m.genre_primary
ORDER BY total_watches DESC;

-- Q2: What are the 10 most watched titles? (grouped by movie_id because 327 movies share a title)
SELECT m.movie_id,
       m.title,
       m.genre_primary,
       m.imdb_rating,
       COUNT(*) AS total_watches
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY m.movie_id, m.title, m.genre_primary, m.imdb_rating
ORDER BY total_watches DESC
LIMIT 10;

-- Q3: Which devices are used most, and how long are sessions on each?
SELECT device_type,
       COUNT(*) AS total_sessions,
       ROUND(AVG(watch_duration_minutes), 2) AS avg_watch_minutes
FROM watch
GROUP BY device_type
ORDER BY total_sessions DESC;

-- Q4: Which genres do people actually finish? (average completion rate)
SELECT m.genre_primary,
       ROUND(AVG(w.progress_percentage), 2) AS avg_completion_rate
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY m.genre_primary
ORDER BY avg_completion_rate DESC;

-- Q5: How are users and spend distributed across subscription plans?
SELECT subscription_plan,
       COUNT(*) AS total_users,
       SUM(is_active) AS active_users,
       ROUND(AVG(monthly_spend), 2) AS avg_monthly_spend,
       ROUND(AVG(monthly_spend), 2) AS avg_spend_excl_outliers
FROM users
GROUP BY subscription_plan
ORDER BY total_users DESC;

-- Q6: Which countries generate the most watch sessions?
SELECT location_country,
       COUNT(*) AS total_sessions,
       ROUND(AVG(watch_duration_minutes), 2) AS avg_minutes
FROM watch
GROUP BY location_country
ORDER BY total_sessions DESC
LIMIT 15;

-- Q7: How has watching changed month by month?
SELECT DATE_FORMAT(watch_date, '%Y-%m') AS month,
       COUNT(*) AS total_sessions,
       ROUND(AVG(watch_duration_minutes), 2) AS avg_duration
FROM watch
GROUP BY DATE_FORMAT(watch_date, '%Y-%m')
ORDER BY month ASC;

-- Q8: Who are the 10 heaviest users (power users)?
SELECT u.user_id,
       u.first_name,
       u.last_name,
       u.subscription_plan,
       COUNT(*) AS total_sessions,
       ROUND(SUM(w.watch_duration_minutes) / 60, 2) AS total_hours_watched
FROM watch w
JOIN users u ON w.user_id = u.user_id
GROUP BY u.user_id, u.first_name, u.last_name, u.subscription_plan
ORDER BY total_hours_watched DESC
LIMIT 10;

-- Q9: How do users rate each genre? (with review counts for reliability)
SELECT m.genre_primary,
       ROUND(AVG(r.rating), 2) AS avg_user_rating,
       COUNT(*) AS total_reviews
FROM reviews r
JOIN movies m ON r.movie_id = m.movie_id
GROUP BY m.genre_primary
ORDER BY avg_user_rating DESC;

-- Q10: What is the click-through rate of each recommendation type?
SELECT recommendation_type,
       COUNT(*) AS total_recommendations,
       SUM(CASE WHEN was_clicked = 1 THEN 1 ELSE 0 END) AS total_clicked,
       ROUND(100.0 * SUM(CASE WHEN was_clicked = 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS click_rate_pct
FROM recs
GROUP BY recommendation_type
ORDER BY click_rate_pct DESC;

-- Q11: Which states / provinces watch the most? (better map than country: data only has USA + Canada)
SELECT u.country,
       u.state_province,
       COUNT(*) AS total_sessions,
       COUNT(DISTINCT w.user_id) AS unique_viewers
FROM watch w
JOIN users u ON w.user_id = u.user_id
GROUP BY u.country, u.state_province
ORDER BY total_sessions DESC
LIMIT 15;

-- Q12: Do algorithm versions differ in click-through rate?
SELECT algorithm_version,
       COUNT(*) AS total_recommendations,
       ROUND(100.0 * AVG(was_clicked), 2) AS click_rate_pct
FROM recs
GROUP BY algorithm_version
ORDER BY click_rate_pct DESC;

-- Q13: Does list position affect clicks? (position 1 = top of the row)
SELECT position_in_list,
       COUNT(*) AS total_recommendations,
       ROUND(100.0 * AVG(was_clicked), 2) AS click_rate_pct
FROM recs
GROUP BY position_in_list
ORDER BY position_in_list;

-- Q14: What share of users are still active, by plan? (churn view)
SELECT subscription_plan,
       COUNT(*) AS total_users,
       SUM(is_active) AS active_users,
       ROUND(100.0 * SUM(is_active) / COUNT(*), 2) AS active_rate_pct,
       ROUND(100.0 - 100.0 * SUM(is_active) / COUNT(*), 2) AS churn_rate_pct
FROM users
GROUP BY subscription_plan
ORDER BY churn_rate_pct DESC;

-- Q15: Month-over-month growth in sessions (window function: LAG)
WITH monthly AS (
    SELECT DATE_FORMAT(watch_date, '%Y-%m') AS month,
           COUNT(*) AS sessions
    FROM watch
    GROUP BY DATE_FORMAT(watch_date, '%Y-%m')
)
SELECT month,
       sessions,
       LAG(sessions) OVER (ORDER BY month) AS prev_month_sessions,
       ROUND(100.0 * (sessions - LAG(sessions) OVER (ORDER BY month))
             / LAG(sessions) OVER (ORDER BY month), 2) AS mom_growth_pct
FROM monthly
ORDER BY month;

-- Q16: Top 3 most watched titles inside every genre (CTE + ROW_NUMBER)
WITH title_watches AS (
    SELECT m.genre_primary, m.movie_id, m.title, COUNT(*) AS watches
    FROM watch w
    JOIN movies m ON w.movie_id = m.movie_id
    GROUP BY m.genre_primary, m.movie_id, m.title
),
ranked AS (
    SELECT genre_primary, movie_id, title, watches,
           ROW_NUMBER() OVER (PARTITION BY genre_primary ORDER BY watches DESC, movie_id) AS rank_in_genre
    FROM title_watches
)
SELECT genre_primary, rank_in_genre, movie_id, title, watches
FROM ranked
WHERE rank_in_genre <= 3
ORDER BY genre_primary, rank_in_genre;

-- Q17: What share of searches end without any click?
SELECT COUNT(*) AS total_searches,
       SUM(CASE WHEN clicked_result_position = 0 THEN 1 ELSE 0 END) AS searches_without_click,
       ROUND(100.0 * SUM(CASE WHEN clicked_result_position = 0 THEN 1 ELSE 0 END) / COUNT(*), 2) AS zero_click_rate_pct,
       ROUND(100.0 * AVG(had_typo), 2) AS typo_rate_pct
FROM search;

-- Q18: Which content types drive the most viewing and the best completion?
SELECT m.content_type,
       COUNT(*) AS total_watches,
       ROUND(AVG(w.progress_percentage), 2) AS avg_completion_rate,
       ROUND(AVG(w.watch_duration_minutes), 2) AS avg_minutes
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY m.content_type
ORDER BY total_watches DESC;

-- Q19: Netflix Originals vs licensed content
SELECT CASE WHEN m.is_netflix_original = 1 THEN 'Netflix Original' ELSE 'Licensed' END AS content_source,
       COUNT(DISTINCT m.movie_id) AS titles,
       COUNT(*) AS total_watches,
       ROUND(COUNT(*) / COUNT(DISTINCT m.movie_id), 1) AS watches_per_title,
       ROUND(AVG(w.progress_percentage), 2) AS avg_completion_rate
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY content_source;

-- Q20: Real Netflix catalog - titles added per year, split by Movie / TV Show
SELECT YEAR(date_added) AS year_added,
       SUM(CASE WHEN `type` = 'Movie' THEN 1 ELSE 0 END) AS movies,
       SUM(CASE WHEN `type` = 'TV Show' THEN 1 ELSE 0 END) AS tv_shows,
       COUNT(*) AS total_titles
FROM titles
GROUP BY YEAR(date_added)
ORDER BY year_added;

-- Q21: Real Netflix catalog - top 10 producing countries (first listed country)
SELECT SUBSTRING_INDEX(country, ',', 1) AS main_country,
       COUNT(*) AS total_titles
FROM titles
WHERE country <> 'Unknown'
GROUP BY SUBSTRING_INDEX(country, ',', 1)
ORDER BY total_titles DESC
LIMIT 10;

-- Q22: Is a genre popular because viewers love it, or because it simply has more titles? (watches per title)
SELECT m.genre_primary,
       COUNT(DISTINCT m.movie_id) AS titles_in_library,
       COUNT(*) AS total_watches,
       ROUND(COUNT(*) / COUNT(DISTINCT m.movie_id), 1) AS watches_per_title
FROM watch w
JOIN movies m ON w.movie_id = m.movie_id
GROUP BY m.genre_primary
ORDER BY watches_per_title DESC;
