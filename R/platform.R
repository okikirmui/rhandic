# Platform-specific process and path helpers.

.is_windows <- function() {
  identical(.Platform$OS.type, "windows")
}

.normalize_existing_path <- function(path) {
  normalizePath(
    path,
    winslash = "/",
    mustWork = TRUE
  )
}

.quote_process_arg <- function(arg) {
  type <- if (.is_windows()) "cmd" else "sh"
  shQuote(enc2utf8(arg), type = type)
}

.new_empty_mecabrc <- function() {
  path <- tempfile(pattern = "rmecabhandic-", fileext = ".mecabrc")
  if (!file.create(path)) {
    stop("Could not create a temporary empty MeCab configuration.", call. = FALSE)
  }
  .normalize_existing_path(path)
}

.write_utf8_input <- function(text) {
  path <- tempfile(pattern = "rmecabhandic-input-", fileext = ".txt")
  con <- file(path, open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(enc2utf8(text)), con)
  .normalize_existing_path(path)
}

.new_output_path <- function(kind) {
  path <- tempfile(pattern = paste0("rmecabhandic-", kind, "-"), fileext = ".txt")
  if (!file.create(path)) {
    stop("Could not create a temporary MeCab output file.", call. = FALSE)
  }
  .normalize_existing_path(path)
}

.read_utf8_file <- function(path) {
  size <- file.info(path)$size
  if (is.na(size) || size == 0) {
    return("")
  }

  con <- file(path, open = "rb")
  on.exit(close(con), add = TRUE)
  value <- rawToChar(readBin(con, what = "raw", n = size))
  Encoding(value) <- "UTF-8"
  value
}
