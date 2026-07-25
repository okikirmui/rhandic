.count_fixture <- function() {
  data.frame(
    doc_id = rep("doc", 6L),
    i = 1:6,
    token = c("b", "a", "b", "c", "a", "z"),
    pos = c("NNG", "NNG", "NNG", "VV", "NNG", "SF"),
    doc_index = rep.int(1L, 6L),
    stringsAsFactors = FALSE
  )
}

test_that("pure counting supports every grouping and stable sorting", {
  data <- .count_fixture()

  expect_identical(
    rmecabhandic:::.count_high_level(data, "token"),
    data.frame(
      token = c("a", "b", "c", "z"),
      n = c(2L, 2L, 1L, 1L),
      stringsAsFactors = FALSE
    )
  )
  expect_identical(
    rmecabhandic:::.count_high_level(data, "pos"),
    data.frame(
      pos = c("NNG", "SF", "VV"),
      n = c(4L, 1L, 1L),
      stringsAsFactors = FALSE
    )
  )

  token_pos <- rmecabhandic:::.count_high_level(data, "token_pos")
  expect_identical(names(token_pos), c("token", "pos", "n"))
  expect_type(token_pos$n, "integer")
})

test_that("POS filtering validates and filters values", {
  data <- .count_fixture()
  expect_identical(
    nrow(rmecabhandic:::.filter_high_level_pos(data, "NNG")),
    4L
  )
  expect_identical(
    nrow(rmecabhandic:::.filter_high_level_pos(data, c("NNG", "VV"))),
    5L
  )
  expect_identical(
    nrow(rmecabhandic:::.filter_high_level_pos(data, character())),
    0L
  )

  expect_error(ko_count(character(), pos_keep = 1), "`pos_keep`")
  expect_error(ko_count(character(), pos_keep = factor("NNG")), "`pos_keep`")
  expect_error(ko_count(character(), pos_keep = list("NNG")), "`pos_keep`")
  expect_error(ko_count(character(), pos_keep = NA_character_), "must not")
})

test_that("ko_count returns typed empty tables", {
  expect_identical(
    ko_count(character(), by = "token"),
    data.frame(token = character(), n = integer())
  )
  expect_identical(
    ko_count(character(), by = "pos"),
    data.frame(pos = character(), n = integer())
  )
  expect_identical(
    ko_count(character(), by = "token_pos"),
    data.frame(
      token = character(),
      pos = character(),
      n = integer()
    )
  )
  expect_identical(
    ko_count(character(), pos_keep = character()),
    data.frame(token = character(), n = integer())
  )
  expect_identical(
    ko_count("MeCab is not needed here", pos_keep = character()),
    data.frame(token = character(), n = integer())
  )
})

test_that("ko_count integrates base and surface modes", {
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  texts <- c("공기 진짜 좋다.", "공기.")
  base <- ko_count(texts, mode = "base", by = "token_pos")
  surface <- ko_count(texts, mode = "surface", by = "token")
  nouns <- ko_count(texts, by = "token_pos", pos_keep = "NNG")
  none <- ko_count(texts, by = "pos", pos_keep = "NOT_A_TAG")

  expect_identical(base$n[base$token == "공기06"], 2L)
  expect_identical(surface$n[surface$token == "공기"], 2L)
  expect_true(all(nouns$pos == "NNG"))
  expect_identical(none, data.frame(pos = character(), n = integer()))
})
