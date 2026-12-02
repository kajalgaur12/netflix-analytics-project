-- =====================================================================
-- Netflix Analytics | 01_schema.sql
-- Creates the database, tables, primary keys, foreign keys and indexes.
-- Run this BEFORE loading data (notebook 03 does it automatically).
-- Works on MySQL 8+ (and MariaDB 10.5+).
-- =====================================================================

CREATE DATABASE IF NOT EXISTS netflix_analytics;
USE netflix_analytics;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS recs;
DROP TABLE IF EXISTS search;
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS watch;
DROP TABLE IF EXISTS titles;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS movies;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------- Dimension tables ----------
CREATE TABLE movies (
    movie_id             VARCHAR(20)  NOT NULL,
    title                VARCHAR(200),
    content_type         VARCHAR(30),
    genre_primary        VARCHAR(40),
    genre_secondary      VARCHAR(40),
    release_year         INT,
    duration_minutes     DOUBLE,
    rating               VARCHAR(10),
    language             VARCHAR(30),
    country_of_origin    VARCHAR(60),
    imdb_rating          DOUBLE,
    production_budget    DOUBLE,
    box_office_revenue   DOUBLE,
    number_of_seasons    DOUBLE,
    number_of_episodes   DOUBLE,
    is_netflix_original  TINYINT(1),
    added_to_platform    DATE,
    content_warning      TINYINT(1),
    PRIMARY KEY (movie_id),
    INDEX idx_movies_genre (genre_primary)
);

CREATE TABLE users (
    user_id                  VARCHAR(20) NOT NULL,
    email                    VARCHAR(120),
    first_name               VARCHAR(60),
    last_name                VARCHAR(60),
    age                      DOUBLE,
    gender                   VARCHAR(20),
    country                  VARCHAR(40),
    state_province           VARCHAR(60),
    city                     VARCHAR(80),
    subscription_plan        VARCHAR(20),
    subscription_start_date  DATE,
    is_active                TINYINT(1),
    monthly_spend            DOUBLE,
    primary_device           VARCHAR(30),
    household_size           DOUBLE,
    created_at               DATETIME,
    is_age_outlier           TINYINT(1),
    is_spend_outlier         TINYINT(1),
    PRIMARY KEY (user_id),
    INDEX idx_users_plan (subscription_plan)
);

-- ---------- Fact tables ----------
CREATE TABLE watch (
    session_id              VARCHAR(30) NOT NULL,
    user_id                 VARCHAR(20) NOT NULL,
    movie_id                VARCHAR(20) NOT NULL,
    watch_date              DATE,
    device_type             VARCHAR(20),
    watch_duration_minutes  DOUBLE,
    progress_percentage     DOUBLE,
    action                  VARCHAR(20),
    quality                 VARCHAR(10),
    location_country        VARCHAR(40),
    is_download             TINYINT(1),
    is_long_session         TINYINT(1),
    is_progress_imputed     TINYINT(1),
    PRIMARY KEY (session_id),
    INDEX idx_watch_user  (user_id),
    INDEX idx_watch_movie (movie_id),
    INDEX idx_watch_date  (watch_date),
    CONSTRAINT fk_watch_user  FOREIGN KEY (user_id)  REFERENCES users  (user_id),
    CONSTRAINT fk_watch_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id)
);

CREATE TABLE reviews (
    review_id          VARCHAR(20) NOT NULL,
    user_id            VARCHAR(20) NOT NULL,
    movie_id           VARCHAR(20) NOT NULL,
    rating             INT,
    review_date        DATE,
    device_type        VARCHAR(20),
    is_verified_watch  TINYINT(1),
    helpful_votes      DOUBLE,
    total_votes        DOUBLE,
    review_text        TEXT,
    sentiment          VARCHAR(20),
    sentiment_score    DOUBLE,
    PRIMARY KEY (review_id),
    INDEX idx_reviews_user  (user_id),
    INDEX idx_reviews_movie (movie_id),
    CONSTRAINT fk_reviews_user  FOREIGN KEY (user_id)  REFERENCES users  (user_id),
    CONSTRAINT fk_reviews_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id)
);

CREATE TABLE search (
    search_id                VARCHAR(20) NOT NULL,
    user_id                  VARCHAR(20) NOT NULL,
    search_query             VARCHAR(255),
    search_date              DATE,
    results_returned         INT,
    clicked_result_position  DOUBLE,
    device_type              VARCHAR(20),
    search_duration_seconds  DOUBLE,
    had_typo                 TINYINT(1),
    used_filters             TINYINT(1),
    location_country         VARCHAR(40),
    PRIMARY KEY (search_id),
    INDEX idx_search_user (user_id),
    CONSTRAINT fk_search_user FOREIGN KEY (user_id) REFERENCES users (user_id)
);

CREATE TABLE recs (
    recommendation_id     VARCHAR(20) NOT NULL,
    user_id               VARCHAR(20) NOT NULL,
    movie_id              VARCHAR(20) NOT NULL,
    recommendation_date   DATE,
    recommendation_type   VARCHAR(30),
    recommendation_score  DOUBLE,
    was_clicked           TINYINT(1),
    position_in_list      INT,
    device_type           VARCHAR(20),
    time_of_day           VARCHAR(20),
    algorithm_version     VARCHAR(30),
    PRIMARY KEY (recommendation_id),
    INDEX idx_recs_user  (user_id),
    INDEX idx_recs_movie (movie_id),
    CONSTRAINT fk_recs_user  FOREIGN KEY (user_id)  REFERENCES users  (user_id),
    CONSTRAINT fk_recs_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id)
);

-- ---------- Standalone catalog (real Netflix titles, no key shared with the tables above) ----------
CREATE TABLE titles (
    show_id       VARCHAR(20) NOT NULL,
    `type`        VARCHAR(20),
    title         VARCHAR(300),
    director      TEXT,
    `cast`        TEXT,
    country       TEXT,
    date_added    DATE,
    release_year  INT,
    rating        VARCHAR(20),
    duration      VARCHAR(20),
    listed_in     VARCHAR(300),
    description   TEXT,
    PRIMARY KEY (show_id)
);
