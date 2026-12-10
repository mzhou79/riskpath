% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{riskpath_metrics}
\alias{riskpath_metrics}
\title{Summarize simulated portfolio risk}
\usage{riskpath_metrics(paths, confidence = 0.95, threshold = 0.2)}
\arguments{
\item{paths}{Positive numeric matrix of portfolio values (time by simulation), or a \code{my_portfolio()} result.}
\item{confidence}{VaR quantile probability strictly between 0 and 1.}
\item{threshold}{Maximum drawdown cutoff between 0 and 1 inclusive.}
}
\value{A list with \code{VaR}, \code{ES}, \code{mean_max_decline}, and \code{probability_drawdown_ge_threshold}, plus the backwards-compatible \code{probability_20pct_decline} (both represent the supplied threshold, default 0.20).}
\description{Computes terminal-loss value at risk, expected shortfall, average maximum drawdown, and probability of crossing a drawdown cutoff.}
\details{A terminal loss equals 1 minus terminal value divided by initial value, so gains produce negative losses.}
\examples{
p <- rbind(c(100, 100), c(90, 110), c(80, 105))
riskpath_metrics(p)
}
