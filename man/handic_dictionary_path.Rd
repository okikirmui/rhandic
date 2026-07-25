\name{handic_dictionary_path}
\alias{handic_dictionary_path}
\title{Locate and validate a HanDic dictionary}
\usage{
handic_dictionary_path(path = NULL)
}
\arguments{
\item{path}{Optional path to a HanDic binary dictionary directory.}
}
\value{A normalized absolute dictionary path.}
\description{
Locates HanDic from an explicit path, an R option, an environment variable,
or a dictionary bundled with the package, and validates its required files.
}
