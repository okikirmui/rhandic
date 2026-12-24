#' Count tokens or POS tags in a text file
#'
#' Reads the complete file as one document and passes it to [ko_count()].
#' Lines are joined using LF line breaks; an empty file is treated as an empty document
#' and returns the same typed zero-row table as `ko_count("")`.
#'
#' @param file A length-one character path to a readable regular file.
#' @param mode Either `"base"` or `"surface"`; see [ko_count()].
#' @param by Count by `"token"`, `"pos"`, or `"token_pos"`.
#' @param pos_keep `NULL` or a character vector of Sejong Project POS tags.
#' @param encoding A length-one character encoding name used to read the file.
#'   The default is `"UTF-8"`; automatic encoding detection is not performed.
#' @return The same base data-frame structure and ordering as [ko_count()].
#' @examples
#' if (interactive()) {
#'   ko_freq_file(
#'     "sample.txt",
#'     by = "token_pos",
#'     pos_keep = c("NNG", "NNP")
#'   )
#' }
#' @export
ko_freq_file <- function(
  file,
  mode = c("base", "surface"),
  by = c("token", "pos", "token_pos"),
  pos_keep = NULL,
  encoding = "UTF-8"
) {
  text <- .read_text_file(file, encoding = encoding)
  ko_count(
    text,
    mode = mode,
    by = by,
    pos_keep = pos_keep
  )
}

#' Create a document-feature matrix from a directory
#'
#' Reads each matching file as one document and passes the resulting named
#' character vector to [ko_dfm()]. Files are ordered by their UTF-8 path using
#' stable radix ordering. Matching is case-insensitive, so the default pattern
#' includes both `.txt` and `.TXT`.
#'
#' Non-recursive document IDs are basenames. Recursive document IDs are paths
#' relative to `path`, with `/` separators on every operating system. Empty
#' files remain as zero-token rows. Package `quanteda` is required through
#' [ko_dfm()].
#'
#' @param path A length-one character path to a readable directory.
#' @param mode Either `"base"` or `"surface"`; see [ko_dfm()].
#' @param pos_keep `NULL` or a character vector of Sejong Project POS tags.
#' @param pattern A length-one regular expression matched case-insensitively
#'   against filenames. The default selects `.txt` files.
#' @param recursive A non-missing logical scalar. If `TRUE`, include matching
#'   files in subdirectories.
#' @param encoding A length-one character encoding name used for every file.
#'   Automatic encoding detection is not performed.
#' @return A `quanteda` dfm with one row per matching file.
#' @examples
#' if (interactive() && requireNamespace("quanteda", quietly = TRUE)) {
#'   ko_dfm_dir("texts", pos_keep = c("NNG", "NNP"))
#' }
#' @export
ko_dfm_dir <- function(
  path,
  mode = c("base", "surface"),
  pos_keep = NULL,
  pattern = "\\.txt$",
  recursive = FALSE,
  encoding = "UTF-8"
) {
  texts <- .read_text_directory(
    path,
    pattern = pattern,
    recursive = recursive,
    encoding = encoding
  )
  ko_dfm(texts, mode = mode, pos_keep = pos_keep)
}

.validate_scalar_character <- function(value, name) {
  if (
    !is.character(value) ||
      length(value) != 1L ||
      is.na(value) ||
      !nzchar(value)
  ) {
    stop(
      sprintf("`%s` must be a non-empty, non-NA character scalar.", name),
      call. = FALSE
    )
  }
  invisible(value)
}

.validate_text_encoding <- function(encoding) {
  .validate_scalar_character(encoding, "encoding")
  tryCatch(
    {
      iconv("", from = encoding, to = "UTF-8")
      invisible(encoding)
    },
    warning = function(warning) {
      stop(
        "Unsupported or invalid text encoding '", encoding, "': ",
        conditionMessage(warning),
        call. = FALSE
      )
    },
    error = function(error) {
      stop(
        "Unsupported or invalid text encoding '", encoding, "': ",
        conditionMessage(error),
        call. = FALSE
      )
    }
  )
}

.validate_text_file <- function(file) {
  .validate_scalar_character(file, "file")
  if (!file.exists(file)) {
    stop("Text file does not exist: ", file, call. = FALSE)
  }
  if (dir.exists(file)) {
    stop("`file` must refer to a regular file, not a directory: ", file,
      call. = FALSE
    )
  }
  if (file.access(file, mode = 4L) != 0L) {
    stop("Text file is not readable: ", file, call. = FALSE)
  }
  normalizePath(file, winslash = "/", mustWork = TRUE)
}

.validate_text_directory <- function(path) {
  .validate_scalar_character(path, "path")
  if (!file.exists(path)) {
    stop("Text directory does not exist: ", path, call. = FALSE)
  }
  if (!dir.exists(path)) {
    stop("`path` must refer to a directory, not a regular file: ", path,
      call. = FALSE
    )
  }
  if (file.access(path, mode = 4L) != 0L) {
    stop("Text directory is not readable: ", path, call. = FALSE)
  }
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

.validate_text_pattern <- function(pattern) {
  .validate_scalar_character(pattern, "pattern")
  tryCatch(
    {
      grepl(pattern, "", ignore.case = TRUE)
      invisible(pattern)
    },
    warning = function(warning) {
      stop(
        "Invalid file pattern '", pattern, "': ",
        conditionMessage(warning),
        call. = FALSE
      )
    },
    error = function(error) {
      stop(
        "Invalid file pattern '", pattern, "': ",
        conditionMessage(error),
        call. = FALSE
      )
    }
  )
}

.validate_recursive <- function(recursive) {
  if (!is.logical(recursive) || length(recursive) != 1L || is.na(recursive)) {
    stop("`recursive` must be a non-NA logical scalar.", call. = FALSE)
  }
  invisible(recursive)
}

# .read_text_file <- function(file, encoding = "UTF-8") {
#   path <- .validate_text_file(file)
#   .validate_text_encoding(encoding)

#   connection <- tryCatch(
#     base::file(path, open = "rt", encoding = encoding),
#     error = function(error) {
#       stop(
#         "Could not open text file '", path, "': ",
#         conditionMessage(error),
#         call. = FALSE
#       )
#     }
#   )
#   on.exit(close(connection), add = TRUE)
#   lines <- tryCatch(
#     readLines(connection, warn = FALSE),
#     error = function(error) {
#       stop(
#         "Could not read text file '", path, "' using encoding '",
#         encoding, "': ", conditionMessage(error),
#         call. = FALSE
#       )
#     }
#   )

#   if (length(lines) > 0L && startsWith(lines[[1L]], "\ufeff")) {
#     lines[[1L]] <- substring(lines[[1L]], 2L)
#   }
#   paste(lines, collapse = "\n")
# }
.read_text_file <- function(file, encoding = "UTF-8") {
  path <- .validate_text_file(file)
  .validate_text_encoding(encoding)

  size <- file.info(path)$size

  if (is.na(size)) {
    stop(
      "Could not determine file size: ",
      path,
      call. = FALSE
    )
  }

  if (size == 0) {
    return("")
  }

  if (size > .Machine$integer.max) {
    stop(
      "Text file is too large: ",
      path,
      call. = FALSE
    )
  }

  connection <- base::file(
    path,
    open = "rb"
  )

  on.exit(close(connection), add = TRUE)

  bytes <- readBin(
    connection,
    what = "raw",
    n = size
  )

  if (length(bytes) != size) {
    stop(
      "Incomplete file read: ",
      path,
      call. = FALSE
    )
  }

  encoding_key <- toupper(
    gsub("[-_]", "", encoding)
  )

  if (identical(encoding_key, "UTF8")) {
    converted <- bytes
  } else {
    converted <- tryCatch(
      iconv(
        list(bytes),
        from = encoding,
        to = "UTF-8",
        sub = NA,
        toRaw = TRUE
      )[[1L]],
      warning = function(warning) {
        stop(
          "Encoding conversion warning in '",
          path,
          "': ",
          conditionMessage(warning),
          call. = FALSE
        )
      },
      error = function(error) {
        stop(
          "Encoding conversion failed for '",
          path,
          "': ",
          conditionMessage(error),
          call. = FALSE
        )
      }
    )
  }

  if (is.null(converted)) {
    stop(
      "Encoding conversion failed for '",
      path,
      "' using encoding '",
      encoding,
      "'.",
      call. = FALSE
    )
  }

  if (any(converted == as.raw(0))) {
    stop(
      "Embedded NUL character in: ",
      path,
      call. = FALSE
    )
  }

  text <- rawToChar(converted)

  if (!validUTF8(text)) {
    stop(
      "Invalid UTF-8 text in: ",
      path,
      call. = FALSE
    )
  }

  Encoding(text) <- "UTF-8"

  # Remove a leading UTF-8 BOM.
  if (startsWith(text, "\ufeff")) {
    text <- substring(text, 2L)
  }

  # Normalize line endings.
  text <- gsub(
    "\r\n|\r",
    "\n",
    text
  )

  # Preserve the previous readLines() behavior.
  text <- sub(
    "\n\\z",
    "",
    text,
    perl = TRUE
  )

  text
}

.relative_document_ids <- function(files, root, recursive) {
  if (!recursive) {
    return(basename(files))
  }
  prefix <- paste0(sub("/+$", "", root), "/")
  ids <- ifelse(
    startsWith(files, prefix),
    substring(files, nchar(prefix) + 1L),
    basename(files)
  )
  chartr("\\", "/", ids)
}

.list_text_files <- function(
  path,
  pattern = "\\.txt$",
  recursive = FALSE
) {
  root <- .validate_text_directory(path)
  .validate_text_pattern(pattern)
  .validate_recursive(recursive)

  files <- list.files(
    root,
    pattern = pattern,
    all.files = FALSE,
    full.names = TRUE,
    recursive = recursive,
    ignore.case = TRUE,
    include.dirs = FALSE
  )
  if (length(files) > 0L) {
    info <- file.info(files)
    files <- files[!is.na(info$isdir) & !info$isdir]
    files <- normalizePath(files, winslash = "/", mustWork = TRUE)
  }
  if (length(files) == 0L) {
    stop(
      "No text files matched pattern '", pattern,
      "' in directory '", root, "'.",
      call. = FALSE
    )
  }

  ids <- .relative_document_ids(files, root, recursive)
  order_index <- order(enc2utf8(ids), method = "radix")
  stats::setNames(files[order_index], ids[order_index])
}

.read_text_directory <- function(
  path,
  pattern = "\\.txt$",
  recursive = FALSE,
  encoding = "UTF-8"
) {
  .validate_text_encoding(encoding)
  files <- .list_text_files(path, pattern = pattern, recursive = recursive)
  texts <- vapply(
    unname(files),
    .read_text_file,
    character(1),
    encoding = encoding,
    USE.NAMES = FALSE
  )
  stats::setNames(texts, names(files))
}
