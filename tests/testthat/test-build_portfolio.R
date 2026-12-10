test_that("weight grid enumerates all allowed allocations", {
  expected <- c(1L, 19L, 171L, 969L, 3876L)
  for (k in 1:5) {
    w <- riskpath:::.riskpath_weight_grid(k)
    expect_equal(dim(w), c(expected[k], k))
    expect_true(all(abs(rowSums(w) - 1) < 1e-10))
    expect_true(all(w >= 0.05 - 1e-12))
    expect_true(all(abs(w * 20 - round(w * 20)) < 1e-12))
  }
})

test_that("C++ path evaluation matches hand-calculated returns and drawdowns", {
  # One asset: first day -10%, second day -20%, starting from 100.
  history <- matrix(c(-0.10, -0.20), ncol = 1)
  indices <- matrix(c(1L, 2L), ncol = 1)
  answer <- riskpath:::riskpath_winner_cpp(history, indices, 1, 100)
  expect_equal(answer$terminal_values, 72)
  expect_equal(answer$maximum_drawdowns, 0.28, tolerance = 1e-12)
})

test_that("C++ optimizer agrees with independent R exhaustive reference", {
  history <- matrix(c(-0.25, 0.02, 0.10,
                      0.02, -0.22, 0.03), ncol = 2)
  indices <- matrix(c(1L, 2L, 3L,
                      3L, 2L, 1L), nrow = 3)
  w <- riskpath:::.riskpath_weight_grid(2)
  opt <- riskpath:::riskpath_optimize_cpp(history, indices, w, 100)
  reference <- lapply(seq_len(nrow(w)), function(j) {
    sims <- lapply(seq_len(ncol(indices)), function(s) {
      ret <- as.vector(history[indices[, s], , drop = FALSE] %*% w[j, ])
      path <- 100 * c(1, cumprod(1 + ret))
      c(mdd = max(1 - path / cummax(path)), terminal = tail(path, 1))
    })
    values <- do.call(rbind, sims)
    c(count = sum(values[, "mdd"] >= 0.20),
      mdd = mean(values[, "mdd"]),
      terminal = mean(values[, "terminal"]))
  })
  ref <- do.call(rbind, reference)
  order_best <- order(ref[, "count"], ref[, "mdd"], -ref[, "terminal"])
  expect_equal(opt$best_index, order_best[1])
})

test_that("build_portfolio returns a valid allocation and requested statistics", {
  returns <- matrix(rep(c(-0.03, 0.01, 0.02, -0.01,
                          -0.02, 0.03, 0.01, 0.01,
                          0.01, 0.01, -0.04, 0.02), 10), ncol = 3)
  colnames(returns) <- c("A", "B", "C")
  set.seed(81)
  x <- build_portfolio(returns, 10000, 30, 40, 5)
  expect_s3_class(x, "riskpath_build_result")
  expect_equal(names(x$weights), c("A", "B", "C"))
  expect_equal(sum(x$weights), 1)
  expect_true(all(x$weights >= 0.05))
  expect_true(all(abs(x$weights * 20 - round(x$weights * 20)) < 1e-10))
  expect_equal(x$n_combinations, 171L)
  expect_true(all(c("VaR", "ES", "mean_max_decline",
                    "probability_20pct_decline", "ending_amount") %in% names(x)))
  expect_true(x$probability_20pct_decline >= 0 &&
                x$probability_20pct_decline <= 1)
  expect_gt(x$ending_amount, 0)
  expect_output(print(x), "Mean ending amount")
})

test_that("one asset always has 100% weight", {
  set.seed(9)
  returns <- matrix(rnorm(50, sd = 0.01), ncol = 1)
  x <- build_portfolio(returns, 200, 15, 20, 3)
  expect_equal(unname(x$weights), 1)
  expect_equal(x$n_combinations, 1L)
})

test_that("specific independent errors are collected", {
  bad <- matrix(0.01, nrow = 30, ncol = 6)
  expect_error(build_portfolio(bad, 100, 501, 5, 2),
               "error: horizon out of bond\\nerror: too much ticket",
               fixed = FALSE)
  expect_error(build_portfolio(c("QQQ", "???"), 100, 501, 5, 2),
               "error: horizon out of bond\\nerror: data not complete")
  expect_error(build_portfolio(c("A", "B", "C", "D", "E", "F"),
                               100, 501, 5, 2), "error: too much ticket")
  expect_error(build_portfolio(matrix(NA_real_, 5, 2), 100, 10, 5, 2),
               "error: data not complete")
})

test_that("unavailable valid ticker triggers data error without network", {
  local_mocked_bindings(
    .download_returns = function(tickers) stop("unavailable"),
    .package = "riskpath"
  )
  expect_error(build_portfolio("NOTAREALTICKER", 100, 10, 10, 3),
               "error: data not complete", fixed = TRUE)
})
