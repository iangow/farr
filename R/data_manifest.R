# Read the project's current manifest on each call. Empty TOML arrays are
# returned as NULL by RcppTOML, so check chapter names before looking up values.
chapter_groups <- function(chapter, manifest) {
    if (!is.character(manifest) || length(manifest) != 1L || is.na(manifest) ||
        !file.exists(manifest) || dir.exists(manifest)) {
        stop("Open the project containing data_manifest.toml or supply its path in `manifest`.",
             call. = FALSE)
    }
    if (!requireNamespace("RcppTOML", quietly = TRUE)) {
        stop('Run install.packages("RcppTOML") to read the chapter manifest.', call. = FALSE)
    }
    data <- tryCatch(RcppTOML::parseTOML(manifest), error = function(e) {
        stop("Cannot parse ", manifest, ": ", conditionMessage(e), call. = FALSE)
    })
    chapters <- data[["chapters"]]
    helpers <- data[["helpers"]]
    if (!is.list(chapters) || !length(names(chapters)) || any(!nzchar(names(chapters)))) {
        stop("The manifest needs a [chapters] section with named chapters.", call. = FALSE)
    }
    if (!is.null(helpers) && (!is.list(helpers) || is.null(names(helpers)) ||
                             !all(names(helpers) %in% names(chapters)))) {
        stop("Each [helpers] entry must name a chapter in [chapters].", call. = FALSE)
    }
    if (is.null(chapter)) {
        chapter <- names(chapters)
    } else {
        if (!is.character(chapter) || !length(chapter) || anyNA(chapter)) {
            stop("Supply one or more chapter names.", call. = FALSE)
        }
        chapter <- sub("(-pq)?[.]qmd$", "", chapter)
        unknown <- setdiff(chapter, names(chapters))
        if (length(unknown)) {
            stop("Unknown chapter: ", paste(unknown, collapse = ", "),
                 ". Use a name from [chapters].", call. = FALSE)
        }
    }

    for (tables in c(chapters, helpers)) {
        if (!is.null(tables)) check_table_names(tables)
    }
    wanted <- unique(unlist(c(chapters[chapter], helpers[chapter]), use.names = FALSE))
    groups <- list()
    defined <- character()
    for (group in data[["wrds"]]) {
        if (!is.list(group) || !all(names(group) %in% c("tables", "options"))) {
            stop("Use only tables and options in each [[wrds]] group.", call. = FALSE)
        }
        tables <- group[["tables"]]
        check_table_names(tables)
        if (anyDuplicated(tables) || any(tables %in% defined)) {
            stop("Define each WRDS table in only one download group.", call. = FALSE)
        }
        defined <- c(defined, tables)
        types <- manifest_col_types(tables, group[["options"]])
        selected <- tables[tables %in% wanted]
        if (length(selected)) {
            groups[[length(groups) + 1L]] <- list(tables = selected, col_types = types)
        }
    }
    missing <- setdiff(wanted, defined)
    if (length(missing)) {
        stop("No [[wrds]] download defined for ", paste(missing, collapse = ", "), ".",
             call. = FALSE)
    }
    groups
}

check_table_names <- function(tables) {
    if (!is.character(tables) || !length(tables) ||
        any(!grepl("^[A-Za-z_][A-Za-z0-9_]*[.][A-Za-z_][A-Za-z0-9_]*$", tables))) {
        stop("Use schema.table names in the WRDS manifest.", call. = FALSE)
    }
}

# Translate the Python manifest's column declarations into an R named list.
# Never pass arbitrary options from a project to a downloader.
manifest_col_types <- function(tables, options) {
    if (is.null(options)) return(NULL)
    if (length(tables) != 1L || !is.character(options) || length(options) %% 2L ||
        any(options[seq(1L, length(options), 2L)] != "--col-type")) {
        stop("Only --col-type column=type pairs on a single table are supported.",
             call. = FALSE)
    }
    pairs <- options[seq(2L, length(options), 2L)]
    if (any(!grepl("^[A-Za-z_][A-Za-z0-9_]*=[A-Za-z][A-Za-z0-9_]*$", pairs))) {
        stop("Expected --col-type column=type.", call. = FALSE)
    }
    columns <- sub("=.*", "", pairs)
    if (anyDuplicated(columns)) stop("Duplicate column type override.", call. = FALSE)
    stats::setNames(as.list(sub(".*=", "", pairs)), columns)
}
