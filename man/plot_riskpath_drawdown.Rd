% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{plot_riskpath_drawdown}
\alias{plot_riskpath_drawdown}
\title{Plot maximum portfolio drawdowns}
\usage{plot_riskpath_drawdown(paths, threshold = 0.2, bins = 60L)}
\arguments{
\item{paths}{A positive numeric matrix of paths or \code{my_portfolio()} result.}
\item{threshold}{Drawdown cutoff between zero and one inclusive.}
\item{bins}{Positive integer number of histogram bins.}
}
\value{A ggplot object.}
\description{Shows the distribution of maximum portfolio drawdowns, the mean, and a threshold.}
\examples{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("scales", quietly = TRUE)) {
  plot_riskpath_drawdown(rbind(c(100, 100), c(90, 110), c(80, 105)))
}
}
