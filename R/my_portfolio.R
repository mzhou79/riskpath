#' Simulate a portfolio with a moving block bootstrap
#'
#' Obtain returns for up to five financial instruments, or provide an existing
#' daily-return matrix, then simulate daily-rebalanced portfolio paths by
#' resampling blocks of consecutive historical trading days.
#'
#' @param returns A character vector containing 1 to 5 Yahoo Finance ticker
#'   symbols (e.g., `c("QQQ", "VOO", "SCHD")`), or a numeric matrix of
#'   historical daily *simple* returns (rows = trading days, columns = assets).
#'   With symbols, adjusted daily closes are retrieved for the five years ending
#'   today. Downloaded prices can change over time and require an internet
#'   connection. Matrix inputs do not require internet access.
#' @param weights Numeric asset weights in the same order as `returns`. Each must
#'   be finite and nonnegative, and the weights must sum to 1 (tolerance `1e-8`).
#' @param initial_value Positive finite initial portfolio value.
#' @param horizon Positive integer: number of future trading days to simulate,
#'   at most 500.
#' @param n_sim Positive integer: number of bootstrap paths to generate.
#' @param threshold Maximum drawdown cutoff in between 0 and 1; default 0.20.
#' @param block_size Positive integer: length of each sampled block, no larger
#'   than the number of historical return rows.
#'
#' @return A list of class `riskpath_result` with `paths` (numeric matrix of
#'   `(horizon + 1)` rows by `n_sim` columns, including day zero), `metrics`
#'   (95-percent VaR and expected shortfall of terminal percentage loss, mean
#'   maximum drawdown, and probability of a maximum drawdown of at least 20%),
#'   `tickers`, `weights`, `initial_value`, `horizon`, `n_sim`, `block_size`,
#'   and `n_observations`. Printing the result displays only the numeric risk
#'   summary. Call [plot_portfolio()] on the result to create the three plots
#'   without rerunning the simulation.
#' @details Input validation can report multiple errors in one message. A
#'   portfolio whose weights do not sum to 1 reports
#'   `error: sum of weights must equal to 1`; unavailable or incomplete ticker
#'   history reports `error: data not complete`; a horizon over 500 reports
#'   `error: horizon out of bond` (spelling retained as requested).
#'   As in the midterm project, moving-block bootstrap draws starting
#'   positions uniformly with replacement, samples the *same historical days*
#'   across all assets, and concatenates complete blocks until the horizon is
#'   filled. This retains within-block serial and contemporaneous cross-asset
#'   dependence. The portfolio is rebalanced to the original weights each
#'   trading day. Fees, taxes, dividends not reflected in adjusted prices,
#'   transaction costs, and future regime changes are not modeled.
#'   Simulated risk is not a forecast guarantee.
#' @examples
#' set.seed(123)
#' historical <- matrix(rnorm(300, sd = 0.01), ncol = 3)
#' out <- my_portfolio(historical, c(0.3, 0.4, 0.3), 10000, 30, 50, 5)
#' dim(out$paths)
#' out$metrics
#' plot_portfolio(out)
#' @export
my_portfolio <- function(returns, weights, initial_value, horizon,
                         n_sim, block_size, threshold = 0.20) {
  .validate_probability(threshold, 'threshold', inclusive = TRUE)
  problems <- character()
  add_problem <- function(message) {
    problems <<- unique(c(problems, message))
  }
  
  # Collect independent input errors rather than stopping at the first one.
  if (!is.numeric(weights) || anyNA(weights) ||
      any(!is.finite(weights))) {
    add_problem("error: sum of weights must equal to 1")
  } else {
    if (abs(sum(weights) - 1) > 1e-8) {
      add_problem("error: sum of weights must equal to 1")
    }
    if (any(weights < 0)) {
      add_problem("weights must be nonnegative")
    }
  }
  if (is.numeric(horizon) && length(horizon) == 1L &&
      !is.na(horizon) && is.finite(horizon) && horizon > 500) {
    add_problem("error: horizon out of bond")
  }
  
  if (is.character(returns)) {
    if (length(returns) < 1L || length(returns) > 5L) {
      add_problem("returns must contain 1 to 5 valid ticker symbols")
    }
    if (anyNA(returns) || any(!grepl("^[A-Za-z0-9.^_-]+$", returns))) {
      add_problem("error: data not complete")
    }
    tickers <- toupper(returns)
    if (anyDuplicated(tickers)) {
      add_problem("returns must not contain duplicate ticker symbols")
    }
    if (length(weights) != length(tickers)) {
      add_problem("weights must match the number of assets")
    }
    
    # Skip download when ticker syntax/count/duplicates are already invalid,
    # but still report the other independent validation failures above.
    ticker_ok <- length(tickers) >= 1L && length(tickers) <= 5L &&
      !anyNA(tickers) && all(grepl("^[A-Za-z0-9.^_-]+$", tickers)) &&
      !anyDuplicated(tickers)
    history <- NULL
    if (ticker_ok) {
      history <- tryCatch(.download_returns(tickers), error = function(e) NULL)
      if (is.null(history)) {
        add_problem("error: data not complete")
      }
    }
  } else {
    .validate_return_matrix(returns)
    if (ncol(returns) > 5L) {
      add_problem("returns must have at most 5 asset columns")
    }
    if (length(weights) != ncol(returns)) {
      add_problem("weights must match the number of assets")
    }
    history <- returns
    tickers <- colnames(history)
    if (is.null(tickers)) tickers <- paste0("Asset", seq_len(ncol(history)))
  }
  
  if (length(problems)) {
    stop(paste(problems, collapse = "\n"), call. = FALSE)
  }
  
  paths <- .riskpath_sim(history, weights, initial_value, horizon,
                         n_sim, block_size)
  metrics <- riskpath_metrics(paths, threshold = threshold)
  structure(
    list(paths = paths,
         metrics = metrics,
         tickers = tickers,
         weights = weights,
         initial_value = initial_value,
         horizon = horizon,
         n_sim = n_sim,
          block_size = block_size,
          threshold = threshold,
          n_observations = nrow(history)),
    class = "riskpath_result"
  )
}

.validate_weights <- function(weights, n_assets) {
  if (!is.numeric(weights) || anyNA(weights) ||
      any(!is.finite(weights)) || abs(sum(weights) - 1) > 1e-8) {
    stop("error: sum of weights must equal to 1", call. = FALSE)
  }
  if (length(weights) != n_assets) {
    stop("weights must match the number of assets", call. = FALSE)
  }
  if (any(weights < 0)) {
    stop("weights must be nonnegative", call. = FALSE)
  }
  invisible(TRUE)
}

.validate_return_matrix <- function(returns) {
  if (!is.matrix(returns) || !is.numeric(returns) ||
      nrow(returns) < 1L || ncol(returns) < 1L ||
      any(!is.finite(returns)) || any(returns <= -1)) {
    stop("returns must be a finite numeric matrix of daily simple returns > -1", call. = FALSE)
  }
  invisible(TRUE)
}

.is_positive_integer <- function(x) {
  is.numeric(x) && length(x) == 1L && is.finite(x) &&
    x >= 1 && x == floor(x)
}

.download_returns <- function(tickers) {
  # Fetch adjusted close prices, keeping only jointly observed days.
  # A five-year lookback is a convention, not an additional user argument.
  from <- Sys.Date() - 365 * 5
  to <- Sys.Date() + 1
  prices <- lapply(tickers, function(sym) {
    x <- tryCatch(
      quantmod::getSymbols(sym, src = "yahoo", from = from, to = to,
                           auto.assign = FALSE, warnings = FALSE),
      error = function(e) stop(sprintf("Cannot retrieve %s: %s", sym,
                                       conditionMessage(e)), call. = FALSE)
    )
    adjusted <- tryCatch(quantmod::Ad(x), error = function(e) NULL)
    if (is.null(adjusted) || NCOL(adjusted) != 1L) {
      stop(sprintf("Adjusted closing prices unavailable for %s", sym),
           call. = FALSE)
    }
    colnames(adjusted) <- sym
    adjusted
  })
  aligned <- do.call(merge, prices)
  aligned <- stats::na.omit(aligned)
  matrix_prices <- as.matrix(aligned)
  if (nrow(matrix_prices) < 2L || any(!is.finite(matrix_prices)) ||
      any(matrix_prices <= 0)) {
    stop("Not enough overlapping, positive adjusted-price observations", call. = FALSE)
  }
  simple <- matrix_prices[-1L, , drop = FALSE] /
    matrix_prices[-nrow(matrix_prices), , drop = FALSE] - 1
  colnames(simple) <- tickers
  .validate_return_matrix(simple)
  simple
}

#' Print a portfolio simulation result
#' @param x An object returned by [my_portfolio()].
#' @param ... Unused.
#' @return `x`, invisibly.
#' @export
print.riskpath_result <- function(x, ...) {
  cat("Portfolio moving-block bootstrap\n")
  cat("Assets:", paste(x$tickers, collapse = ", "), "\n")
  cat("Simulated paths:", x$n_sim,
      "| trading days:", x$horizon, "\n")
  
  cat("95% VaR:",
      sprintf("%.2f%%", 100 * x$metrics$VaR),
      "| 95% ES:",
      sprintf("%.2f%%", 100 * x$metrics$ES), "\n")
  
  cat("Mean maximum drawdown:",
      sprintf("%.2f%%", 100 * x$metrics$mean_max_decline),
      "\n")
  
  # Use the saved threshold, defaulting to 20% for older objects
  threshold <- if (is.null(x$threshold)) 0.20 else x$threshold
  
  cat(sprintf(
    "Probability of >=%g%% drawdown: %.2f%%\n",
    threshold * 100,
    x$metrics$probability_drawdown_ge_threshold * 100
  ))
  
  invisible(x)
}
