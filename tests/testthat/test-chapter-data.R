test_that("chapter commands delegate to db2pq with legacy filename aliases", {
    skip_if_not_installed("db2pq", "0.0.5.9001")
    calls <- list()
    capture <- function(...) {
        calls[[length(calls) + 1L]] <<- list(...)
        tibble::tibble(schema = character(), table = character(),
                      status = character(), path = character())
    }
    local_mocked_bindings(check_data = capture, fetch_data = capture,
                          update_data = capture, .package = "db2pq")
    farr::check_data(c("pead.qmd", "pead-pq.qmd", "fin-state"),
               data_dir = "my-data", manifest = "project.toml")
    expect_identical(calls[[1]], list(dataset = c("pead", "pead", "fin-state"),
                     data_dir = "my-data", manifest = "project.toml", section = "chapters"))
    farr::fetch_data("pead-pq.qmd", dry_run = TRUE, data_dir = "my-data",
               manifest = "project.toml", wrds_id = "test")
    expect_identical(calls[[2]], list(dataset = "pead", dry_run = TRUE,
                     data_dir = "my-data", manifest = "project.toml", wrds_id = "test",
                     section = "chapters"))
    farr::update_data(archive = TRUE, dry_run = TRUE, data_dir = "my-data",
                manifest = "project.toml", wrds_id = "test")
    expect_identical(calls[[3]], list(dataset = NULL, archive = TRUE, dry_run = TRUE,
                     data_dir = "my-data", manifest = "project.toml", wrds_id = "test",
                     section = "chapters"))
    for (bad in list(character(), NA_character_, 1, "")) {
        expect_error(farr::check_data(bad), "chapter names")
    }
})

test_that("chapter wrappers work with real db2pq manifest checks and previews", {
    skip_if_not_installed("db2pq", "0.0.5.9001")
    root <- withr::local_tempdir()
    withr::local_dir(root)
    withr::local_envvar(DATA_DIR = NA_character_)
    writeLines(c('[[wrds]]', 'tables = ["comp.funda", "crsp.dsi"]',
                 '[chapters]', 'intro = []', 'pead = ["comp.funda"]',
                 '[helpers]', 'pead = ["crsp.dsi"]'), "data_manifest.toml")
    local_mocked_bindings(wrds_connect_dbi = function(...) stop("unexpected login"),
                          wrds_update_pq = function(...) stop("unexpected update"),
                          .package = "db2pq")
    for (fun in list(farr::check_data, farr::fetch_data, farr::update_data)) {
        expect_message(empty <- fun("intro"), "No WRDS tables")
        expect_equal(nrow(empty), 0L)
        expect_error(fun("pead"), "Set DATA_DIR")
    }
    expected <- db2pq::fetch_data("pead", data_dir = "data", dry_run = TRUE,
                                 section = "chapters")
    expect_identical(expected$table, c("funda", "dsi"))
    for (alias in c("pead", "pead.qmd", "pead-pq.qmd")) {
        expect_identical(farr::fetch_data(alias, data_dir = "data", dry_run = TRUE), expected)
        expect_identical(farr::update_data(alias, data_dir = "data", dry_run = TRUE), expected)
        expect_message(files <- farr::check_data(alias, data_dir = "data"), "db2pq::fetch_data")
        expect_identical(files$table, expected$table)
        expect_true(all(files$status == "missing"))
    }
    expect_error(farr::check_data("unknown"), "Unknown dataset")
    expect_false(dir.exists("data"))
})

test_that("chapter commands explain how to install a compatible db2pq", {
    local_mocked_bindings(packageVersion = function(...) package_version("0.0.5"),
                          .package = "utils")
    for (fun in list(farr::check_data, farr::fetch_data, farr::update_data)) {
        expect_error(fun(), "pak::pak", fixed = TRUE)
    }
})
