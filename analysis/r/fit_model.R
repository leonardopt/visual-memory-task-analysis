# =============================================================================
# bayesian_hierarchical_model.R
#
# Fits the primary Bayesian hierarchical logistic regression model for the
# visual memory task. This is the canonical model reported in the paper.
#
# Model: trial-level binary accuracy (correct/incorrect) predicted by block
# (learning), difficulty (easy/medium/hard), and target condition
# (repeated/non-repeated), with all two- and three-way interactions.
# Participant-level varying intercepts and block slopes account for individual
# differences in baseline accuracy and learning rate.
#
# Output: saves the fitted model to bayesian_model.rds.
# This file is loaded by modelling_report.Rmd and plots_for_paper.R.
#
# =============================================================================

library(brms)
library(ggplot2)
library(dplyr)
library(tidybayes)
library(readr)

# Load data — block re-indexed 1–6 to match reporting convention
task_data <- read_csv("../../data/responses.csv", show_col_types = FALSE) %>%
  mutate(block = block + 1)


# =============================================================================
# Primary model: Bayesian hierarchical logistic regression
#
# Priors:
#   Fixed effects     — Normal(0, 2): weakly informative on the log-odds scale
#   Intercept         — Normal(0, 2)
#   Random effect SDs — Half-Cauchy(0, 1): regularises participant variability
#                       while allowing heavier tails than exponential
#   Correlations      — LKJ(2): mildly shrinks random effect correlations
#                       toward zero
#
# MCMC: 10,000 iterations (5,000 warmup), 4 chains, seed 42.
# adapt_delta = 0.95 reduces divergent transitions for complex interactions.
# =============================================================================

bayesian_model <- brm(
  formula = correct ~ block * difficulty * target_condition +
                      (1 + block | participant_id),
  data    = task_data,
  family  = bernoulli(link = "logit"),
  prior   = c(
    prior(normal(0, 2),  class = "b"),          # Fixed effects
    prior(normal(0, 2),  class = "Intercept"),   # Intercept
    prior(cauchy(0, 1),  class = "sd"),          # Random effect SDs (half-Cauchy)
    prior(lkj(2),        class = "cor")          # Random effect correlations
  ),
  iter    = 10000,
  warmup  = 5000,
  chains  = 4,
  cores   = 4,
  seed    = 42,
  control = list(adapt_delta = 0.95),
  file    = "bayesian_model"                     # Cached — delete to refit
)


# =============================================================================
# Quick diagnostics
# =============================================================================

# Parameter summary: check Rhat ≈ 1 and ESS > 400 for all parameters
summary(bayesian_model)

# Parameters whose 95% CI excludes zero
summary_data     <- as.data.frame(summary(bayesian_model)$fixed)
credible_effects <- subset(summary_data, `l-95% CI` > 0 | `u-95% CI` < 0)
print(credible_effects)

# Posterior predictive check — observed vs. model-predicted response distribution
pp_check(bayesian_model, type = "bars", ndraws = 500)


