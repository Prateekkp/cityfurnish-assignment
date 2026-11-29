# Part C — Business Diagnosis: Investigation of Post-Closure Payments

## 1. What I Found (Executive Summary)
During exploratory data analysis, I identified a potential operational/billing anomaly: **a substantial number of successful rental payments are recorded with payment dates occurring *after* the customer's rental has ended and been marked `closed`.**

However, to address this rigorously as an analyst, **we must separate a post-closure payment event from proven overcharging.** A payment occurring after the closure date is a visible data pattern; whether it constitutes improper overbilling or a legitimate delayed settlement depends on business rules that cannot be confirmed from this dataset alone.

---

## 2. Methodology & Corrected Recalculation
In the initial naive analysis, failed payment attempts were counted as revenue, and rental tenure was approximated using simple calendar-month subtraction. 

In this corrected analysis:
1. **Successful Payments Only:** We filter strictly for `status == 'success'`, completely excluding failed/declined attempts.
2. **Direct Timestamp Comparison:** We compare the exact `payment_date` directly against the rental `end_date` (closure date) for all closed contracts, rather than multiplying calendar months by monthly rent.

### Corrected Findings:
* **Total Closed Rentals Analysed:** **423**
* **Corrected Flagged Count:** **158 closed rentals (37.35%)** had at least one successful payment recorded with `payment_date > end_date`.
* **Transaction Volume:** **293 successful transactions** were captured post-closure.
* **Total Post-Closure Cash Collected:** **₹2,97,807** across all closed contracts.
* **Timeline of Post-Closure Debits:**
  * **141 payments** occurred within **1 to 30 days** of closure (median: 31 days).
  * **152 payments** across **93 rentals** occurred **more than 30 days (up to 125 days / 4 months)** after closure.

---

## 3. Worked Rental Example: Rental ID 1
To understand how post-closure payments manifest at the transaction level, consider **Rental ID 1**:

* **Rental Contract Details:**
  * `rental_id`: 1 | `customer_id`: 1 | `product_category`: Sofa
  * `start_date`: `2026-03-10` | `end_date`: `2026-05-09` (Status: `closed`, duration: 60 days / ~2 months)
  * `monthly_rent`: ₹1,299

* **Complete Payment Ledger:**
  | Payment ID | Payment Date | Amount | Status | Timing relative to Closure |
  | :---: | :---: | :---: | :---: | :--- |
  | **1** | `2026-03-15` | ₹1,299 | `success` | Active period (Month 1 rent, billed 5 days into lease) |
  | **2** | `2026-04-09` | ₹1,299 | `success` | Active period (Month 2 rent) |
  | -- | `2026-05-09` | -- | -- | **Rental End Date (`closed`)** |
  | **3** | `2026-05-12` | ₹1,299 | `success` | **3 days post-closure** |
  | **4** | `2026-06-09` | ₹1,299 | `success` | **31 days post-closure** |
  | **5** | `2026-07-10` | ₹1,299 | `success` | **62 days post-closure** |

* **Analysis of the Example:**
  * **Successful Payments Collected:** 5 payments totalling ₹6,495.
  * **Post-Closure Debits:** 3 successful payments (IDs 3, 4, 5) totalling ₹3,897 were collected after May 9.
  * **Why Payment 3 might be legitimate:** If Cityfurnish bills rent in arrears (or on the 10th of each month for the preceding cycle), Payment 3 (May 12) could simply be the regular settlement for the second rental month (April 10 – May 9).
  * **Why Payments 4 and 5 are anomalous:** Payments 4 (June 9) and 5 (July 10) took place 1 and 2 months *after* return, strongly pointing to an active recurring auto-debit mandate that failed to cancel upon contract closure.

*(Note on Failed Attempts — e.g., Rental ID 13: In contrast, Rental ID 13 had its first transaction on 2026-03-13 fail. When evaluating subsequent post-closure payments, the post-closure transaction was merely a delayed recovery of the first month's failed payment, demonstrating why filtering for `status == 'success'` is essential).*

---

## 4. Separating Post-Closure Payments from Proven Overcharging
A post-closure payment is **not automatically proven overcharging**. The business implications differ significantly:

1. **A Post-Closure Payment is a Transaction Timing Event:**
   It simply means money moved after the physical return timestamp. This can happen for entirely legitimate reasons, such as:
   * **Invoicing in Arrears:** Billing for the final month of usage after inspection and return.
   * **Arrears & Recovery:** Retrying a previously failed or bounced payment.
   * **Post-Tenure Adjustments:** Charging for damages, deep cleaning, or late return penalty days.

2. **Proven Overcharging is a Contractual Breach:**
   Overcharging is proven **only if** the cumulative successful payments exceed the total legally billable amount (Base Rent + Legitimate Adjustments/Fees - Approved Refunds). 

While the timing for rentals like ID 1 (payments 62 days late) strongly suggests mandate cancellation failure, **we cannot legally or contractually declare it "overcharging" without operational reconciliation.**

---

## 5. What We Still Cannot Conclude Without Additional Business Rules
From the current 3-table dataset (`customers`, `rentals`, `payments`), we cannot make a definitive conclusion because three critical business rules are missing:

1. **Billing-Cycle Mechanics (Advance vs. Arrears & Proration):**
   * Does Cityfurnish bill in advance (e.g., on delivery) or in arrears (e.g., post-usage)?
   * Are cycles anniversary-based (e.g., 10th-to-10th) or calendar-month based (1st-to-1st)?
   * If a rental ends mid-cycle (e.g., day 15), is rent prorated or billed for the full month?
2. **Arrears, Recovery, and Notice Policies:**
   * Does the rental contract mandate a 30-day notice period or minimum lock-in period? (If so, payments continuing 30 days after early return would be legally valid contractual rent).
   * How are overdue balances collected when a payment fails?
3. **Adjustment, Fee, and Refund Rules:**
   * Does the system record damage repairs, missing item fees, or security deposit deductions under the standard `monthly_rent` line item?
   * Are refunds handled through an off-platform system or credit notes not captured in `payments.csv`?

---

## 6. What to Check Next with Internal Teams
To move from hypothesis to resolution, the next steps are:
1. **Engineering:** Audit the subscription webhook to verify whether `rentals.status = 'closed'` triggers an immediate mandate cancellation API call to the payment gateway.
2. **Finance & Billing Operations:** Verify if billing operates in advance or arrears, and review credit memo/refund logs for the 158 flagged rentals.
3. **Customer Support:** Check ticket logs for customer complaints regarding unauthorized recurring debits following furniture return.
