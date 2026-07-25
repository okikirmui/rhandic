\name{hangul_to_jamo}
\alias{hangul_to_jamo}
\title{Convert modern Hangul syllables to HanDic Jamo}
\usage{
hangul_to_jamo(text)
}
\arguments{
\item{text}{A length-one UTF-8 character value.}
}
\value{A length-one UTF-8 character value.}
\description{
Decomposes Hangul syllables into canonical leading, vowel, and optional
trailing Jamo while retaining all other characters.
}
