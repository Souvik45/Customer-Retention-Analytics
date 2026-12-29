# Customer Retention, Cohort & Net RFM Revenue Analytics

An end-to-end Data Analytics portfolio project analyzing **1,067,371 e-commerce transactions** (Dec 2009 – Dec 2011) from a UK-based online giftware retailer to evaluate customer retention, seasonal buying behavior, revenue concentration, and win-back opportunities.

**Tech Stack:** Python (Pandas) · MySQL 8+ (CTEs, Window Functions, Views) · Microsoft Excel (Pivot Tables, Formula-Driven ROI Modeling) · Power BI (DAX, Interactive Reporting)

---

## Dashboard Preview

### 1. Executive Overview & Monthly Trends
![Executive Overview](reports/01_overview.png)

### 2. Monthly Cohort Retention Matrix
![Cohort Retention](reports/02_cohort_retention.png)

### 3. Net RFM Segmentation & Win-Back Targets
![Segments and Win-back](reports/03_segments_winback.png)

---

## Key Business Findings
* **Repeat Buyers Drive 96.2% of Gross Revenue:** Out of **5,852** identifiable customers, **71.4% (4,179)** shopped on more than one calendar day and generated **£16.43M** of the **£17.07M** gross sales (**£16.35M** net after **£717.9k** in returns).
* **High Pareto & Geographic Concentration:** The top **20% of customers (1,171 buyers)** generate **76.8% (£12.55M)** of net revenue, led by **Champions** (**20.0%** of customers, **67.2%** of net revenue, ordering an average of **18 days ago**). Geographically, **83.7%** of net revenue is concentrated in the **United Kingdom**.
* **Month-1 Onboarding Cliff & Q4 Seasonality:** Across true new cohorts (`2010-01` onward), **68%–91%** of buyers drop off after Month 0 (**79.0% weighted drop-off**), while active retention surges every **November** across all cohorts due to B2B pre-Christmas restocking.
* **£1.30M Revenue at Risk:** **648 formerly frequent buyers (`At Risk`)** represent **£1,295,593** in historical net spend (with the **top 50 accounts representing £524,241**) and have been inactive for an average of **353 days** (past the **32-day median** inter-purchase cycle).
* **Return Anomaly Detection:** Isolating `17,603` return line items revealed two extreme single-order cancellations (**Customer `16446`** for `-£168,469.60` and **Customer `12346`** for `-£77,183.60`), preventing **£245.7k** in cancelled orders from falsely inflating VIP scores.

---

## Analytical Methodology & Limitations
* **Data Cleaning (`python/`):** Removed **34,335** exact duplicate rows and **235,151** transactions missing `Customer ID` (~22.8% guest/untracked checkouts); separated **18,390** cancellation rows into a returns table (`17,603` valid merchandise return rows); and excluded **70** zero-price rows plus non-merchandise codes (`POST`, `DOT`, `M`, `C2`, `D`, `BANK CHARGES`, `ADJUST`, `ADJUST2`, `TEST001`, `TEST002`).
* **Segmentation Design (`sql/04_rfm_and_risk.sql`):** Segment labels are assigned using **Recency (`r_score`)** and **Frequency (`f_score`)** tiers, while **Net Monetary (`m_score`)** is used to prioritize high-value outreach within each tier.
* **Key Caveats:**
  1. **Partial Final Month:** Raw data ends on **December 9, 2011**; December 2011 is excluded from the cohort matrix to prevent false drop-off distortion.
  2. **December 2009 Cohort:** Includes pre-existing repeat buyers alongside newly acquired customers.
  3. **Recency/Frequency Basis:** While returns are netted out of Monetary spend, Recency and Frequency reflect gross invoice dates.

---

## Strategic Recommendations & Win-Back ROI
1. **Launch Targeted VIP Win-Back Outreach:** Prioritize the top **50 `At Risk` accounts** (**£524,241** historical spend) using a **20% randomized holdout control group** to measure true incremental lift. Under a conservative **5%–15% win-back assumption** (£15 outreach cost, 40% gross margin), targeting the `At Risk` segment generates **£16.2k–£68.0k** in net incremental profit (`excel/Customer_Retention_Analysis.xlsx`).
2. **Automate Day-35 Second-Order Prompts:** Trigger automated reorder reminders around **Day 30–35** (aligned with the **32-day median** reorder window) for **New or Promising** (`552` buyers) and **Needs Attention** (`437` buyers, avg. `106` days quiet).
3. **Protect VIP Champions:** Introduce tiered bulk-pricing perks for the **1,173 Champions** driving **67.2%** of net sales.

---

## Repository Structure
```text
Customer-Retention-Analytics/
├── data/
│   ├── raw/                  # Original UCI Online Retail II workbook (gitignored)
│   └── processed/            # Cleaned sales, returns, and exported SQL summary CSVs
├── python/                   # Data audit and cleaning notebook
├── sql/                      # Numbered MySQL scripts (schema, KPIs, cohorts, Net RFM)
├── excel/                    # PivotTable Cohort Heatmap & Win-Back ROI formula model
├── powerbi/                  # Interactive 3-page Power BI dashboard (.pbix)
├── reports/                  # Dashboard screenshots & executive summary
├── requirements.txt          # Python dependencies
└── README.md
```
