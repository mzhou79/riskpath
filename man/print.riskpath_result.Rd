% Generated from Roxygen comments in R/; run devtools::document() to refresh.
\name{print.riskpath_result}
\alias{print.riskpath_result}
\title{Print a portfolio simulation result with risk metrics and plots}
\usage{\method{print}{riskpath_result}(x, ...)}
\arguments{\item{x}{An object returned by \code{my_portfolio()}.}\item{...}{Unused.}}
\value{\code{x}, invisibly.}
\description{Displays VaR, expected shortfall, mean maximum drawdown, the probability of a drawdown of at least 20 percent, and the combined three-panel plot. Prints a summary of a portfolio moving-block bootstrap result.}
