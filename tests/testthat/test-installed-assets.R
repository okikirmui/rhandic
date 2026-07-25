test_that("the installed package exposes its bundled HanDic snapshot", {
  dicdir <- handic_dicdir()
  required <- c("char.bin", "dicrc", "matrix.bin", "sys.dic", "unk.dic")

  expect_true(dir.exists(dicdir))
  expect_true(all(file.exists(file.path(dicdir, required))))
  expect_true(file.exists(file.path(dicdir, "METADATA")))
  expect_true(file.exists(file.path(dicdir, "SHA256SUMS")))
  expect_true(file.exists(file.path(dicdir, "LICENSE.handic")))
  expect_identical(handic_version(), "v20260503")
})

test_that("an explicit dictionary takes precedence over the bundle", {
  bundled <- handic_dicdir()
  external <- tempfile("external HanDic with spaces ")
  dir.create(external)
  on.exit(unlink(external, recursive = TRUE, force = TRUE), add = TRUE)

  files <- list.files(bundled, full.names = TRUE)
  expect_true(all(file.copy(files, external)))
  expect_identical(
    handic_dicdir(external),
    normalizePath(external, winslash = "/", mustWork = TRUE)
  )
})

test_that("an invalid explicit dictionary does not silently use the bundle", {
  invalid <- tempfile("invalid-handic-")
  dir.create(invalid)
  on.exit(unlink(invalid, recursive = TRUE, force = TRUE), add = TRUE)

  expect_error(handic_dicdir(invalid), "missing required files")
})

test_that("missing dictionary version information is explicit", {
  external <- tempfile("unversioned-handic-")
  dir.create(external)
  on.exit(unlink(external, recursive = TRUE, force = TRUE), add = TRUE)
  required <- c("char.bin", "dicrc", "matrix.bin", "sys.dic", "unk.dic")
  expect_true(all(file.create(file.path(external, required))))

  expect_error(handic_version(external), "version information is missing")
})

test_that("configured invalid MeCab paths are diagnosed", {
  expect_error(
    mecab_executable(file.path(tempdir(), "missing-mecab")),
    "missing or not executable"
  )
})

test_that("an executable path containing spaces is accepted", {
  skip_on_os("windows")
  source <- Sys.which("mecab")
  if (!nzchar(source)) {
    source <- Sys.which("true")
  }
  if (!nzchar(source)) {
    skip("No executable is available for the path resolver test.")
  }

  directory <- tempfile("MeCab executable directory ")
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE, force = TRUE), add = TRUE)
  target <- file.path(directory, "mecab test")
  expect_true(file.copy(source, target))
  Sys.chmod(target, mode = "0755")

  expect_identical(
    mecab_executable(target),
    normalizePath(target, winslash = "/", mustWork = TRUE)
  )
})

test_that("non-executable files are rejected on Unix", {
  skip_on_os("windows")
  target <- tempfile("non-executable-mecab-")
  writeLines("not executable", target)
  on.exit(unlink(target, force = TRUE), add = TRUE)
  Sys.chmod(target, mode = "0644")

  expect_error(mecab_executable(target), "not executable")
})

test_that("setup diagnostics are structured and programmatically useful", {
  result <- handic_check()

  expect_s3_class(result, "rmecabhandic_check")
  expect_named(
    result,
    c(
      "ok", "r_version", "os", "mecab", "mecab_version", "dicdir",
      "dictionary_version", "required_files", "utf8", "parse", "messages"
    )
  )
  expect_identical(result$dictionary_version, "v20260503")
  expect_true(all(result$required_files))
  expect_type(result$ok, "logical")
  expect_invisible(print(result))
})
