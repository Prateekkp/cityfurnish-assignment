USE cityfurnish;

-- 1. Observation cutoff date
SELECT
    (SELECT MAX(signup_date) FROM customers) AS max_signup_date,
    (SELECT MAX(start_date) FROM rentals) AS max_start_date,
    (SELECT MAX(end_date) FROM rentals) AS max_end_date,
    (SELECT MAX(payment_date) FROM payments) AS max_payment_date;

-- 2. Maturity-Aware Cohort Analysis
WITH customer_checks AS (
    SELECT
        c.customer_id,
        DATE_FORMAT(c.signup_date, '%Y-%m') AS cohort_month,

        DATE_ADD(c.signup_date, INTERVAL 3 MONTH) AS window_end,

        CASE
            WHEN DATE_ADD(c.signup_date, INTERVAL 3 MONTH)
                 <= '2026-11-15'
            THEN 1
            ELSE 0
        END AS is_mature,

        CASE
            WHEN COUNT(r.rental_id) > 0
             AND SUM(
                CASE
                    WHEN r.rental_id IS NOT NULL
                     AND (
                        LOWER(TRIM(COALESCE(r.status, ''))) <> 'closed'
                        OR r.end_date IS NULL
                        OR r.end_date > DATE_ADD(
                            c.signup_date,
                            INTERVAL 3 MONTH
                        )
                     )
                    THEN 1
                    ELSE 0
                END
             ) = 0
            THEN 1
            ELSE 0
        END AS qualified_customer

    FROM customers c

    LEFT JOIN rentals r
        ON c.customer_id = r.customer_id

    GROUP BY
        c.customer_id,
        c.signup_date
)

SELECT
    cohort_month,

    COUNT(customer_id) AS total_customers,

    SUM(is_mature) AS mature_customers,

    SUM(
        CASE
            WHEN is_mature = 1 AND qualified_customer = 1
            THEN 1
            ELSE 0
        END
    ) AS qualified_mature_customers,

    ROUND(
        SUM(
            CASE
                WHEN is_mature = 1 AND qualified_customer = 1
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(SUM(is_mature), 0),
        2
    ) AS qualified_percentage

FROM customer_checks

GROUP BY cohort_month
ORDER BY cohort_month;