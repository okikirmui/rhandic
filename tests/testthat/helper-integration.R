handic_test_dicdir <- function() {
  path <- Sys.getenv("RMECABHANDIC_TEST_DICDIR", unset = "")
  if (!nzchar(path)) {
    path <- tryCatch(
      handic_dicdir(),
      error = function(error) ""
    )
  }
  if (!nzchar(path)) {
    testthat::skip(
      "A bundled or RMECABHANDIC_TEST_DICDIR dictionary is required."
    )
  }
  executable <- tryCatch(
    mecab_executable(),
    error = function(error) ""
  )
  if (!nzchar(executable)) {
    testthat::skip("MeCab is required for integration tests.")
  }
  path
}

expect_raw_mecab_shape <- function(value) {
  testthat::expect_type(value, "character")
  testthat::expect_length(value, 1L)
  testthat::expect_true(validUTF8(value))
  testthat::expect_match(value, "(^|\\n)EOS\\r?\\n?$")
}
