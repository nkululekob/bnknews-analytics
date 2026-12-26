from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns

# Clean, modern styling
sns.set_theme(style="whitegrid", palette="muted")
CLEAN_DIR = Path("data/clean")
IMG_DIR = Path("images")
IMG_DIR.mkdir(exist_ok=True)

# Load sanitized datasets
articles = pd.read_csv(CLEAN_DIR / "dim_articles.csv")
views = pd.read_csv(CLEAN_DIR / "fact_article_daily_views.csv")
views["view_date"] = pd.to_datetime(views["view_date"])

# Merge category into views
merged = views.merge(
    articles[["article_id", "category", "is_editors_pick"]],
    on="article_id",
    how="left",
)
merged["category"] = merged["category"].fillna("Uncategorized").replace("", "Uncategorized")

# ---------------------------------------------------------
# 1. Single 2x2 Overview Dashboard (great for README hero!)
# ---------------------------------------------------------
fig, axes = plt.subplots(2, 2, figsize=(14, 9))
fig.suptitle("bnknews.co.za — Content & Readership Dashboard", fontsize=16, fontweight="bold", y=0.98)

# (a) Monthly Readership Trend
monthly = (
    views.set_index("view_date")
    .resample("MS")["total_views"]
    .sum()
    .reset_index()
)
sns.lineplot(data=monthly, x="view_date", y="total_views", marker="o", ax=axes[0, 0], color="#1f77b4", linewidth=2.5)
axes[0, 0].set_title("Monthly Total Views", fontweight="bold")
axes[0, 0].set_xlabel("")
axes[0, 0].set_ylabel("Views")
axes[0, 0].tick_params(axis="x", rotation=30)

# (b) Top 8 Categories by Total Views
top_cats = (
    merged.groupby("category")["total_views"]
    .sum()
    .sort_values(ascending=False)
    .head(8)
    .reset_index()
)
sns.barplot(data=top_cats, y="category", x="total_views", ax=axes[0, 1], color="#2ca02c")
axes[0, 1].set_title("Top Categories by Views", fontweight="bold")
axes[0, 1].set_xlabel("Total Views")
axes[0, 1].set_ylabel("")

# (c) Domestic (ZA) vs. International Share
views["audience"] = views["country_code"].str.upper().map(
    lambda c: "South Africa (ZA)" if c == "ZA" else ("Unknown" if c in ["", "UNKNOWN"] else "International")
)
geo = views.groupby("audience")["total_views"].sum().sort_values(ascending=False)
axes[1, 0].pie(
    geo.values,
    labels=geo.index,
    autopct="%1.1f%%",
    startangle=140,
    colors=["#1f77b4", "#ff7f0e", "#7f7f7f"],
)
axes[1, 0].set_title("Audience Geography Share", fontweight="bold")

# (d) Editorial SEO & Media Completeness
seo_metrics = pd.DataFrame({
    "Check": ["Featured Image", "Meta Title", "Meta Description"],
    "Coverage (%)": [
        articles["has_featured_image"].mean() * 100,
        articles["has_meta_title"].mean() * 100,
        articles["has_meta_description"].mean() * 100,
    ],
})
sns.barplot(data=seo_metrics, x="Check", y="Coverage (%)", ax=axes[1, 1], color="#9467bd")
axes[1, 1].set_ylim(0, 105)
axes[1, 1].set_title("SEO & Media Completeness", fontweight="bold")
axes[1, 1].set_xlabel("")
for i, val in enumerate(seo_metrics["Coverage (%)"]):
    axes[1, 1].text(i, val + 2, f"{val:.1f}%", ha="center", fontweight="bold")

plt.tight_layout(rect=[0, 0, 1, 0.95])
dashboard_path = IMG_DIR / "dashboard_overview.png"
plt.savefig(dashboard_path, dpi=150)
plt.close()

print(f"Saved dashboard to {dashboard_path}")