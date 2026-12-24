.hangul_syllable_first <- 0xAC00L
.hangul_syllable_last <- 0xD7A3L
.hangul_leading_first <- 0x1100L
.hangul_vowel_first <- 0x1161L
.hangul_trailing_first <- 0x11A7L
.hangul_leading_count <- 19L
.hangul_vowel_count <- 21L
.hangul_trailing_count <- 28L
.hangul_syllables_per_leading <-
  .hangul_vowel_count * .hangul_trailing_count
.leading_compatibility_jamo <- c(
  0x3131L, 0x3132L, 0x3134L, 0x3137L, 0x3138L, 0x3139L, 0x3141L,
  0x3142L, 0x3143L, 0x3145L, 0x3146L, 0x3147L, 0x3148L, 0x3149L,
  0x314AL, 0x314BL, 0x314CL, 0x314DL, 0x314EL
)
.trailing_compatibility_jamo <- c(
  0x3131L, 0x3132L, 0x3133L, 0x3134L, 0x3135L, 0x3136L, 0x3137L,
  0x3139L, 0x313AL, 0x313BL, 0x313CL, 0x313DL, 0x313EL, 0x313FL,
  0x3140L, 0x3141L, 0x3142L, 0x3144L, 0x3145L, 0x3146L, 0x3147L,
  0x3148L, 0x314AL, 0x314BL, 0x314CL, 0x314DL, 0x314EL
)

.single_jamo_to_compatibility <- function(point) {
  if (point >= .hangul_leading_first &&
      point < .hangul_leading_first + .hangul_leading_count) {
    return(.leading_compatibility_jamo[
      point - .hangul_leading_first + 1L
    ])
  }
  if (point >= .hangul_vowel_first &&
      point < .hangul_vowel_first + .hangul_vowel_count) {
    return(0x314FL + point - .hangul_vowel_first)
  }
  if (point > .hangul_trailing_first &&
      point < .hangul_trailing_first + .hangul_trailing_count) {
    return(.trailing_compatibility_jamo[
      point - .hangul_trailing_first
    ])
  }
  point
}

# .validate_text_scalar <- function(text) {
#   if (!is.character(text) || length(text) != 1 || is.na(text)) {
#     stop("text must be a non-NA character scalar.", call. = FALSE)
#   }
#   if (!validUTF8(text)) {
#     stop("text must be valid UTF-8.", call. = FALSE)
#   }
#   enc2utf8(text)
# }
.validate_text_scalar <- function(text) {
  if (
    !is.character(text) ||
      length(text) != 1L ||
      is.na(text)
  ) {
    stop(
      "text must be a non-NA character scalar.",
      call. = FALSE
    )
  }

  if (identical(Encoding(text), "bytes")) {
    stop(
      "text must not use bytes encoding.",
      call. = FALSE
    )
  }

  if (!validEnc(text)) {
    stop(
      "text has an invalid encoding.",
      call. = FALSE
    )
  }

  text <- iconv(
    text,
    from = "",
    to = "UTF-8",
    sub = NA
  )

  if (is.na(text) || !validUTF8(text)) {
    stop(
      "text must be convertible to valid UTF-8.",
      call. = FALSE
    )
  }

  text
}

#' Convert modern Hangul syllables to HanDic Jamo
#'
#' Decomposes characters in the Hangul Syllables block into canonical
#' leading, vowel, and optional trailing Jamo. Other characters are retained.
#'
#' @param text A length-one UTF-8 character value.
#' @return A length-one UTF-8 character value.
#' @export
hangul_to_jamo <- function(text) {
  text <- .validate_text_scalar(text)
  points <- utf8ToInt(text)
  if (length(points) == 0) {
    return("")
  }

  output <- vector("list", length(points))
  for (i in seq_along(points)) {
    point <- points[[i]]
    if (point < .hangul_syllable_first || point > .hangul_syllable_last) {
      output[[i]] <- point
      next
    }

    offset <- point - .hangul_syllable_first
    leading <- offset %/% .hangul_syllables_per_leading
    trailing <- offset %% .hangul_trailing_count
    vowel <- (offset %% .hangul_syllables_per_leading) %/%
      .hangul_trailing_count

    decomposed <- c(
      .hangul_leading_first + leading,
      .hangul_vowel_first + vowel
    )
    if (trailing != 0) {
      decomposed <- c(
        decomposed,
        .hangul_trailing_first + trailing
      )
    }
    output[[i]] <- decomposed
  }

  value <- intToUtf8(unlist(output, use.names = FALSE))
  Encoding(value) <- "UTF-8"
  value
}

.jamo_to_hangul <- function(text) {
  text <- .validate_text_scalar(text)
  points <- utf8ToInt(text)
  if (length(points) == 0) {
    return("")
  }

  output <- integer()
  i <- 1L
  while (i <= length(points)) {
    leading <- points[[i]]
    has_leading <- leading >= .hangul_leading_first &&
      leading < .hangul_leading_first + .hangul_leading_count
    has_vowel <- i + 1L <= length(points) &&
      points[[i + 1L]] >= .hangul_vowel_first &&
      points[[i + 1L]] < .hangul_vowel_first + .hangul_vowel_count

    if (!has_leading || !has_vowel) {
      output <- c(output, .single_jamo_to_compatibility(leading))
      i <- i + 1L
      next
    }

    leading_index <- leading - .hangul_leading_first
    vowel_index <- points[[i + 1L]] - .hangul_vowel_first
    trailing_index <- 0L
    consumed <- 2L
    if (i + 2L <= length(points)) {
      trailing <- points[[i + 2L]]
      if (trailing > .hangul_trailing_first &&
          trailing < .hangul_trailing_first + .hangul_trailing_count) {
        trailing_index <- trailing - .hangul_trailing_first
        consumed <- 3L
      }
    }

    syllable <- .hangul_syllable_first +
      leading_index * .hangul_syllables_per_leading +
      vowel_index * .hangul_trailing_count +
      trailing_index
    output <- c(output, syllable)
    i <- i + consumed
  }

  value <- intToUtf8(output)
  Encoding(value) <- "UTF-8"
  value
}
