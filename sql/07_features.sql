-- =========================================================
-- 07_features.sql: one row per labelled user, data before 2017-03-01 only
-- =========================================================
CREATE OR REPLACE TABLE model_features AS
WITH tx AS (
    SELECT * FROM tx_clean WHERE tx_date < DATE '2017-03-01'
),
tx_agg AS (
    SELECT msno,
           COUNT(*)                                          AS n_tx,
           COUNT(*) FILTER (WHERE is_cancel = 1)             AS n_cancels,
           SUM(actual_amount_paid)                           AS total_paid,
           AVG(is_auto_renew)                                AS share_auto_renew,
           bool_or(is_discounted)::INT                       AS ever_discount,
           bool_or(is_free)::INT                             AS ever_free,
           datediff('day', MIN(tx_date), DATE '2017-02-28')  AS days_since_first_tx,
           datediff('day', MAX(tx_date), DATE '2017-02-28')  AS days_since_last_tx,
           arg_max(payment_plan_days, tx_date)               AS last_plan_days,
           arg_max(is_auto_renew, tx_date)                   AS last_auto_renew,
           arg_max(is_cancel, tx_date)                       AS last_is_cancel,
           CAST(arg_max(payment_method_id, tx_date) AS VARCHAR) AS last_payment_method,
           arg_max(actual_amount_paid, tx_date)              AS last_amount_paid,
           LEAST(datediff('day', DATE '2017-02-28', MAX(expire_date)), 450) AS days_to_expiry
    FROM tx
    GROUP BY msno
),
sp AS (
    SELECT msno, COUNT(*) AS n_spells
    FROM spells_final
    WHERE spell_start < DATE '2017-03-01'
    GROUP BY msno
),
lg AS (
    SELECT msno,
           COUNT(*) FILTER (WHERE log_date >= DATE '2017-02-01')                          AS active_days_last4w,
           SUM(secs) FILTER (WHERE log_date >= DATE '2017-02-01') / 3600.0                AS hours_last4w,
           COUNT(*) FILTER (WHERE log_date <  DATE '2017-02-01')                          AS active_days_prev4w,
           SUM(songs_completed) FILTER (WHERE log_date >= DATE '2017-02-01')
             / NULLIF(SUM(songs_played) FILTER (WHERE log_date >= DATE '2017-02-01'), 0)  AS completion_last4w
    FROM logs_clean
    WHERE log_date >= DATE '2017-01-04' AND log_date < DATE '2017-03-01'
    GROUP BY msno
)
SELECT l.msno,
       l.is_churn,
       t.* EXCLUDE (msno),
       COALESCE(sp.n_spells, 0)                                    AS n_spells,
       (lg.msno IS NOT NULL)::INT                                  AS has_recent_logs,
       COALESCE(lg.active_days_last4w, 0)                          AS active_days_last4w,
       COALESCE(lg.hours_last4w, 0)                                AS hours_last4w,
       COALESCE(lg.active_days_last4w, 0) - COALESCE(lg.active_days_prev4w, 0) AS active_days_trend,
       lg.completion_last4w,
       COALESCE(m.age_group, 'Unknown')                            AS age_group,
       COALESCE(m.gender, 'unknown')                               AS gender,
       COALESCE(CAST(m.registered_via AS VARCHAR), 'unknown')      AS registered_via,
       COALESCE(CAST(m.city AS VARCHAR), 'unknown')                AS city
FROM labels l
LEFT JOIN tx_agg t       USING (msno)
LEFT JOIN sp             USING (msno)
LEFT JOIN lg             USING (msno)
LEFT JOIN members_clean m USING (msno);