.handic_required_dictionary_files <- c(
  "char.bin",
  "dicrc",
  "matrix.bin",
  "sys.dic",
  "unk.dic"
)

.first_nonempty <- function(values) {
  values <- values[
    !vapply(values, is.null, logical(1)) &
      !is.na(values) &
      nzchar(values)
  ]
  if (length(values) == 0) NULL else values[[1]]
}

.validate_scalar_path <- function(path, name) {
  if (!is.character(path) || length(path) != 1 || is.na(path) || !nzchar(path)) {
    stop(name, " must be a non-empty character scalar.", call. = FALSE)
  }
}

.is_handic_dictionary <- function(path) {
  dir.exists(path) && all(file.exists(
    file.path(path, .handic_required_dictionary_files)
  ))
}

.development_dictionary_path <- function() {
  candidate <- file.path("inst", "dic", "handic")
  description <- "DESCRIPTION"
  if (!file.exists(description) || !dir.exists(candidate)) {
    return("")
  }
  package_line <- readLines(description, warn = FALSE, encoding = "UTF-8")
  if (!any(grepl("^Package:[[:space:]]+rmecabhandic$", package_line))) {
    return("")
  }
  candidate
}

.external_dictionary_candidates <- function() {
  if (.is_windows()) {
    return(c(
      "C:/Program Files/MeCab/dic/handic",
      "C:/Program Files (x86)/MeCab/dic/handic",
      "C:/MeCab/dic/handic"
    ))
  }
  c(
    "/opt/homebrew/lib/mecab/dic/handic",
    "/usr/local/lib/mecab/dic/handic",
    "/usr/lib/mecab/dic/handic",
    "/usr/lib/x86_64-linux-gnu/mecab/dic/handic"
  )
}

.first_valid_dictionary <- function(paths) {
  paths <- unique(paths[nzchar(paths)])
  found <- paths[vapply(paths, .is_handic_dictionary, logical(1))]
  if (length(found) == 0L) "" else found[[1L]]
}

#' Locate and validate a HanDic dictionary
#'
#' The explicit `path` takes priority, followed by the
#' `rmecabhandic.dicdir` option, the `RMECABHANDIC_DICDIR` environment variable,
#' and a dictionary installed under `dic/handic` in this package.
#'
#' @param path Optional path to a HanDic binary dictionary directory.
#' @return A normalized absolute dictionary path.
#' @export
handic_dictionary_path <- function(path = NULL) {
  bundled <- system.file("dic", "handic", package = "rmecabhandic")
  external <- .first_valid_dictionary(.external_dictionary_candidates())
  candidate <- .first_nonempty(list(
    path,
    getOption("rmecabhandic.dicdir"),
    Sys.getenv("RMECABHANDIC_DICDIR", unset = ""),
    bundled,
    .development_dictionary_path(),
    external
  ))

  if (is.null(candidate)) {
    stop(
      paste(
        "HanDic dictionary not found.",
        "Set it with `handic_dictionary_path(path)`,",
        "`options(\"rmecabhandic.dicdir\"=...)`, or `RMECABHANDIC_DICDIR`.",
        "The installed package normally includes HanDic under dic/handic."
      ),
      call. = FALSE
    )
  }

  .validate_scalar_path(candidate, "HanDic dictionary path")
  candidate <- path.expand(enc2utf8(candidate))
  if (!dir.exists(candidate)) {
    stop("HanDic dictionary directory does not exist: ", candidate, call. = FALSE)
  }

  missing <- .handic_required_dictionary_files[
    !file.exists(file.path(candidate, .handic_required_dictionary_files))
  ]
  if (length(missing) > 0) {
    stop(
      "HanDic dictionary is missing required files: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }

  .normalize_existing_path(candidate)
}

#' Return the active HanDic dictionary directory
#'
#' This is the R equivalent of handic-py's `DICDIR`. It follows the same
#' dictionary precedence used by all analysis APIs.
#'
#' @param path Optional explicit HanDic dictionary directory.
#' @return A normalized absolute path to a validated dictionary.
#' @rdname handic_info
#' @export
handic_dicdir <- function(path = NULL) {
  handic_dictionary_path(path)
}

.read_dictionary_metadata <- function(dicdir) {
  metadata_path <- file.path(dicdir, "METADATA")
  if (!file.exists(metadata_path)) {
    return(character())
  }
  lines <- readLines(metadata_path, warn = FALSE, encoding = "UTF-8")
  matched <- regexec("^([^:]+):[[:space:]]*(.*)$", lines)
  values <- regmatches(lines, matched)
  values <- values[lengths(values) == 3L]
  if (length(values) == 0L) {
    return(character())
  }
  result <- vapply(values, `[[`, character(1), 3L)
  names(result) <- vapply(values, `[[`, character(1), 2L)
  result
}

#' Return the active HanDic dictionary version
#'
#' Reads `version`, `VERSION`, or the bundled dictionary metadata, in that
#' order. An error is raised if the selected external dictionary has no
#' version information.
#'
#' @param dicdir Optional explicit HanDic dictionary directory.
#' @return A non-empty character scalar.
#' @rdname handic_info
#' @export
handic_version <- function(dicdir = NULL) {
  dictionary <- handic_dicdir(dicdir)
  version_files <- file.path(dictionary, c("version", "VERSION"))
  existing <- version_files[file.exists(version_files)]
  for (path in existing) {
    value <- trimws(paste(readLines(
      path,
      warn = FALSE,
      encoding = "UTF-8"
    ), collapse = ""))
    if (nzchar(value)) {
      return(value)
    }
  }

  metadata <- .read_dictionary_metadata(dictionary)
  if ("Version" %in% names(metadata) && nzchar(metadata[["Version"]])) {
    return(unname(metadata[["Version"]]))
  }
  stop(
    "HanDic version information is missing from: ",
    dictionary,
    call. = FALSE
  )
}

.mecab_platform_candidates <- function() {
  if (.is_windows()) {
    return(c(
      "C:/Program Files/MeCab/bin/mecab.exe",
      "C:/Program Files (x86)/MeCab/bin/mecab.exe",
      "C:/MeCab/bin/mecab.exe"
    ))
  }
  c(
    "/opt/homebrew/bin/mecab",
    "/usr/local/bin/mecab",
    "/usr/bin/mecab"
  )
}

.resolve_executable_candidate <- function(candidate) {
  if (is.null(candidate) || !length(candidate) || is.na(candidate) ||
      !nzchar(candidate)) {
    return("")
  }
  resolved <- unname(Sys.which(candidate))
  if (!nzchar(resolved) && file.exists(candidate)) {
    resolved <- candidate
  }
  if (!nzchar(resolved) || !file.exists(resolved)) {
    return("")
  }
  if (!.is_windows() && file.access(resolved, mode = 1L) != 0L) {
    return("")
  }
  .normalize_existing_path(resolved)
}

.mecab_installation_hint <- function() {
  if (.is_windows()) {
    return(paste(
      "On Windows, install a 64-bit UTF-8 MeCab build and add its bin",
      "directory to PATH, or set RMECABHANDIC_MECAB."
    ))
  }
  if (identical(Sys.info()[["sysname"]], "Darwin")) {
    return(paste(
      "On macOS, install MeCab with Homebrew and ensure /opt/homebrew/bin",
      "or /usr/local/bin is on PATH."
    ))
  }
  paste(
    "On Linux, install MeCab with the distribution package manager and",
    "ensure mecab is on PATH."
  )
}

#' Locate the MeCab command-line executable
#'
#' The explicit `path` takes priority, followed by the `rmecabhandic.mecab`
#' option, the `RMECABHANDIC_MECAB` environment variable, and `PATH`.
#'
#' @param path Optional path or command name for MeCab.
#' @return A normalized executable path.
#' @export
mecab_executable <- function(path = NULL) {
  configured <- .first_nonempty(list(
    path,
    getOption("rmecabhandic.mecab"),
    Sys.getenv("RMECABHANDIC_MECAB", unset = "")
  ))
  if (!is.null(configured)) {
    .validate_scalar_path(configured, "MeCab executable")
    resolved <- .resolve_executable_candidate(configured)
    if (nzchar(resolved)) {
      return(resolved)
    }
    stop(
      "Configured MeCab executable is missing or not executable: ",
      configured,
      ". Set `mecab`, `options(\"rmecabhandic.mecab\"=...)`, or ",
      "`RMECABHANDIC_MECAB` to a valid UTF-8 MeCab CLI.",
      call. = FALSE
    )
  }

  checked <- c(
    unname(Sys.which("mecab")),
    .mecab_platform_candidates()
  )
  for (candidate in checked) {
    resolved <- .resolve_executable_candidate(candidate)
    if (nzchar(resolved)) {
      return(resolved)
    }
  }
  stop(
    paste(
      "MeCab executable was not found.",
      "Checked PATH and:",
      paste(.mecab_platform_candidates(), collapse = ", "),
      "Specify it with the `mecab` function argument,",
      "`options(\"rmecabhandic.mecab\"=...)`, or `RMECABHANDIC_MECAB`.",
      .mecab_installation_hint()
    ),
    call. = FALSE
  )
}
