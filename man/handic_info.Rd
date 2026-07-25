\name{handic_info}
\alias{handic_dicdir}
\alias{handic_version}
\alias{handic_check}
\alias{print.rmecabhandic_check}
\title{Inspect and Diagnose the HanDic Setup}
\usage{
handic_dicdir(path = NULL)

handic_version(dicdir = NULL)

handic_check()

\method{print}{rmecabhandic_check}(x, ...)
}
\arguments{
\item{path}{Optional explicit HanDic dictionary directory.}
\item{dicdir}{Optional explicit HanDic dictionary directory.}
\item{x}{A setup diagnostic object.}
\item{...}{Unused additional arguments.}
}
\value{
\code{handic_dicdir()} and \code{handic_version()} return character scalars.
\code{handic_check()} returns a structured list containing an \code{ok} flag,
MeCab and dictionary paths and versions, required-file checks, and UTF-8 parse
test results. The print method returns its input invisibly.
}
\description{
Reports the active HanDic path and version or performs a read-only diagnostic
of the complete rmecabhandic setup.
}
