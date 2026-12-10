% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{plot_riskpath_var}
\alias{plot_riskpath_var}
\title{Plot terminal portfolio losses}
\usage{plot_riskpath_var(paths, confidence = 0.95, bins = 60L)}
\arguments{
\item{paths}{A positive numeric matrix of paths or \code{my_portfolio()} result.}
\item{confidence}{VaR quantile probability strictly between zero and one.}
\item{bins}{Positive integer number of histogram bins.}
}
\value{A ggplot object.}
\description{Visualizes the distribution of terminal losses and their VaR cutoff.}
\examples{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("scales", quietly = TRUE)) {
  plot_riskpath_var(rbind(c(100, 100), c(90, 110), c(80, 105)))
}
}
