test_that("quanteda requirement reports an actionable error", {
  expect_error(
    rmecabhandic:::.require_quanteda(FALSE),
    "install.packages\\(\"quanteda\"\\)"
  )
})

test_that("long results become a complete named token list", {
  data <- data.frame(
    doc_id = c("first", "first", "third"),
    i = c(1L, 2L, 1L),
    token = c("공기06", ".", "얼굴01"),
    pos = c("NNG", "SF", "NNG"),
    doc_index = c(1L, 1L, 3L),
    stringsAsFactors = FALSE
  )

  expect_identical(
    rmecabhandic:::.high_level_token_list(
      data,
      c("first", "empty", "third")
    ),
    list(
      first = c("공기06", "."),
      empty = character(),
      third = "얼굴01"
    )
  )
})

test_that("token lists preserve boundaries, empty documents, and frequencies", {
  testthat::skip_if_not_installed("quanteda")
  tokens <- list(
    doc1 = c("공기06", "공기06", "R"),
    empty = character(),
    doc3 = c("R")
  )
  result <- rmecabhandic:::.token_list_to_dfm(tokens)

  expect_s4_class(result, "dfm")
  expect_identical(quanteda::docnames(result), names(tokens))
  expect_true(all(c("공기06", "R") %in% quanteda::featnames(result)))
  expect_identical(as.numeric(result["doc1", "공기06"]), 2)
  expect_identical(as.numeric(result["doc1", "R"]), 1)
  expect_identical(as.numeric(result["doc3", "R"]), 1)
  expect_identical(quanteda::ndoc(result), 3L)
})

test_that("all-empty and zero-document token lists make valid dfms", {
  testthat::skip_if_not_installed("quanteda")

  all_empty <- rmecabhandic:::.token_list_to_dfm(list(
    first = character(),
    second = character()
  ))
  zero <- rmecabhandic:::.token_list_to_dfm(
    stats::setNames(list(), character())
  )

  expect_s4_class(all_empty, "dfm")
  expect_identical(dim(all_empty), c(2L, 0L))
  expect_identical(quanteda::docnames(all_empty), c("first", "second"))
  expect_identical(dim(zero), c(0L, 0L))
})

test_that("ko_dfm preserves document IDs and base token counts", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  texts <- stats::setNames(
    c("공기 진짜 좋다.", "공기.", "", NA_character_),
    c("doc", "doc", "", "missing")
  )
  result <- ko_dfm(texts)

  expect_s4_class(result, "dfm")
  expect_identical(
    quanteda::docnames(result),
    c("doc", "doc_1", "text3", "missing")
  )
  expect_identical(quanteda::ndoc(result), 4L)
  expect_true("공기06" %in% quanteda::featnames(result))
  expect_identical(as.numeric(result["doc", "공기06"]), 1)
  expect_identical(as.numeric(result["doc_1", "공기06"]), 1)
  expect_identical(sum(result["text3", ]), 0)
  expect_identical(sum(result["missing", ]), 0)
})

test_that("ko_dfm mode and POS filtering affect features without losing docs", {
  testthat::skip_if_not_installed("quanteda")
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  texts <- c(first = "공기 진짜 좋다.", second = "얼굴이 좋아 보여요.")
  base <- ko_dfm(texts, mode = "base")
  surface <- ko_dfm(texts, mode = "surface")
  nouns <- ko_dfm(texts, pos_keep = "NNG")
  noun_types <- ko_dfm(texts, pos_keep = c("NNG", "NNP"))
  none <- ko_dfm(texts, pos_keep = "NOT_A_TAG")
  empty <- ko_dfm(texts, pos_keep = character())

  expect_true("좋다01" %in% quanteda::featnames(base))
  expect_true("좋" %in% quanteda::featnames(surface))
  expect_false("좋다01" %in% quanteda::featnames(surface))
  expect_true(all(quanteda::featnames(nouns) %in% c("공기06", "얼굴01")))
  expect_identical(dim(noun_types)[[1L]], 2L)
  expect_identical(dim(none), c(2L, 0L))
  expect_identical(dim(empty), c(2L, 0L))
})

test_that("ko_dfm validates mode, text, and pos_keep", {
  testthat::skip_if_not_installed("quanteda")

  expect_error(ko_dfm("문장", mode = "lemma"), "one of")
  expect_error(ko_dfm(factor("문장")), "`text` must be")
  expect_error(ko_dfm("문장", pos_keep = 1), "`pos_keep`")
  expect_error(ko_dfm("문장", pos_keep = factor("NNG")), "`pos_keep`")
  expect_error(ko_dfm("문장", pos_keep = NA_character_), "must not")
})

test_that("ko_dfm uses Phase 5A IDs for unnamed and zero-length input", {
  testthat::skip_if_not_installed("quanteda")

  unnamed <- ko_dfm(c("not parsed", "also not parsed"), pos_keep = character())
  zero <- ko_dfm(character())

  expect_identical(quanteda::docnames(unnamed), c("text1", "text2"))
  expect_identical(dim(unnamed), c(2L, 0L))
  expect_identical(dim(zero), c(0L, 0L))
})
