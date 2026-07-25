test_that("tokenize_hangul base mode matches the Python README", {
  dicdir <- handic_test_dicdir()

  expect_identical(
    tokenize_hangul("공기 진짜 좋다.", dicdir = dicdir),
    c("공기06", "진짜", "좋다01", "다06", ".")
  )
  expect_identical(
    tokenize_hangul("얼굴이 좋아 보여요.", dicdir = dicdir),
    c("얼굴01", "이25", "좋다01", "보이다02", "요81", ".")
  )
})

test_that("tokenize_hangul surface mode matches the Python README", {
  dicdir <- handic_test_dicdir()

  expect_identical(
    tokenize_hangul(
      "얼굴이 좋아 보여요.",
      mode = "surface",
      dicdir = dicdir
    ),
    c("얼굴", "이", "좋아", "보여", "요", ".")
  )
  expect_identical(
    tokenize_hangul(
      "받으셨지요.",
      mode = "surface",
      dicdir = dicdir
    ),
    c("받으", "셔", "ㅆ", "지요", ".")
  )
})

test_that("tokenize returns raw Jamo surfaces from the Python README", {
  dicdir <- handic_test_dicdir()

  expect_identical(
    tokenize("집에나 갈까?", dicdir = dicdir),
    c("집", "에", "나", "가", "ᆯ까", "?")
  )
  expect_identical(
    tokenize("받으셨지요.", dicdir = dicdir),
    c("받으", "셔", "ᆻ", "지요", ".")
  )
})

test_that("pos returns Jamo surfaces and coarse POS from the Python README", {
  dicdir <- handic_test_dicdir()
  expected <- data.frame(
    token = c("집", "에서", "놀아", "ᆻ", "습니다", "."),
    pos = c("Noun", "Ending", "Verb", "Prefinal", "Ending", "Symbol"),
    stringsAsFactors = FALSE
  )

  expect_identical(
    pos("집에서 놀았습니다.", dicdir = dicdir),
    expected
  )
})

test_that("pos_tag returns lemmas and Sejong tags from the Python README", {
  dicdir <- handic_test_dicdir()
  expected <- data.frame(
    token = c("집01", "에서02", "놀다01", "ㅆ", "습니다", "."),
    pos = c("NNG", "JKB", "VV", "EP", "EF", "SF"),
    stringsAsFactors = FALSE
  )

  expect_identical(
    pos_tag("집에서 놀았습니다.", dicdir = dicdir),
    expected
  )
})

test_that("unknown lemmas fall back to composed Hangul surfaces", {
  dicdir <- handic_test_dicdir()

  expect_identical(
    pos_tag("뷁", dicdir = dicdir),
    data.frame(
      token = "뷁",
      pos = "NNG",
      stringsAsFactors = FALSE
    )
  )
  expect_identical(
    tokenize_hangul("뷁", dicdir = dicdir),
    "뷁"
  )
})

test_that("empty input returns stable empty R values", {
  dicdir <- handic_test_dicdir()
  empty <- data.frame(
    token = character(),
    pos = character(),
    stringsAsFactors = FALSE
  )

  expect_identical(tokenize("", dicdir = dicdir), character())
  expect_identical(tokenize_hangul("", dicdir = dicdir), character())
  expect_identical(pos("", dicdir = dicdir), empty)
  expect_identical(pos_tag("", dicdir = dicdir), empty)
})

test_that("quoted commas in HanDic features are parsed as one field", {
  fields <- rmecabhandic:::.parse_feature_csv(
    'Symbol,コンマ,*,*,*,",",",",*,*,*,SP'
  )

  expect_length(fields, 11L)
  expect_identical(fields[[6L]], ",")
  expect_identical(fields[[7L]], ",")
  expect_identical(fields[[11L]], "SP")
})

test_that("non-base modes follow the current Python surface fallback", {
  dicdir <- handic_test_dicdir()
  expect_identical(
    tokenize_hangul("공기.", mode = "not-base", dicdir = dicdir),
    tokenize_hangul("공기.", mode = "surface", dicdir = dicdir)
  )
  expect_error(
    tokenize_hangul("공기.", mode = NA_character_, dicdir = dicdir),
    "mode must"
  )
})
