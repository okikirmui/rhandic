#' Parse Korean text with MeCab and HanDic
#'
#' Converts modern Hangul syllables to the Jamo representation required by
#' HanDic and returns unmodified raw MeCab output, including all dictionary
#' feature fields and the final `EOS` line.
#'
#' @param text A length-one UTF-8 character value.
#' @param dicdir Optional HanDic binary dictionary directory.
#' @param mecab Optional MeCab executable path or command name.
#' @return A length-one UTF-8 character value containing raw MeCab output.
#' @export
parse <- function(text, dicdir = NULL, mecab = NULL) {
  text <- .validate_text_scalar(text)
  dictionary <- handic_dictionary_path(dicdir)
  executable <- mecab_executable(mecab)
  if (!nzchar(text)) {
    value <- "EOS\n"
    Encoding(value) <- "UTF-8"
    return(value)
  }
  jamo <- hangul_to_jamo(text)

  .run_mecab_cli(
    input = jamo,
    dicdir = dictionary,
    mecab = executable
  )
}
