# ---------------------------------------------------------------------------
# Same job as cleveland_detroit_tracts.R, but with NO tidycensus.
# Only dependency is jsonlite, which installs as a binary on any R.
#
#   install.packages("jsonlite")
#   Rscript code/pull_acs_plain.R
#
# Put your Census key on the line below, or set CENSUS_API_KEY in the
# environment. Do not commit this file with a key in it.
# ---------------------------------------------------------------------------

KEY  <- Sys.getenv("CENSUS_API_KEY", "")   # or: KEY <- "your-key-here"
YEAR <- 2023
BASE <- sprintf("https://api.census.gov/data/%d/acs/acs5", YEAR)

library(jsonlite)

COUNTIES <- list(
  list(st = "39", co = "035", label = "Cuyahoga (Cleveland)"),
  list(st = "26", co = "163", label = "Wayne (Detroit)")
)

# ---- find the B14003 parent lines from the group definition ---------------
grp <- fromJSON(sprintf("%s/groups/B14003.json", BASE))$variables
labs <- vapply(names(grp), function(n) grp[[n]]$label, character(1))

pub_v  <- names(grp)[grepl("Enrolled in public school:$",  labs)]
priv_v <- names(grp)[grepl("Enrolled in private school:$", labs)]
pub_v  <- pub_v[grepl("E$", pub_v)]      # estimates only, not margins
priv_v <- priv_v[grepl("E$", priv_v)]
cat("B14003 parent lines -- public:", length(pub_v),
    " private:", length(priv_v), "(expect 2 each)\n")

OTHER <- c("B08201_001E","B08201_002E","B19013_001E",
           "B25077_001E","B25002_001E","B25002_003E")

# ---- pull one table-group at a time so a missing one is survivable --------
get_vars <- function(vars, st, co, tag) {
  url <- sprintf("%s?get=NAME,%s&for=tract:*&in=state:%s&in=county:%s%s",
                 BASE, paste(vars, collapse = ","), st, co,
                 if (nzchar(KEY)) paste0("&key=", KEY) else "")
  r <- try(fromJSON(url), silent = TRUE)
  if (inherits(r, "try-error")) { cat("  FAILED:", tag, "\n"); return(NULL) }
  d <- as.data.frame(r[-1, , drop = FALSE], stringsAsFactors = FALSE)
  names(d) <- r[1, ]
  cat("  ok:", tag, "-", nrow(d), "tracts\n")
  d
}

num <- function(d, v) suppressWarnings(as.numeric(d[[v]]))

rows <- list()
for (cc in COUNTIES) {
  cat("\n", cc$label, "\n", sep = "")
  sch <- get_vars(c(pub_v, priv_v), cc$st, cc$co, "B14003 school")
  oth <- get_vars(OTHER,            cc$st, cc$co, "B08201/B19013/B25077/B25002")
  if (is.null(oth)) stop("Core tables failed for ", cc$label)

  geo <- paste0(oth$state, oth$county, oth$tract)
  pub  <- if (!is.null(sch)) rowSums(sapply(pub_v,  function(v) num(sch, v)), na.rm = TRUE) else NA
  priv <- if (!is.null(sch)) rowSums(sapply(priv_v, function(v) num(sch, v)), na.rm = TRUE) else NA

  rows[[cc$label]] <- data.frame(
    GEOID       = geo,
    county      = cc$label,
    enrolled    = pub + priv,
    private_pct = 100 * priv / (pub + priv),
    carless_pct = 100 * num(oth,"B08201_002E") / num(oth,"B08201_001E"),
    vacancy_pct = 100 * num(oth,"B25002_003E") / num(oth,"B25002_001E"),
    med_income  = num(oth,"B19013_001E"),
    med_value   = num(oth,"B25077_001E"),
    stringsAsFactors = FALSE
  )
}
tracts <- do.call(rbind, rows)

dir.create("data", showWarnings = FALSE)
write.csv(tracts, "data/tracts_cle_det.csv", row.names = FALSE)
cat("\nwrote data/tracts_cle_det.csv --", nrow(tracts), "tracts\n")

# ---- within-county quartile tables ----------------------------------------
a <- tracts[is.finite(tracts$carless_pct) & is.finite(tracts$med_value) &
            !is.na(tracts$med_income) & tracts$med_income > 0 &
            (is.na(tracts$enrolled) | tracts$enrolled >= 100), ]
cat("retained:", nrow(a), "\n")
print(table(a$county))

qtab <- function(df, var) {
  do.call(rbind, lapply(split(df, df$county), function(d) {
    d$q <- cut(rank(d[[var]], ties.method = "first"),
               breaks = 4, labels = 1:4)
    do.call(rbind, lapply(split(d, d$q), function(x) data.frame(
      county = x$county[1], q = x$q[1], tracts = nrow(x),
      private_pct = round(mean(x$private_pct, na.rm = TRUE), 1),
      carless_pct = round(mean(x$carless_pct, na.rm = TRUE), 1),
      vacancy_pct = round(mean(x$vacancy_pct, na.rm = TRUE), 1),
      med_income  = round(mean(x$med_income,  na.rm = TRUE)),
      med_value   = round(mean(x$med_value,   na.rm = TRUE)))))
  }))
}

sink("data/neighborhood_table.txt", split = TRUE)
cat("\nQuartiles computed WITHIN each county: compare gradients, not levels.\n")
cat("\n--- by private school share (q1 lowest) ---\n\n")
print(qtab(a, "private_pct"), row.names = FALSE)
cat("\n--- by share of households without a vehicle (q1 lowest) ---\n\n")
print(qtab(a, "carless_pct"), row.names = FALSE)
cat("\n--- correlations within each county ---\n")
for (cn in unique(a$county)) {
  d <- a[a$county == cn, ]
  cat(cn, ": private~carless", round(cor(d$private_pct, d$carless_pct, use="complete.obs"), 3),
      " private~value", round(cor(d$private_pct, d$med_value, use="complete.obs"), 3),
      " carless~value", round(cor(d$carless_pct, d$med_value, use="complete.obs"), 3), "\n")
}
cat("\nDescriptive only. ACS 5-year estimates carry margins of error.\n")
sink()
