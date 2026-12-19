chapter_manifest <- function(root, lines = NULL) {
    if (is.null(lines)) lines <- c(
        '[[wrds]]',
        'tables = ["crsp.ccmxpf_lnkhist"]',
        'options = ["--col-type", "lpermno=int32", "--col-type", "lpermco=int32"]',
        '[[wrds]]',
        'tables = ["comp.funda", "crsp.dsi", "comp.company", "crsp.unused"]',
        '[helpers]',
        'pead = ["crsp.dsi", "comp.funda"]',
        '[chapters]',
        'r-intro = []',
        'pead = ["comp.funda", "crsp.ccmxpf_lnkhist"]',
        'fin-state = ["comp.company", "comp.funda"]'
    )
    path <- file.path(root, "data_manifest.toml")
    writeLines(lines, path)
    path
}

test_that("chapters without WRDS tables need only a manifest", {
    skip_if_not_installed("RcppTOML")
    root <- withr::local_tempdir()
    withr::local_dir(root)
    withr::local_envvar(DATA_DIR = NA_character_)
    chapter_manifest(root)
    for (fun in list(check_data, fetch_data, update_data)) {
        expect_message(empty <- fun("r-intro"), "No WRDS tables")
        expect_equal(nrow(empty), 0)
        expect_identical(names(empty), c("schema", "table", "status", "path"))
    }
    expect_identical(list.files(), "data_manifest.toml")
    chapter_manifest(root, c("[chapters]", "only = []"))
    expect_message(check_data(), "No WRDS tables")
    expect_error(check_data("r-intro"), "Unknown chapter")
})

test_that("a missing manifest and unknown chapters give actionable errors", {
    expect_error(check_data(manifest = tempfile()), "data_manifest.toml")
    skip_if_not_installed("RcppTOML")
    manifest <- chapter_manifest(withr::local_tempdir())
    expect_error(fetch_data(c("pead", "unknown"), manifest = manifest), "Unknown chapter: unknown")
    expect_error(update_data(character(), manifest = manifest), "chapter names")
    expect_error(check_data(NA_character_, manifest = manifest), "chapter names")
    expect_error(update_data(archive = NA), "archive")
    expect_error(fetch_data(dry_run = 1), "dry_run")
    expect_error(update_data(dry_run = NA), "dry_run")
})

test_that("invalid manifest entries fail before any transfer", {
    skip_if_not_installed("RcppTOML")
    root <- withr::local_tempdir()
    bad <- function(lines) {
        fetch_data(manifest = chapter_manifest(root, lines), data_dir = root)
    }
    chapter <- c("[chapters]", 'a = ["comp.funda"]')
    wrds <- c("[[wrds]]", 'tables = ["comp.funda"]')
    expect_error(bad("[chapters"), "Cannot parse")
    expect_error(bad(wrds), "named chapters")
    expect_error(bad(chapter), "No .*download defined")
    expect_error(bad(c(chapter, "[helpers]", 'b = ["crsp.dsi"]')), "helpers")
    expect_error(bad(c(wrds, wrds, chapter)), "only one")
    expect_error(bad(c("[chapters]", 'a = ["../data.funda"]')), "schema.table")
    expect_error(bad(c(wrds, "force = true", chapter)), "only tables")
    expect_error(bad(c(wrds, 'options = ["--force", "x=int32"]', chapter)), "col-type")
    expect_error(bad(c(wrds, 'options = ["--col-type", "x"]', chapter)), "column=type")
    expect_error(bad(c(wrds, 'options = ["--col-type", "x=int32", "--col-type", "x=int8"]',
                       chapter)), "Duplicate column")
    expect_error(bad(c("[[wrds]]", 'tables = ["comp.funda", "crsp.dsi"]',
                       'options = ["--col-type", "x=int32"]', chapter)), "single table")
})

test_that("previews combine direct and helper tables once and preserve group order", {
    skip_if_not_installed("RcppTOML")
    skip_if_not_installed("db2pq", "0.0.4.9000")
    root <- withr::local_tempdir()
    withr::local_dir(root)
    chapter_manifest(root)
    withr::local_envvar(DATA_DIR = NA_character_)
    for (fun in list(check_data, fetch_data, update_data)) {
        expect_error(fun("pead"), "Set DATA_DIR")
    }
    expect_error(fetch_data("pead", data_dir = "data_manifest.toml"), "points to a file")
    withr::local_envvar(DATA_DIR = "./data")
    local_mocked_bindings(wrds_connect_dbi = function(...) stop("unexpected login"),
                          wrds_update_pq = function(...) stop("unexpected update"),
                          .package = "db2pq")
    expect_message(files <- check_data("pead-pq.qmd"),
                   'farr::fetch_data(chapter = "pead-pq.qmd", dry_run = TRUE)', fixed = TRUE)
    expect_identical(files$table, c("ccmxpf_lnkhist", "funda", "dsi"))
    expect_true(all(files$status == "missing"))
    expect_identical(suppressMessages(check_data("pead.qmd")), files)
    whole <- fetch_data(dry_run = TRUE)
    expect_identical(whole$table, c(files$table, "company"))
    expect_true(all(whole$status == "planned"))
    several <- update_data(c("pead", "fin-state", "pead"), dry_run = TRUE)
    expect_identical(several, whole)
    expect_false(dir.exists("data"))
})

test_that("local files determine what fetches and updates will touch", {
    skip_if_not_installed("RcppTOML")
    skip_if_not_installed("db2pq", "0.0.4.9000")
    skip_if_not_installed("arrow")
    root <- withr::local_tempdir()
    withr::local_dir(root)
    withr::local_envvar(DATA_DIR = tempfile())
    chapter_manifest(root)
    dir.create("comp")
    arrow::write_parquet(data.frame(id = 1L), "comp/funda.parquet")
    writeLines("bad", "comp/company.parquet")
    local_mocked_bindings(wrds_connect_dbi = function(...) stop("unexpected login"),
                          .package = "db2pq")
    expect_message(files <- check_data("fin-state", data_dir = root), "comp.company")
    expect_identical(files$status, c("present", "unreadable"))
    expect_message(fetched <- fetch_data("fin-state", data_dir = root), "comp.company")
    expect_identical(files, fetched)
    expect_message(planned <- update_data("fin-state", data_dir = root, dry_run = TRUE),
                   "comp.company")
    expect_identical(planned$status, c("planned", "unreadable"))
    expect_message(mixed <- fetch_data(dry_run = TRUE, data_dir = root), "comp.company")
    expect_identical(mixed$status, c("planned", "present", "planned", "unreadable"))
    expect_identical(readLines("comp/company.parquet"), "bad")
})

test_that("downloads receive the intended column types and updates respect archive", {
    skip_if_not_installed("RcppTOML")
    skip_if_not_installed("db2pq", "0.0.4.9000")
    skip_if_not_installed("arrow")
    root <- withr::local_tempdir()
    withr::local_dir(root)
    withr::local_envvar(DATA_DIR = root)
    chapter_manifest(root)
    dir.create("comp")
    writeLines("keep", "comp/company.parquet")
    types <- list(lpermno = "int32", lpermco = "int32")
    fetched <- list()
    updated <- list()
    local_mocked_bindings(
        wrds_fetch_pq = function(tables, data_dir, dry_run, wrds_id, col_types) {
            expect_identical(wrds_id, "test")
            expect_false(dry_run)
            fetched[[length(fetched) + 1L]] <<- list(tables, col_types)
            tibble::tibble(schema = sub("[.].*", "", tables), table = sub(".*[.]", "", tables),
                           status = "downloaded", path = data_dir)
        },
        wrds_update_pq = function(table_name, schema, data_dir, archive, wrds_id, col_types) {
            expect_true(archive)
            expect_identical(wrds_id, "test")
            updated[[length(updated) + 1L]] <<- list(paste(schema, table_name, sep = "."), col_types)
            dir.create(file.path(data_dir, schema), showWarnings = FALSE)
            path <- file.path(data_dir, schema, paste0(table_name, ".parquet"))
            arrow::write_parquet(data.frame(id = 1L), path)
            invisible(path)
        }, .package = "db2pq"
    )
    result <- fetch_data("pead", wrds_id = "test")
    expect_identical(fetched, list(list("crsp.ccmxpf_lnkhist", types),
                                   list(c("comp.funda", "crsp.dsi"), NULL)))
    expect_identical(result$status, rep("downloaded", 3))
    expect_message(result <- update_data(archive = TRUE, wrds_id = "test"), "comp.company")
    expect_identical(updated, list(list("crsp.ccmxpf_lnkhist", types),
                                   list("comp.funda", NULL), list("crsp.dsi", NULL)))
    expect_identical(result$status, c(rep("present", 3), "unreadable"))
    expect_identical(readLines("comp/company.parquet"), "keep")
})
