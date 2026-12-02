# Data dictionary

All tables are in the MySQL database `netflix_analytics`. Columns marked **(added)** were created during cleaning.

> The six behaviour tables are synthetic. `titles` is real Netflix catalog data and is not linked to the others.

## movies (1,000 rows · PK `movie_id`)
| Column | Meaning |
|---|---|
| movie_id | unique id, e.g. `movie_0285` |
| title | display title (**not unique**: 327 movies share a title) |
| content_type | Movie, TV Series, Documentary, Stand-up Comedy, Limited Series |
| genre_primary / genre_secondary | main genre (20 values) / optional second genre (`Unknown` if none) |
| release_year, duration_minutes, rating, language, country_of_origin | catalog attributes |
| imdb_rating | 1-10; missing values filled with the mean |
| production_budget, box_office_revenue | `0` means unknown |
| number_of_seasons, number_of_episodes | `0` for movies / unknown |
| is_netflix_original, content_warning | flags |
| added_to_platform | date added |

## users (10,000 rows · PK `user_id`)
| Column | Meaning |
|---|---|
| user_id, email, first_name, last_name | identity (synthetic) |
| age | years; missing filled with median |
| gender | `Not Specified` when missing |
| country, state_province, city | location (USA / Canada) |
| subscription_plan | Basic, Standard, Premium, Premium+ |
| subscription_start_date, created_at | dates |
| is_active | 1 = still subscribed, 0 = churned |
| monthly_spend | USD; missing filled with median |
| primary_device, household_size | profile attributes |
| **is_age_outlier** (added) | 1 if age < 13 or > 100 (294 users) |
| **is_spend_outlier** (added) | 1 if monthly_spend > $200 (100 users) |

## watch (88,229 rows · PK `session_id` · FK `user_id`, `movie_id`)
| Column | Meaning |
|---|---|
| session_id | unique session |
| watch_date | date of viewing |
| device_type | Desktop, Tablet, Smart TV, Mobile, Laptop |
| watch_duration_minutes | minutes watched (rows with missing value removed) |
| progress_percentage | 0-100; missing filled with median |
| action | started, paused, stopped, completed |
| quality, location_country, is_download | session attributes |
| **is_long_session** (added) | 1 if duration > 600 min (382 sessions) |
| **is_progress_imputed** (added) | 1 if progress was missing and filled (7,109 rows) |

`user_rating` was dropped (about 76% missing).

## reviews (15,000 rows · PK `review_id` · FK `user_id`, `movie_id`)
rating (1-5), review_date, device_type, is_verified_watch, helpful_votes, total_votes, review_text (`No review written` if empty), sentiment, sentiment_score.

## search (25,000 rows · PK `search_id` · FK `user_id`)
search_query, search_date, results_returned, **clicked_result_position** (`0` = searched but never clicked), device_type, search_duration_seconds, had_typo, used_filters, location_country.

## recs (50,000 rows · PK `recommendation_id` · FK `user_id`, `movie_id`)
recommendation_date, **recommendation_type** (personalized, trending, new_releases, similar_users, genre_based), recommendation_score, **was_clicked** (1 = clicked), position_in_list, device_type, time_of_day, algorithm_version (`Unknown` if missing).

## titles (8,790 rows · PK `show_id`; standalone)
type (Movie / TV Show), title, director, cast, country (comma-separated list; `Unknown` if missing), date_added, release_year, rating, duration, listed_in (genres), description.

## Relationships
```
users 1 ──< watch >── 1 movies
users 1 ──< reviews >── 1 movies
users 1 ──< recs   >── 1 movies
users 1 ──< search
titles  (no relationships)
```
