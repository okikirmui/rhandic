.handic_feature_schema <- c(
  pos1 = 1L,
  pos2 = 2L,
  pos3 = 3L,
  conjugation_base = 4L,
  connection = 5L,
  lemma = 6L,
  surface = 7L,
  hanja = 8L,
  note = 9L,
  level = 10L,
  sejong_pos = 11L
)

.parse_feature_csv <- function(feature) {
  tryCatch(
    scan(
      text = feature,
      what = character(),
      sep = ",",
      quote = "\"",
      allowEscapes = TRUE,
      quiet = TRUE,
      comment.char = ""
    ),
    error = function(error) {
      stop(
        "Could not parse a HanDic feature record: ",
        conditionMessage(error),
        call. = FALSE
      )
    }
  )
}

.feature_value <- function(fields, name, default = "*") {
  index <- unname(.handic_feature_schema[[name]])
  if (is.null(index) || length(fields) < index) {
    return(default)
  }
  fields[[index]]
}

.feature_is_missing <- function(value) {
  is.null(value) || length(value) == 0L || is.na(value) ||
    !nzchar(value) || identical(value, "*")
}

.parse_mecab_nodes <- function(raw_output) {
  lines <- strsplit(raw_output, "\n", fixed = TRUE)[[1L]]
  lines <- sub("\r$", "", lines)
  lines <- lines[nzchar(lines) & lines != "EOS"]

  nodes <- vector("list", length(lines))
  count <- 0L
  for (line in lines) {
    tab <- regexpr("\t", line, fixed = TRUE)[[1L]]
    if (tab <= 1L || tab >= nchar(line)) {
      stop(
        "Malformed MeCab node: ",
        line,
        call. = FALSE
      )
    }
    # if (tab < 0L) {
    #   next
    # }

    count <- count + 1L
    nodes[[count]] <- list(
      surface = substr(line, 1L, tab - 1L),
      feature = substr(line, tab + 1L, nchar(line)),
      fields = .parse_feature_csv(substr(line, tab + 1L, nchar(line)))
    )
  }

  if (count == 0L) {
    return(list())
  }
  nodes[seq_len(count)]
}

.empty_token_pos <- function() {
  data.frame(
    token = character(),
    pos = character(),
    stringsAsFactors = FALSE
  )
}

.token_pos_data_frame <- function(tokens, tags) {
  data.frame(
    token = unname(as.character(tokens)),
    pos = unname(as.character(tags)),
    stringsAsFactors = FALSE
  )
}
