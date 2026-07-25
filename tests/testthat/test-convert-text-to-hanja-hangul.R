node_with_hanja <- function(surface, hanja = "*") {
  fields <- as.list(rep("*", 11L))
  fields[[8L]] <- hanja
  list(surface = surface, feature = "", fields = fields)
}

test_that("basic Hanja conversion matches handic-py", {
  dicdir <- handic_test_dicdir()
  expect_identical(
    convert_text_to_hanja_hangul("공기 진짜 좋다.", dicdir = dicdir),
    "空氣 眞짜 좋다."
  )
})

test_that("words without Hanja retain their composed surface", {
  dicdir <- handic_test_dicdir()
  expect_identical(
    convert_text_to_hanja_hangul("좋다.", dicdir = dicdir),
    "좋다."
  )
})

test_that("mixed Hanja and Jamo feature values compose at the end", {
  node <- node_with_hanja("진짜", "眞짜")
  mixed <- rmecabhandic:::.build_hanja_hangul_jamo("진짜", list(node))

  expect_identical(mixed, "眞짜")
  expect_identical(rmecabhandic:::.jamo_to_hangul_best_effort(mixed), "眞짜")
})

test_that("spaces, tabs, and newlines are preserved exactly", {
  dicdir <- handic_test_dicdir()
  cases <- c(
    "공기 진짜 좋다." = "空氣 眞짜 좋다.",
    "공기  진짜 좋다." = "空氣  眞짜 좋다.",
    " 공기 진짜 좋다." = " 空氣 眞짜 좋다.",
    "공기 진짜 좋다. " = "空氣 眞짜 좋다. ",
    "공기\t진짜" = "空氣\t眞짜",
    "공기\n진짜" = "空氣\n眞짜"
  )

  for (input in names(cases)) {
    expect_identical(
      convert_text_to_hanja_hangul(input, dicdir = dicdir),
      unname(cases[[input]])
    )
  }
})

test_that("punctuation, quotes, parentheses, and hyphens are retained", {
  dicdir <- handic_test_dicdir()
  expect_identical(
    convert_text_to_hanja_hangul(
      "공기? “진짜!” (좋다)-",
      dicdir = dicdir
    ),
    "空氣? “眞짜!” (좋다)-"
  )
})

test_that("ASCII and numbers are retained", {
  dicdir <- handic_test_dicdir()
  expect_identical(
    convert_text_to_hanja_hangul("2026년 AI 연구", dicdir = dicdir),
    "2026年 AI 硏究"
  )
  expect_identical(
    convert_text_to_hanja_hangul(
      "R과 Python을 사용한다.",
      dicdir = dicdir
    ),
    "R과 Python을 使用한다."
  )
})

test_that("empty and NA inputs have explicit scalar results", {
  expect_identical(convert_text_to_hanja_hangul(""), "")
  expect_identical(convert_text_to_hanja_hangul(NA_character_), NA_character_)
})

test_that("non-scalar and non-character inputs are rejected", {
  expect_error(convert_text_to_hanja_hangul(character()), "character scalar")
  expect_error(
    convert_text_to_hanja_hangul(c("공기", "진짜")),
    "character scalar"
  )
  expect_error(convert_text_to_hanja_hangul(1), "character scalar")
})

test_that("all missing Hanja representations fall back to surface", {
  missing_nodes <- list(
    node_with_hanja("surface", "*"),
    node_with_hanja("surface", ""),
    node_with_hanja("surface", NA_character_)
  )
  null_node <- node_with_hanja("surface")
  null_node$fields[8L] <- list(NULL)
  short_node <- list(
    surface = "surface",
    feature = "",
    fields = rep("*", 7L)
  )

  for (node in c(missing_nodes, list(null_node, short_node))) {
    expect_identical(rmecabhandic:::.select_hanja_or_surface(node), "surface")
  }
})

test_that("feature index 7 is selected through the named schema", {
  node <- node_with_hanja("공기", "空氣")
  expect_identical(rmecabhandic:::.select_hanja_or_surface(node), "空氣")
  expect_identical(unname(rmecabhandic:::.handic_feature_schema[["hanja"]]), 8L)
})

test_that("quoted commas in a complete feature remain one CSV field", {
  fields <- rmecabhandic:::.parse_feature_csv(
    'Ending,語尾,終止形,*,1接続,나요,나요,*,"-나11, related form",*,EF'
  )

  expect_length(fields, 11L)
  expect_identical(fields[[9L]], "-나11, related form")
  expect_identical(fields[[11L]], "EF")
})

test_that("alignment preserves gaps and source tails", {
  nodes <- list(
    node_with_hanja("A", "*"),
    node_with_hanja("B", "*")
  )
  expect_identical(
    rmecabhandic:::.build_hanja_hangul_jamo("A \t#B!", nodes),
    "A \t#B!"
  )
})

test_that("an unfindable surface follows the documented Python fallback", {
  node <- node_with_hanja("missing", "X")
  expect_identical(
    rmecabhandic:::.build_hanja_hangul_jamo("original", list(node)),
    "Xoriginal"
  )
})

test_that("best-effort composition leaves unrelated characters untouched", {
  expect_identical(
    rmecabhandic:::.jamo_to_hangul_best_effort("漢字 R 2026!?"),
    "漢字 R 2026!?"
  )
})

test_that("stored Python golden Hanja fixtures match", {
  dicdir <- handic_test_dicdir()
  fixture <- utils::read.csv(
    testthat::test_path("..", "fixtures", "hanja_conversion_reference.csv"),
    stringsAsFactors = FALSE,
    fileEncoding = "UTF-8",
    check.names = FALSE
  )

  expect_true(all(fixture$handic_dictionary_version == "v20260503"))
  for (i in seq_len(nrow(fixture))) {
    expect_identical(
      convert_text_to_hanja_hangul(fixture$input[[i]], dicdir = dicdir),
      fixture$python_output[[i]]
    )
  }
})
