% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{plot_riskpath_paths}
\alias{plot_riskpath_paths}
\title{Plot simulated portfolio paths and terminal percentiles}
\usage{plot_riskpath_paths(paths)}
\arguments{\item{paths}{A positive numeric matrix of paths or \code{my_portfolio()} result.}}
\value{A ggplot object.}
\description{Shows all simulated paths and straight guides to five terminal-value percentiles.}
\examples{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("scales", quietly = TRUE)) {
  plot_riskpath_paths(rbind(c(100, 100), c(90, 110), c(80, 105)))
}
}
