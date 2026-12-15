#' Find the lowest-drawdown-risk portfolio on a five-percent weight grid
#'
#' Enumerate all long-only allocations of one to five assets in increments of
#' 5%, with at least 5% in every asset. Use *common* moving-block-bootstrap
#' historical-day scenarios to choose the allocation with the smallest
#' simulated probability of a maximum drawdown of at least 20%.
#'
#' @param returns Character vector of 1--5 Yahoo Finance ticker symbols, or a
#'   numeric matrix of historical daily simple returns (days by assets). For
#'   ticker symbols, the same five-year adjusted-price downloader used by
#'   [my_portfolio()] is used. Matrix inputs are useful for offline testing.
#' @param initial_value Positive initial portfolio value.
#' @param horizon Positive integer of simulated trading days, at most 500.
#' @param n_sim Positive integer number of bootstrap scenarios.
#' @param threshold Maximum drawdown cutoff in between 0 and 1; default 0.20.
#' @param block_size Positive integer number of historical trading days per
#'   resampled block, at most the number of historical return rows.
#'
#' @details Portfolio weights are limited to multiples of 0.05, each at least
#'   0.05. All candidate allocations use identical block-bootstrap index
#'   samples, preserving within-block and cross-asset relationships. Each
#'   portfolio is rebalanced to target weights daily, consistent with
#'   [my_portfolio()]. The objective is the simulated fraction of paths with
#'   maximum drawdown >= 0.20. Ties are resolved by lower mean maximum
#'   drawdown, then higher mean terminal value, then enumeration order.
#'   VaR and ES are measured as fractions of starting wealth using terminal
#'   losses (negative loss indicates a gain). The displayed ending amount is
#'   the **mean** terminal portfolio value across simulations.
#'   Incomplete/unavailable ticker histories produce `error: data not complete`;
#'   more than five tickers produce `error: too much ticket`; and a horizon
#'   greater than 500 produces `error: horizon out of bond`. Independent
#'   validation messages are combined, separated by newlines. The original
#'   requested message spelling is preserved.
#'
#' @return A `riskpath_build_result` list with `weights` (named numeric vector),
#'   `tickers`, `VaR`, `ES`, `mean_max_decline`,
#'   `probability_20pct_decline`, `ending_amount` (mean terminal value),
#'   `initial_value`, `horizon`, `n_sim`, `block_size`, and
#'   `n_combinations`. Printing it displays the requested statistics.
#'
#' @examples
#' set.seed(123)
#' x <- matrix(rnorm(300, sd = 0.01), ncol = 3)
#' colnames(x) <- c("A", "B", "C")
#' ans <- build_portfolio(x, 10000, 30, 100, 5)
#' ans$weights
#' print(ans)
#' @useDynLib riskpath, .registration = TRUE
#' @importFrom Rcpp evalCpp
#' @export
build_portfolio <- function(returns, initial_value, horizon,
                            n_sim, block_size, threshold = 0.20) {
  .validate_probability(threshold, "threshold", inclusive = TRUE)
  problems <- character()
  add_problem <- function(message) {
    problems <<- unique(c(problems, message))
  }
  
  if (is.numeric(horizon) && length(horizon) == 1L &&
      !is.na(horizon) && is.finite(horizon) && horizon > 500) {
    add_problem("error: horizon out of bond")
  }
  
  history <- NULL
  if (is.character(returns)) {
    n_assets <- length(returns)
    if (n_assets > 5L) add_problem("error: too much ticket")
    if (n_assets == 0L) add_problem("error: data not complete")
    valid_names <- !anyNA(returns) &&
      all(grepl("^[A-Za-z0-9.^_-]+$", returns))
    if (!valid_names) add_problem("error: data not complete")
    tickers <- toupper(returns)
    if (anyDuplicated(tickers)) add_problem("returns must not contain duplicate ticker symbols")
    if (n_assets >= 1L && n_assets <= 5L && valid_names &&
        !anyDuplicated(tickers)) {
      history <- tryCatch(.download_returns(tickers), error = function(e) NULL)
      if (is.null(history)) add_problem("error: data not complete")
    }
  } else if (is.matrix(returns)) {
    n_assets <- ncol(returns)
    if (n_assets > 5L) add_problem("error: too much ticket")
    valid_matrix <- is.numeric(returns) && nrow(returns) >= 1L &&
      ncol(returns) >= 1L && all(is.finite(returns)) &&
      all(returns > -1)
    if (!valid_matrix) add_problem("error: data not complete")
    if (valid_matrix) history <- returns
    tickers <- colnames(returns)
    if (is.null(tickers)) tickers <- paste0("Asset", seq_len(n_assets))
  } else {
    add_problem("error: data not complete")
    tickers <- character()
  }
  
  if (!is.numeric(initial_value) || length(initial_value) != 1L ||
      !is.finite(initial_value) || initial_value <= 0) {
    add_problem("initial_value must be a positive finite number")
  }
  if (!.is_positive_integer(horizon)) {
    add_problem("horizon must be a positive integer")
  }
  if (!.is_positive_integer(n_sim)) {
    add_problem("n_sim must be a positive integer")
  }
  if (!.is_positive_integer(block_size)) {
    add_problem("block_size must be a positive integer")
  } else if (!is.null(history) && block_size > nrow(history)) {
    add_problem("block_size must not exceed the number of historical return days")
  }
  if (length(problems)) stop(paste(problems, collapse = "\n"), call. = FALSE)
  
  # Generate the common historical-day scenarios ONCE, instead of calling
  # my_portfolio() separately for every possible weight combination.
  n_blocks <- ceiling(horizon / block_size)
  indices <- matrix(0L, nrow = horizon, ncol = n_sim)
  for (sim in seq_len(n_sim)) {
    starts <- sample.int(nrow(history) - block_size + 1L,
                         n_blocks, replace = TRUE)
    idx <- rep(starts, each = block_size) +
      rep(seq_len(block_size) - 1L, times = n_blocks)
    indices[, sim] <- idx[seq_len(horizon)]
  }
  
  # Integer units: 1 = 5%; each asset has >=1 unit; total units = 20.
  weights <- .riskpath_weight_grid(ncol(history))
  opt <- riskpath_optimize_cpp(history, indices, weights, initial_value, threshold)
  best_idx <- opt$best_index
  best_weights <- as.numeric(weights[best_idx, ])
  names(best_weights) <- tickers
  
  # Re-evaluate ONLY the winner on exactly the same historical-day paths.
  winner <- riskpath_winner_cpp(history, indices, best_weights,
                                initial_value)
  losses <- 1 - winner$terminal_values / initial_value
  VaR <- unname(stats::quantile(losses, probs = 0.95))
  ES <- mean(losses[losses >= VaR])
  
  structure(list(
    tickers = tickers,
    weights = best_weights,
    VaR = VaR,
    ES = ES,
    mean_max_decline = mean(winner$maximum_drawdowns),
    probability_drawdown_ge_threshold = mean(winner$maximum_drawdowns >= threshold),
    probability_20pct_decline = mean(winner$maximum_drawdowns >= 0.20),
    ending_amount = mean(winner$terminal_values),
    initial_value = initial_value,
    horizon = horizon,
    n_sim = n_sim,
    block_size = block_size,
    threshold = threshold,
    n_combinations = nrow(weights)
  ), class = "riskpath_build_result")
}

# Enumerate integer compositions of 20 into k strictly positive parts.
# Using integer arithmetic prevents floating point sum errors.
.riskpath_weight_grid <- function(k) {
  if (k == 1L) return(matrix(1, nrow = 1L, ncol = 1L))
  cuts <- utils::combn(1:19, k - 1L)
  units <- rbind(cuts[1L, , drop = FALSE],
                 cuts[-1L, , drop = FALSE] - cuts[-(k - 1L), , drop = FALSE],
                 20L - cuts[k - 1L, ])
  t(units) / 20
}

#' Print optimized portfolio weights and risk statistics
#' @param x A result returned by [build_portfolio()].
#' @param ... Unused.
#' @return `x`, invisibly.
#' @export
print.riskpath_build_result <- function(x, ...) {
  threshold <- if (is.null(x$threshold)) 0.20 else x$threshold
  cat(sprintf("Optimal portfolio (minimum probability of >=%g%% drawdown)\n",
              threshold * 100))
  for (i in seq_along(x$weights)) {
    cat(sprintf("  %s: %.0f%%\n", names(x$weights)[i],
                100 * x$weights[i]))
  }
  cat(sprintf("95%% VaR: %.2f%%\n", 100 * x$VaR))
  cat(sprintf("95%% ES: %.2f%%\n", 100 * x$ES))
  cat(sprintf("Mean maximum drawdown: %.2f%%\n",
              100 * x$mean_max_decline))
  cat(sprintf("Probability of >=%g%% drawdown: %.2f%%\n",
              threshold * 100, 100 * x$probability_drawdown_ge_threshold))
  cat(sprintf("Mean ending amount: %.2f\n", x$ending_amount))
  invisible(x)
}
