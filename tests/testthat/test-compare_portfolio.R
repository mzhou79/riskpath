test_that("comparison contains two original simulation results and metrics", {
  r1 <- cbind(rep(0.01, 20), rep(-0.005, 20))
  r2 <- cbind(rep(-0.01, 20), rep(0.02, 20))
  set.seed(123)
  result <- compare_portfolio(r1, c(0.4, 0.6), r2, c(0.3, 0.7),
                              1000, 10, 8, 4)
  expect_s3_class(result, "riskpath_comparison")
  expect_s3_class(result$portfolio1, "riskpath_result")
  expect_s3_class(result$portfolio2, "riskpath_result")
  expect_equal(result$portfolio1$weights, c(0.4, 0.6))
  expect_equal(result$portfolio2$weights, c(0.3, 0.7))
  expect_equal(dim(result$portfolio1$paths), c(11L, 8L))
  expect_equal(dim(result$portfolio2$paths), c(11L, 8L))
  expect_equal(nrow(result$summary), 4L)
  expect_equal(result$summary$portfolio1[1], result$portfolio1$metrics$VaR)
  expect_equal(result$summary$portfolio2[4],
               result$portfolio2$metrics$probability_20pct_decline)
})

test_that("printing compares requested metrics side by side", {
  r <- matrix(0.01, 15, 2)
  out <- compare_portfolio(r, c(0.5, 0.5), r, c(0.3, 0.7),
                           100, 5, 4, 2)
  printed <- paste(capture.output(print(out)), collapse = "\n")
  expect_match(printed, "Portfolio 1", fixed = TRUE)
  expect_match(printed, "Portfolio 2", fixed = TRUE)
  for (name in c("95% VaR", "95% ES", "Mean maximum drawdown",
                 "Probability of >=20% drawdown")) {
    expect_match(printed, name, fixed = TRUE)
  }
  expect_identical(withVisible(print(out))$visible, FALSE)
})

test_that("both input validation errors can be reported together", {
  r6 <- matrix(0.01, 12, 6)
  r2 <- matrix(0.01, 12, 2)
  err <- tryCatch(compare_portfolio(r6, rep(0.1, 6), r2, c(0.2, 0.2),
                                    100, 5, 4, 2),
                  error = function(e) conditionMessage(e))
  expect_match(err, "error: too many ticket", fixed = TRUE)
  expect_match(err, "error, weights not equal to 1", fixed = TRUE)
  expect_equal(length(strsplit(err, "\n")[[1]]), 2L)
})

test_that("each portfolio is checked for invalid weights and count", {
  r2 <- matrix(0.01, 12, 2)
  r6 <- matrix(0.01, 12, 6)
  expect_error(compare_portfolio(r2, c(0.4, 0.4), r2, c(0.5, 0.5),
                                 100, 5, 4, 2),
               "error, weights not equal to 1", fixed = TRUE)
  expect_error(compare_portfolio(r2, c(0.5, 0.5), r6, rep(1/6, 6),
                                 100, 5, 4, 2),
               "error: too many ticket", fixed = TRUE)
})

test_that("other simulation validations remain enforced", {
  r <- matrix(0.01, 12, 2)
  expect_error(compare_portfolio(r, c(0.5, 0.5), r, c(0.5, 0.5),
                                 100, 501, 5, 2),
               "error: horizon out of bond", fixed = TRUE)
})
