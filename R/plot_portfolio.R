#' Plot a portfolio simulation result
#'
#' Create the three standard riskpath plots from the saved simulated paths:
#' portfolio trajectories, terminal losses, and maximum drawdowns.
#' This does not rerun the bootstrap simulation.
#'
#' @param results An object returned by [my_portfolio()].
#' @param threshold Optional drawdown threshold override in between 0 and 1. If NULL,
#'   use the threshold stored in results (or 0.20 for older objects).
#' @return A `patchwork` figure combining three `ggplot2` plots vertically.
#' @examples
#' set.seed(123)
#' history <- matrix(rnorm(300, sd = 0.01), ncol = 3)
#' results <- my_portfolio(history, c(.3, .4, .3), 10000, 30, 20, 5)
#' plot_portfolio(results)
#' @export
plot_portfolio <- function(results, threshold = NULL) {
  if (!inherits(results, "riskpath_result") || is.null(results$paths)) {
    stop("results must be an object returned by my_portfolio()",
         call. = FALSE)
  }
  if (is.null(threshold)) {
    threshold <- if (is.null(results$threshold)) 0.20 else results$threshold
  }
  .validate_probability(threshold, "threshold", inclusive = TRUE)
  paths <- results$paths
  .validate_paths(paths)
  patchwork::wrap_plots(
    list(
      plot_riskpath_paths(paths),
      plot_riskpath_var(paths),
      plot_riskpath_drawdown(paths, threshold = threshold)
    ),
    ncol = 1
  )
}
