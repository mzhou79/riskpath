#' Summarize simulated portfolio risk
#'
#' @param paths A positive numeric matrix with time points in rows and
#'   simulation paths in columns, or a result from [my_portfolio()].
#' @param confidence Confidence probability strictly between 0 and 1.
#' @param threshold Maximum drawdown threshold between 0 and 1.
#' @return A list with `VaR`, `ES`, `mean_max_decline`, and
#'   `probability_drawdown_ge_threshold`, and `probability_20pct_decline`
#'   (backwards-compatible metric always calculated at 20%).
#' @details Terminal losses are `1 - terminal / initial`, so gains produce
#'   negative losses. Maximum drawdown is measured from the running high,
#'   including time zero. VaR and ES are fractions of initial value.
#' @examples
#' p <- rbind(c(100, 100), c(90, 110), c(80, 105))
#' riskpath_metrics(p)
#' @export
riskpath_metrics <- function(paths, confidence = 0.95, threshold = 0.20) {
  paths <- .as_paths(paths)
  
  .validate_paths(paths)
  .validate_probability(confidence, "confidence", inclusive = FALSE)
  .validate_probability(threshold, "threshold", inclusive = TRUE)
  
  # Terminal loss
  losses <- 1 - paths[nrow(paths), ] / paths[1L, ]
  
  # Value at Risk and Expected Shortfall
  VaR <- unname(stats::quantile(losses, confidence))
  ES <- mean(losses[losses >= VaR])
  
  # Maximum drawdown for each simulated path
  MD <- apply(paths, 2L, function(p) {
    max(1 - p / cummax(p))
  })
  
  # Numerical tolerance for floating-point comparisons
  tol <- 1e-12
  
  # Probability at the user-defined threshold
  exceedance <- mean(MD >= threshold - tol)
  
  # Backward-compatible probability at 20%
  exceedance_20pct <- mean(MD >= 0.20 - tol)
  
  list(
    VaR = VaR,
    ES = ES,
    mean_max_decline = mean(MD),
    probability_drawdown_ge_threshold = exceedance,
    probability_20pct_decline = exceedance_20pct
  )
}

.as_paths <- function(x) {
  if (inherits(x, "riskpath_result")) return(x$paths)
  x
}

.validate_paths <- function(paths) {
  if (!is.matrix(paths) || !is.numeric(paths) || nrow(paths) < 2L ||
      ncol(paths) < 1L || any(!is.finite(paths)) || any(paths <= 0)) {
    stop("paths must be a finite, positive numeric matrix with at least two rows",
         call. = FALSE)
  }
  invisible(TRUE)
}

.validate_probability <- function(x, name, inclusive = FALSE) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) ||
      (if (inclusive) x < 0 || x > 1 else x <= 0 || x >= 1)) {
    stop(sprintf("%s must be %s", name,
                 if (inclusive) "between 0 and 1" else "strictly between 0 and 1"),
         call. = FALSE)
  }
  invisible(TRUE)
}

.require_plot_packages <- function() {
  for (pkg in c("ggplot2", "scales")) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      stop(sprintf("Install '%s' to use plotting functions", pkg),
           call. = FALSE)
    }
  }
}
