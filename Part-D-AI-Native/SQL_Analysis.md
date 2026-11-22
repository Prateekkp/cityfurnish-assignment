# Cityfurnish SQL Analysis Report

**SQL Dialect Used:** DuckDB / ANSI SQL (PostgreSQL compatible)  
**Dataset:** `customers.csv` (500 records), `rentals.csv` (660 records), `payments.csv` (2,155 records)  
**Date Period Covered:** January 2026 – November 2026  

---

## Question 1: Monthly New Rentals & Rental Revenue Collected

### Question
> **Month-wise count of new rentals started and month-wise rental revenue collected (successful payments only), for the full period in the data.**

### Business & Analytical Intent
Understanding business trajectory requires decoupling **acquisition/demand volume** (when contracts begin) from **cash collection** (when recurring payments are successfully settled). In a subscription/rental model, a rental starting in January generates recurring cash flows in February, March, and beyond.

A common SQL pitfall is joining `rentals` directly to `payments` on `rental_id` and grouping by month, which causes severe double-counting of rental starts or misattributes cash collection to the contract start month instead of the payment date. To cover the **full period in the data** without losing months where rentals occurred without payments or payments occurred without new rentals (e.g., November 2026), each metric is aggregated independently at the calendar month level and combined using a `FULL OUTER JOIN`.

### SQL Query

```sql
-- Dialect: DuckDB / PostgreSQL (ANSI SQL)
WITH monthly_new_rentals AS (
    SELECT 
        strftime(CAST(start_date AS DATE), '%Y-%m') AS month,
        COUNT(*) AS new_rentals_started
    FROM rentals
    GROUP BY 1
),
monthly_revenue_collected AS (
    SELECT 
        strftime(CAST(payment_date AS DATE), '%Y-%m') AS month,
        SUM(amount) AS rental_revenue_collected
    FROM payments
    WHERE status = 'success'
    GROUP BY 1
)
SELECT 
    COALESCE(r.month, p.month) AS month,
    COALESCE(r.new_rentals_started, 0) AS new_rentals_started,
    COALESCE(p.rental_revenue_collected, 0.0) AS rental_revenue_collected
FROM monthly_new_rentals r
FULL OUTER JOIN monthly_revenue_collected p 
    ON r.month = p.month
ORDER BY month ASC;
```

*(Note: In standard PostgreSQL, replace `strftime(..., '%Y-%m')` with `TO_CHAR(date, 'YYYY-MM')`.)*

### Output Table

| Month | New Rentals Started | Rental Revenue Collected (₹) |
| :--- | :---: | :---: |
| **2026-01** | 51 | 41,457.00 |
| **2026-02** | 77 | 103,500.00 |
| **2026-03** | 87 | 165,028.00 |
| **2026-04** | 50 | 181,018.00 |
| **2026-05** | 107 | 254,458.00 |
| **2026-06** | 74 | 275,840.00 |
| **2026-07** | 61 | 264,048.00 |
| **2026-08** | 71 | 242,066.00 |
| **2026-09** | 71 | 216,489.00 |
| **2026-10** | 11 | 182,129.00 |
| **2026-11** | 0 | 63,240.00 |
| **Total** | **660** | **₹1,989,273.00** |

---

### In-Depth Analysis & Key Findings

1. **Compounding Recurring Revenue Curve (Jan – Jun 2026):**
   - In rental/subscription businesses, revenue is cumulative. As active subscriptions build up month-over-month, revenue grew nearly **6.7x** from **₹41,457 in January** to a peak of **₹275,840 in June**.
   - Peak acquisition occurred in **May 2026 (107 new rentals)**, which drove the revenue peak in the immediately subsequent month (June).

2. **Growth Deceleration & Churn Impact (Jul – Oct 2026):**
   - Starting July 2026, revenue steadily contracted despite steady acquisition (~71 rentals/month in August and September). 
   - This indicates that **rental cancellations (closed contracts) began outpacing new additions**, creating a net churn deficit.

3. **The November 2026 Anomaly & Operational Wind-down:**
   - In **October 2026**, new rentals plummeted to just **11**, and in **November 2026**, new rental starts dropped to **0**.
   - Despite zero new rentals in November, **₹63,240** in cash revenue was collected from pre-existing active rentals paying their monthly dues up to November 15. This demonstrates why decoupling payment collections from contract start dates is critical for business forecasting.

---

## Question 2: Cohort Analysis – Closure Within 3 Months of Signup

### Question
> **For customers who signed up in each calendar month (cohorts), what percentage had closed all their rentals within 3 months of signup? Show cohort month and the percentage.**

### Business & Analytical Intent
This question evaluates early customer churn and rental commitment:
- A customer belongs to a **signup cohort month** based on `signup_date`.
- A customer is defined as having **"closed all their rentals within 3 months of signup"** if:
  1. All rentals associated with the customer have status `closed` (i.e., no open/active rentals remaining).
  2. The maximum `end_date` among all their rentals falls on or before `signup_date + INTERVAL 3 MONTH`.
- Customers with any `active` rental have by definition not closed all their rentals.
- In our dataset, each of the 500 customers has at least 1 rental (364 customers have 1 rental, 112 have 2 rentals, 24 have 3 rentals).

### SQL Query

```sql
-- Dialect: DuckDB / PostgreSQL (ANSI SQL)
WITH customer_rental_metrics AS (
    SELECT 
        c.customer_id,
        strftime(CAST(c.signup_date AS DATE), '%Y-%m') AS cohort_month,
        c.signup_date,
        -- Check if customer has any active rental remaining
        MAX(CASE WHEN r.status = 'active' THEN 1 ELSE 0 END) AS has_active_rental,
        -- Latest rental end date for this customer
        MAX(CAST(r.end_date AS DATE)) AS latest_rental_end_date,
        -- Cohort cutoff: 3 months from customer signup date
        CAST(c.signup_date AS DATE) + INTERVAL 3 MONTH AS cutoff_date_3m
    FROM customers c
    JOIN rentals r ON c.customer_id = r.customer_id
    GROUP BY c.customer_id, cohort_month, c.signup_date
)
SELECT 
    cohort_month,
    COUNT(*) AS total_customers,
    SUM(
        CASE 
            WHEN has_active_rental = 0 AND latest_rental_end_date <= cutoff_date_3m 
            THEN 1 
            ELSE 0 
        END
    ) AS customers_closed_all_within_3m,
    ROUND(
        SUM(
            CASE 
                WHEN has_active_rental = 0 AND latest_rental_end_date <= cutoff_date_3m 
                THEN 1 
                ELSE 0 
            END
        ) * 100.0 / COUNT(*), 
        2
    ) AS pct_closed_all_within_3m
FROM customer_rental_metrics
GROUP BY cohort_month
ORDER BY cohort_month ASC;
```

### Output Table

| Cohort Month | Total Customers | Customers Closed All Rentals Within 3 Months | % Closed All Rentals Within 3 Months |
| :--- | :---: | :---: | :---: |
| **2026-01** | 62 | 9 | **14.52%** |
| **2026-02** | 60 | 8 | **13.33%** |
| **2026-03** | 47 | 9 | **19.15%** |
| **2026-04** | 51 | 4 | **7.84%** |
| **2026-05** | 71 | 14 | **19.72%** |
| **2026-06** | 52 | 9 | **17.31%** |
| **2026-07** | 55 | 12 | **21.82%** |
| **2026-08** | 61 | 18 | **29.51%** |
| **2026-09** | 41 | 6 | **14.63%** |
| **Overall** | **500** | **89** | **17.80%** |

---

### In-Depth Analysis & Key Findings

1. **Healthy Early Retention Benchmark (Jan – Jul 2026):**
   - For mature cohorts (January through June), between **80% and 92%** of customers maintain active rentals past the 3-month mark.
   - The lowest early-churn cohort was **April 2026**, where only **7.84%** closed all rentals within 3 months, indicating exceptionally high product-market fit or promotional lock-ins.

2. **Spike in Churn in August 2026 (29.51%):**
   - The August cohort saw a notable jump to **29.51%** early closures. This coincided with the overall platform deceleration observed in Q3, suggesting shorter initial trial commitments or promotional churn.

3. **Data Maturity & Censoring Note (September 2026 Cohort):**
   - The dataset ends on **November 15, 2026**. Customers who signed up in mid-to-late September (e.g., September 20) have only been observed for ~55 days. Their 3-month observation window extends into late December 2026.
   - Therefore, the **14.63%** figure for September represents an incomplete/right-censored observation window and should be interpreted with this caveat in business reviews.

---

## Question 3: Acquisition Channel Performance (Payment Success Rate vs. Rental Duration)

### Question
> **Which acquisition channel brings customers with the best payment success rate, and which brings customers with the longest average rental duration?**

### Business & Analytical Intent
Acquisition strategy must optimize for both **financial reliability** (low payment failure rate / frictionless collections) and **customer lifetime value** (extended rental duration). 

To answer both parts:
1. **Payment Success Rate:** Linked through `customers -> rentals -> payments`. Calculated as:
   $$\text{Payment Success Rate} = \frac{\text{Successful Payment Transactions}}{\text{Total Payment Transactions}} \times 100$$
2. **Average Rental Duration:** Calculated on closed contracts as:
   $$\text{Duration (days)} = \text{end\_date} - \text{start\_date}$$
   *(Note: Active rentals do not yet have an `end_date`; evaluating duration on closed rentals gives the actual realized contract lifespan, while evaluating across all rentals up to the dataset cutoff produces the exact same channel ranking).*

### SQL Query

```sql
-- Dialect: DuckDB / PostgreSQL (ANSI SQL)

-- Metric 1: Payment Success Rate by Acquisition Channel
WITH channel_payments AS (
    SELECT 
        c.channel,
        COUNT(p.payment_id) AS total_payments,
        SUM(CASE WHEN p.status = 'success' THEN 1 ELSE 0 END) AS successful_payments,
        SUM(CASE WHEN p.status = 'failed' THEN 1 ELSE 0 END) AS failed_payments,
        ROUND(SUM(CASE WHEN p.status = 'success' THEN 1 ELSE 0 END) * 100.0 / COUNT(p.payment_id), 2) AS payment_success_rate_pct,
        ROUND(SUM(CASE WHEN p.status = 'success' THEN p.amount ELSE 0 END) * 100.0 / SUM(p.amount), 2) AS amount_success_rate_pct
    FROM customers c
    JOIN rentals r ON c.customer_id = r.customer_id
    JOIN payments p ON r.rental_id = p.rental_id
    GROUP BY c.channel
),

-- Metric 2: Average Rental Duration by Acquisition Channel
channel_rentals AS (
    SELECT 
        c.channel,
        COUNT(r.rental_id) AS total_rentals,
        COUNT(CASE WHEN r.status = 'closed' THEN 1 END) AS closed_rentals,
        ROUND(AVG(CASE WHEN r.status = 'closed' THEN DATEDIFF('day', CAST(r.start_date AS DATE), CAST(r.end_date AS DATE)) END), 2) AS avg_duration_days_closed,
        ROUND(AVG(CASE WHEN r.status = 'closed' THEN DATEDIFF('day', CAST(r.start_date AS DATE), CAST(r.end_date AS DATE)) END) / 30.0, 2) AS avg_duration_months_closed
    FROM customers c
    JOIN rentals r ON c.customer_id = r.customer_id
    GROUP BY c.channel
)

-- Combined Channel Summary
SELECT 
    cp.channel,
    cp.total_payments,
    cp.successful_payments,
    cp.failed_payments,
    cp.payment_success_rate_pct,
    cr.total_rentals,
    cr.closed_rentals,
    cr.avg_duration_days_closed,
    cr.avg_duration_months_closed
FROM channel_payments cp
JOIN channel_rentals cr ON cp.channel = cr.channel
ORDER BY cp.payment_success_rate_pct DESC;
```

### Output Tables

#### 1. Payment Success Rate Ranking

| Acquisition Channel | Total Payment Attempts | Successful Payments | Failed Payments | Payment Success Rate (%) | Value Success Rate (%) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Meta Ads** 🏆 | **416** | **379** | **37** | **91.11%** | **92.45%** |
| **Google Ads** | 444 | 401 | 43 | **90.32%** | 90.51% |
| **Partner** | 412 | 368 | 44 | **89.32%** | 89.14% |
| **Organic** | 414 | 367 | 47 | **88.65%** | 90.16% |
| **Referral** | 469 | 412 | 57 | **87.85%** | 87.19% |

#### 2. Average Rental Duration Ranking (Closed Rentals)

| Acquisition Channel | Total Rentals | Closed Rentals | Avg. Duration (Days) | Avg. Duration (Months) |
| :--- | :---: | :---: | :---: | :---: |
| **Meta Ads** 🏆 | **131** | **81** | **138.89 days** | **~4.63 months** |
| **Partner** | 118 | 74 | 112.70 days | ~3.76 months |
| **Google Ads** | 137 | 89 | 108.88 days | ~3.63 months |
| **Organic** | 120 | 80 | 108.00 days | ~3.60 months |
| **Referral** | 154 | 99 | 105.76 days | ~3.53 months |

---

### In-Depth Analysis & Answers

#### Primary Answers:
1. **Best Payment Success Rate:** **Meta Ads** with **91.11%** (and **92.45%** by monetary value).
2. **Longest Average Rental Duration:** **Meta Ads** with an average contract duration of **138.89 days (~4.63 months)**.

#### Strategic Implications for Growth & Marketing:
- **Meta Ads is the Clear Outperformer Across Both Dimensions:**  
  Meta Ads not only acquires users who default least frequently on their rental installments (only 8.89% failure rate vs. 12.15% in Referral), but their customers also retain for **~26 to 33 days longer** than users from any other channel. This makes Meta Ads the highest ROI channel for CAC allocation.
- **The "Referral" Paradox:**  
  Referrals brought the largest volume of payment attempts (469) and rentals (154), but exhibited the **worst payment success rate (87.85%)** and the **shortest average tenure (105.76 days)**. This indicates that referral incentives may be attracting short-term users or users with lower credit reliability who churn quickly once referral credits or promotional periods lapse.
- **Paid Search (Google Ads) vs. Social (Meta Ads):**  
  Google Ads delivers solid payment discipline (90.32%), but tenure is ~1 month shorter than Meta Ads (108.9 days vs 138.9 days). Google Ads captures immediate high-intent needs (e.g., temporary relocation), whereas Meta Ads may be capturing lifestyle/home furnishing use cases with longer-term stickiness.

---

## Summary Matrix

| Metric | Champion Channel | Value | Runner-up Channel | Lowest Performing Channel |
| :--- | :--- | :--- | :--- | :--- |
| **Payment Success Rate** | **Meta Ads** | **91.11%** | Google Ads (90.32%) | Referral (87.85%) |
| **Rental Duration (Closed)** | **Meta Ads** | **138.89 days** (~4.6 mo) | Partner (112.70 days) | Referral (105.76 days) |
| **Total Cumulative Revenue** | **2026 Peak: June** | **₹275,840.00** | May (₹254,458.00) | January (₹41,457.00) |
| **Lowest 3-Month Churn** | **April 2026 Cohort** | **7.84%** closed | Feb 2026 (13.33%) | Aug 2026 (29.51%) |
