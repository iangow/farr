# Download and maintain SEC quarterly filing indexes

Download the SEC's `company.gz` indexes as Parquet files compatible with
`era_pl.sec`. These functions require the optional arrow package.

## Usage

``` r
sec_get_index(
  year,
  quarter,
  overwrite = FALSE,
  data_dir = Sys.getenv("DATA_DIR"),
  schema = "edgar",
  user_agent = NULL,
  last_modified = NULL,
  archive = FALSE
)

sec_index_available_update(year, quarter, user_agent = NULL)

sec_parquet_last_modified(
  year,
  quarter,
  data_dir = Sys.getenv("DATA_DIR"),
  schema = "edgar"
)

sec_index_local(data_dir = Sys.getenv("DATA_DIR"), schema = "edgar")

sec_index_targets()

sec_index_update(
  year,
  quarter,
  data_dir = Sys.getenv("DATA_DIR"),
  schema = "edgar",
  user_agent = NULL,
  last_modified = NULL,
  report = "all",
  archive = FALSE
)

sec_index_update_all(
  data_dir = Sys.getenv("DATA_DIR"),
  schema = "edgar",
  user_agent = NULL,
  report = "update",
  archive = FALSE,
  check_all = FALSE
)
```

## Arguments

- year:

  Integer year, from 1993 through the current SEC calendar year.

- quarter:

  Integer quarter from 1 to 4, no later than the current quarter.

- overwrite:

  Replace an existing file even if its vintage is current.

- data_dir:

  Root directory of the data repository. Must be nonempty.

- schema:

  Single directory name below `data_dir`.

- user_agent:

  SEC user agent identifying your organisation and contact. If `NULL`,
  use option `HTTPUserAgent`, then environment variable `USER_AGENT`.
  R's generic default user agent is ignored when resolving this
  fallback. A nonempty value is required for network requests.

- last_modified:

  Optional expected SEC vintage, as a single nonmissing `POSIXct`
  instant or ISO 8601 string with an explicit UTC offset (or `Z`). This
  avoids the initial directory request; the vintage is still checked
  after downloading. It is never used to relabel an existing file.

- archive:

  Preserve an existing file in `schema/archive` before replacing it?
  Defaults to `FALSE`. Existing archives are left untouched.

- report:

  One of `"all"`, `"update"`, or `"none"`. `"update"` reports downloads,
  replacements, and failures; `"all"` also reports unchanged files.

- check_all:

  Check every target quarter, including quarters older than an unchanged
  file? Defaults to `FALSE`, ending remote checks at the first unchanged
  file.

## Value

`sec_get_index()` and `sec_index_update()` return a one-row tibble;
`sec_index_update_all()` returns one row per target quarter, newest
first. Columns are `year`, `quarter`, `status` (`"unchanged"`,
`"downloaded"`, `"updated"`, or `"failed"`), `path`, `last_modified`
(active vintage as UTC `POSIXct`), `archive_path` (or `NA`), and `error`
(or `NA`). Invalid arguments and missing configuration raise errors;
download, parsing, and filesystem failures return failed rows. Batch
processing continues after individual failures.

`sec_index_available_update()` and `sec_parquet_last_modified()` return
a single UTC `POSIXct` value. `sec_index_local()` returns a tibble with
`year`, `quarter`, `path`, and `last_modified`, including a typed empty
tibble when no files exist. `sec_index_targets()` returns integer `year`
and `quarter` columns. No function creates a database connection; use
[`load_parquet()`](https://iangow.github.io/farr/reference/load_parquet.md)
with an explicit DuckDB connection for lazy queries.

## Details

Files are stored at `data_dir/schema/sec_index_YYYYqQ.parquet`, with
columns `company_name`, `form_type`, `cik` (32-bit integer),
`date_filed` (date), and `file_name`. Both historical compact dates and
ISO dates are supported. The footer's `last_modified` key stores the SEC
vintage as an ISO 8601 UTC string. Directory timestamps are interpreted
in `America/New_York`, including daylight saving time. Ambiguous
timestamps in the repeated autumn hour are rejected. Comparisons use
instants, never filesystem timestamps.

`sec_parquet_last_modified(year, quarter)` reads the saved index's
timestamp without contacting the SEC. Like the download and update
functions, it uses `DATA_DIR` by default and looks in the `"edgar"`
schema, with `data_dir` and `schema` arguments to select another
repository or directory.

`sec_get_index(overwrite = FALSE)` reuses an existing file without
contacting the SEC. `sec_index_update()` downloads a missing file and
replaces files with missing/invalid vintage metadata or an older
vintage. Equal or newer local vintages are unchanged. Missing or
malformed metadata is reported as `NA` by `sec_parquet_last_modified()`;
unreadable Parquet files raise an error.

Downloads are staged in the destination directory, parsed, and validated
before replacing an active file. A changed remote vintage during
download produces a failed status. By default, replaced files are not
archived. With `archive = TRUE`, existing files are copied, byte for
byte, into `schema/archive` before replacement. Archive names include
the old UTC vintage; unknown vintages and timestamp collisions use a
content checksum suffix. Existing archives are never overwritten. A
directory lock prevents concurrent updates to the same file by these
functions. A lock left after a process crash must be removed manually
after checking that no update is running.

Replacement uses a same-directory rename. If the platform cannot replace
an existing file this way, the operation fails and retains the active
file. With archiving enabled, a failure may leave a verified archive,
but never advances the active file's metadata. Network requests use a
five-per-second throttle per R session, with retries spaced at least one
second apart and at most three attempts for connection failures, HTTP
429, and selected 5xx responses. Separate R processes must coordinate
their request rates.

`sec_index_targets()` follows `era_pl.sec`: all quarters from 1993 Q1
through yesterday's quarter, using the SEC's New York calendar. This is
a target list, not a guarantee that each historical index exists.
`sec_index_local()` lists only active, correctly named files, without
descending into archives.

`sec_index_update_all()` checks quarters from newest to oldest. By
default it ends remote checks at the first unchanged file. Older local
files are included in the result as `"unchanged"`, with their locally
stored timestamps and no further SEC requests. Missing or unreadable
older files return `"failed"` without resuming remote checks. Downloads,
updates, and failures during the remote scan do not stop it. Use
`check_all = TRUE` to check every target quarter, including older
missing files or revisions that the default scan may not reach. An empty
repository is populated by checking every target because no existing
file can be unchanged.

## References

<https://www.sec.gov/search-filings/edgar-search-assistance/accessing-edgar-data>

## Examples

``` r
head(sec_index_targets())
if (FALSE) { # \dontrun{
# Supply your own organisation/contact in USER_AGENT or HTTPUserAgent.
result <- sec_get_index(2022, 2)
result$status
sec_parquet_last_modified(2022, 2)
sec_index_local()
sec_index_update(2022, 2)
sec_index_update_all()
# Check the full history, including older missing or revised files:
sec_index_update_all(check_all = TRUE)
# With an existing DuckDB connection:
filings <- load_parquet(conn, "sec_index_2022q2", schema = "edgar")
} # }
```
