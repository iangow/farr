# Create a table with cut-offs for size portfolios

Create a table with cut-offs for size portfolios

## Usage

``` r
get_me_breakpoints(keep_max = FALSE)
```

## Arguments

- keep_max:

  Set to `TRUE` to keep upper-bound of highest decile. Default is
  `FALSE`, which will replace upper bound with `Inf`.

## Value

A tibble with columns `month` (a Date), `decile` (integers 1–10),
`me_min` and `me_max` (lower and upper market-equity cut-offs in
millions of dollars). Unless `keep_max` is `TRUE`, the highest upper
bound is `Inf`.

## Examples

``` r
# \donttest{
# Downloads market-equity breakpoints from Ken French's website.
head(get_me_breakpoints())
# }
```
