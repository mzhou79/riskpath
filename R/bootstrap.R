# Core algorithm carried forward from the midterm's riskpath_sim().
# Kept internal because my_portfolio() is the public entry point.
.riskpath_sim <- function(returns, weights, initial_value, horizon,
                          n_sim, block_size) {
  .validate_return_matrix(returns)
  .validate_weights(weights, ncol(returns))
  if (!is.numeric(initial_value) || length(initial_value) != 1L ||
      !is.finite(initial_value) || initial_value <= 0) {
    stop("initial_value must be a positive finite number", call. = FALSE)
  }
  if (!.is_positive_integer(horizon) || !.is_positive_integer(n_sim) ||
      !.is_positive_integer(block_size) || block_size > nrow(returns)) {
    stop("horizon, n_sim, block_size must be positive integers; block_size <= nrow(returns)",
         call. = FALSE)
  }
  if (horizon > 500) {
    stop("error: horizon out of bond", call. = FALSE)
  }
  n <- nrow(returns)
  n_blocks <- ceiling(horizon / block_size)
  paths <- matrix(NA_real_, nrow = horizon + 1L, ncol = n_sim)
  paths[1L, ] <- initial_value
  for (s in seq_len(n_sim)) {
    starts <- sample.int(n - block_size + 1L, n_blocks, replace = TRUE)
    idx <- unlist(lapply(starts, function(i) i:(i + block_size - 1L)),
                  use.names = FALSE)
    idx <- idx[seq_len(horizon)]
    portfolio_returns <- as.vector(returns[idx, , drop = FALSE] %*% weights)
    paths[-1L, s] <- initial_value * cumprod(1 + portfolio_returns)
  }
  paths
}
