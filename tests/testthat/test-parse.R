test_that("parse returns all HanDic features for ordinary Korean", {
  output <- parse(
    "어디서 노나요?",
    dicdir = handic_test_dicdir()
  )

  expect_raw_mecab_shape(output)
  expect_match(output, "Noun,代名詞")
  expect_match(output, "어디01,어디")
  expect_match(output, ",NP")
})

test_that("parse retains punctuation nodes", {
  output <- parse(
    "공기 진짜 좋다.",
    dicdir = handic_test_dicdir()
  )

  expect_raw_mecab_shape(output)
  expect_match(output, "\\.\\tSymbol,")
  expect_match(output, ",SF")
})

test_that("parse handles an empty string", {
  output <- parse("", dicdir = handic_test_dicdir())
  expect_raw_mecab_shape(output)
  expect_identical(gsub("\\r\\n", "\n", output, fixed = TRUE), "EOS\n")
})

test_that("parse handles mixed Korean and ASCII text", {
  output <- parse(
    "R로 분석한다 2026!",
    dicdir = handic_test_dicdir()
  )

  expect_raw_mecab_shape(output)
  expect_match(output, "R\\t")
  expect_match(output, "2026")
  expect_match(output, "!\\tSymbol,")
})

test_that("parse works when the HanDic path contains spaces", {
  source <- handic_test_dicdir()
  target <- tempfile("HanDic dictionary with spaces ")
  dir.create(target)
  on.exit(unlink(target, recursive = TRUE, force = TRUE), add = TRUE)

  files <- list.files(source, full.names = TRUE, all.files = TRUE)
  files <- files[!basename(files) %in% c(".", "..")]
  expect_true(all(file.copy(files, target, recursive = TRUE)))

  output <- parse("한국어.", dicdir = target)
  expect_raw_mecab_shape(output)
  expect_match(output, "\\.\\tSymbol,")
})
