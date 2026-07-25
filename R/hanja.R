.select_hanja_or_surface <- function(node) {
  hanja <- .feature_value(node$fields, "hanja")
  if (.feature_is_missing(hanja)) {
    node$surface
  } else {
    hanja
  }
}

.starts_with_at <- function(text, value, index) {
  if (!nzchar(value) || index > nchar(text)) {
    return(FALSE)
  }
  identical(
    substr(text, index, index + nchar(value) - 1L),
    value
  )
}

.find_at_or_after <- function(text, value, index) {
  if (!nzchar(value) || index > nchar(text)) {
    return(NA_integer_)
  }
  relative <- regexpr(value, substr(text, index, nchar(text)), fixed = TRUE)[[1L]]
  if (relative < 0L) {
    return(NA_integer_)
  }
  index + relative - 1L
}

.is_whitespace_character <- function(value) {
  nzchar(value) && grepl("^[[:space:]]$", value, perl = TRUE)
}

.build_hanja_hangul_jamo <- function(src, nodes) {
  if (!nzchar(src)) {
    return("")
  }

  parts <- character()
  index <- 1L
  source_length <- nchar(src)

  for (node in nodes) {
    while (index <= source_length &&
           .is_whitespace_character(substr(src, index, index))) {
      parts <- c(parts, substr(src, index, index))
      index <- index + 1L
    }

    surface <- node$surface
    if (nzchar(surface) && !.starts_with_at(src, surface, index)) {
      found <- .find_at_or_after(src, surface, index)
      if (!is.na(found)) {
        if (found > index) {
          parts <- c(parts, substr(src, index, found - 1L))
        }
        index <- found
      }
      # This intentionally follows handic-py when a surface cannot be found:
      # emit the selected token without advancing the source cursor. Later
      # nodes may realign it; the final unconsumed source tail is preserved.
    }

    parts <- c(parts, .select_hanja_or_surface(node))
    if (nzchar(surface) && .starts_with_at(src, surface, index)) {
      index <- index + nchar(surface)
    }
  }

  if (index <= source_length) {
    parts <- c(parts, substr(src, index, source_length))
  }
  paste0(parts, collapse = "")
}

.jamo_to_hangul_best_effort <- function(text) {
  tryCatch(
    .jamo_to_hangul(text),
    error = function(error) text
  )
}

#' Convert Korean text to mixed Hanja and Hangul
#'
#' Parses a complete input string with HanDic and uses the dictionary's Hanja
#' field for each morpheme when available. Morphemes without Hanja information
#' fall back to their MeCab surface. Whitespace, punctuation, ASCII text, and
#' other unparsed source characters are retained.
#'
#' HanDic selects one dictionary analysis and does not resolve every contextual
#' homonym, so the returned Hanja may differ from the intended meaning.
#'
#' @inheritParams parse
#' @return A length-one UTF-8 character value containing mixed Hanja and
#'   composed Hangul. `NA_character_` is returned unchanged.
#' @examples
#' \dontrun{
#' convert_text_to_hanja_hangul(
#'   "\uacf5\uae30 \uc9c4\uc9dc \uc88b\ub2e4.",
#'   dicdir = "/path/to/handic/dicdir"
#' )
#' }
#' @export
convert_text_to_hanja_hangul <- function(
  text,
  dicdir = NULL,
  mecab = NULL
) {
  if (is.character(text) && length(text) == 1L && is.na(text)) {
    return(NA_character_)
  }

  text <- .validate_text_scalar(text)
  if (!nzchar(text)) {
    return("")
  }

  src <- hangul_to_jamo(text)
  nodes <- .parse_mecab_nodes(
    parse(text, dicdir = dicdir, mecab = mecab)
  )
  mixed_jamo <- .build_hanja_hangul_jamo(src, nodes)
  value <- .jamo_to_hangul_best_effort(mixed_jamo)
  Encoding(value) <- "UTF-8"
  value
}
