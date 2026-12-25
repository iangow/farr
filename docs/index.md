# farr

The goal of farr is to provide functions and small data sets as used in
[“Empirical Research in Accounting: Tools and
Methods”](https://iangow.github.io/far_book/).

## Installation

You can install the released version of farr from
[CRAN](https://CRAN.R-project.org) with:

``` r
install.packages("farr")
```

And the development version from [GitHub](https://github.com/) with:

``` r
# install.packages("devtools")
devtools::install_github("iangow/farr")
```

## WRDS data for the chapter templates

The development version (`farr` 1.2.0.9000) delegates these commands to
`db2pq` \>= 0.0.5.9001, which is not yet on CRAN. Install both packages
from GitHub; `db2pq` installs its required TOML parser automatically.

``` r
# install.packages("pak")
pak::pak(c("iangow/db2pqr", "iangow/farr"))
```

The earlier `farr` 1.2.0 source at commit `7da3adb` works with CRAN
`db2pq` 0.0.5 and with newer `db2pq` versions. For the planned
early-2027 CRAN updates, release `db2pq` first, wait for its Windows
binaries, then release the dependent `farr` update.

Open the project containing `data_manifest.toml` and run the following
in the R console. For example, Chapter 14 uses `pead-pq.qmd`. Set
`DATA_DIR` to the folder containing your schema folders, as for
[`load_parquet()`](https://iangow.github.io/farr/reference/load_parquet.md).
For a new repository, you can use `Sys.setenv(DATA_DIR = "./data")` for
this session.

``` r
library(farr)
check_data("pead")
fetch_data("pead", dry_run = TRUE)
```

These calls work offline. Check the folder before downloading anything.
If you need to set up WRDS access, run
[`db2pq::wrds_check_credentials()`](https://iangow.github.io/db2pqr/reference/wrds_check_credentials.html)
in the R console. Then download missing tables and check the files
again.

``` r
fetch_data("pead")
check_data("pead")
```

Use `update_data("pead", archive = TRUE)` to check for newer versions
and keep a copy of each file replaced. You can also supply several
chapters, as in `check_data(c("pead", "event-studies"))`, or omit the
chapter to select all chapters. The functions leave unreadable files
unchanged. Some chapters have additional data requirements, such as SEC
filing indexes.
