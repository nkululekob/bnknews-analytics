-- ============================================================================
-- bnknews.co.za Portfolio Analytics Queries
-- Assumes sanitized tables loaded from data/clean/:
--   dim_articles (article_id, title, slug, category, location, author,
--                 is_sponsored, is_editors_pick, has_featured_image,
--                 has_meta_title, has_meta_description, title_length,
--                 approx_word_count, published_at, created_at)
--   fact_article_daily_views (view_date, article_id, country_code,
--                             total_views, unique_viewers)
--   categories (id, name, slug)               -- optional
--   tags (id, name, slug)                     -- optional
--   article_tags (article_id, tag_id)         -- optional
-- ============================================================================


-- 1. Category & Editors' Pick Performance
-- Checks whether Editors' Pick articles generate higher average daily views
-- than standard published stories within each category.
SELECT
    COALESCE(NULLIF(TRIM(a.category), ''), 'Uncategorized') AS category,
    a.is_editors_pick,
    COUNT(DISTINCT a.article_id) AS published_articles,
    COALESCE(SUM(v.total_views), 0) AS total_views,
    COALESCE(SUM(v.unique_viewers), 0) AS total_unique_viewers,
    ROUND(AVG(COALESCE(v.total_views, 0))::NUMERIC, 2) AS avg_views_per_article_day
FROM dim_articles a
LEFT JOIN fact_article_daily_views v
    ON v.article_id = a.article_id
GROUP BY
    COALESCE(NULLIF(TRIM(a.category), ''), 'Uncategorized'),
    a.is_editors_pick
ORDER BY
    total_views DESC,
    a.is_editors_pick DESC;


-- 2. Monthly Readership & Month-over-Month (MoM) Growth using LAG()
-- Tracks momentum across months and guards against divide-by-zero with NULLIF.
WITH monthly_traffic AS (
    SELECT
        DATE_TRUNC('month', view_date)::DATE AS month_start,
        SUM(total_views) AS monthly_views,
        SUM(unique_viewers) AS monthly_unique_viewers,
        COUNT(DISTINCT article_id) AS active_articles
    FROM fact_article_daily_views
    GROUP BY DATE_TRUNC('month', view_date)::DATE
)
SELECT
    month_start,
    monthly_views,
    monthly_unique_viewers,
    active_articles,
    LAG(monthly_views, 1) OVER (ORDER BY month_start) AS prev_month_views,
    ROUND(
        (
            (monthly_views - LAG(monthly_views, 1) OVER (ORDER BY month_start))::NUMERIC
            / NULLIF(LAG(monthly_views, 1) OVER (ORDER BY month_start), 0)
        ) * 100,
        2
    ) AS mom_views_pct_change
FROM monthly_traffic
ORDER BY month_start;


-- 3. Domestic (ZA) vs. International Audience Share
-- Separates South African readership from diaspora/global traffic.
SELECT
    CASE
        WHEN UPPER(TRIM(country_code)) = 'ZA' THEN 'South Africa (ZA)'
        WHEN country_code IS NULL OR TRIM(country_code) = '' OR UPPER(country_code) = 'UNKNOWN' THEN 'Unknown'
        ELSE 'International'
    END AS audience_segment,
    SUM(total_views) AS total_views,
    SUM(unique_viewers) AS total_unique_viewers,
    ROUND(
        (SUM(total_views)::NUMERIC / NULLIF(SUM(SUM(total_views)) OVER (), 0)) * 100,
        2
    ) AS view_share_pct
FROM fact_article_daily_views
GROUP BY
    CASE
        WHEN UPPER(TRIM(country_code)) = 'ZA' THEN 'South Africa (ZA)'
        WHEN country_code IS NULL OR TRIM(country_code) = '' OR UPPER(country_code) = 'UNKNOWN' THEN 'Unknown'
        ELSE 'International'
    END
ORDER BY total_views DESC;


-- 4. Editorial SEO & Metadata Completeness Audit
-- Highlights quick content-ops wins (missing meta titles/descriptions or images).
SELECT
    COUNT(*) AS total_published_articles,
    ROUND(AVG(has_featured_image)::NUMERIC * 100, 1) AS pct_with_image,
    ROUND(AVG(has_meta_title)::NUMERIC * 100, 1) AS pct_with_meta_title,
    ROUND(AVG(has_meta_description)::NUMERIC * 100, 1) AS pct_with_meta_description,
    ROUND(AVG(approx_word_count)::NUMERIC, 0) AS avg_approx_words,
    COUNT(*) FILTER (WHERE has_meta_description = 0 OR has_featured_image = 0) AS articles_needing_polish
FROM dim_articles;


-- 5. Top 15 Articles by Total Views (with Sponsored Flag & Location)
SELECT
    a.article_id,
    a.title,
    a.category,
    a.location,
    a.is_sponsored,
    a.published_at::DATE AS published_date,
    SUM(v.total_views) AS total_views,
    SUM(v.unique_viewers) AS total_unique_viewers
FROM dim_articles a
JOIN fact_article_daily_views v
    ON v.article_id = a.article_id
GROUP BY
    a.article_id,
    a.title,
    a.category,
    a.location,
    a.is_sponsored,
    a.published_at
ORDER BY total_views DESC
LIMIT 15;


-- 6. Tag Performance (Requires tags & article_tags tables)
-- Uncomment once tags and article_tags are loaded into your database.
/*
SELECT
    t.name AS tag_name,
    COUNT(DISTINCT at.article_id) AS tagged_articles,
    COALESCE(SUM(v.total_views), 0) AS total_views,
    ROUND(
        COALESCE(SUM(v.total_views), 0)::NUMERIC / NULLIF(COUNT(DISTINCT at.article_id), 0),
        1
    ) AS views_per_article
FROM tags t
JOIN article_tags at
    ON at.tag_id = t.id
JOIN dim_articles a
    ON a.article_id = at.article_id
LEFT JOIN fact_article_daily_views v
    ON v.article_id = a.article_id
GROUP BY t.id, t.name
HAVING COUNT(DISTINCT at.article_id) >= 3
ORDER BY total_views DESC
LIMIT 20;
*/