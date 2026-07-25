.mecab_version <- function(mecab) {
  output <- tryCatch(
    system2(
      mecab,
      args = "--version",
      stdout = TRUE,
      stderr = TRUE,
      wait = TRUE
    ),
    error = function(error) structure(
      character(),
      error = conditionMessage(error)
    )
  )
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    return(NA_character_)
  }
  value <- trimws(paste(output, collapse = " "))
  if (nzchar(value)) value else NA_character_
}

#' Diagnose the rmecabhandic installation
#'
#' Performs read-only checks for MeCab, the active HanDic snapshot, required
#' dictionary files, UTF-8 handling, and a small Korean parsing request.
#'
#' @return A structured list of class `rmecabhandic_check`.
#' @rdname handic_info
#' @export
handic_check <- function() {
  result <- list(
    ok = FALSE,
    r_version = as.character(getRversion()),
    os = paste(Sys.info()[c("sysname", "release")], collapse = " "),
    mecab = NA_character_,
    mecab_version = NA_character_,
    dicdir = NA_character_,
    dictionary_version = NA_character_,
    required_files = stats::setNames(
      rep(FALSE, length(.handic_required_dictionary_files)),
      .handic_required_dictionary_files
    ),
    utf8 = FALSE,
    parse = FALSE,
    messages = character()
  )

  dictionary <- tryCatch(
    handic_dicdir(),
    error = function(error) {
      result$messages <<- c(result$messages, conditionMessage(error))
      NA_character_
    }
  )
  if (!is.na(dictionary)) {
    result$dicdir <- dictionary
    result$required_files <- stats::setNames(
      file.exists(file.path(dictionary, .handic_required_dictionary_files)),
      .handic_required_dictionary_files
    )
    result$dictionary_version <- tryCatch(
      handic_version(dictionary),
      error = function(error) {
        result$messages <<- c(result$messages, conditionMessage(error))
        NA_character_
      }
    )
  }

  mecab <- tryCatch(
    mecab_executable(),
    error = function(error) {
      result$messages <<- c(result$messages, conditionMessage(error))
      NA_character_
    }
  )
  if (!is.na(mecab)) {
    result$mecab <- mecab
    result$mecab_version <- .mecab_version(mecab)
  }

  result$utf8 <- validUTF8("\ud55c\uad6d\uc5b4")
  if (!is.na(dictionary) && !is.na(mecab)) {
    parsed <- tryCatch(
      parse("\uacf5\uae30.", dicdir = dictionary, mecab = mecab),
      error = function(error) {
        result$messages <<- c(result$messages, conditionMessage(error))
        NA_character_
      }
    )
    result$parse <- !is.na(parsed) &&
      grepl("EOS", parsed, fixed = TRUE) &&
      validUTF8(parsed)
  }

  result$ok <- !is.na(result$mecab) &&
    !is.na(result$dicdir) &&
    !is.na(result$dictionary_version) &&
    all(result$required_files) &&
    isTRUE(result$utf8) &&
    isTRUE(result$parse)
  class(result) <- c("rmecabhandic_check", "list")
  result
}

#' @rdname handic_info
#' @export
print.rmecabhandic_check <- function(x, ...) {
  cat("rmecabhandic setup:", if (isTRUE(x$ok)) "OK" else "NOT OK", "\n")
  cat("  R:", x$r_version, "\n")
  cat("  OS:", x$os, "\n")
  cat("  MeCab:", x$mecab, "\n")
  cat("  MeCab version:", x$mecab_version, "\n")
  cat("  HanDic:", x$dicdir, "\n")
  cat("  HanDic version:", x$dictionary_version, "\n")
  if (length(x$messages)) {
    cat("  Messages:\n")
    cat(paste0("    - ", x$messages, "\n"), sep = "")
  }
  invisible(x)
}
