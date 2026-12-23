handic_test_dicdir <- function() {
  required <- identical(
    tolower(Sys.getenv("RHANDIC_REQUIRE_MECAB")),
    "true"
  )

  unavailable <- function(message) {
    if (required) {
      stop(message, call. = FALSE)
    }
    testthat::skip(message)
  }

  path <- Sys.getenv("RHANDIC_TEST_DICDIR", unset = "")

  if (!nzchar(path)) {
    path <- tryCatch(
      handic_dicdir(),
      error = function(error) ""
    )
  }

  if (!nzchar(path)) {
    unavailable(
      "A bundled or RHANDIC_TEST_DICDIR dictionary is required."
    )
  }

  executable <- tryCatch(
    mecab_executable(),
    error = function(error) ""
  )

  if (!nzchar(executable)) {
    unavailable(
      "MeCab is required for integration tests."
    )
  }

  path
}

expect_raw_mecab_shape <- function(value) {
  testthat::expect_type(value, "character")
  testthat::expect_length(value, 1L)
  testthat::expect_true(validUTF8(value))
  testthat::expect_match(value, "(^|\\n)EOS\\r?\\n?$")
}
