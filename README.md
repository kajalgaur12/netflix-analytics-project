# 🎬 Netflix Analytics: From Raw Data to Dashboard

An end-to-end analytics project: **messy raw CSVs → cleaned with Python → modelled and analysed in MySQL → visualised in Power BI**, with statistical tests to separate real patterns from noise.

<!-- ADD YOUR POWER BI SCREENSHOT: save it as dashboard/screenshots/dashboard.png and this image will appear -->
![Power BI dashboard](dashboard/screenshots/dashboard.png)

## At a glance

| | |
|---|---|
| **Data** | 7 tables, 219,097 raw rows → 198,019 clean rows (users, movies, 88K viewing sessions, reviews, searches, recommendations, real Netflix catalog) |
| **Period** | Jan 2024 – Dec 2025 (behaviour data) · 2008 – Sep 2021 (catalog) |
| **Stack** | Python (pandas, SQLAlchemy, SciPy, matplotlib) · MySQL 8 · Power BI |
| **Deliverables** | 4 executed notebooks · 22 SQL queries · star-schema database with PK/FK · interactive dashboard |

## Architecture

```mermaid
flowchart LR
    A["Raw CSVs<br/>7 files · 219K rows"] --> B["Python / pandas<br/>EDA + cleaning"]
    B --> C[("MySQL<br/>PK / FK / indexes")]
    C --> D["22 SQL queries<br/>JOIN · CTE · window fn"]
    C --> E["Power BI<br/>interactive dashboard"]
    D --> F["Statistical tests<br/>+ insights"]
```

## Business questions answered
1. Which content and genres drive viewing, and do people actually finish what they start?
2. How do devices, regions and subscription plans differ?
3. Is engagement growing or flat over time?
4. How well does the recommendation engine convert, and does list position matter?
5. How much of the audience is retained (active vs churned) by plan?
6. What does the real Netflix catalog look like: mix, growth, and where titles come from?

## Dataset

| Table | Rows (raw → clean) | Description |
|---|---|---|
| `users` | 10,300 → 10,000 | demographics, plan, spend, active flag |
| `movies` | 1,040 → 1,000 | titles, genre, IMDb rating, budget, Netflix-original flag |
| `watch` | 105,000 → 88,229 | viewing sessions (fact table) |
| `reviews` | 15,450 → 15,000 | ratings and review text |
| `search` | 26,500 → 25,000 | search queries and clicks |
| `recs` | 52,000 → 50,000 | recommendations shown and clicked |
| `titles` | 8,807 → 8,790 | **real** Netflix catalog (standalone, shares no key with the others) |

Sources and licence notes: [`data/DATA_SOURCES.md`](data/DATA_SOURCES.md) · column meanings: [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md)

## Workflow

| Stage | Notebook / file | What happened |
|---|---|---|
| 1. Explore | [`01_exploration`](notebooks/01_exploration.ipynb) | audited nulls, duplicates, types, outliers and key integrity across all tables |
| 2. Clean | [`02_cleaning`](notebooks/02_cleaning.ipynb) | removed 9,290 exact duplicate rows, imputed gaps, parsed dates, **flagged** outliers instead of deleting; 0 nulls and 0 duplicates verified by assertions |
| 3. Load | [`03_load_to_mysql`](notebooks/03_load_to_mysql.ipynb) · [`sql/01_schema.sql`](sql/01_schema.sql) | typed schema with primary keys, foreign keys and indexes; row counts and join integrity verified |
| 4. Analyse | [`04_sql_analysis_and_insights`](notebooks/04_sql_analysis_and_insights.ipynb) · [`sql/analysis.sql`](sql/analysis.sql) | 22 queries, charts, and 7 hypothesis tests with multiple-testing correction |
| 5. Visualise | [`docs/POWERBI_GUIDE.md`](docs/POWERBI_GUIDE.md) · `dashboard/` | Power BI model, DAX measures, interactive dashboard |

## Key findings

**Headline KPIs:** 10,000 users (85.2% active) · 88,229 sessions · ~96.6K hours watched · avg session 65.7 min (median 51.2) · avg completion 49.95% · recommendation CTR 15.1% · avg review 3.66 / 5 · 51% of searches end with no click.

### 1. A genre looks "popular" mainly because it has more titles
Adventure is the most-watched genre (6,032 sessions) but also has the largest library (68 titles). Across the 20 genres, **total watches correlate 0.996 with the number of titles**, and watches *per title* sit between 86 and 90.5 in every genre (ANOVA p = 0.39). Recommendation for a real business: judge genres on watches per title, not raw totals.

![Genre watches follow catalog size](images/04_catalog_size_vs_watches.png)

### 2. Engagement is uniform, and that is itself the finding
Differences that look like insights in a dashboard do **not** survive statistical testing. With 7 tests run, a result needs p < 0.0071 (Bonferroni):

| Question | p-value | Significant? |
|---|---|---|
| CTR differs by recommendation type (14.79% – 15.57%) | 0.595 | No |
| CTR differs by list position | 0.115 | No |
| Watches per title differ by genre | 0.386 | No |
| Completion rate differs by genre | 0.448 | No |
| Session length differs by device (65–67 min) | 0.035 | No (fails correction, 1.8 min gap) |
| IMDb rating predicts watch count | 0.460 | No |
| Sessions trend up or down over 24 months | 0.929 | No (flat, ~3.7K/month) |

Takeaway: no genre, device, plan, recommendation type or month stands out. Reporting "new-release recommendations win by 6%" would be a false positive.

![Click-through rate by recommendation type](images/04_ctr_by_type.png)

### 3. Averages of spend are distorted by outliers
100 accounts spend over $200/month (up to ~$1,000). Mean monthly spend by plan is **$19.7 – $23.2**, but excluding those accounts it is **$15.1 – $16.0**, and the plans are nearly identical. The apparent "Standard plan spends most" gap comes from outliers.

![Mean vs median spend](images/04_spend_mean_vs_median.png)

### 4. Search friction
51% of searches end without a click and 15% contain a typo, which is the clearest friction signal in the behaviour data.

### 5. The real catalog tells a genuine story
In the real Netflix catalog (8,790 titles), **70% are movies**. Additions rose from 426 (2016) to a peak of **2,016 in 2019**, then fell in 2020 (1,879) and 2021 (1,498, a partial year to September). The **US accounts for 40%** of titles with a listed country and **US + India 53%**.

![Titles added per year](images/04_catalog_by_year.png)

## SQL showcase
`JOIN` (2-3 tables) · `GROUP BY` / aggregates · `CASE WHEN` · CTEs · window functions (`LAG` for month-over-month growth, `ROW_NUMBER` for top-3 per genre) · date functions (`DATE_FORMAT`, `YEAR`) · string functions (`SUBSTRING_INDEX`) · outlier-aware averages (filtering on flag columns). All 22 queries are documented in [`sql/analysis.sql`](sql/analysis.sql) and their outputs saved in [`data/query_results/`](data/query_results/).

## Data-quality decisions (and mistakes caught)
- **Flag, don't delete outliers.** `is_age_outlier` (294), `is_spend_outlier` (100) and `is_long_session` (382) let analysts choose.
- **Median fill, not zero, for `progress_percentage`.** Filling 8% of rows with 0 pulled average completion from 49.95% to 45.9%, a number the cleaning invented. Imputed rows are marked with `is_progress_imputed`.
- **Group by `movie_id`, never `title`.** 327 movies share a title with another movie.
- **The two datasets cannot be joined.** Only 4 of 673 movie titles appear in the real catalog, so the catalog is analysed on its own.
- **Region analysis uses state/province.** `location_country` contains only USA and Canada.

## Limitations
- The behaviour data is **synthetic** (see dataset notes), so segment differences are small by construction; the statistical tests are the honest way to read it. The same methods would apply unchanged to real data.
- In this dataset `progress_percentage` does not depend on `action` (completed sessions average ~50%), so completion metrics are illustrative.
- Nothing here establishes causality; recommendations about genres or algorithms would need A/B tests.

## How to reproduce
```bash
git clone https://github.com/<your-username>/netflix-analytics-project.git
cd netflix-analytics-project
pip install -r requirements.txt

# Windows (Command Prompt)           # macOS / Linux
set MYSQL_PASSWORD=your_password     export MYSQL_PASSWORD=your_password

jupyter notebook      # run notebooks 01 → 02 → 03 → 04 in order
```
Requires a local MySQL 8 server. Then connect Power BI to `localhost` → `netflix_analytics` (see the guide).

## Repository structure
```
├── README.md
├── requirements.txt
├── data/
│   ├── raw/             original CSVs (see DATA_SOURCES.md)
│   ├── clean/           cleaned CSVs written by notebook 02
│   └── query_results/   output of every SQL query (Q1.csv … Q22.csv)
├── notebooks/           01 exploration · 02 cleaning · 03 load · 04 analysis
├── sql/                 01_schema.sql · analysis.sql
├── dashboard/           Power BI file and screenshots
├── images/              charts used in this README
└── docs/                data dictionary · Power BI guide · resume & interview notes
```

## Skills demonstrated
Data cleaning · exploratory analysis · relational modelling (PK/FK/indexes) · advanced SQL · hypothesis testing · BI dashboards & DAX · data storytelling · reproducible, credential-safe workflow.
