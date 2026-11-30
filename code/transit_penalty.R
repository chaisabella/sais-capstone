# ---------------------------------------------------------------------------
# The transit penalty: how much longer is the commute for people who cannot
# drive, and is it worse where fewer households own cars?
#
#   Rscript code/transit_penalty.R
#
# Writes: data/transit_penalty.csv      one row per census tract
#         data/transit_penalty_out.txt  decile table + regressions
#
# Setup, once:
#   install.packages(c("tidycensus","dplyr","sandwich","lmtest"))
#   # free key, emailed in a minute: https://api.census.gov/data/key_signup.html
#   tidycensus::census_api_key("YOUR_KEY_HERE", install = TRUE)
#
# METHOD. ACS table B08136 reports AGGREGATE minutes of travel to work by
# mode; B08301 reports the number of workers by mode. Dividing one by the
# other gives a true mean commute time per mode per tract, which is better
# than estimating a mean from B08134's time buckets. The "penalty" is the
# transit mean minus the car mean: minutes of extra travel borne by a worker
# who cannot drive.
#
# The script resolves variable codes by matching LABELS rather than hard-coding
# line numbers, and prints what it matched. Read that output before trusting
# the results.
# ---------------------------------------------------------------------------

library(tidycensus)
library(dplyr)
library(sandwich)
library(lmtest)

YEAR     <- 2023          # ACS 5-year ending year. Try 2024 if released.
MIN_RIDERS <- 50          # drop tracts with fewer transit commuters than this
COUNTIES <- list(
  list(state = "OH", county = "Cuyahoga", label = "Cuyahoga (Cleveland)"),
  list(state = "MI", county = "Wayne",    label = "Wayne (Detroit)")
)

# ---- resolve variable codes from labels -----------------------------------
vars <- load_variables(YEAR, "acs5", cache = TRUE)

pick <- function(table, pattern) {
  hit <- vars |>
    filter(grepl(paste0("^", table, "_"), name), grepl(pattern, label)) |>
    filter(!grepl("!!.*!!.*!!", label))          # top-level categories only
  if (nrow(hit) != 1) {
    cat("\nAmbiguous or missing match for", table, "/", pattern, ":\n")
    print(hit |> select(name, label))
    stop("Fix the pattern above before continuing.")
  }
  setNames(hit$name, hit$label)
}

V <- c(
  agg_car     = pick("B08136", "Car, truck, or van$"),
  agg_transit = pick("B08136", "Public transportation"),
  n_car       = pick("B08301", "Car, truck, or van$"),
  n_transit   = pick("B08301", "Public transportation"),
  hh_total    = "B08201_001",
  hh_no_veh   = "B08201_002",
  med_income  = "B19013_001",
  pop_total   = "B02001_001",
  pop_black   = "B02001_003"
)
cat("Variables resolved:\n"); print(data.frame(role = names(V), code = unname(V)))

# ---- pull -----------------------------------------------------------------
raw <- bind_rows(lapply(COUNTIES, function(cc) {
  get_acs(geography = "tract", state = cc$state, county = cc$county,
          variables = unname(V), year = YEAR, survey = "acs5",
          output = "wide") |>
    mutate(county = cc$label)
}))

# tidycensus appends E (estimate) and M (margin of error)
g <- function(df, role) df[[paste0(V[[role]], "E")]]

tracts <- tibble(
  GEOID       = raw$GEOID,
  county      = raw$county,
  n_car       = g(raw, "n_car"),
  n_transit   = g(raw, "n_transit"),
  mean_car    = g(raw, "agg_car")     / g(raw, "n_car"),
  mean_transit= g(raw, "agg_transit") / g(raw, "n_transit"),
  carless_pct = 100 * g(raw, "hh_no_veh") / g(raw, "hh_total"),
  med_income  = g(raw, "med_income"),
  black_pct   = 100 * g(raw, "pop_black") / g(raw, "pop_total")
) |>
  mutate(penalty = mean_transit - mean_car)

cat("\ntracts pulled:", nrow(tracts), "\n")

analysis <- tracts |>
  filter(n_transit >= MIN_RIDERS, n_car >= MIN_RIDERS,
         is.finite(penalty), is.finite(carless_pct),
         is.finite(med_income), is.finite(black_pct), med_income > 0)

cat("tracts retained (>=", MIN_RIDERS, "commuters each mode):",
    nrow(analysis), "\n")
cat("dropped:", nrow(tracts) - nrow(analysis),
    "- mostly tracts with too few transit commuters to average.\n")

dir.create("data", showWarnings = FALSE)
write.csv(tracts, "data/transit_penalty.csv", row.names = FALSE)

# ---- descriptive: the headline the paper would report ---------------------
out <- file("data/transit_penalty_out.txt", open = "wt")
sink(out, split = TRUE)

cat("\n=== mean commute minutes by mode, and the gap ===\n")
analysis |>
  group_by(county) |>
  summarise(tracts = n(),
            car = round(mean(mean_car), 1),
            transit = round(mean(mean_transit), 1),
            penalty = round(mean(penalty), 1)) |>
  as.data.frame() |> print()

cat("\n=== transit penalty by decile of carless households ===\n")
cat("If the argument holds, the penalty rises down this table.\n\n")
analysis |>
  mutate(decile = ntile(carless_pct, 10)) |>
  group_by(decile) |>
  summarise(tracts = n(),
            carless_pct = round(mean(carless_pct), 1),
            mean_car = round(mean(mean_car), 1),
            mean_transit = round(mean(mean_transit), 1),
            penalty = round(mean(penalty), 1)) |>
  as.data.frame() |> print(row.names = FALSE)

# ---- regression, as a check on the table ---------------------------------
# Nested so a reader can watch the coefficient move as controls go in. If it
# dies once income and racial composition enter, THAT is the finding.
m1 <- lm(penalty ~ carless_pct + factor(county), data = analysis)
m2 <- lm(penalty ~ carless_pct + log(med_income) + factor(county), data = analysis)
m3 <- lm(penalty ~ carless_pct + log(med_income) + black_pct + factor(county),
         data = analysis)

for (i in 1:3) {
  m <- list(m1, m2, m3)[[i]]
  cat("\n================ model", i, "================\n")
  print(coeftest(m, vcov = vcovHC(m, type = "HC1")))
  cat("n =", nobs(m), "  adj R2 =", round(summary(m)$adj.r.squared, 3), "\n")
}

cat("\nREADING IT. carless_pct is in percentage points. A coefficient of 0.15\n",
    "means a tract 10 points higher in carless households carries a transit\n",
    "penalty 1.5 minutes larger. This is a conditional correlation, not an\n",
    "effect: who rides transit differs across tracts, travel time is\n",
    "self-reported, and the sample covers only workers who reached a job.\n")
sink(); close(out)
