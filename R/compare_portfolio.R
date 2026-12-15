#' Compare two user-defined portfolios
#'
#' @description
#' Run [my_portfolio()] separately for two user-specified portfolios and
#' display the simulated risk statistics side by side. Both portfolios use
#' the same initial value, horizon, simulation count, and block size.
#'
#' @param returns1 Character vector of 1 to 5 ticker symbols for portfolio 1,
#'   or a numeric matrix of daily simple returns (assets in columns).
#' @param weights1 Numeric weights for portfolio 1, matching its assets and
#'   summing to 1.
#' @param returns2 Character vector of 1 to 5 ticker symbols for portfolio 2,
#'   or a numeric matrix of daily simple returns (assets in columns).
#' @param weights2 Numeric weights for portfolio 2, matching its assets and
#'   summing to 1.
#' @param initial_value Positive initial investment for each portfolio.
#' @param horizon Number of simulated trading days, at most 500.
#' @param n_sim Number of bootstrap paths for each portfolio.
#' @param block_size Length of each resampled block in trading days.
#' @param threshold Maximum drawdown cutoff in between 0 and 1; default 0.20.
#'
#' @return An object of class `riskpath_comparison` containing `portfolio1`
#'   and `portfolio2` (the original [my_portfolio()] results), and `summary`
#'   (a data frame with metrics for both portfolios). Printing this object
#'   displays side-by-side results, including 95% VaR, 95% ES, mean maximum
#'   drawdown, and the probability of a drawdown of at least 20%.
#' @details
#' A portfolio with more than five assets reports `error: too many ticket`;
#'   weights not adding to 1 report `error, weights not equal to 1`.
#'   Both validation errors may be reported together. Other input errors
#'   (including unavailable price data) are reported by [my_portfolio()].
#'   The two simulations are independent; for exact matched scenarios a
#'   shared-bootstrap implementation would be needed.
#' @examples
#' set.seed(123)
#' x <- matrix(rnorm(400, sd = 0.01), ncol = 2)
#' y <- matrix(rnorm(400, sd = 0.012), ncol = 2)
#' comparison <- compare_portfolio(x, c(0.4, 0.6), y, c(0.5, 0.5),
#'                                 10000, 20, 50, 5)
#' print(comparison)
#' @export
compare_portfolio <- function(returns1, weights1, returns2, weights2,
                              initial_value, horizon, n_sim, block_size, threshold = 0.20) {
  .validate_probability(threshold, 'threshold', inclusive = TRUE)
  issues <- character()
  for (j in 1:2) {
    assets <- if (j == 1L) returns1 else returns2
    weights <- if (j == 1L) weights1 else weights2
    asset_count <- if (is.matrix(assets)) ncol(assets) else length(assets)
    if (asset_count > 5L) {
      issues <- c(issues, "error: too many ticket")
    }
    if (!is.numeric(weights) || anyNA(weights) ||
        any(!is.finite(weights)) || abs(sum(weights) - 1) > 1e-8) {
      issues <- c(issues, "error, weights not equal to 1")
    }
  }
  if (length(issues)) {
    stop(paste(unique(issues), collapse = "\n"), call. = FALSE)
  }
  
  first <- my_portfolio(returns1, weights1, initial_value,
                        horizon, n_sim, block_size, threshold = threshold)
  second <- my_portfolio(returns2, weights2, initial_value,
                         horizon, n_sim, block_size, threshold = threshold)
  
  summary <- data.frame(
    metric = c("95% VaR", "95% ES", "Mean maximum drawdown",
               sprintf("Probability of >=%g%% drawdown", threshold * 100)),
    portfolio1 = c(first$metrics$VaR, first$metrics$ES,
                   first$metrics$mean_max_decline,
                   first$metrics$probability_drawdown_ge_threshold),
    portfolio2 = c(second$metrics$VaR, second$metrics$ES,
                   second$metrics$mean_max_decline,
                   second$metrics$probability_drawdown_ge_threshold),
    check.names = FALSE
  )
  structure(list(portfolio1 = first, portfolio2 = second, summary = summary,
                 threshold = threshold),
            class = "riskpath_comparison")
}

#' Print a portfolio comparison
#' @param x Object returned by [compare_portfolio()].
#' @param ... Unused.
#' @return `x`, invisibly.
#' @export
print.riskpath_comparison <- function(x, ...) {
  first <- x$portfolio1
  second <- x$portfolio2
  cat("Portfolio moving-block bootstrap comparison\n")
  cat(sprintf("%-34s %-31s %s\n", "", "Portfolio 1", "Portfolio 2"))
  cat(sprintf("%-34s %-31s %s\n", "Assets",
              paste(first$tickers, collapse = ", "),
              paste(second$tickers, collapse = ", ")))
  cat(sprintf("%-34s %-31s %s\n", "Weights",
              paste(sprintf("%.0f%%", first$weights * 100), collapse = ", "),
              paste(sprintf("%.0f%%", second$weights * 100), collapse = ", ")))
  cat(sprintf("%-34s %-31s %s\n", "Simulated paths",
              first$n_sim, second$n_sim))
  cat(sprintf("%-34s %-31s %s\n", "Trading days",
              first$horizon, second$horizon))
  for (i in seq_len(nrow(x$summary))) {
    cat(sprintf("%-34s %-31s %s\n", x$summary$metric[i],
                sprintf("%.2f%%", 100 * x$summary$portfolio1[i]),
                sprintf("%.2f%%", 100 * x$summary$portfolio2[i])))
  }
  invisible(x)
}
