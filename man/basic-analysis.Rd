\name{basic-analysis}
\alias{tokenize}
\alias{tokenize_hangul}
\alias{pos}
\alias{pos_tag}
\title{Python-Compatible Basic HanDic Analysis APIs}
\usage{
tokenize(text, dicdir = NULL, mecab = NULL)

tokenize_hangul(text, mode = "base", dicdir = NULL, mecab = NULL)

pos(text, dicdir = NULL, mecab = NULL)

pos_tag(text, dicdir = NULL, mecab = NULL)
}
\arguments{
\item{text}{A length-one UTF-8 character value.}
\item{mode}{Base-form mode or surface-form mode.}
\item{dicdir}{Optional HanDic binary dictionary directory.}
\item{mecab}{Optional MeCab executable path or command name.}
}
\value{
\code{tokenize()} and \code{tokenize_hangul()} return character vectors.
\code{pos()} and \code{pos_tag()} return data frames with character columns
\code{token} and \code{pos}.
}
\description{
Basic analysis functions compatible with the corresponding handic-py APIs.
}
