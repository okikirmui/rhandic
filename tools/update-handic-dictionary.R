#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 4L) {
  stop(
    paste(
      "Usage: Rscript tools/update-handic-dictionary.R",
      "SOURCE_DICDIR VERSION SNAPSHOT_COMMIT LICENSE_FILE"
    ),
    call. = FALSE
  )
}

source_dir <- normalizePath(args[[1L]], mustWork = TRUE, winslash = "/")
version <- args[[2L]]
snapshot_commit <- args[[3L]]
license_file <- normalizePath(args[[4L]], mustWork = TRUE, winslash = "/")
target_dir <- file.path("inst", "dic", "handic")
required <- c("char.bin", "dicrc", "matrix.bin", "sys.dic", "unk.dic")

missing <- required[!file.exists(file.path(source_dir, required))]
if (length(missing)) {
  stop("Source dictionary is missing: ", paste(missing, collapse = ", "))
}
if (!dir.exists(target_dir)) {
  dir.create(target_dir, recursive = TRUE)
}

copied <- file.copy(
  file.path(source_dir, required),
  target_dir,
  overwrite = TRUE,
  copy.mode = TRUE
)
if (!all(copied)) {
  stop("Failed to copy one or more dictionary files.")
}
writeLines(version, file.path(target_dir, "version"), useBytes = TRUE)
if (!file.copy(
  license_file,
  file.path(target_dir, "LICENSE.handic"),
  overwrite = TRUE
)) {
  stop("Failed to copy the HanDic license.")
}

sha256 <- function(path) {
  if (.Platform$OS.type == "windows") {
    output <- system2(
      "certutil",
      c("-hashfile", shQuote(path, type = "cmd"), "SHA256"),
      stdout = TRUE,
      stderr = TRUE
    )
    candidates <- trimws(output)
    candidates <- candidates[grepl("^[0-9A-Fa-f]{64}$", candidates)]
  } else {
    executable <- Sys.which("sha256sum")
    if (!nzchar(executable)) {
      stop("sha256sum is required to update dictionary checksums.")
    }
    output <- system2(
      executable,
      shQuote(path),
      stdout = TRUE,
      stderr = TRUE
    )
    candidates <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][1L]
  }
  if (length(candidates) != 1L) {
    stop("Could not calculate SHA-256 for: ", path)
  }
  tolower(candidates[[1L]])
}

checksum_files <- c(required, "version")
checksums <- vapply(
  file.path(target_dir, checksum_files),
  sha256,
  character(1)
)
writeLines(
  paste(checksums, checksum_files),
  file.path(target_dir, "SHA256SUMS"),
  useBytes = TRUE
)

metadata <- c(
  "Dictionary: HanDic",
  paste0("Version: ", version),
  "Source-Repository: https://github.com/okikirmui/handic",
  "Snapshot-Repository: https://github.com/okikirmui/handic-py",
  paste0("Snapshot-Commit: ", snapshot_commit),
  paste0("Metadata-Created: ", format(Sys.Date(), "%Y-%m-%d")),
  "License: BSD-3-Clause",
  paste0("Files: ", paste(required, collapse = ", "))
)
writeLines(metadata, file.path(target_dir, "METADATA"), useBytes = TRUE)

cat("Updated HanDic snapshot:\n")
cat("  target:", normalizePath(target_dir, winslash = "/"), "\n")
cat("  version:", version, "\n")
cat("  snapshot commit:", snapshot_commit, "\n")
cat("  files:", paste(required, collapse = ", "), "\n")
