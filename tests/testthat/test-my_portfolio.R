test_that("output dimensions, labels, and initial values are correct", {
  r <- matrix(rep(c(0.01, -0.02, 0.03), each = 30L), ncol = 3L)
  set.seed(42)
  out <- my_portfolio(r, c(0.2, 0.3, 0.5), 10000, 12, 20, 4)
  expect_s3_class(out, "riskpath_result")
  expect_equal(dim(out$paths), c(13L, 20L))
  expect_true(all(out$paths[1L, ] == 10000))
  expect_identical(out$n_observations, 30L)
  expect_equal(out$weights, c(0.2, 0.3, 0.5))
  expect_true(is.list(out$metrics))
  expect_named(out$metrics, c("VaR", "ES", "mean_max_decline",
                              "probability_drawdown_ge_threshold",
                              "probability_20pct_decline"))
  expect_false("plot" %in% names(out))
  expect_false("plots" %in% names(out))
})

test_that("fixed seeds produce identical paths", {
  r <- matrix(seq(-0.02, 0.02, length.out = 200), ncol = 2L)
  set.seed(123)
  a <- my_portfolio(r, c(0.6, 0.4), 100, 20, 12, 5)
  set.seed(123)
  b <- my_portfolio(r, c(0.6, 0.4), 100, 20, 12, 5)
  expect_identical(a$paths, b$paths)
})

test_that("constant returns give an exact deterministic path", {
  r <- matrix(rep(c(0.01, 0.03), each = 10L), ncol = 2)
  out <- my_portfolio(r, c(0.25, 0.75), 100, 4, 3, 3)
  expected <- 100 * (1 + 0.025)^(0:4)
  expect_equal(out$paths[, 1], expected)
  expect_equal(out$paths[, 2], expected)
  expect_equal(out$paths[, 3], expected)
})

test_that("sampling uses synchronous historical asset days", {
  r <- cbind(c(0.01, 0.02, 0.03, 0.04),
             c(0.04, 0.03, 0.02, 0.01))
  # Every jointly observed row yields a weighted return of 2.5%.
  out <- my_portfolio(r, c(0.5, 0.5), 100, 6, 5, 2)
  expect_equal(out$paths[, 1], 100 * 1.025^(0:6))
})

test_that("asset count, weights, returns, and numeric inputs are validated", {
  r <- matrix(0.01, nrow = 10L, ncol = 2L)
  expect_error(my_portfolio(matrix(0.01, 10, 6), rep(1 / 6, 6), 100, 3, 5, 2), "at most 5")
  expect_error(my_portfolio(r, c(0.6, 0.3), 100, 3, 5, 2), "error: sum of weights must equal to 1")
  expect_error(my_portfolio(r, c(-0.1, 1.1), 100, 3, 5, 2), "nonnegative")
  expect_error(my_portfolio(r, c(1), 100, 3, 5, 2), "match")
  expect_error(my_portfolio(r, c(0.5, 0.5), 0, 3, 5, 2), "initial_value")
  expect_error(my_portfolio(r, c(0.5, 0.5), 100, 0, 5, 2), "positive integers")
  expect_error(my_portfolio(r, c(0.5, 0.5), 100, 3.5, 5, 2), "positive integers")
  expect_error(my_portfolio(r, c(0.5, 0.5), 100, 3, 5, 11), "block_size")
  r[1, 1] <- NA_real_
  expect_error(my_portfolio(r, c(0.5, 0.5), 100, 3, 5, 2), "finite numeric matrix")
})

test_that("ticker input is validated before any download", {
  expect_error(my_portfolio(character(), numeric(), 100, 4, 10, 2), "1 to 5")
  expect_error(my_portfolio(rep("VOO", 6), rep(1 / 6, 6), 100, 4, 10, 2), "1 to 5")
  expect_error(my_portfolio(c("VOO", "voo"), c(0.5, 0.5), 100, 4, 10, 2), "duplicate")
  expect_error(my_portfolio("BAD SYMBOL", 1, 100, 4, 10, 2), "error: data not complete")
  expect_error(my_portfolio(c("VOO", "QQQ"), c(0.4, 0.4), 100, 4, 10, 2), "error: sum of weights must equal to 1")
})

test_that("printing reports numeric statistics only", {
  r <- matrix(rep(c(-0.02, 0.01), each = 10), ncol = 2)
  result <- my_portfolio(r, c(0.5, 0.5), 100, 4, 3, 2)
  output <- capture.output(print(result))
  expect_true(any(grepl("Mean maximum drawdown", output, fixed = TRUE)))
  expect_true(any(grepl("Probability of >=20% drawdown", output, fixed = TRUE)))
  expect_false(any(grepl("Simulated Portfolio Paths", output, fixed = TRUE)))
})


test_that("horizon above 500 reports requested error", {
  r <- matrix(0.01, 10, 2)
  expect_error(my_portfolio(r, c(0.5, 0.5), 100, 501, 5, 2),
               "error: horizon out of bond", fixed = TRUE)
  expect_no_error(my_portfolio(r, c(0.5, 0.5), 100, 500, 2, 2))
})

test_that("independent input problems are reported together", {
  r <- matrix(0.01, 10, 2)
  err <- tryCatch(
    my_portfolio(r, c(0.4, 0.4), 100, 501, 5, 2),
    error = function(e) conditionMessage(e)
  )
  expect_match(err, "error: sum of weights must equal to 1", fixed = TRUE)
  expect_match(err, "error: horizon out of bond", fixed = TRUE)
  expect_equal(length(strsplit(err, "\n", fixed = TRUE)[[1L]]), 2L)
})

test_that("invalid ticker and other errors are aggregated without a download", {
  err <- tryCatch(
    my_portfolio("INVALID TICKER!", 0.8, 100, 600, 5, 2),
    error = function(e) conditionMessage(e)
  )
  expect_match(err, "error: sum of weights must equal to 1", fixed = TRUE)
  expect_match(err, "error: data not complete", fixed = TRUE)
  expect_match(err, "error: horizon out of bond", fixed = TRUE)
})
