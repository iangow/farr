# Form deciles

Calculate deciles for a variable.

## Usage

``` r
form_deciles(x)
```

## Arguments

- x:

  A vector for which deciles are to be calculated.

## Value

An integer vector the same length as `x`, with decile assignments from 1
(lowest values) to 10 (highest values).

## Examples

``` r
library(farr)
library(dplyr, warn.conflicts = FALSE)

df <-
    tibble(x = rnorm(100)) %>%
    mutate(dec_x = form_deciles(x))
df
```
