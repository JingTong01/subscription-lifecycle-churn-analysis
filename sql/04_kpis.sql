-- =========================================================
-- 04_kpis.sql: monthly KPIs and cohort retention
-- =========================================================

-- Monthly KPIs (from Feb 2015: January is distorted by left truncation)
CREATE OR REPLACE TABLE kpi_monthly AS
WITH months AS (
    SELECT CAST(range AS DATE) AS month_start
    FROM range(DATE '2015-02-01', DATE '2017-03-01', INTERVAL 1 MONTH)
)
SELECT m.month_start,
       COUNT(*) FILTER (WHERE s.spell_start < m.month_start
                          AND s.spell_end  >= m.month_start)                AS active_at_start,
       COUNT(*) FILTER (WHERE date_trunc('month', s.spell_start) = m.month_start
                          AND NOT s.is_reactivation)                          AS new_subs,
       COUNT(*) FILTER (WHERE date_trunc('month', s.spell_start) = m.month_start
                          AND s.is_reactivation)                              AS reactivated_subs,
       COUNT(*) FILTER (WHERE s.churned
                          AND date_trunc('month', s.spell_end) = m.month_start) AS churned_subs
FROM months m CROSS JOIN spells_final s
GROUP BY 1
ORDER BY 1;

-- Cohort retention: first spells only, grouped by start month
CREATE OR REPLACE TABLE cohort_retention AS
WITH first_spells AS (
    SELECT date_trunc('month', spell_start) AS cohort, duration_days
    FROM spells_final
    WHERE spell_id = 1 AND NOT left_truncated AND duration_days >= 0
),
k AS (SELECT CAST(range AS INTEGER) AS months_since_start FROM range(0, 25))
SELECT f.cohort,
       k.months_since_start,
       COUNT(*)                                                       AS cohort_size,
       AVG((f.duration_days >= 30 * k.months_since_start)::INT)       AS retention
FROM first_spells f CROSS JOIN k
WHERE f.cohort + to_months(k.months_since_start) <= DATE '2017-03-01'   -- only months we can observe
GROUP BY ALL
ORDER BY ALL;