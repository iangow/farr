
<!-- README.md is generated from README.Rmd. Please edit that file -->

# farr

<!-- badges: start -->

<!-- badges: end -->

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

With `farr` 1.2.0 or later, you can check which WRDS tables you have for
a particular chapter and download the ones you need. Install `RcppTOML`
to read the chapter manifest and `db2pq` 0.0.5 or later to work with
WRDS tables.

``` r
install.packages(c("RcppTOML", "db2pq"))
```

Open the project containing `data_manifest.toml` and run the following
in the R console. For example, Chapter 14 uses `pead-pq.qmd`. Set
`DATA_DIR` to the folder containing your schema folders, as for
`load_parquet()`. For a new repository, you can use
`Sys.setenv(DATA_DIR = "./data")` for this session.

``` r
library(farr)
check_data("pead")
fetch_data("pead", dry_run = TRUE)
```

These calls work offline. Check the folder before downloading anything.
If you need to set up WRDS access, run `db2pq::wrds_check_credentials()`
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
