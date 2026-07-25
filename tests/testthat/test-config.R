test_that("HanDic dictionary paths with spaces are accepted", {
  root <- tempfile("rmecabhandic dictionary ")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)

  required <- c("char.bin", "dicrc", "matrix.bin", "sys.dic", "unk.dic")
  expect_true(all(file.create(file.path(root, required))))

  resolved <- handic_dictionary_path(root)
  expect_true(dir.exists(resolved))
  expect_false(grepl("\\\\", resolved))
  expect_match(resolved, "rmecabhandic dictionary", fixed = TRUE)
})

test_that("dictionary lookup supports option-based specification", {
  root <- tempfile("rmecabhandic-option-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)

  required <- c("char.bin", "dicrc", "matrix.bin", "sys.dic", "unk.dic")
  expect_true(all(file.create(file.path(root, required))))

  old <- options("rmecabhandic.dicdir" = root)
  on.exit(options(old), add = TRUE)
  expect_identical(handic_dictionary_path(), normalizePath(root, winslash = "/"))
})

test_that("incomplete dictionaries are rejected", {
  root <- tempfile("rmecabhandic-incomplete-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)

  expect_error(
    handic_dictionary_path(root),
    "missing required files"
  )
})

test_that("MeCab is detected from an explicit executable or PATH", {
  executable <- Sys.which("mecab")
  if (!nzchar(executable)) {
    skip("MeCab is not installed.")
  }

  expect_true(file.exists(mecab_executable(executable)))
  expect_true(file.exists(mecab_executable()))
})

test_that("Windows-style paths are safely quoted as one process argument", {
  quoted <- rmecabhandic:::.quote_process_arg(
    "C:\\Program Files\\HanDic Dictionary"
  )
  expect_length(quoted, 1L)
  expect_match(quoted, "Program Files", fixed = TRUE)
  expect_true(
    startsWith(quoted, "'") || startsWith(quoted, "\"")
  )
})
