# 💳 KoboPay Digital Payments: Unit Economics, Fraud & Merchant Retention Analytics

## 📌 Business Overview
An end-to-end fintech data analytics solution evaluating payment channel unit economics, NIBSS switch margins, transaction failure root causes, statistical outlier detection, and merchant churn risk across **₦4,622,500** in Gross Transaction Value (GTV).

## 🛠️ Tech Stack & Architecture
* **Excel & Power Query (ETL):** Deduplicated retry logs, standardized regional timestamps (`DD/MM/YYYY` & ISO), resolved currency text prefixes, and corrected a `-₦10,000` gateway sign-flip anomaly.
* **PostgreSQL (Data Warehouse):** Designed a 3-table Star Schema (`fact_transactions`, `dim_merchants`, `dim_channel_fees`) enforced with `PRIMARY KEY`, `FOREIGN KEY`, and `CHECK` constraints.
* **Python (`pandas`, `numpy`, `seaborn`, `SQLAlchemy`):** Connected directly to PostgreSQL to engineer net unit-economics features, detect outlier transactions via the **IQR statistical method (`> ₦172,500`)**, and segment merchants using **RFM (Recency, Frequency, Monetary)** scoring.
* **Power BI & DAX:** Built a Star Schema semantic model with custom DAX measures (`CALCULATE`, `SUMX`, `RELATED`, `DIVIDE`) and an executive dashboard.

## 📊 Executive Dashboard & RFM Segmentation
![Power BI Executive Dashboard](images/dashboard_overview.png)

![Merchant GTV Leaderboard](images/merchant_gtv_leaderboard.png)

## 🔍 Key Business Findings & Recommendations
1. **Channel Unit Economics & Failure Loss:** `POS Terminal` drove the highest transaction volume while also accounting for the largest share of lost GTV from failed attempts—prioritizing POS switch retry optimization offers the highest ROI.
2. **Merchant Concentration & Churn Risk:** **Rumuola Motors (Port Harcourt)** led merchant volume at **₦625,000 GTV**, whereas **Garki Fast Food (Abuja)** recorded the highest recency gap and was flagged for immediate retention outreach.
3. **Compliance & Anomaly Guardrails:** Automated IQR thresholding (`₦172,500` upper fence) isolated high-value outlier transactions for compliance review, while database `CHECK` constraints prevented negative amount ingestion.
