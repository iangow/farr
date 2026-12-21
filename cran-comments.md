## Resubmission of farr 1.2.0

This update adds SEC quarterly index tools and optional chapter-level WRDS
data checks and downloads. It also updates the Apple events data. The
maintainer is unchanged.

The December 20 submission passed the Debian pretest. On Windows, open
memory mappings prevented replacement of SEC Parquet files, and several
tests compared paths with different separators. The SEC code now closes
the metadata input file explicitly, disables memory mapping during
validation and uses consistent path separators.

## Checks

* On Windows Server 2022, R-devel r91115, the December 20 win-builder run
  with these SEC changes passed all tests. The only warning concerned
  three exports introduced in db2pq 0.0.5. The Windows binary repository
  still listed db2pq 0.0.4 at the time.
* The current source uses db2pq >= 0.0.5 consistently in Suggests, runtime
  checks, examples and tests. Checking the same source with db2pq 0.0.4
  reproduced the missing-export warning. With 0.0.5 the warning cleared.
* On macOS arm64 with R 4.6.1 and db2pq 0.0.5, R CMD check --as-cran
  completed with 0 errors, 0 warnings and 0 notes. The test suite passed
  750 assertions. Two tests were skipped on CRAN and 27 required a
  separate PostgreSQL test database.
