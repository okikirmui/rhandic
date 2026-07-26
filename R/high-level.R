#' Tokenize Korean documents
#'
#' An R-oriented, multi-document interface built on the native HanDic/MeCab
#' parser. Document names are used as IDs. Missing or empty names are replaced
#' by `textN`, and duplicate IDs are made unique with suffixes such as `_1`.
#' `NA` and empty documents produce `character(0)`.
#'
#' @param text A character vector of documents. Factors and lists are not
#'   accepted.
#' @param mode Either `"base"` for HanDic lemmas or `"surface"` for composed
#'   Hangul surface forms. Missing lemmas fall back to the surface form.
#' @return A named list of character vectors, including for a length-one input.
#' @examples
#' if (interactive()) {
#'   texts <- c(doc1 = "공기 진짜 좋다.", doc2 = "얼굴이 좋아 보여요.")
#'   ko_tokenize(texts)
#'   ko_tokenize(texts, mode = "surface")
#' }
#' @export
ko_tokenize <- function(text, mode = c("base", "surface")) {
  mode <- match.arg(mode)
  parsed <- .analyze_korean_documents(text, mode)
  result <- stats::setNames(
    vector("list", length(parsed$doc_ids)),
    parsed$doc_ids
  )

  for (index in seq_along(parsed$doc_ids)) {
    rows <- parsed$data$doc_index == index
    result[[index]] <- unname(parsed$data$token[rows])
  }
  result
}

#' POS-tag Korean documents
#'
#' Returns one row per morpheme. Document IDs follow the same normalization
#' rules as [ko_tokenize()]. `NA` and empty documents contribute no rows, and
#' positions restart at one in every non-empty document.
#'
#' @inheritParams ko_tokenize
#' @return A base data frame with character columns `doc_id`, `token`, and
#'   `pos`, plus integer column `i`, in that order. `pos` contains HanDic's
#'   Sejong Project POS tag.
#' @examples
#' if (interactive()) {
#'   texts <- c(doc1 = "공기 진짜 좋다.", doc2 = "얼굴이 좋아 보여요.")
#'   ko_pos(texts)
#' }
#' @export
ko_pos <- function(text, mode = c("base", "surface")) {
  mode <- match.arg(mode)
  parsed <- .analyze_korean_documents(text, mode)
  parsed$data[c("doc_id", "i", "token", "pos")]
}

#' Count Korean tokens or POS tags
#'
#' Builds a corpus-wide frequency table from the same one-pass document
#' analysis used by [ko_pos()]. Results are sorted by decreasing frequency and
#' then by the requested character columns using R's stable radix ordering.
#'
#' @inheritParams ko_tokenize
#' @param by Count by `"token"`, `"pos"`, or the `"token_pos"` combination.
#' @param pos_keep `NULL` to retain all POS tags, or a character vector of
#'   Sejong Project POS tags to retain. `character(0)` returns an empty table.
#' @return A base data frame. It contains `token, n`, `pos, n`, or
#'   `token, pos, n` according to `by`; `n` is integer.
#' @examples
#' if (interactive()) {
#'   texts <- c(doc1 = "공기 진짜 좋다.", doc2 = "얼굴이 좋아 보여요.")
#'   ko_count(texts, by = "token_pos", pos_keep = c("NNG", "NNP"))
#' }
#' @export
ko_count <- function(
  text,
  mode = c("base", "surface"),
  by = c("token", "pos", "token_pos"),
  pos_keep = NULL
) {
  mode <- match.arg(mode)
  by <- match.arg(by)
  .validate_pos_keep(pos_keep)
  .validate_high_level_text(text)
  if (!is.null(pos_keep) && length(pos_keep) == 0L) {
    return(.empty_high_level_count(by))
  }

  parsed <- .analyze_korean_documents(text, mode)
  data <- .filter_high_level_pos(parsed$data, pos_keep)
  .count_high_level(data, by)
}

#' Create a quanteda document-feature matrix
#'
#' Analyzes Korean documents with HanDic and constructs a frequency-weighted
#' [quanteda::dfm] without asking quanteda to tokenize the source text again.
#' Input names become document names using the same completion and
#' uniquification rules as [ko_tokenize()]. `NA`, empty, and fully filtered
#' documents are retained as zero-token rows.
#'
#' Package `quanteda` is required only when this function is called.
#'
#' @inheritParams ko_tokenize
#' @param pos_keep `NULL` to retain all Sejong Project POS tags, or a character
#'   vector of tags to retain. `character(0)` removes every token while
#'   retaining all documents.
#' @return A `quanteda` dfm whose cells contain per-document token frequencies.
#' @examples
#' if (interactive() && requireNamespace("quanteda", quietly = TRUE)) {
#'   texts <- c(
#'     doc1 = "한국어를 공부합니다.",
#'     doc2 = "한국어 교육을 연구합니다."
#'   )
#'   ko_dfm(texts, pos_keep = c("NNG", "NNP"))
#' }
#' @export
ko_dfm <- function(
  text,
  mode = c("base", "surface"),
  pos_keep = NULL
) {
  mode <- match.arg(mode)
  .validate_high_level_text(text)
  .validate_pos_keep(pos_keep)
  .require_quanteda()

  doc_ids <- .normalize_document_ids(text)
  if (!is.null(pos_keep) && length(pos_keep) == 0L) {
    tokens <- stats::setNames(
      rep(list(character()), length(doc_ids)),
      doc_ids
    )
    return(.token_list_to_dfm(tokens))
  }

  parsed <- .analyze_korean_documents(text, mode)
  data <- .filter_high_level_pos(parsed$data, pos_keep)
  tokens <- .high_level_token_list(data, parsed$doc_ids)
  .token_list_to_dfm(tokens)
}

.require_quanteda <- function(
  available = requireNamespace("quanteda", quietly = TRUE)
) {
  if (!isTRUE(available)) {
    stop(
      "Package 'quanteda' is required for ko_dfm(). ",
      "Install it with install.packages(\"quanteda\").",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

.high_level_token_list <- function(data, doc_ids) {
  result <- stats::setNames(
    rep(list(character()), length(doc_ids)),
    doc_ids
  )
  if (nrow(data) == 0L) {
    return(result)
  }

  for (index in seq_along(doc_ids)) {
    rows <- data$doc_index == index
    result[[index]] <- unname(data$token[rows])
  }
  result
}

.token_list_to_dfm <- function(tokens) {
  token_object <- quanteda::as.tokens(tokens)
  quanteda::dfm(token_object, tolower = FALSE)
}

.validate_high_level_text <- function(text) {
  if (!is.character(text)) {
    stop("`text` must be a character vector.", call. = FALSE)
  }
  invisible(text)
}

.normalize_document_ids <- function(text) {
  .validate_high_level_text(text)
  count <- length(text)
  if (count == 0L) {
    return(character())
  }

  ids <- names(text)
  generated <- paste0("text", seq_len(count))
  if (is.null(ids)) {
    ids <- generated
  } else {
    missing <- is.na(ids) | !nzchar(ids)
    ids[missing] <- generated[missing]
  }
  make.unique(as.character(ids), sep = "_")
}

.empty_high_level_pos <- function(include_doc_index = FALSE) {
  result <- data.frame(
    doc_id = character(),
    i = integer(),
    token = character(),
    pos = character(),
    stringsAsFactors = FALSE
  )
  if (include_doc_index) {
    result$doc_index <- integer()
    result <- result[c("doc_id", "i", "token", "pos", "doc_index")]
  }
  result
}

.nodes_to_high_level <- function(nodes, doc_id, doc_index, mode) {
  if (length(nodes) == 0L) {
    return(.empty_high_level_pos(include_doc_index = TRUE))
  }

  surface <- vapply(
    nodes,
    function(node) .jamo_to_hangul(node$surface),
    character(1)
  )
  base <- vapply(
    seq_along(nodes),
    function(index) {
      lemma <- .feature_value(nodes[[index]]$fields, "lemma")
      if (.feature_is_missing(lemma)) surface[[index]] else lemma
    },
    character(1)
  )
  tags <- vapply(
    nodes,
    function(node) .feature_value(node$fields, "sejong_pos"),
    character(1)
  )
  token <- if (identical(mode, "base")) base else surface

  data.frame(
    doc_id = rep.int(doc_id, length(nodes)),
    i = seq_along(nodes),
    token = unname(token),
    pos = unname(tags),
    doc_index = rep.int(as.integer(doc_index), length(nodes)),
    stringsAsFactors = FALSE
  )
}

.analyze_korean_documents <- function(text, mode) {
  .validate_high_level_text(text)
  doc_ids <- .normalize_document_ids(text)
  if (length(text) == 0L) {
    return(list(
      doc_ids = doc_ids,
      data = .empty_high_level_pos(include_doc_index = TRUE)
    ))
  }

  pieces <- vector("list", length(text))
  for (index in seq_along(text)) {
    value <- text[[index]]
    if (is.na(value) || !nzchar(value)) {
      pieces[[index]] <- .empty_high_level_pos(include_doc_index = TRUE)
      next
    }
    nodes <- .parse_mecab_nodes(parse(value))
    pieces[[index]] <- .nodes_to_high_level(
      nodes,
      doc_id = doc_ids[[index]],
      doc_index = index,
      mode = mode
    )
  }

  nonempty <- lengths(lapply(pieces, `[[`, "i")) > 0L
  data <- if (any(nonempty)) {
    do.call(rbind, pieces[nonempty])
  } else {
    .empty_high_level_pos(include_doc_index = TRUE)
  }
  row.names(data) <- NULL
  list(doc_ids = doc_ids, data = data)
}

.validate_pos_keep <- function(pos_keep) {
  if (is.null(pos_keep)) {
    return(invisible(pos_keep))
  }
  if (!is.character(pos_keep)) {
    stop("`pos_keep` must be NULL or a character vector.", call. = FALSE)
  }
  if (anyNA(pos_keep)) {
    stop("`pos_keep` must not contain NA.", call. = FALSE)
  }
  invisible(pos_keep)
}

.filter_high_level_pos <- function(data, pos_keep) {
  if (is.null(pos_keep)) {
    return(data)
  }
  data[data$pos %in% pos_keep, , drop = FALSE]
}

.empty_high_level_count <- function(by) {
  switch(
    by,
    token = data.frame(token = character(), n = integer()),
    pos = data.frame(pos = character(), n = integer()),
    token_pos = data.frame(
      token = character(),
      pos = character(),
      n = integer()
    )
  )
}

.count_high_level <- function(data, by) {
  groups <- switch(
    by,
    token = "token",
    pos = "pos",
    token_pos = c("token", "pos")
  )
  if (nrow(data) == 0L) {
    return(.empty_high_level_count(by))
  }

  result <- stats::aggregate(
    rep.int(1L, nrow(data)),
    by = data[groups],
    FUN = sum
  )
  names(result)[[ncol(result)]] <- "n"
  result$n <- as.integer(result$n)

  order_arguments <- c(
    list(-result$n),
    unname(result[groups]),
    list(method = "radix", na.last = TRUE)
  )
  result <- result[do.call(order, order_arguments), , drop = FALSE]
  row.names(result) <- NULL
  result
}
