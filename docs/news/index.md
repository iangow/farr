# Changelog

## farr (development version)

- Chapter data commands now delegate manifest parsing and file
  operations to `db2pq` (\>= 0.0.5.9001). Template filename aliases
  remain supported in `farr`. `RcppTOML` is now a dependency of `db2pq`
  rather than a direct dependency here.
- Release coordination: development `farr` 1.2.0.9000 requires
  development `db2pq` \>= 0.0.5.9001, which is not yet on CRAN. For the
  planned early-2027 updates, release `db2pq` first and wait for its
  Windows binaries before releasing the dependent `farr`. The older
  `farr` 1.2.0 source at `7da3adb` remains compatible with CRAN `db2pq`
  0.0.5 and the newer `db2pq` API.

## farr 1.2.0

- `RcppTOML` is now a required dependency, so installing `farr` also
  installs the parser used by the chapter data commands.
- SEC index checks and updates close Parquet readers before replacing
  files and return consistent paths on Windows.
- [`check_data()`](https://iangow.github.io/farr/reference/check_data.md),
  [`fetch_data()`](https://iangow.github.io/farr/reference/check_data.md)
  and
  [`update_data()`](https://iangow.github.io/farr/reference/check_data.md)
  use the project’s `data_manifest.toml` to check, download and update
  WRDS tables for one or more chapters. Omit the chapter to select all
  chapters. Both download functions support offline previews with
  `dry_run = TRUE`.
- [`get_test_scores()`](https://iangow.github.io/farr/reference/get_test_scores.md)
  and `test_scores` now use integers for school grades. The observations
  in `test_scores` are unchanged.
- Refreshed `apple_events` through September 2026 (76 events), adding 17
  recent events and 12 historical omissions. Corrected the Macworld 2008
  date to January 15 and retained the December 2019 entry missing from
  Wikipedia. The updater now reads article headings, records source
  snapshots and corrections, and refuses empty or incomplete refreshes.
- [`sec_index_update_all()`](https://iangow.github.io/farr/reference/sec_index.md)
  now checks quarters newest first and stops at the first unchanged file
  by default. Use `check_all = TRUE` for a full historical scan. Results
  contain every target quarter in newest-first order. Older local files
  skipped by the stopping rule are reported as `unchanged`, with their
  local timestamps; missing or unreadable local files are reported as
  `failed`.
- [`load_parquet()`](https://iangow.github.io/farr/reference/load_parquet.md)
  now checks that `DATA_DIR` is set or a nonempty `data_dir` is supplied
  before constructing a file path or querying DuckDB.
- Added the SEC quarterly-index API proposed in
  [\#35](https://github.com/iangow/farr/issues/35), with
  Python-compatible Parquet vintages, explicit update statuses,
  validated staged downloads, and optional collision-safe archives of
  replaced files.
- SEC downloads and updates now default to `archive = FALSE`. Set
  `archive = TRUE` to preserve replaced files in the schema’s archive
  directory.
- [`sec_parquet_last_modified()`](https://iangow.github.io/farr/reference/sec_index.md)
  now takes `year` and `quarter` instead of a file path, with `data_dir`
  defaulting to `DATA_DIR` and `schema` to `"edgar"`, matching the SEC
  index update functions.

## farr 1.1.1

- Cumulative event returns explicitly reject returns below -1 in DuckDB,
  including DuckDB 2.0 with `ieee_floating_point_ops` enabled
  ([\#34](https://github.com/iangow/farr/issues/34)).

## farr 1.1.0

- Expanded runnable examples and return-value documentation, documented
  the prediction method for
  [`rusboost()`](https://iangow.github.io/farr/reference/rusboost.md)
  objects, and clarified which examples require internet access or
  database credentials.
- [`get_size_rets_monthly()`](https://iangow.github.io/farr/reference/get_size_rets_monthly.md)
  now downloads over HTTPS to a temporary file, removes it even on
  failure, and restores `VROOM_CONNECTION_SIZE` after parsing instead of
  changing the caller’s files or environment
  ([\#33](https://github.com/iangow/farr/issues/33)).
- [`rusboost()`](https://iangow.github.io/farr/reference/rusboost.md)
  now retains a perfect learner as the sole predictive learner with
  weight 1 and reports an error if no usable learner is fitted
  ([\#32](https://github.com/iangow/farr/issues/32)). Random
  undersampling handles singleton classes safely and validates class
  counts and majority sample sizes.
- Monthly cumulative-return windows now include the full ending month
  for nonzero offsets, including transitions from shorter to longer
  months.
- Daily and monthly cumulative event returns now handle complete losses
  (`ret = -1`) in stocks and benchmarks
  ([\#31](https://github.com/iangow/farr/issues/31)). Missing-value
  handling is unchanged, and returns below -1 continue to raise an
  error.
- [`get_event_rets()`](https://iangow.github.io/farr/reference/get_event_rets.md)
  now retains non-trading-day announcements
  ([\#30](https://github.com/iangow/farr/issues/30)), measuring relative
  trading days from the next trading day while keeping the original
  announcement dates.
- Corrected
  [`get_got_data()`](https://iangow.github.io/farr/reference/get_got_data.md)
  to use `rho_E` for firm-specific error persistence
  ([\#29](https://github.com/iangow/farr/issues/29)). Simulations with
  unequal `rho_X` and `rho_E` now follow the requested error process;
  equal-parameter results are unchanged.
- Refreshed `aaer_dates` through October 2026, with 3,386 rows. The data
  steps apply source-backed date and coverage corrections, preserve
  historical entries absent from the current SEC index, and remove exact
  duplicates ([\#27](https://github.com/iangow/farr/issues/27)).
- Corrected five public-float dates in `iliev_2010` using the original
  10-Ks, including four fractional years. The original CSV is preserved,
  with an explicit correction table and filing references in `data-raw`
  ([\#28](https://github.com/iangow/farr/issues/28)).
- Corrected tree weights in `predict.rusboost(type = "prob")`
  ([\#26](https://github.com/iangow/farr/issues/26)), including
  predictions for a single observation or weak learner. Probability
  predictions require finite, nonnegative weights with a positive finite
  total.
- Corrected the `by_tag_year` documentation: `year_total` counts
  questions across all tags in a year, rather than questions with a
  specific tag.
- [`get_ff_ind()`](https://iangow.github.io/farr/reference/get_ff_ind.md)
  now caches downloaded Fama-French industry zip files by default and
  supports `refresh_cache = TRUE`.
- Added a pkgdown site with Bootstrap 5 styling, a dark-mode toggle, and
  a Quarto article scaffold.

## farr 1.0.1

- Added
  [`duckdb_to_parquet()`](https://iangow.github.io/farr/reference/duckdb_to_parquet.md).
- Fixed the lazy table returned by
  [`duckdb_to_parquet()`](https://iangow.github.io/farr/reference/duckdb_to_parquet.md)
  by removing the
  [`dbplyr::sql()`](https://dbplyr.tidyverse.org/reference/sql.html)
  wrapper around `read_parquet()`.
- Updated internet-dependent examples and tests so they do not run on
  CRAN.

## farr 1.0.0

- The are now no duplicates in `gvkey_ciks`.
- There is a `keep_max` argument in
  [`get_me_breakpoints()`](https://iangow.github.io/farr/reference/get_me_breakpoints.md).
- Documentation fixes have been made.

## farr 0.3.2

- The
  [`get_me_breakpoints()`](https://iangow.github.io/farr/reference/get_me_breakpoints.md)
  function works with current data format.

## farr 0.3.1

- Updated code to reflect changes in `tidyselect` package.
- Updated code to reflect changes in Fama-French data.

## farr 0.3.0

- Tweaked `test_scores` data (now two files).
- Added
  [`system_time()`](https://iangow.github.io/farr/reference/system_time.md).

## farr 0.2.39

## farr 0.2.38

- Tweaks for CRAN submission.

## farr 0.2.36

- Added parquet-related functions:
  [`load_parquet()`](https://iangow.github.io/farr/reference/load_parquet.md)
  and
  [`pg_to_parquet()`](https://iangow.github.io/farr/reference/pg_to_parquet.md).
- Added `gvkey_ciks` data.

## farr 0.2.35

- Added `cmsw_2018` data.
- Fixes to documentation.

## farr 0.2.34

- Fixes to data and documentation.

## farr 0.2.33

- Updated tests.

## farr 0.2.32

- Removed duplicates from names data.

## farr 0.2.30

- Added `aus_banks` data sets.

## farr 0.2.29

- Added `rusboost` function.

## farr 0.2.28

- Added Zhang (2007) data.

## farr 0.2.27

- Added tests.
- Added examples.

## farr 0.2.26

- Added `sho_r3000_sample` data set.
- Added `sho_r3000_gvkeys` data set.

## farr 0.2.25

- Replaced `df_to_pg()` with `copy_inline()` from `dbplyr` package.

## farr 0.2.24

- Added `sho_r3000` data set.
- Renamed FHK data sets.

## farr 0.2.23

- Added `sho_tickers` data set.

## farr 0.2.22

- Added `form_deciles` function.

## farr 0.2.21

- Added Reg SHO data sets (`sho_pilot` and `sho_firm_years`).

## farr 0.2.20

- Added `get_size_rets_monthly` and `get_me_breakpoints` functions.

## farr 0.2.16

- Removed `read_only` arguments.

## farr 0.2.15

- Added random assignment option to `get_test_scores`.

## farr 0.2.14

- Tweaked `df_to_pg()` to use `VALUES`.

## farr 0.2.13

- Use dbQuoteLiteral() in df_to_pg().

## farr 0.2.12

- Added
  [`get_test_scores()`](https://iangow.github.io/farr/reference/get_test_scores.md)
  function.

## farr 0.2.11

- Fixes to cumulative returns code.
- Added monthly returns.

## farr 0.2.10

- Added two data sets related to LLZ 2018.
  - `llz_2018`: GVKEYs.
  - `undisclosed_names`: For disclosure variable.

## farr 0.2.9

- Added `idd_dates` (data) and
  [`get_idd_periods()`](https://iangow.github.io/farr/reference/get_idd_periods.md)
  (function)
- Added `state_hq` data.

## farr 0.2.8

- Reverted to earlier form of `df_to_pg()` function
  ([\#1](https://github.com/iangow/farr/issues/1)).
- Added `test_scores` data.

## farr 0.2.7

- Added `comp` data set.

## farr 0.2.6

- Now use
  [`DBI::dbQuoteLiteral()`](https://dbi.r-dbi.org/reference/dbQuoteLiteral.html)
  in `df_to_pg()` function
  ([\#1](https://github.com/iangow/farr/issues/1)).

## farr 0.2.5

- Added `get_ff_ind` function.

## farr 0.2.4

- Added `get_got_data` function.
