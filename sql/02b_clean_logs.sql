CREATE OR REPLACE TABLE logs_clean AS
SELECT msno,
       strptime(CAST(date AS VARCHAR), '%Y%m%d')::DATE   AS log_date,
       SUM(num_25 + num_50 + num_75 + num_985 + num_100)  AS songs_played,
       SUM(num_100)                                       AS songs_completed,
       SUM(num_unq)                                       AS unique_songs,
       LEAST(SUM(GREATEST(total_secs, 0)), 86400)         AS secs
FROM raw_logs
GROUP BY ALL;