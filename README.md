# bnknews.co.za — Content & Readership Analytics

An end-to-end data analytics case study analyzing content performance, editorial SEO completeness, and readership trends for **bnknews.co.za**, a South African online news publication.

## Dashboard Overview
![bnknews.co.za Content & Readership Dashboard](images/dashboard_overview.png)

## Business Questions
1. **Editorial Performance:** Do *Editors' Pick* articles outperform standard stories within the same category?
2. **Readership Momentum:** How do monthly views and unique viewers trend over time (MoM growth)?
3. **Audience Geography:** What share of traffic comes from South Africa (`ZA`) versus international readers?
4. **SEO & Content Ops:** What percentage of published articles are missing meta descriptions or featured images?

## Dataset & Privacy
* **Source:** Live MySQL production database (`31` tables), focusing on `6` core content and engagement tables (`articles`, `article_views`, `categories`, `tags`, `article_tags`, `article_referrals`).
* **Scale:** `1,200+` published articles and `543,000+` raw view log records.
* **Privacy & Sanitization:** Raw exports are excluded via `.gitignore`. A Python pipeline (`src/sanitize.py`) strips PII (`viewer_identifier`, raw HTML bodies, internal IDs) and aggregates raw view logs into daily, privacy-safe tables:
  * `dim_articles.csv` — Article metadata, word counts, and SEO flags
  * `fact_article_daily_views.csv` — Daily views and unique viewer counts by article and country

## Repository Structure
```text
bnknews-analytics/
├── data/
│   ├── raw/            # Local only (ignored by Git)
│   └── clean/          # Sanitized, aggregated CSVs
├── sql/
│   └── analysis.sql    # PostgreSQL analytical queries (CTEs, LAG(), aggregations)
├── src/
│   └── sanitize.py     # Data cleaning and PII-stripping script
├── .gitignore
└── README.md