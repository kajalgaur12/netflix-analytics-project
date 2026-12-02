# Resume bullets and interview notes

Every number below is reproduced by the notebooks in this repo.

## Resume bullets (pick 3-4)
- Built an end-to-end analytics pipeline on **198K cleaned records across 7 tables**: cleaned and validated in **Python (pandas)**, modelled in **MySQL** with primary/foreign keys and indexes, and visualised in **Power BI**.
- Cleaned raw data with **9,290 duplicate rows removed**, missing values imputed by column type, and outliers flagged rather than deleted; validated with automated assertions (0 nulls, 0 duplicates, full referential integrity).
- Wrote **22 SQL queries** (multi-table JOINs, CTEs, window functions `LAG` / `ROW_NUMBER`, conditional aggregation) to analyse content performance, retention, search behaviour and recommendation click-through.
- Applied **hypothesis testing with Bonferroni correction** (chi-square, ANOVA, Spearman) and showed that apparent genre, device and algorithm differences were statistically insignificant; prevented a false-positive "6% CTR lift" claim.
- Found that **genre popularity is explained by catalog size** (r = 0.996; 86-90 watches per title in every genre), shifting the recommended metric from total watches to watches per title.
- Identified a data-cleaning artifact that understated average completion by **4 percentage points** (45.9% vs 49.95%) and corrected it with median imputation plus an audit flag.
- Designed an interactive **Power BI** dashboard with a relational model, DAX measures (CTR, churn, MoM growth), slicers and a dark Netflix-style theme.

## 60-second summary
"I took seven messy CSVs, about 219 thousand rows, cleaned them in pandas, loaded them into MySQL with a proper schema, wrote 22 queries to answer business questions, and built a Power BI dashboard. The interesting part was the analysis itself: the data looked like it had insights, so I tested them. Differences by genre, device and recommendation type did not survive a multiple-testing correction, and genre popularity turned out to be mostly catalog size. I also caught a cleaning mistake of my own that had lowered completion rate by four points."

## Questions you may get
**Why median instead of mean?** Spend and age have extreme values; the median is robust. Mean spend per plan was $19.7-$23.2 but $15.1-$16.0 without 100 outlier accounts.

**Why flag outliers instead of deleting?** They could be real heavy users. A flag column lets whoever uses the data decide.

**Why didn't you join the two datasets?** Only 4 of 673 titles overlapped, so any join would be meaningless. I analysed the real catalog separately.

**Why Bonferroni?** I ran 7 tests; at α = 0.05 each, the chance of at least one false positive is about 30%. Dividing α by the number of tests (0.05 / 7 = 0.0071) controls that. The device-duration result (p = 0.035) looked significant alone but failed the correction and the effect was only 1.8 minutes.

**What would you do with real data?** Same pipeline; segment differences would likely be larger, and I would run A/B tests before acting on any recommendation-algorithm change.

**What was your biggest mistake?** Filling missing `progress_percentage` with 0, which made average completion look 4 points lower than reality. I noticed the mean changed after cleaning, traced it, and fixed it with median imputation and an `is_progress_imputed` flag.
