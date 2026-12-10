% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{my_portfolio}
\alias{my_portfolio}
\title{Simulate a portfolio with a moving block bootstrap}
\usage{my_portfolio(returns, weights, initial_value, horizon, n_sim, block_size)}
\arguments{
\item{returns}{A vector of 1 to 5 Yahoo Finance ticker symbols, or a numeric matrix of historical simple daily returns with days in rows and assets in columns. For symbols, adjusted closes are retrieved for the preceding five years.}
\item{weights}{Nonnegative finite numeric weights in asset order, summing to one within tolerance 1e-8.}
\item{initial_value}{Positive initial portfolio balance.}
\item{horizon}{Positive integer number of simulated future trading days.}
\item{n_sim}{Positive integer number of trajectories.}
\item{block_size}{Positive integer number of consecutive days per block, at most the number of historical return observations.}
}
\value{A \code{riskpath_result} list with \code{paths} (\code{(horizon + 1) x n_sim} matrix), \code{metrics}, \code{tickers}, \code{weights}, \code{initial_value}, \code{horizon}, \code{n_sim}, \code{block_size}, and \code{n_observations}, plus \code{plot} (combined three-panel figure) and \code{plots} (individual ggplot objects).}
\description{Resamples consecutive blocks of historical daily returns jointly across assets, using daily fixed-weight rebalancing.}
\details{For ticker inputs, downloads five years of Yahoo Finance adjusted close data. The same sampled historical dates are used across all assets. Does not model trading costs, taxes, or future regime changes. Results are simulations, not guaranteed predictions.}
\examples{
set.seed(123)
historical <- matrix(rnorm(300, sd = 0.01), ncol = 3)
out <- my_portfolio(historical, c(0.3, 0.4, 0.3), 10000, 30, 50, 5)
dim(out$paths)
out$metrics
out$plot
}
