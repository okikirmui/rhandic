test_that("short input uses the minimum buffer size", {
  expect_identical(
    rhandic:::.mecab_input_buffer_size("abc"),
    8192L
  )
})

test_that("buffer size is based on UTF-8 bytes", {
  input <- strrep("\u1100\u1161", 2000L)

  expect_true(
    rhandic:::.mecab_input_buffer_size(input) >
      nchar(input, type = "bytes")
  )
})

test_that("buffer size is based on the longest line", {
  input <- paste(
    strrep("a", 5000L),
    strrep("b", 5000L),
    sep = "\n"
  )

  expect_identical(
    rhandic:::.mecab_input_buffer_size(input),
    8192L
  )
})

test_that("input exceeding the maximum buffer is rejected", {
  input <- strrep("a", 8192L * 640L)

  expect_error(
    rhandic:::.mecab_input_buffer_size(input),
    "maximum buffer size"
  )
})

test_that("long Korean input is parsed without splitting", {
  dicdir <- handic_test_dicdir()

  text <- paste(
    rep("공기.", 2000L),
    collapse = " "
  )

  output <- rhandic::parse(
    text,
    dicdir = dicdir
  )

  lines <- strsplit(
    output,
    "\n",
    fixed = TRUE
  )[[1L]]

  lines <- sub("\r$", "", lines)

  expect_identical(
    sum(lines == "EOS"),
    1L
  )

  result <- rhandic::: .parse_mecab_nodes(output)

  expect_length(result, 4000L)
})
