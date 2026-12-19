#' Check, fetch or update the WRDS tables for a chapter
#'
#' Use these functions from the folder containing the chapter templates.
#' [check_data()] inspects local Parquet files offline. [fetch_data()] downloads
#' missing tables. [update_data()] also checks WRDS for newer versions of
#' existing tables. All three functions leave unreadable files alone.
#'
#' @param chapter Chapter name or vector of names, for example `"pead"` or
#'   `c("fin-state", "pead")`. You can also supply a template filename such as
#'   `"pead-pq.qmd"`. Omit this argument to select all chapters.
#' @param data_dir Root of the Parquet repository, as in [load_parquet()].
#'   Defaults to the `DATA_DIR` environment variable.
#' @param manifest Path to the project's `data_manifest.toml`.
#' @param dry_run If `TRUE`, preview the tables and paths without contacting
#'   WRDS or writing files. An update preview cannot tell which files are current.
#' @param wrds_id Optional WRDS username passed to `db2pq`.
#' @param archive If `TRUE`, preserve each replaced file in the archive
#'   directory for its schema. Passed to [db2pq::wrds_update_pq()].
#'
#' @details
#' The project supplies a TOML file with a `[chapters]` section listing
#' `schema.table` names for each chapter. The optional `[helpers]` section
#' adds tables read inside functions. Each `[[wrds]]` group lists `tables` in
#' download order. A single-table group can set column types using
#' `options = ["--col-type", "lpermno=int32"]`. The manifest cannot supply
#' executable commands.
#'
#' Reading the manifest requires `RcppTOML`. Chapters with no WRDS tables
#' need no data directory, credentials or `db2pq` installation. Other chapters
#' require `db2pq` version 0.0.4.9000 or later. Configure download credentials
#' with [db2pq::wrds_check_credentials()] in the R console if necessary.
#' These functions cover WRDS tables only. Some chapters use additional
#' inputs such as SEC filing indexes.
#'
#' @return A tibble with one row per distinct table in download order and
#'   columns `schema`, `table`, `status` and `path`. Checks and completed updates
#'   report local file status (`present`, `missing`, `unreadable`). A readable
#'   footer does not establish completeness or freshness. Fetches report
#'   `downloaded` for new files. Previews report `planned` for each proposed
#'   transfer or update check. A chapter without WRDS tables returns zero rows.
#' @examples
#' if (requireNamespace("RcppTOML", quietly = TRUE) &&
#'     requireNamespace("db2pq", quietly = TRUE) &&
#'     utils::packageVersion("db2pq") >= "0.0.4.9000") {
#'     manifest <- tempfile(fileext = ".toml")
#'     writeLines(c('[[wrds]]', 'tables = ["comp.funda", "comp.company"]',
#'                  '[chapters]', 'r-intro = []',
#'                  'fin-state = ["comp.funda", "comp.company"]'), manifest)
#'     check_data("r-intro", manifest = manifest)
#'     root <- tempfile()
#'     check_data("fin-state", data_dir = root, manifest = manifest)
#'     fetch_data(dry_run = TRUE, data_dir = root, manifest = manifest)
#'     unlink(manifest)
#' }
#' @export
check_data <- function(chapter = NULL, data_dir = Sys.getenv("DATA_DIR"),
                       manifest = "data_manifest.toml") {
    plan <- chapter_plan(chapter, manifest, data_dir)
    if (!length(plan$tables)) return(no_wrds_tables())
    result <- chapter_files(plan)
    if (any(result$status == "missing")) {
        preview <- match.call()
        preview[[1L]] <- quote(farr::fetch_data)
        preview$dry_run <- TRUE
        message("Missing tables in ", plan$root, ". Check the folder, then preview with\n",
                paste(deparse(preview), collapse = "\n"))
    }
    result
}

#' @rdname check_data
#' @export
fetch_data <- function(chapter = NULL, dry_run = FALSE, data_dir = Sys.getenv("DATA_DIR"),
                       manifest = "data_manifest.toml", wrds_id = NULL) {
    check_flag(dry_run, "dry_run")
    plan <- chapter_plan(chapter, manifest, data_dir)
    if (!length(plan$tables)) return(no_wrds_tables())
    result <- dplyr::bind_rows(lapply(plan$groups, function(group) {
        db2pq::wrds_fetch_pq(group$tables, data_dir = plan$root, dry_run = dry_run,
                             wrds_id = wrds_id, col_types = group$col_types)
    }))
    report_unreadable(result)
    result
}

#' @rdname check_data
#' @export
update_data <- function(chapter = NULL, archive = FALSE, dry_run = FALSE,
                        data_dir = Sys.getenv("DATA_DIR"), manifest = "data_manifest.toml",
                        wrds_id = NULL) {
    check_flag(archive, "archive")
    check_flag(dry_run, "dry_run")
    plan <- chapter_plan(chapter, manifest, data_dir)
    if (!length(plan$tables)) return(no_wrds_tables())
    files <- chapter_files(plan)
    eligible <- files$status != "unreadable"
    if (dry_run) {
        files$status[eligible] <- "planned"
        return(files)
    }
    for (group in plan$groups) {
        for (i in which(eligible & plan$tables %in% group$tables)) {
            db2pq::wrds_update_pq(files$table[i], files$schema[i], data_dir = plan$root,
                                  archive = archive, wrds_id = wrds_id,
                                  col_types = group$col_types)
        }
    }
    # wrds_update_pq() returns the same path for a skip and a replacement.
    # Recheck the actual files instead of inferring a transfer from the path.
    chapter_files(plan, report = FALSE)
}

check_flag <- function(value, name) {
    if (!is.logical(value) || length(value) != 1L || is.na(value)) {
        stop("`", name, "` must be TRUE or FALSE.", call. = FALSE)
    }
}

no_wrds_tables <- function() {
    message("No WRDS tables required.")
    tibble::tibble(schema = character(), table = character(),
                   status = character(), path = character())
}

chapter_files <- function(plan, report = TRUE) {
    files <- db2pq::pq_check(plan$tables, data_dir = plan$root)
    if (report) report_unreadable(files)
    files[c("schema", "table", "status", "path")]
}

report_unreadable <- function(files) {
    bad <- files$status == "unreadable"
    if (any(bad)) {
        message("Unreadable files left unchanged: ",
                paste(paste(files$schema[bad], files$table[bad], sep = "."), collapse = ", "))
    }
}

chapter_plan <- function(chapter, manifest, data_dir) {
    groups <- chapter_groups(chapter, manifest)
    tables <- unlist(lapply(groups, `[[`, "tables"), use.names = FALSE)
    if (!length(tables)) return(list(tables = character()))
    if (!requireNamespace("db2pq", quietly = TRUE) ||
        utils::packageVersion("db2pq") < "0.0.4.9000") {
        stop("Install db2pq 0.0.4.9000 or later from iangow/db2pqr for WRDS tables.",
             call. = FALSE)
    }
    if (!is.character(data_dir) || length(data_dir) != 1L || is.na(data_dir) ||
        !nzchar(trimws(data_dir))) {
        stop("Set DATA_DIR or supply a nonempty `data_dir` for these WRDS tables.",
             call. = FALSE)
    }
    root <- db2pq::pq_data_dir_info(data_dir)$data_dir
    if (file.exists(root) && !dir.exists(root)) {
        stop("The data directory points to a file.", call. = FALSE)
    }
    list(groups = groups, tables = tables, root = root)
}
