# Check, fetch or update the WRDS tables for a chapter

Use these functions from the folder containing the chapter templates.
`check_data()` inspects local Parquet files offline. `fetch_data()`
downloads missing tables. `update_data()` also checks WRDS for newer
versions of existing tables. All three functions leave unreadable files
alone.

## Usage

``` r
check_data(
  chapter = NULL,
  data_dir = Sys.getenv("DATA_DIR"),
  manifest = "data_manifest.toml"
)

fetch_data(
  chapter = NULL,
  dry_run = FALSE,
  data_dir = Sys.getenv("DATA_DIR"),
  manifest = "data_manifest.toml",
  wrds_id = NULL
)

update_data(
  chapter = NULL,
  archive = FALSE,
  dry_run = FALSE,
  data_dir = Sys.getenv("DATA_DIR"),
  manifest = "data_manifest.toml",
  wrds_id = NULL
)
```

## Arguments

- chapter:

  Chapter name or vector of names, for example `"pead"` or
  `c("fin-state", "pead")`. You can also supply a template filename such
  as `"pead-pq.qmd"`. Omit this argument to select all chapters.

- data_dir:

  Root of the Parquet repository, as in
  [`load_parquet()`](https://iangow.github.io/farr/reference/load_parquet.md).
  Defaults to the `DATA_DIR` environment variable.

- manifest:

  Path to the project's `data_manifest.toml`.

- dry_run:

  If `TRUE`, preview the tables and paths without contacting WRDS or
  writing files. An update preview cannot tell which files are current.

- wrds_id:

  Optional WRDS username passed to `db2pq`.

- archive:

  If `TRUE`, preserve each replaced file in the archive directory for
  its schema. Passed to
  [`db2pq::wrds_update_pq()`](https://iangow.github.io/db2pqr/reference/wrds_update_pq.html).

## Value

A tibble with one row per distinct table in download order and columns
`schema`, `table`, `status` and `path`. Checks and completed updates
report local file status (`present`, `missing`, `unreadable`). A
readable footer does not establish completeness or freshness. Fetches
report `downloaded` for new files. Previews report `planned` for each
proposed transfer or update check. A chapter without WRDS tables returns
zero rows.

## Details

These functions delegate to
[`db2pq::check_data()`](https://iangow.github.io/db2pqr/reference/check_data.html),
[`db2pq::fetch_data()`](https://iangow.github.io/db2pqr/reference/check_data.html)
and
[`db2pq::update_data()`](https://iangow.github.io/db2pqr/reference/check_data.html),
using the manifest's `[chapters]` section. Only the `farr` wrappers
translate template filenames to chapter names. See
[`db2pq::check_data()`](https://iangow.github.io/db2pqr/reference/check_data.html)
for the manifest format and file-handling behavior.

Install the GitHub version of `db2pq` (\>= 0.0.5.9001) to use these
functions. Configure download credentials with
[`db2pq::wrds_check_credentials()`](https://iangow.github.io/db2pqr/reference/wrds_check_credentials.html)
locally. Chapters with no WRDS tables need no data directory or
credentials. Some chapters use additional inputs such as SEC filing
indexes.

## Examples

``` r
if (requireNamespace("db2pq", quietly = TRUE) &&
    utils::packageVersion("db2pq") >= "0.0.5.9001") {
    manifest <- tempfile(fileext = ".toml")
    writeLines(c('[[wrds]]', 'tables = ["comp.funda", "comp.company"]',
                 '[chapters]', 'r-intro = []',
                 'fin-state = ["comp.funda", "comp.company"]'), manifest)
    check_data("r-intro", manifest = manifest)
    root <- tempfile()
    check_data("fin-state", data_dir = root, manifest = manifest)
    fetch_data(dry_run = TRUE, data_dir = root, manifest = manifest)
    unlink(manifest)
}
```
