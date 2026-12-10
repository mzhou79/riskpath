#' Plot simulated portfolio paths and terminal-value percentiles
#' @param paths A positive numeric matrix of paths, or a [my_portfolio()] result.
#' @return A ggplot object.
#' @details The five colored straight segments end at the terminal-value
#'   percentiles; they are guides, not simulated trajectories.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE) &&
#'     requireNamespace("scales", quietly = TRUE)) {
#'   plot_riskpath_paths(rbind(c(100, 100), c(90, 110), c(80, 105)))
#' }
#' @export
plot_riskpath_paths <- function(paths) {
  paths <- .as_paths(paths)
  .validate_paths(paths)
  .require_plot_packages()
  n_days <- nrow(paths) - 1L
  terminal <- paths[nrow(paths), ]
  percentile_labels <- c("5%", "25%", "50%", "75%", "95%")
  percentile_values <- as.numeric(stats::quantile(
    terminal, probs = c(.05, .25, .50, .75, .95)))
  plot_data <- data.frame(
    day = rep(0:n_days, times = ncol(paths)),
    value = as.vector(paths),
    simulation = rep(seq_len(ncol(paths)), each = nrow(paths))
  )
  line_data <- data.frame(
    percentile = factor(percentile_labels, levels = percentile_labels),
    start_day = 0, end_day = n_days,
    start_value = paths[1L, 1L], end_value = percentile_values
  )
  line_data$label <- paste0(line_data$percentile, ": $",
                            format(round(line_data$end_value),
                                   big.mark = ",", scientific = FALSE, trim = TRUE))
  ggplot2::ggplot() +
    ggplot2::geom_line(data = plot_data,
                       ggplot2::aes(x = day, y = value, group = simulation),
                       alpha = .01, color = "steelblue", linewidth = .3) +
    ggplot2::geom_segment(data = line_data,
                          ggplot2::aes(x = start_day, y = start_value, xend = end_day,
                                       yend = end_value, color = percentile), linewidth = 1.2) +
    ggplot2::geom_text(data = line_data,
                       ggplot2::aes(x = end_day, y = end_value, label = label,
                                    color = percentile), hjust = -.1, size = 3.2,
                       show.legend = FALSE) +
    ggplot2::geom_hline(yintercept = paths[1L, 1L],
                        linetype = "dashed", color = "gray50") +
    ggplot2::scale_color_manual(values = c(
      "5%" = "red", "25%" = "orange", "50%" = "black",
      "75%" = "darkgreen", "95%" = "purple")) +
    ggplot2::scale_x_continuous(
      limits = c(0, n_days + max(30, ceiling(n_days * .4))),
      breaks = pretty(c(0, n_days), n = 4)) +
    ggplot2::scale_y_continuous(labels = scales::label_dollar()) +
    ggplot2::labs(title = "Simulated Portfolio Paths with Terminal Percentiles",
                  subtitle = paste(ncol(paths), "simulations using moving block bootstrap"),
                  x = "Trading Day", y = "Portfolio Value ($)",
                  color = "Terminal Percentile") +
    ggplot2::theme_minimal() +
    ggplot2::theme(plot.margin = ggplot2::margin(10, 70, 10, 10))
}

#' Plot the distribution of terminal portfolio losses
#' @param paths A positive numeric matrix of paths, or a [my_portfolio()] result.
#' @param confidence VaR confidence level, strictly between zero and one.
#' @param bins Number of histogram bins (positive integer).
#' @return A ggplot object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE) &&
#'     requireNamespace("scales", quietly = TRUE)) {
#'   plot_riskpath_var(rbind(c(100, 100), c(90, 110), c(80, 105)))
#' }
#' @export
plot_riskpath_var <- function(paths, confidence = 0.95, bins = 60L) {
  paths <- .as_paths(paths)
  .validate_paths(paths)
  .validate_probability(confidence, "confidence")
  .validate_bins(bins)
  .require_plot_packages()
  losses <- 1 - paths[nrow(paths), ] / paths[1L, ]
  VaR <- unname(stats::quantile(losses, confidence))
  n_exceed <- sum(losses > VaR)
  pct_exceed <- mean(losses > VaR) * 100
  loss_data <- data.frame(loss = losses)
  ggplot2::ggplot(loss_data, ggplot2::aes(x = loss)) +
    ggplot2::geom_histogram(ggplot2::aes(fill = ggplot2::after_stat(x > VaR)),
                            bins = bins, color = "white") +
    ggplot2::geom_vline(xintercept = VaR, color = "red",
                        linetype = "dashed", linewidth = 1.2) +
    ggplot2::annotate("text", x = VaR, y = Inf,
                      label = sprintf("%.0f%% VaR = %.2f%%\n%d simulations (%.2f%%)",
                                      confidence * 100, VaR * 100, n_exceed, pct_exceed),
                      hjust = -.05, vjust = 1.5, color = "red", size = 3.6) +
    ggplot2::scale_fill_manual(values = c("FALSE" = "steelblue", "TRUE" = "tomato"),
                               labels = c("FALSE" = "Below VaR", "TRUE" = "Beyond VaR"),
                               name = "Loss category") +
    ggplot2::scale_x_continuous(labels = scales::percent_format(accuracy = 1)) +
    ggplot2::labs(title = "Distribution of Simulated Portfolio Losses",
                  subtitle = paste(ncol(paths), "simulated portfolio outcomes"),
                  x = "Terminal Portfolio Loss (%)", y = "Number of Simulations") +
    ggplot2::theme_minimal()
}

#' Plot the distribution of maximum portfolio drawdowns
#' @param paths A positive numeric matrix of paths, or a [my_portfolio()] result.
#' @param threshold Drawdown cutoff between zero and one (inclusive).
#' @param bins Number of histogram bins (positive integer).
#' @return A ggplot object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE) &&
#'     requireNamespace("scales", quietly = TRUE)) {
#'   plot_riskpath_drawdown(rbind(c(100, 100), c(90, 110), c(80, 105)))
#' }
#' @export
plot_riskpath_drawdown <- function(paths, threshold = 0.20, bins = 60L) {
  paths <- .as_paths(paths)
  .validate_paths(paths)
  .validate_probability(threshold, "threshold", inclusive = TRUE)
  .validate_bins(bins)
  .require_plot_packages()
  max_drawdowns <- apply(paths, 2L, function(p) max(1 - p / cummax(p)))
  mean_mdd <- mean(max_drawdowns)
  n_exceed <- sum(max_drawdowns >= threshold)
  prob_exceed <- mean(max_drawdowns >= threshold)
  drawdown_data <- data.frame(max_drawdown = max_drawdowns)
  ggplot2::ggplot(drawdown_data, ggplot2::aes(x = max_drawdown)) +
    ggplot2::geom_histogram(
      ggplot2::aes(fill = ggplot2::after_stat(x >= threshold)),
      bins = bins, color = "white") +
    ggplot2::geom_vline(xintercept = mean_mdd, color = "black",
                        linetype = "dashed", linewidth = 1.2) +
    ggplot2::geom_vline(xintercept = threshold, color = "red",
                        linetype = "dashed", linewidth = 1.2) +
    ggplot2::annotate("text", x = mean_mdd, y = Inf,
                      label = sprintf("Mean MDD = %.2f%%", mean_mdd * 100),
                      hjust = 1.05, vjust = 1.5, color = "black", size = 3.6) +
    ggplot2::annotate("text", x = threshold, y = Inf,
                      label = sprintf("Threshold = %.0f%%\n%d simulations (%.2f%%)",
                                      threshold * 100, n_exceed, prob_exceed * 100),
                      hjust = -.05, vjust = 3, color = "red", size = 3.6) +
    ggplot2::scale_fill_manual(
      values = c("FALSE" = "steelblue", "TRUE" = "tomato"),
      labels = c("FALSE" = "Below threshold", "TRUE" = "At or above threshold"),
      name = "Decline category") +
    ggplot2::scale_x_continuous(labels = scales::percent_format(accuracy = 1)) +
    ggplot2::labs(title = "Distribution of Maximum Portfolio Drawdowns",
                  subtitle = paste(ncol(paths), "simulated portfolio trajectories"),
                  x = "Maximum Drawdown (%)", y = "Number of Simulations") +
    ggplot2::theme_minimal()
}

.validate_bins <- function(bins) {
  if (!is.numeric(bins) || length(bins) != 1L || !is.finite(bins) ||
      bins < 1L || bins != floor(bins)) {
    stop("bins must be a positive integer", call. = FALSE)
  }
  invisible(TRUE)
}
