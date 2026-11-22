-- ===== Part A	— SQL =====

-- ===== Quesiton: 1 =====

-- For customers who signed up in each calendar month (cohorts), what percentage had 
-- closed all their rentals within 3 months of signup? Show cohort month and the percentage.

use cityfurnish;

select * from customers;
select * from rentals;

with customer_summary as(
	select
		c.customer_id,
        c.signup_date,
        count(r.rental_id) as total_rentals,
        sum(
			case when r.status ='closed' and r.end_date <= date_add(c.signup_date, interval 3 month)
				then 1 
                else 0
			end)
		as rentals_within_3_months
        
        from customers c
        left join rentals r
        on c.customer_id = r.customer_id
        group by c.customer_id, c.signup_date
),

customer_qualification as (
	
    select 
		customer_id,
        signup_date,
        case
			when total_rentals > 0 and total_rentals = rentals_within_3_months
			then 1
            else 0
		end as qualified
        
        from customer_summary
        
)

select
	date_format(signup_date, '%Y-%m') as cohort_month,
    count(*) as total_customers,
    sum(qualified) as qualifiying_customers,
    round(sum(qualified) *100.0/ count(*), 2) as percentage
    
    from customer_qualification
    group by
    date_format(signup_date, '%Y-%m')
    order by cohort_month;
