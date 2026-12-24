test_that("valid MeCab output is accepted", {
  expect_invisible(
    rhandic:::.validate_mecab_output(
      stdout = "token\tfeature\nEOS\n",
      stderr = "",
      status = 0L
    )
  )
})

test_that("non-zero exit status is rejected", {
  expect_error(
    rhandic:::.validate_mecab_output(
      stdout = "",
      stderr = "Dictionary not found.",
      status = 1L
    ),
    "exit status"
  )
})

test_that("MeCab diagnostics are not ignored", {
  expect_error(
    rhandic:::.validate_mecab_output(
      stdout = "EOS\n",
      stderr = "input-buffer overflow.",
      status = 0L
    ),
    "diagnostic message"
  )
})

test_that("empty output is rejected", {
  expect_error(
    rhandic:::.validate_mecab_output(
      stdout = "",
      stderr = "",
      status = 0L
    ),
    "empty output"
  )
})

test_that("output without EOS is rejected", {
  expect_error(
    rhandic:::.validate_mecab_output(
      stdout = "token\tfeature\n",
      stderr = "",
      status = 0L
    ),
    "EOS"
  )
})

test_that("invalid UTF-8 output is rejected", {
  invalid <- rawToChar(
    as.raw(c(0xff, 0xfe))
  )

  expect_error(
    rhandic:::.validate_mecab_output(
      stdout = invalid,
      stderr = "",
      status = 0L
    ),
    "invalid UTF-8"
  )
})

test_that("malformed nodes are rejected", {
  expect_error(
    rhandic:::.parse_mecab_nodes(
      "invalid node\nEOS\n"
    ),
    "Malformed MeCab node"
  )
})
