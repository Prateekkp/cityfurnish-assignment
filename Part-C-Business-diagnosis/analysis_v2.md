## Correction to Part C – Payment Analysis

While reviewing my original analysis, I realised that I had included failed payment attempts when calculating the total amount paid. I had also assumed that the calendar-month difference multiplied by monthly rent represented the actual amount due. However, I did not have access to the company's billing rules to confirm this assumption.

---

To correct this, I repeated the analysis using only successful payments and performed two checks across `423` closed rentals.

**1. Successful payments after rental closure**

I found that `158` rentals had at least one successful payment recorded after their closure date.

**2. Payments exceeding the rough rent benchmark**

I also calculated an estimated rental amount by multiplying the calendar-month difference between the start and end dates by the monthly rent. Based on this comparison, I found that `152` rentals had total successful payments higher than this estimate.

---

### Example
Rental ID 1 started on 10 March 2026 and closed on 9 May 2026, with a monthly rent of ₹1,299. Using a two-month estimate, the benchmark comes to ₹2,598, while the total successful payments were ₹6,495. Out of this, ₹3,897 was received after the rental closure date.


---

### Limitation

However, I would not consider these cases as confirmed overcharging. The estimated amount is only a rough calculation and does not account for exact rental days, partial-month charges, advance payments, pending dues or other billing adjustments. A payment received after closure could also be related to an earlier billing period.

To understand these cases properly, I would first check the company's billing rules and payment records with the finance and operations teams. This would help determine whether any customer was actually charged incorrectly.