\name{parse}
\alias{parse}
\title{Parse Korean text with MeCab and HanDic}
\usage{
parse(text, dicdir = NULL, mecab = NULL)
}
\arguments{
\item{text}{A length-one UTF-8 character value.}
\item{dicdir}{Optional HanDic binary dictionary directory.}
\item{mecab}{Optional MeCab executable path or command name.}
}
\value{A UTF-8 character scalar containing raw MeCab output.}
\description{
Converts modern Hangul syllables to canonical Jamo, invokes MeCab with
HanDic, and returns raw output including all feature fields and the EOS line.
}
