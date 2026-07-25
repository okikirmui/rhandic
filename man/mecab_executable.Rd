\name{mecab_executable}
\alias{mecab_executable}
\title{Locate the MeCab command-line executable}
\usage{
mecab_executable(path = NULL)
}
\arguments{
\item{path}{Optional path or command name for MeCab.}
}
\value{A normalized executable path.}
\description{
Locates MeCab from an explicit value, an R option, an environment variable,
or the process PATH.
}
