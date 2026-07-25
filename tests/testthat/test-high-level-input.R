test_that("document IDs are generated, completed, and made unique", {
  expect_identical(
    rmecabhandic:::.normalize_document_ids(c("a", "b")),
    c("text1", "text2")
  )

  text <- c("a", "b", "c", "d")
  names(text) <- c("doc", "doc", "", NA_character_)
  expect_identical(
    rmecabhandic:::.normalize_document_ids(text),
    c("doc", "doc_1", "text3", "text4")
  )
})

test_that("high-level input accepts only character vectors", {
  expect_error(ko_tokenize(factor("문장")), "`text` must be")
  expect_error(ko_pos(list("문장")), "`text` must be")
  expect_error(ko_count(1), "`text` must be")

  expect_error(ko_tokenize("문장", mode = "lemma"), "one of")
  expect_error(ko_pos("문장", mode = NA_character_), "one of")
  expect_error(ko_count("문장", by = "word"), "one of")
})

test_that("length-zero and empty documents retain stable structures", {
  expect_identical(ko_tokenize(character()), setNames(list(), character()))
  expect_identical(
    ko_tokenize(c(missing = NA_character_, empty = "")),
    list(missing = character(), empty = character())
  )

  result <- ko_pos(c(missing = NA_character_, empty = ""))
  expect_identical(
    result,
    data.frame(
      doc_id = character(),
      i = integer(),
      token = character(),
      pos = character(),
      stringsAsFactors = FALSE
    )
  )
})
