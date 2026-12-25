# Fetch Fama-French industry grouping.

Fetch Fama-French industry grouping from Ken French's website.

## Usage

``` r
get_ff_ind(ind, refresh_cache = FALSE)
```

## Arguments

- ind:

  Fama-French industry grouping (e.g., 11, 48)

- refresh_cache:

  If `TRUE`, re-download the underlying zip file even if a cached copy
  is available.

## Value

A tibble with industry identifiers (`ff_ind`), short and long
descriptions (`ff_ind_short_desc`, `ff_ind_desc`), SIC interval
endpoints (`sic_min`, `sic_max`), and SIC interval descriptions
(`sic_desc`).

## Examples

``` r
# \donttest{
# Downloads an industry classification from Ken French's website.
local({
  cache_dir <- tempfile("farr-example-cache-")
  old_options <- options(farr.cache_dir = cache_dir)
  on.exit({
    options(old_options)
    unlink(cache_dir, recursive = TRUE)
  }, add = TRUE)
  head(get_ff_ind(5))
})
# }
```
