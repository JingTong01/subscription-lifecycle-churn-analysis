COPY (SELECT * FROM read_csv_auto('data/raw/user_logs.csv'))
  TO 'data/parquet/user_logs.parquet' (FORMAT parquet);