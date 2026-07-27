test_that("ko_dfm_dir creates one ordered document per text file", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)
  root <- .phase5c_tempdir("dfm 경로 ")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  writeLines("얼굴이 좋아 보여요.", file.path(root, "b.TXT"), useBytes = TRUE)
  writeLines("공기 진짜 좋다.", file.path(root, "a.txt"), useBytes = TRUE)
  writeLines("ignored", file.path(root, "c.csv"), useBytes = TRUE)
  file.create(file.path(root, "empty.txt"))

  result <- ko_dfm_dir(root)
  expected_texts <- c(
    "a.txt" = "공기 진짜 좋다.",
    "b.TXT" = "얼굴이 좋아 보여요.",
    "empty.txt" = ""
  )
  expected <- ko_dfm(expected_texts)

  expect_s4_class(result, "dfm")
  expect_identical(quanteda::docnames(result), names(expected_texts))
  expect_identical(result, expected)
  expect_identical(sum(result["empty.txt", ]), 0)
})

test_that("ko_dfm_dir supports surface mode and POS filtering", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines("공기 진짜 좋다.", file.path(root, "one.txt"), useBytes = TRUE)

  surface <- ko_dfm_dir(root, mode = "surface")
  nouns <- ko_dfm_dir(root, pos_keep = c("NNG", "NNP"))

  expect_true("좋" %in% quanteda::featnames(surface))
  expect_true(all(quanteda::featnames(nouns) %in% "공기06"))
})

test_that("recursive document IDs are relative paths and remain unique", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  dir.create(file.path(root, "year1"))
  dir.create(file.path(root, "year2"))
  writeLines("공기.", file.path(root, "year1", "same.txt"), useBytes = TRUE)
  writeLines("얼굴.", file.path(root, "year2", "same.txt"), useBytes = TRUE)

  expect_error(ko_dfm_dir(root, recursive = FALSE), "No text files")
  result <- ko_dfm_dir(root, recursive = TRUE)
  expect_identical(
    quanteda::docnames(result),
    c("year1/same.txt", "year2/same.txt")
  )
})

test_that("ko_dfm_dir handles BOM and CRLF without changing documents", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "bom.txt")
  writeBin(
    c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw("공기.\r\n얼굴.")),
    file
  )

  result <- ko_dfm_dir(root)
  expect_identical(quanteda::docnames(result), "bom.txt")
  expect_true(all(c("공기06", "얼굴01") %in% quanteda::featnames(result)))
  expect_false(any(startsWith(quanteda::featnames(result), "\ufeff")))
})

test_that("ko_dfm_dir validates paths, patterns, and recursive values", {
  testthat::skip_if_not_installed("quanteda")
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "sample.txt")
  writeLines("공기", file, useBytes = TRUE)

  expect_error(ko_dfm_dir(file.path(root, "missing")), "does not exist")
  expect_error(ko_dfm_dir(file), "directory")
  expect_error(ko_dfm_dir(root, pattern = "["), "Invalid")
  expect_error(ko_dfm_dir(root, recursive = NA), "`recursive`")
  expect_error(ko_dfm_dir(root, mode = "lemma"), "one of")
  expect_error(ko_dfm_dir(root, pos_keep = 1), "`pos_keep`")
})

test_that("ko_dfm_dir delegates quanteda requirement to ko_dfm", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines("공기", file.path(root, "sample.txt"), useBytes = TRUE)

  testthat::local_mocked_bindings(
    .require_quanteda = function(...) {
      stop("Package 'quanteda' is required for ko_dfm().", call. = FALSE)
    },
    .package = "rmecabhandic"
  )
  expect_error(ko_dfm_dir(root), "quanteda")
})
