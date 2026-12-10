test_that("risk metrics match hand calculations", {
  p <- rbind(c(100, 100), c(90, 110), c(80, 105))
  m <- riskpath_metrics(p, confidence = 0.5, threshold = 0.1)
  expect_equal(m$VaR, 0.075)
  expect_equal(m$ES, 0.2)
  expect_equal(m$mean_max_decline, mean(c(0.20, 5 / 110)))
  expect_equal(m$probability_20pct_decline, 0.5)
  expect_equal(m$probability_drawdown_ge_threshold, 0.5)
})

test_that("metrics accept result objects and reject invalid parameters", {
  r <- matrix(0.01, 6, 1)
  result <- my_portfolio(r, 1, 100, 3, 3, 2)
  expect_identical(riskpath_metrics(result), result$metrics)
  expect_error(riskpath_metrics(result, confidence = 1), "confidence")
  expect_error(riskpath_metrics(result, threshold = -0.1), "threshold")
})

test_that("plots return ggplot objects when suggested packages are installed", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("scales")
  p <- rbind(c(100, 100), c(90, 110), c(80, 105))
  expect_s3_class(plot_riskpath_paths(p), "ggplot")
  expect_s3_class(plot_riskpath_var(p), "ggplot")
  expect_s3_class(plot_riskpath_drawdown(p), "ggplot")
})
