test_that("ko_freq_file matches ko_count for all grouping modes", {
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)
  root <- .phase5c_tempdir("freq files ")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "한국어 자료.txt")
  writeBin(
    c(
      as.raw(c(0xef, 0xbb, 0xbf)),
      charToRaw("공기 진짜 좋다.\r\n공기.")
    ),
    file
  )
  text <- rmecabhandic:::.read_text_file(file)

  for (by in c("token", "pos", "token_pos")) {
    expect_identical(
      ko_freq_file(file, by = by),
      ko_count(text, by = by)
    )
  }
  expect_identical(
    ko_freq_file(file, mode = "surface", by = "token"),
    ko_count(text, mode = "surface", by = "token")
  )
  expect_identical(
    ko_freq_file(file, by = "token_pos", pos_keep = "NNG"),
    ko_count(text, by = "token_pos", pos_keep = "NNG")
  )
})

test_that("ko_freq_file treats an empty file as an empty document", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "empty.txt")
  file.create(file)

  expect_identical(
    ko_freq_file(file),
    data.frame(token = character(), n = integer())
  )
})

test_that("ko_freq_file reports file and encoding errors", {
  root <- .phase5c_tempdir()
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  file <- file.path(root, "sample.txt")
  writeLines("공기", file, useBytes = TRUE)

  expect_error(ko_freq_file(file.path(root, "missing.txt")), "does not exist")
  expect_error(ko_freq_file(root), "regular file")
  expect_error(ko_freq_file(c(file, file)), "`file`")
  expect_error(ko_freq_file(file, encoding = "bad-encoding"), "encoding")
  expect_error(ko_freq_file(file, mode = "lemma"), "one of")
  expect_error(ko_freq_file(file, by = "word"), "one of")
  expect_error(ko_freq_file(file, pos_keep = 1), "`pos_keep`")
})
