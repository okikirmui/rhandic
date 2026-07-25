test_that("ko_pos has fixed columns, types, order, and Sejong tags", {
  dicdir <- handic_test_dicdir()
  old <- options(rmecabhandic.dicdir = dicdir)
  on.exit(options(old), add = TRUE)

  result <- ko_pos(c(
    first = "집에서 놀았습니다.",
    empty = "",
    second = "공기 진짜 좋다."
  ))

  expect_identical(names(result), c("doc_id", "i", "token", "pos"))
  expect_type(result$doc_id, "character")
  expect_type(result$i, "integer")
  expect_type(result$token, "character")
  expect_type(result$pos, "character")
  expect_identical(unique(result$doc_id), c("first", "second"))
  expect_identical(result$i[result$doc_id == "first"], 1:6)
  expect_identical(result$i[result$doc_id == "second"], 1:5)
  expect_identical(
    result$pos[result$doc_id == "first"],
    c("NNG", "JKB", "VV", "EP", "EF", "SF")
  )
})

test_that("ko_pos selects base and surface from the same node stream", {
  nodes <- list(
    list(surface = "공기", fields = c(
      "Noun", "*", "*", "*", "*", "공기06", "공기", "*", "*", "*", "NNG"
    )),
    list(surface = "R", fields = c("Unknown"))
  )

  base <- rmecabhandic:::.nodes_to_high_level(nodes, "doc", 1L, "base")
  surface <- rmecabhandic:::.nodes_to_high_level(
    nodes, "doc", 1L, "surface"
  )

  expect_identical(base$token, c("공기06", "R"))
  expect_identical(surface$token, c("공기", "R"))
  expect_identical(base$pos, c("NNG", "*"))
})
