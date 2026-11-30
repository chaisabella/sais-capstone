# ---------------------------------------------------------------------------
# Tract-level cross-section: does lower vehicle access go with weaker
# home-value growth, conditional on income and racial composition?
#
#   Rscript code/acs_regression.R
#
# Writes: data/tracts.csv          (the assembled panel)
#         data/regression_table.txt
#
# Setup, once:
#   install.packages(c("tidycensus", "dplyr", "tidyr", "sandwich", "lmtest"))
#   # free key, arrives by email in a minute: https://api.census.gov/data/key_signup.html
#   tidycensus::census_api_key("YOUR_KEY_HERE", install = TRUE)
#
# WINDOW: 2010-2014 -> 2015-2019, both ACS 5-year.
# Both vintages use 2010 census tract boundaries. The 2017-2021 ACS and later
# switched to 2020 boundaries, so spanning that break would need an NHGIS
# crosswalk. Using two pre-break vintages avoids the problem entirely at the
# cost of ending the window in 2019. Say this in the paper; a reader who knows
# ACS will look for it.
# ---------------------------------------------------------------------------

library(tidycensus)
library(dplyr)
library(tidyr)
library(sandwich)
library(lmtest)

COUNTIES <- list(
  list(state = "OH", county = "Cuyahoga"),  # Cleveland
  list(state = "MI", county = "Wayne")      # Detroit
)

VARS <- c(
  med_value    = "B25077_001",  # median value, owner-occupied units
  med_income   = "B19013_001",  # median household income
  hh_total     = "B08201_001",  # households, vehicle-availability universe
  hh_no_veh    = "B08201_002",  # households with no vehicle available
  pop_total    = "B02001_001",
  pop_white    = "B02001_002",
  pop_black    = "B02001_003"
)
# Verify these codes against your ACS year before trusting the output:
#   View(load_variables(2019, "acs5", cache = TRUE))

pull_year <- function(year) {
  bind_rows(lapply(COUNTIES, function(cc) {
    get_acs(
      geography = "tract", state = cc$state, county = cc$county,
      variables = VARS, year = year, survey = "acs5", output = "wide"
    ) |>
      mutate(county = cc$county)
  })) |>
    rename_with(~ sub("E$", "", .x), ends_with("E")) |>
    select(GEOID, county, any_of(names(VARS)))
}

base <- pull_year(2014) |>          # 2010-2014 ACS
  transmute(
    GEOID, county,
    value_base   = med_value,
    income_base  = med_income,
    no_veh_share = 100 * hh_no_veh / hh_total,
    black_share  = 100 * pop_black / pop_total
  )

late <- pull_year(2019) |>          # 2015-2019 ACS
  transmute(GEOID, value_late = med_value)

tracts <- inner_join(base, late, by = "GEOID") |>
  filter(
    !is.na(value_base), !is.na(value_late), value_base > 0, value_late > 0,
    !is.na(income_base), !is.na(no_veh_share), !is.na(black_share)
  ) |>
  mutate(
    d_log_value  = log(value_late) - log(value_base),
    log_value_b  = log(value_base),
    log_income_b = log(income_base)
  )

dir.create("data", showWarnings = FALSE)
write.csv(tracts, "data/tracts.csv", row.names = FALSE)
cat("tracts retained:", nrow(tracts), "\n")
cat(" Cuyahoga:", sum(tracts$county == "Cuyahoga"),
    " Wayne:", sum(tracts$county == "Wayne"), "\n\n")

# ---------------------------------------------------------------------------
# Three nested specifications. The point of showing all three is to let a
# reader watch the coefficient move as controls go in: if it collapses once
# income and racial composition are included, that is the finding, and it
# should be reported as such rather than buried.
#
# County fixed effects mean the comparison is within-metro, so the estimate
# is not driven by the two cities differing in level.
#
# Robust (HC1) standard errors because tract-level variance is plainly not
# constant. Clustering is pointless with two clusters.
# ---------------------------------------------------------------------------

m1 <- lm(d_log_value ~ no_veh_share + factor(county), data = tracts)
m2 <- lm(d_log_value ~ no_veh_share + log_value_b + log_income_b +
           factor(county), data = tracts)
m3 <- lm(d_log_value ~ no_veh_share + log_value_b + log_income_b +
           black_share + factor(county), data = tracts)

out <- file("data/regression_table.txt", open = "wt")
sink(out, split = TRUE)
for (i in seq_along(list(m1, m2, m3))) {
  m <- list(m1, m2, m3)[[i]]
  cat("\n================ model", i, "================\n")
  print(coeftest(m, vcov = vcovHC(m, type = "HC1")))
  cat("n =", nobs(m), "   adj R2 =", round(summary(m)$adj.r.squared, 3), "\n")
}
cat("\nno_veh_share is in percentage points. A coefficient of -0.004 means a\n",
    "tract 10 points higher in carless households saw log home value grow\n",
    "0.04 lower, roughly 4 percent less, than an otherwise similar tract.\n",
    "This is a conditional correlation. Vehicle access is not randomly\n",
    "assigned, and nothing here separates it from credit supply.\n")
sink()
close(out)
