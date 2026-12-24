test_that("file and directory validators reject invalid paths and types", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "sample.txt")
  writeLines("text", file, useBytes = TRUE)

  expect_error(rhandic:::.validate_text_file(character()), "`file`")
  expect_error(rhandic:::.validate_text_file(c(file, file)), "`file`")
  expect_error(rhandic:::.validate_text_file(NA_character_), "`file`")
  expect_error(rhandic:::.validate_text_file(""), "`file`")
  expect_error(rhandic:::.validate_text_file(root), "regular file")
  expect_error(
    rhandic:::.validate_text_file(file.path(root, "missing.txt")),
    "does not exist"
  )

  expect_error(rhandic:::.validate_text_directory(character()), "`path`")
  expect_error(rhandic:::.validate_text_directory(file), "directory")
  expect_error(
    rhandic:::.validate_text_directory(file.path(root, "missing")),
    "does not exist"
  )
})

test_that("text reader handles LF, CRLF, BOM, empty lines, and empty files", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  lf <- file.path(root, "LF 파일.txt")
  crlf <- file.path(root, "CRLF.txt")
  bom <- file.path(root, "BOM.txt")
  empty <- file.path(root, "empty.txt")
  writeBin(charToRaw("첫째\n\n둘째\n"), lf)
  writeBin(charToRaw("첫째\r\n\r\n둘째\r\n"), crlf)
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw("공기 진짜")), bom)
  file.create(empty)

  expect_identical(
    rhandic:::.read_text_file(lf),
    "첫째\n\n둘째"
  )
  expect_identical(
    rhandic:::.read_text_file(crlf),
    "첫째\n\n둘째"
  )
  expect_identical(rhandic:::.read_text_file(bom), "공기 진짜")
  expect_false(startsWith(rhandic:::.read_text_file(bom), "\ufeff"))
  expect_identical(rhandic:::.read_text_file(empty), "")
})

test_that("encoding, pattern, and recursive inputs are validated", {
  expect_error(
    rhandic:::.validate_text_encoding("not-a-real-encoding"),
    "encoding"
  )
  expect_error(rhandic:::.validate_text_encoding(c("UTF-8", "latin1")))
  expect_error(rhandic:::.validate_text_pattern("["), "Invalid")
  expect_error(rhandic:::.validate_text_pattern(character()), "`pattern`")
  expect_error(rhandic:::.validate_recursive(NA), "`recursive`")
  expect_error(rhandic:::.validate_recursive(1), "`recursive`")
})

test_that("file listing is stable, case-insensitive, and excludes hidden files", {
  root <- .phase5c_tempdir("공백 경로 ")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  dir.create(file.path(root, "하위"))
  writeLines("a", file.path(root, "b.TXT"))
  writeLines("a", file.path(root, "a.txt"))
  writeLines("a", file.path(root, ".hidden.txt"))
  writeLines("a", file.path(root, "skip.csv"))
  writeLines("a", file.path(root, "하위", "a.txt"))

  flat <- rhandic:::.list_text_files(root)
  recursive <- rhandic:::.list_text_files(root, recursive = TRUE)

  expect_identical(names(flat), c("a.txt", "b.TXT"))
  expect_identical(
    names(recursive),
    c("a.txt", "b.TXT", "하위/a.txt")
  )
  expect_true(all(file.exists(unname(flat))))
})

test_that("directory reader returns a named document vector", {
  root <- .phase5c_tempdir("日本語 directory ")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines("공기", file.path(root, "가.txt"), useBytes = TRUE)
  file.create(file.path(root, "빈.TXT"))

  result <- rhandic:::.read_text_directory(root)
  expect_identical(names(result), c("가.txt", "빈.TXT"))
  expect_identical(unname(result), c("공기", ""))
})

test_that("relative, absolute, long, and Windows-style paths use R file APIs", {
  root <- .phase5c_tempdir("path handling ")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  nested <- root
  for (index in seq_len(4L)) {
    nested <- file.path(nested, paste0("long directory ", index, " ", strrep("x", 25L)))
  }
  dir.create(nested, recursive = TRUE)
  file <- file.path(nested, "한국어 long filename.txt")
  writeLines("공기", file, useBytes = TRUE)

  expect_identical(rhandic:::.read_text_file(file), "공기")

  old <- setwd(nested)
  relative_result <- tryCatch(
    rhandic:::.read_text_file("한국어 long filename.txt"),
    finally = setwd(old)
  )
  expect_identical(relative_result, "공기")

  if (.Platform$OS.type == "windows") {
    windows_path <- chartr("/", "\\", normalizePath(file, winslash = "/"))
    expect_identical(rhandic:::.read_text_file(windows_path), "공기")
  }
})

test_that("no matching files and unreadable paths are reported", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines("x", file.path(root, "only.csv"))
  expect_error(
    rhandic:::.list_text_files(root),
    "No text files matched"
  )

  if (.Platform$OS.type != "windows") {
    locked <- file.path(root, "locked.txt")
    writeLines("x", locked)
    Sys.chmod(locked, mode = "0000")
    if (file.access(locked, 4L) != 0L) {
      expect_error(
        rhandic:::.validate_text_file(locked),
        "not readable"
      )
    }
    Sys.chmod(locked, mode = "0600")

    locked_directory <- file.path(root, "locked directory")
    dir.create(locked_directory)
    Sys.chmod(locked_directory, mode = "0000")
    if (file.access(locked_directory, 4L) != 0L) {
      expect_error(
        rhandic:::.validate_text_directory(locked_directory),
        "not readable"
      )
    }
    Sys.chmod(locked_directory, mode = "0700")
  }
})

test_that("invalid UTF-8 files are rejected", {
  path <- tempfile(fileext = ".txt")
  on.exit(unlink(path), add = TRUE)

  writeBin(
    c(
      charToRaw("valid text\n"),
      as.raw(0xff)
    ),
    path
  )

  expect_error(
    rhandic:::.read_text_file(path),
    "Invalid UTF-8"
  )
})

test_that("embedded NUL characters are rejected", {
  path <- tempfile(fileext = ".txt")
  on.exit(unlink(path), add = TRUE)

  writeBin(
    c(
      charToRaw("abc"),
      as.raw(0),
      charToRaw("def")
    ),
    path
  )

  expect_error(
    rhandic:::.read_text_file(path),
    "Embedded NUL"
  )
})

test_that("CP949 text is converted to UTF-8", {
  path <- tempfile(fileext = ".txt")
  on.exit(unlink(path), add = TRUE)

  bytes <- tryCatch(
    iconv(
      "한국어",
      from = "UTF-8",
      to = "CP949",
      toRaw = TRUE
    )[[1L]],
    error = function(error) NULL
  )

  if (is.null(bytes)) {
    skip("CP949 is not supported on this platform.")
  }

  writeBin(bytes, path)

  expect_identical(
    rhandic:::.read_text_file(
      path,
      encoding = "CP949"
    ),
    "한국어"
  )
})

test_that("a file without a final newline is accepted", {
  path <- tempfile(fileext = ".txt")
  on.exit(unlink(path), add = TRUE)

  writeBin(
    charToRaw("한국어"),
    path
  )

  expect_identical(
    rhandic:::.read_text_file(path),
    "한국어"
  )
})
