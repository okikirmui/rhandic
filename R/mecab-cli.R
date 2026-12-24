.mecab_input_buffer_size <- function(input) {
  min_size <- 8192L
  max_size <- 8192L * 640L

  lines <- strsplit(
    input,
    "\n",
    fixed = TRUE
  )[[1L]]

  line_sizes <- nchar(lines, type = "bytes")

  required <- max(
    c(min_size, line_sizes + 2L)
  )

  if (required > max_size) {
    stop(
      "The input line exceeds MeCab's maximum buffer size (",
      max_size,
      " bytes).",
      call. = FALSE
    )
  }

  as.integer(required)
}

.run_mecab_cli <- function(input, dicdir, mecab) {
  temporary_paths <- character()
  on.exit(unlink(temporary_paths, force = TRUE), add = TRUE)

  rc_path <- .new_empty_mecabrc()
  temporary_paths <- c(temporary_paths, rc_path)
  input_path <- .write_utf8_input(input)
  temporary_paths <- c(temporary_paths, input_path)
  stdout_path <- .new_output_path("stdout")
  temporary_paths <- c(temporary_paths, stdout_path)
  stderr_path <- .new_output_path("stderr")
  temporary_paths <- c(temporary_paths, stderr_path)

  args <- c(
    "-r", .quote_process_arg(rc_path),
    "-d", .quote_process_arg(dicdir),
    "-b", as.character(
      .mecab_input_buffer_size(input)
    )
  )

  status <- system2(
    command = mecab,
    args = args,
    stdout = stdout_path,
    stderr = stderr_path,
    stdin = input_path,
    wait = TRUE
  )

  stdout <- .read_utf8_file(stdout_path)
  stderr <- .read_utf8_file(stderr_path)

  .validate_mecab_output(
    stdout = stdout,
    stderr = stderr,
    status = status
  )
  # if (!identical(status, 0L)) {
  #   detail <- if (nzchar(stderr)) trimws(stderr) else "no details"
  #   stop(
  #     "MeCab CLI failed with exit status ",
  #     status,
  #     ": ",
  #     detail,
  #     call. = FALSE
  #   )
  # }

  stdout
}


.validate_mecab_output <- function(
  stdout,
  stderr,
  status
) {
  format_detail <- function(value) {
    if (!nzchar(value)) {
      return("")
    }

    if (!validUTF8(value)) {
      return("[Non-UTF-8 diagnostic output]")
    }

    trimws(value)
  }

  if (!identical(status, 0L)) {
    details <- c(
      format_detail(stderr),
      format_detail(stdout)
    )

    details <- details[nzchar(details)]

    stop(
      "MeCab CLI failed with exit status ",
      status,
      ": ",
      if (length(details)) {
        paste(details, collapse = "\n")
      } else {
        "no details"
      },
      call. = FALSE
    )
  }

  if (nzchar(format_detail(stderr))) {
    stop(
      "MeCab reported a diagnostic message: ",
      format_detail(stderr),
      call. = FALSE
    )
  }

  if (!nzchar(stdout)) {
    stop(
      "MeCab returned empty output.",
      call. = FALSE
    )
  }

  if (!validUTF8(stdout)) {
    stop(
      "MeCab returned invalid UTF-8 output.",
      call. = FALSE
    )
  }

  if (!grepl(
    "(^|\\n)EOS\\r?\\n?$",
    stdout,
    perl = TRUE
  )) {
    stop(
      "MeCab output does not end with EOS.",
      call. = FALSE
    )
  }

  invisible(TRUE)
}
