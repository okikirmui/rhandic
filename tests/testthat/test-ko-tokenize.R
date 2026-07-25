test_that("ko_tokenize always returns a named list", {
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  one <- ko_tokenize("공기 진짜 좋다.")
  expect_type(one, "list")
  expect_identical(names(one), "text1")
  expect_identical(
    one[[1L]],
    c("공기06", "진짜", "좋다01", "다06", ".")
  )

  surface <- ko_tokenize(
    c(doc1 = "공기 진짜 좋다.", doc2 = "얼굴이 좋아 보여요."),
    mode = "surface"
  )
  expect_identical(names(surface), c("doc1", "doc2"))
  expect_identical(surface[[1L]], c("공기", "진짜", "좋", "다", "."))
  expect_identical(
    surface[[2L]],
    c("얼굴", "이", "좋아", "보여", "요", ".")
  )
})

test_that("ko_tokenize handles unknown, ASCII, numbers, and punctuation", {
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  unknown <- ko_tokenize(c(x = "뷁?"))
  expect_identical(unknown[[1L]], c("뷁", "?"))

  mixed <- ko_tokenize(c(x = "R 2026!"), mode = "surface")[[1L]]
  expect_true(all(c("R", "2026", "!") %in% mixed))
})
