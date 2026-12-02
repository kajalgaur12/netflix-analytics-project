# Power BI guide

How to build the dashboard on top of the MySQL database. The `.pbix` file itself is built in Power BI Desktop (it cannot be generated from code), so this guide gives you the exact model, measures and layout.

## 0. Already built a dashboard on the old data? Refresh it first

This repo fixes two things that affect numbers on an earlier dashboard: **average completion** (was 45.9%, correct value 49.95%) and **titles grouped by `movie_id`**. To update:

1. Re-run notebooks **02** and **03** (this recreates the tables with new columns).
2. In Power BI: **Home → Refresh**.
3. **Modeling → Manage relationships** → if any are missing, click **Autodetect**. You should see 7 active many-to-one relationships (below).
4. Re-check your visuals. "Count of movie_id" bars that showed a title should now use `movie_id` as the grouping field and `title` as the label.

## 1. Connect and load
**Home → Get data → MySQL database** → Server `localhost`, Database `netflix_analytics` → **Database** credentials → select all 7 tables → **Load**.

Tip: rename tables (Model view → select table → Properties → Name) from `netflix_analytics watch` to `watch`, `movies`, `users`, `reviews`, `search`, `recs`, `titles`. DAX below assumes these short names.

## 2. Model (Model view)
| From (many) | To (one) | Active |
|---|---|---|
| watch[user_id] | users[user_id] | ✅ |
| watch[movie_id] | movies[movie_id] | ✅ |
| reviews[user_id] | users[user_id] | ✅ |
| reviews[movie_id] | movies[movie_id] | ✅ |
| recs[user_id] | users[user_id] | ✅ |
| recs[movie_id] | movies[movie_id] | ✅ |
| search[user_id] | users[user_id] | ✅ |

`titles` has **no relationship** on purpose: it is the real catalog and shares no key with the other tables.

**Add a date table** (Modeling → New table):
```DAX
Calendar = CALENDAR(DATE(2024,1,1), DATE(2025,12,31))
```
Add columns (Modeling → New column): `Year = YEAR('Calendar'[Date])`, `Month = FORMAT('Calendar'[Date], "YYYY-MM")`, then relate `Calendar[Date]` → `watch[watch_date]` (one-to-many). Mark it as a date table.

Check column data types: dates = Date, `progress_percentage` / `watch_duration_minutes` = Decimal number.

## 3. DAX measures
Create a table to hold them: Modeling → New table → `Measures = ROW("x", 1)`, then add each measure below to it (New measure).

```DAX
Total Users        = DISTINCTCOUNT(users[user_id])
Total Sessions     = COUNTROWS(watch)
Hours Watched      = DIVIDE(SUM(watch[watch_duration_minutes]), 60)
Avg Session (min)  = AVERAGE(watch[watch_duration_minutes])
Median Session (min) = MEDIAN(watch[watch_duration_minutes])
Avg Completion %   = DIVIDE(AVERAGE(watch[progress_percentage]), 100)      -- format as %
Avg Review Rating  = AVERAGE(reviews[rating])

Active User % =
DIVIDE(CALCULATE(DISTINCTCOUNT(users[user_id]), users[is_active] = 1), [Total Users])

Churn % = 1 - [Active User %]

Rec CTR % =
DIVIDE(CALCULATE(COUNTROWS(recs), recs[was_clicked] = 1), COUNTROWS(recs))

Zero-Click Search % =
DIVIDE(CALCULATE(COUNTROWS(search), search[clicked_result_position] = 0), COUNTROWS(search))

Avg Spend (excl. outliers) =
CALCULATE(AVERAGE(users[monthly_spend]), users[is_spend_outlier] = 0)

Titles in Library = DISTINCTCOUNT(movies[movie_id])
Watches per Title = DIVIDE([Total Sessions], [Titles in Library])

Sessions Prev Month = CALCULATE([Total Sessions], DATEADD('Calendar'[Date], -1, MONTH))
Sessions MoM %      = DIVIDE([Total Sessions] - [Sessions Prev Month], [Sessions Prev Month])
```
If `is_active` / `was_clicked` arrive as True/False instead of 1/0, replace `= 1` with `= TRUE()`.

## 4. Pages and visuals

### Page 1: Executive overview
| Visual | Fields |
|---|---|
| 6 KPI **cards** | Total Users · Total Sessions · Hours Watched · Avg Completion % · Rec CTR % · Active User % |
| **Line chart** | X `Calendar[Month]`, Y `Total Sessions` (+ `Avg Session (min)` on secondary axis) |
| **Clustered bar** | Y `movies[genre_primary]`, X `Watches per Title` ← shows genres are equal per title |
| **Column chart** | X `watch[device_type]`, Y `Total Sessions` |
| **Filled map** (or bar) | Location `users[state_province]` (set Data category = *State or Province*), Size `Total Sessions` |
| **Slicers** | `users[subscription_plan]`, `movies[content_type]`, `Calendar[Date]` (Between) |

### Page 2: Recommendations & search
| Visual | Fields |
|---|---|
| Bar | X `recs[recommendation_type]`, Y `Rec CTR %` (turn on data labels) |
| Column | X `recs[position_in_list]`, Y `Rec CTR %` |
| Card | `Zero-Click Search %` |
| Table | `recs[algorithm_version]`, count, `Rec CTR %` |

### Page 3: Users & plans
| Visual | Fields |
|---|---|
| Clustered column | X `subscription_plan`, Y = average of `monthly_spend` **and** `Avg Spend (excl. outliers)` (shows outlier distortion) |
| Bar | X `subscription_plan`, Y `Churn %` |
| Top 10 table | `first_name`, `last_name`, `Hours Watched` (Filters pane → Top N = 10) |

### Page 4: Real Netflix catalog (`titles`)
| Visual | Fields |
|---|---|
| Stacked column | X year of `titles[date_added]`, Y count of `show_id`, Legend `titles[type]` |
| Bar (Top N = 10) | Axis `titles[country]` (first country; create a column `Main Country = PATHITEM(SUBSTITUTE(titles[country], ", ", "|"), 1)`), Y count of `show_id` |
| Donut | Legend `titles[type]`, Values count of `show_id` |

## 5. Make it look professional
- **Canvas background** `#141414`; visual background `#1F1F1F`; accent `#E50914`; text white / light grey (Format page → Canvas background).
- Same card style everywhere: Format visual → General → Effects → Background, Border, Shadow; rounded corners.
- **Sync slicers** across pages: View → Sync slicers.
- **Tooltips**: add `Avg Session (min)` and `Avg Completion %` to a visual's *Tooltips* well.
- **Navigation**: Insert → Buttons → Navigator → Page navigator.
- **Bookmarks** + buttons to toggle "Mean vs Median spend".
- **Insight text boxes**: a short plain-language takeaway on each page, e.g. "Genres look different in total, but per title they are equal (86-90 watches each)". Honest takeaways read as analyst judgement.
- Align and distribute visuals (Format → Align) and keep consistent spacing.

## 6. Beginner pitfalls (all hit during this project)
| Symptom | Cause / fix |
|---|---|
| Bar chart is a rainbow of tiny stripes | A field landed in **Legend**. Clear the Legend well. |
| "Sum of movie_id" instead of a count | Click the field's dropdown → **Count**. |
| Top N filter not offered | In the Filters pane, change the filter type from *Advanced filtering* to **Top N**. |
| Map shows only 2 bubbles | `location_country` has only USA and Canada. Use `users[state_province]`. |
| Duplicate titles merge or split | Group by `movie_id`; show `title` as a label. |
| MySQL option missing in Get Data | Install **MySQL Connector/NET**, restart the PC. |

## 7. Publish and share
Save as `dashboard/Netflix_Analytics_Dashboard.pbix`, export screenshots to `dashboard/screenshots/`. Power BI Service publishing needs a work/school account; for a portfolio, screenshots plus the `.pbix` in the repo are enough.
