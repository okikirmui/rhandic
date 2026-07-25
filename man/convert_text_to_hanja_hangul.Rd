\name{convert_text_to_hanja_hangul}
\alias{convert_text_to_hanja_hangul}
\title{Convert Korean Text to Mixed Hanja and Hangul}
\usage{
convert_text_to_hanja_hangul(text, dicdir = NULL, mecab = NULL)
}
\arguments{
\item{text}{A length-one UTF-8 character value.}
\item{dicdir}{Optional HanDic binary dictionary directory.}
\item{mecab}{Optional MeCab executable path or command name.}
}
\value{
A length-one UTF-8 character value containing mixed Hanja and composed
Hangul. \code{NA_character_} is returned unchanged.
}
\description{
Parses the complete input with HanDic, uses the dictionary's Hanja feature
when available, and otherwise uses the MeCab surface. Original whitespace,
punctuation, ASCII text, and unparsed source characters are retained.
}
\details{
HanDic selects one dictionary analysis and cannot resolve every contextual
homonym. For example, 자신 may mean either 自信 or 自身, so the returned Hanja
may differ from the writer's intended meaning.
}
\examples{
\dontrun{
convert_text_to_hanja_hangul(
  "공기 진짜 좋다.",
  dicdir = "/path/to/handic/dicdir"
)
# "空氣 眞짜 좋다."
}
}
