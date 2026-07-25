#' Return raw Jamo surface tokens
#'
#' This is semantically compatible with `handic.tokenize()` in Python:
#' tokens are the unmodified MeCab node surfaces after HanDic input conversion.
#'
#' @inheritParams parse
#' @return An unnamed UTF-8 character vector.
#' @rdname basic-analysis
#' @export
tokenize <- function(text, dicdir = NULL, mecab = NULL) {
  result <- pos(text, dicdir = dicdir, mecab = mecab)
  unname(result$token)
}

#' Return base-form or surface-form Hangul tokens
#'
#' In base mode this returns HanDic lemmas and falls back to composed node
#' surfaces for unknown words. Any mode other than `"base"` follows the
#' current Python reference implementation and selects surface mode.
#'
#' @inheritParams parse
#' @param mode `"base"` for HanDic lemmas or `"surface"` for composed surfaces.
#' @return An unnamed UTF-8 character vector.
#' @rdname basic-analysis
#' @export
tokenize_hangul <- function(text, mode = "base", dicdir = NULL, mecab = NULL) {
  if (!is.character(mode) || length(mode) != 1L || is.na(mode)) {
    stop("mode must be a non-NA character scalar.", call. = FALSE)
  }

  if (identical(mode, "base")) {
    result <- pos_tag(text, dicdir = dicdir, mecab = mecab)
    return(unname(result$token))
  }

  raw_tokens <- tokenize(text, dicdir = dicdir, mecab = mecab)
  unname(vapply(raw_tokens, .jamo_to_hangul, character(1)))
}

#' Return raw Jamo surfaces and coarse HanDic POS labels
#'
#' @inheritParams parse
#' @return A data frame with character columns `token` and `pos`.
#' @rdname basic-analysis
#' @export
pos <- function(text, dicdir = NULL, mecab = NULL) {
  nodes <- .parse_mecab_nodes(
    parse(text, dicdir = dicdir, mecab = mecab)
  )
  if (length(nodes) == 0L) {
    return(.empty_token_pos())
  }

  tokens <- vapply(nodes, `[[`, character(1), "surface")
  tags <- vapply(
    nodes,
    function(node) .feature_value(node$fields, "pos1"),
    character(1)
  )
  .token_pos_data_frame(tokens, tags)
}

#' Return HanDic lemmas and Sejong project POS tags
#'
#' Missing lemmas, as produced for unknown words, fall back to the raw node
#' surface converted to composed Hangul where possible.
#'
#' @inheritParams parse
#' @return A data frame with character columns `token` and `pos`.
#' @rdname basic-analysis
#' @export
pos_tag <- function(text, dicdir = NULL, mecab = NULL) {
  nodes <- .parse_mecab_nodes(
    parse(text, dicdir = dicdir, mecab = mecab)
  )
  if (length(nodes) == 0L) {
    return(.empty_token_pos())
  }

  tokens <- vapply(
    nodes,
    function(node) {
      lemma <- .feature_value(node$fields, "lemma")
      if (.feature_is_missing(lemma)) {
        .jamo_to_hangul(node$surface)
      } else {
        lemma
      }
    },
    character(1)
  )
  tags <- vapply(
    nodes,
    function(node) .feature_value(node$fields, "sejong_pos"),
    character(1)
  )
  .token_pos_data_frame(tokens, tags)
}
