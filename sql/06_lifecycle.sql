-- 1. One row per sampled user and month, from the month of their first spell
CREATE OR REPLACE TABLE user_months AS
WITH months AS (
    SELECT CAST(range AS DATE) AS month
    FROM range(DATE '2015-02-01', DATE '2017-04-01', INTERVAL 1 MONTH)
),
first_start AS (
    SELECT msno, MIN(spell_start) AS first_start
    FROM spells_final
    WHERE msno IN (SELECT msno FROM sample_users)
    GROUP BY msno
),
base AS (
    SELECT f.msno, m.month
    FROM first_start f JOIN months m ON m.month >= date_trunc('month', f.first_start)
),
sub AS (
    SELECT b.msno, b.month,
           bool_or(s.spell_start < b.month + INTERVAL 1 MONTH AND s.spell_end >= b.month) AS subscribed,
           bool_or(date_trunc('month', s.spell_start) = b.month AND s.spell_id = 1)       AS is_new,
           bool_or(date_trunc('month', s.spell_start) = b.month AND s.spell_id > 1)       AS is_reactivated
    FROM base b JOIN spells_final s ON s.msno = b.msno
    GROUP BY ALL
),
act AS (
    SELECT msno, date_trunc('month', log_date) AS month, COUNT(*) AS active_days
    FROM logs_clean
    WHERE msno IN (SELECT msno FROM sample_users)
    GROUP BY ALL
)
SELECT sub.*, COALESCE(act.active_days, 0) AS active_days
FROM sub LEFT JOIN act USING (msno, month);