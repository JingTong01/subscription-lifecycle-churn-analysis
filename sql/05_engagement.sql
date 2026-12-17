-- 1. A 5% random sample of users (the hash makes it reproducible)
CREATE OR REPLACE TABLE sample_users AS
SELECT DISTINCT msno
FROM spells_final
WHERE hash(msno) % 20 = 0;

-- 2. Expiry events with an observable outcome
CREATE OR REPLACE TABLE expiry_events AS
WITH t AS (
    SELECT msno, tx_date, expire_date, payment_plan_days, actual_amount_paid,
           LEAD(tx_date) OVER (PARTITION BY msno ORDER BY tx_date, expire_date) AS next_tx
    FROM tx_for_spells
    WHERE is_cancel = 0
      AND msno IN (SELECT msno FROM sample_users)
)
SELECT DISTINCT t.msno, t.expire_date,
       (t.next_tx IS NULL OR t.next_tx > t.expire_date + INTERVAL 30 DAY) AS churned
FROM t
JOIN spells_final s
  ON s.msno = t.msno
 AND t.expire_date BETWEEN s.spell_start AND s.spell_end
WHERE t.payment_plan_days BETWEEN 11 AND 31                     -- monthly plans
  AND t.actual_amount_paid > 0                                  -- paid, not trials
  AND s.spell_start <= t.expire_date - INTERVAL 56 DAY          -- subscribed 8+ weeks before
  AND t.expire_date >= DATE '2015-03-01'                        -- logs cover the 8 weeks
  AND t.expire_date + INTERVAL 30 DAY <= DATE '2017-03-31';     -- outcome observable

-- 3. Weekly engagement in the 8 weeks before each expiry, zero-filled
CREATE OR REPLACE TABLE pre_expiry AS
WITH grid AS (
    SELECT e.msno, e.expire_date, e.churned, w.week_rel
    FROM expiry_events e
    CROSS JOIN (SELECT CAST(range AS INTEGER) AS week_rel FROM range(-8, 0)) w
),
weekly AS (
    SELECT e.msno, e.expire_date,
           CAST(FLOOR(datediff('day', e.expire_date, l.log_date) / 7.0) AS INTEGER) AS week_rel,
           COUNT(*)                 AS active_days,
           SUM(l.secs) / 3600.0     AS hours,
           SUM(l.songs_completed)   AS completed,
           SUM(l.songs_played)      AS played
    FROM expiry_events e
    JOIN logs_clean l
      ON l.msno = e.msno
     AND l.log_date >= e.expire_date - INTERVAL 56 DAY
     AND l.log_date <  e.expire_date
    GROUP BY ALL
)
SELECT g.msno, g.expire_date, g.churned, g.week_rel,
       COALESCE(w.active_days, 0)            AS active_days,
       COALESCE(w.hours, 0)                  AS hours,
       w.completed / NULLIF(w.played, 0)     AS completion_rate
FROM grid g
LEFT JOIN weekly w USING (msno, expire_date, week_rel);