-- ===== Part A	— SQL =====

-- ===== Quesiton: 1 =====

-- Month-wise count	of new rentals started and month-wise rental revenue
-- collected (successful payments only), for the full period in	the	data.

-- a) Month wise count of new rentals
use cityfurnish;
select * from rentals;

select monthname(start_date) as Month, count(rental_id) as Count
from rentals
group by month(start_date), monthname(start_date)
order by month(start_date) asc;

-- b) Month-wise rental revenue collected (sussessful payments only)
select * from payments;

select monthname(payment_date) as Month, sum(amount) as Revene
from payments
where status = 'success'
group by month(payment_date), monthname(payment_date)
order by month(payment_date);