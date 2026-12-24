test_that("modern Hangul is converted to canonical HanDic Jamo", {
  expect_identical(hangul_to_jamo("몸"), "몸")
  expect_identical(hangul_to_jamo("어디서 노나요?"), "어디서 노나요?")
})

test_that("non-Hangul characters are retained", {
  expect_identical(hangul_to_jamo("R 4.5, 漢字!"), "R 4.5, 漢字!")
  expect_identical(hangul_to_jamo(""), "")
})

test_that("Jamo conversion round-trips all modern Hangul syllables", {
  syllables <- intToUtf8(seq.int(0xAC00L, 0xD7A3L))
  jamo <- hangul_to_jamo(syllables)
  expect_identical(rhandic:::.jamo_to_hangul(jamo), syllables)
})

test_that("isolated canonical Jamo match jamotools-style compatibility Jamo", {
  expect_identical(rhandic:::.jamo_to_hangul("ᆻ"), "ㅆ")
  expect_identical(rhandic:::.jamo_to_hangul("ᄀ"), "ㄱ")
  expect_identical(rhandic:::.jamo_to_hangul("ᅡ"), "ㅏ")
})

test_that("invalid inputs are rejected before MeCab execution", {
  expect_error(hangul_to_jamo(NA_character_), "non-NA character scalar")
  expect_error(hangul_to_jamo(c("가", "나")), "character scalar")
})

test_that("Latin-1 strings are converted to UTF-8", {
  text <- rawToChar(
    as.raw(c(0x63, 0x61, 0x66, 0xe9))
  )

  Encoding(text) <- "latin1"

  expect_identical(
    rhandic:::.validate_text_scalar(text),
    "caf\u00e9"
  )
})
