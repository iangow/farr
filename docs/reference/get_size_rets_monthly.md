# Create a table of monthly returns for size portfolios

Create a table of monthly returns for size portfolios

## Usage

``` r
get_size_rets_monthly()
```

## Value

A tibble with columns `month` (a Date), `decile` (integers 1–10),
`ew_ret` (equal-weighted returns), and `vw_ret` (value-weighted
returns). Returns are expressed as decimal fractions.

## Examples

``` r
# \donttest{
# Downloads portfolio returns from Ken French's website.
head(get_size_rets_monthly())
# }
```
