from pathlib import Path
import pandas as pd

RAW_DIR = Path("data/raw")
CLEAN_DIR = Path("data/clean")
CLEAN_DIR.mkdir(parents=True,exist_ok=True)

# 1. Clean articles (drop raw content/drafts, derive word count & SEO flags)
articles = pd.read_csv(RAW_DIR / "articles.csv")
articles = articles[articles["status"] == "published"].copy()

articles["has_featured_image"] = articles["featured_media_id"].notna().astype(int)
articles["has_meta_title"] = articles["meta_title"].fillna("").str.strip().ne("").astype(int)
articles["has_meta_description"] = articles["meta_description"].fillna("").str.strip().ne("").astype(int)
articles["title_length"] = articles["title"].fillna("").str.len()
articles["approx_word_count"] = articles["content"].fillna("").str.split().str.len()
articles["published_at"] = articles["publish_at"].fillna(articles["created_at"])

dim_articles_cols = [
    "id","title","slug","category","location","author","is_sponsored","is_editors_pick","has_featured_image",
    "has_meta_title","has_meta_description","title_length","approx_word_count","published_at","created_at",
]
articles[dim_articles_cols].rename(columns={"id":"article_id"}).to_csv(CLEAN_DIR / "dim_articles.csv",index=False)

# 2. Aggregate articles_views (strips viewer_identifier completely)
views = pd.read_csv(RAW_DIR / "article_views.csv")
views["view_date"] = pd.to_datetime(views["viewed_at"]).dt.date
views["country_code"] = views["country_code"].fillna("UNKNOWN").replace("","UNKNOWN")

daily_views = (views.groupby(["view_date","article_id","country_code"],as_index=False).agg(
    total_views=("id","count"),unique_viewers=("viewer_identifier","nunique"),
))
daily_views.to_csv(CLEAN_DIR / "fact_article_daily_views.csv",index=False)

# 3. Pass through safe lookup/bridge tables
for table in ["categories","tags","article_tags"]:
    path = RAW_DIR / f"{table}.csv"
    if path.exists():
        pd.read_csv(path).to_csv(CLEAN_DIR / f"{table}.csv",index=False)

print("Done! Clean CSVs saved to data/clean/")