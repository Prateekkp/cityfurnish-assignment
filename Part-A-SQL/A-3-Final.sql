-- ===== Part A	— SQL =====

-- ===== Quesiton: 3 =====

-- Which acquisition channel brings customers with the best payment success rate,
-- and	which brings customers with the longest	average	rental duration?

-- a) Which acquisition channel brings customers with the best payment success rate
select * from customers;
select * from payments;

select 
	c.channel,
    round(count(case 
					when p.status = 'success' then 1 end) * 100 / count(*), 2) as success_rate
from customers c
join rentals r
	on r.customer_id = c.customer_id
join payments p
	on p.rental_id = r.rental_id
group by c.channel
order by success_rate desc;

-- b) Which channel brings customers with the longest average rental duration?
select 
	c.channel,
    avg(datediff(r.end_date, r.start_date)) as duration_days
from customers  c
join rentals r
on c.customer_id = r.customer_id
where r.status='closed'
group by channel
order by duration_days desc;
