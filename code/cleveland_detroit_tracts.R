# ---------------------------------------------------------------------------
# Cleveland vs Detroit: tract-level descriptives on two substitution channels.
#
#   Rscript code/cleveland_detroit_tracts.R
#
# Writes: data/tracts_cle_det.csv       one row per census tract
#         data/neighborhood_table.txt   the tables to put in the paper
#
# Setup, once:
#   install.packages(c("tidycensus","dplyr"))
#   tidycensus::census_api_key("YOUR_KEY", install = TRUE)   # then restart R
#
# GEOGRAPHY. Census tracts in Cuyahoga County (Cleveland) and Wayne County
# (Detroit). County rather than city, because Ford (2018) works at county
# level and the paper's central housing contrast is the East Side against the
# suburbs -- restrict to city limits and you delete half of that. County
# rather than metro, because Detroit's metro includes Oakland County and
# Cleveland's includes four smaller ones, so a metro comparison would mostly
# measure differences in suburban composition.
#
# IMPORTANT: the two counties are NOT like-for-like in composition. Compare
# the GRADIENT within each county, not the levels between them. The tables
# below are built that way on purpose.
#
# Variable codes are resolved by matching labels, and the script prints what
# it matched. Read that output before trusting anything.
# ---------------------------------------------------------------------------

library(tidycensus)
library(dplyr)

YEAR <- 2023      # ACS 5-year ending year; try 2024 if that vintage is out
COUNTIES <- list(
  list(state = "OH", county = "Cuyahoga", label = "Cuyahoga (Cleveland)"),
  list(state = "MI", county = "Wayne",    label = "Wayne (Detroit)")
)

vars <- load_variables(YEAR, "acs5", cache = TRUE)

# B14003 nests: Total > Male/Female > Enrolled in public school > age bands.
# Match ONLY the parent lines (ending in the colon) -- the age bands beneath
# them are their components, and summing both would double count.
parents <- function(kind) {
  hit <- vars |>
    filter(grepl("^B14003_", name),
           grepl(paste0("Enrolled in ", kind, " school:$"), label))
  if (nrow(hit) == 0) stop("No B14003 parent lines matched for: ", kind)
  hit$name
}
pub_v  <- parents("public")
priv_v <- parents("private")
cat("B14003 parent lines matched -- public:", length(pub_v),
    " private:", length(priv_v), "(expect 2 each: Male and Female)\n")

OTHER <- c(hh_total = "B08201_001", hh_no_veh = "B08201_002",
           med_income = "B19013_001", med_value = "B25077_001",
           hu_total = "B25002_001", hu_vacant = "B25002_003")

# Pull each table on its own, so one table missing at tract level does not
# kill the whole run. The script reports what came back.
pull <- function(codes, tag) {
  got <- try(bind_rows(lapply(COUNTIES, function(cc) {
    get_acs(geography = "tract", state = cc$state, county = cc$county,
            variables = codes, year = YEAR, survey = "acs5",
            output = "wide") |>
      mutate(county = cc$label)
  })), silent = TRUE)
  if (inherits(got, "try-error")) {
    cat("  FAILED:", tag, "- not available for tracts, or the pull errored.\n")
    cat("   ", trimws(strsplit(as.character(got), ":")[[1]] |> tail(1)), "\n")
    return(NULL)
  }
  cat("  ok:", tag, "-", nrow(got), "rows\n")
  got
}

cat("\nPulling tables one at a time:\n")
d_school  <- pull(c(pub_v, priv_v), "B14003 school enrollment")
d_vehicle <- pull(unname(OTHER[c("hh_total", "hh_no_veh")]), "B08201 vehicles")
d_income  <- pull(unname(OTHER[["med_income"]]), "B19013 median income")
d_value   <- pull(unname(OTHER[["med_value"]]), "B25077 median home value")
d_vacant  <- pull(unname(OTHER[c("hu_total", "hu_vacant")]), "B25002 occupancy")

if (is.null(d_vehicle)) stop("B08201 is essential and did not come back. Stop here.")

base <- d_vehicle |> select(GEOID, county)
E <- function(df, code) df[[paste0(code, "E")]]

tracts <- base |>
  mutate(carless_pct = 100 * E(d_vehicle, "B08201_002") / E(d_vehicle, "B08201_001"))

if (!is.null(d_school)) {
  pub  <- rowSums(sapply(pub_v,  function(v) E(d_school, v)), na.rm = TRUE)
  priv <- rowSums(sapply(priv_v, function(v) E(d_school, v)), na.rm = TRUE)
  tracts$enrolled    <- pub + priv
  tracts$private_pct <- 100 * priv / (pub + priv)
} else {
  cat("\n!! No school data. The private-schooling channel drops out of the\n")
  cat("   tables below; everything else still runs.\n")
  tracts$enrolled <- NA_real_; tracts$private_pct <- NA_real_
}
tracts$med_income  <- if (!is.null(d_income)) E(d_income, "B19013_001") else NA_real_
tracts$med_value   <- if (!is.null(d_value))  E(d_value,  "B25077_001") else NA_real_
tracts$vacancy_pct <- if (!is.null(d_vacant))
  100 * E(d_vacant, "B25002_003") / E(d_vacant, "B25002_001") else NA_real_

dir.create("data", showWarnings = FALSE)
write.csv(tracts, "data/tracts_cle_det.csv", row.names = FALSE)
cat("tracts pulled:", nrow(tracts), "\n")
print(table(tracts$county))

a <- tracts |>
  filter(enrolled >= 100, is.finite(private_pct), is.finite(carless_pct),
         is.finite(vacancy_pct), !is.na(med_income), !is.na(med_value),
         med_income > 0)
cat("\ntracts retained (>=100 enrolled children, all measures present):",
    nrow(a), "\n")
print(table(a$county))

out <- file("data/neighborhood_table.txt", open = "wt")
sink(out, split = TRUE)

band <- function(df, var, lab) {
  df |>
    group_by(county) |>
    mutate(q = ntile(.data[[var]], 4)) |>
    group_by(county, q) |>
    summarise(tracts = n(),
              private_pct = round(mean(private_pct), 1),
              carless_pct = round(mean(carless_pct), 1),
              vacancy_pct = round(mean(vacancy_pct), 1),
              med_income  = round(mean(med_income)),
              med_value   = round(mean(med_value)),
              .groups = "drop") |>
    as.data.frame() |>
    print(row.names = FALSE)
  cat("\n")
}

cat("\n==============================================================\n")
cat("Quartiles computed WITHIN each county, so the comparison is of\n")
cat("gradients and not of levels between two differently composed counties.\n")
cat("==============================================================\n")

cat("\n--- by quartile of private school share (q1 lowest) ---\n\n")
band(a, "private_pct")

cat("--- by quartile of households without a vehicle (q1 lowest) ---\n\n")
band(a, "carless_pct")

cat("--- correlations within each county ---\n")
a |>
  group_by(county) |>
  summarise(
    n = n(),
    private_vs_carless = round(cor(private_pct, carless_pct), 3),
    private_vs_value   = round(cor(private_pct, med_value), 3),
    carless_vs_value   = round(cor(carless_pct, med_value), 3),
    carless_vs_vacancy = round(cor(carless_pct, vacancy_pct), 3)
  ) |>
  as.data.frame() |> print(row.names = FALSE)

cat("\nNOTE. Descriptive only, and every figure is a 5-year ACS estimate with\n",
    "a margin of error. Private enrollment shares in small tracts are noisy.\n",
    "A high private share can mean affluent households opting out or modest-\n",
    "income Catholic school attendance, which is why median income sits\n",
    "beside it. Nothing here identifies a causal effect.\n")

# --- Figure 3: private-school share against car deprivation ---------------
dir.create("figures", showWarnings = FALSE)
CLE <- "#2a78d6"; DET <- "#eb6834"

cle <- subset(a, county == "Cuyahoga (Cleveland)")
det <- subset(a, county == "Wayne (Detroit)")

xlim <- c(0, quantile(a$carless_pct, 0.98))
ylim <- c(0, quantile(a$private_pct, 0.98))

png("figures/fig3_school_gradient.png", width = 2000, height = 1400, res = 240)
par(mar = c(4.5, 4.5, 2, 7), family = "sans")

plot(NA, xlim = xlim, ylim = ylim, las = 1, bty = "n",
     xlab = "Households without a vehicle (% of tract)",
     ylab = "Children in private school (% of enrolled)")
grid(col = "grey92", lty = 1)

points(cle$carless_pct, cle$private_pct, pch = 16, cex = 0.5,
       col = adjustcolor(CLE, alpha.f = 0.28))
points(det$carless_pct, det$private_pct, pch = 16, cex = 0.5,
       col = adjustcolor(DET, alpha.f = 0.28))

fitline <- function(d, col, lab) {
  m  <- lm(private_pct ~ carless_pct, data = d, weights = enrolled)
  xs <- seq(xlim[1], xlim[2], length.out = 100)
  ys <- predict(m, data.frame(carless_pct = xs))
  lines(xs, ys, col = col, lwd = 3)
  text(xlim[2], tail(ys, 1), paste0("  ", lab), col = col,
       adj = 0, xpd = NA, cex = 0.85, font = 2)
  m
}
m_cle <- fitline(cle, CLE, "Cuyahoga")
m_det <- fitline(det, DET, "Wayne")

dev.off()

cat("\nFigure 3 slopes (weighted by enrolled children):\n",
    " Cuyahoga:", round(coef(m_cle)[2], 3), "\n",
    " Wayne:   ", round(coef(m_det)[2], 3), "\n")

library(ggplot2); library(dplyr)

q <- a |>
  group_by(county) |>
  mutate(qt = ntile(carless_pct, 4)) |>
  group_by(county, qt) |>
  summarise(private_pct = mean(private_pct),
            med_income  = mean(med_income),
            .groups = "drop")

ends <- filter(q, qt %in% c(1, 4))
labs_right <- filter(q, qt == 4)

p_school <- ggplot(q, aes(qt, private_pct, colour = county, group = county)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  geom_text(data = ends, aes(label = sprintf("%.1f%%", private_pct)),
            vjust = -1.2, size = 3.6, fontface = "bold", show.legend = FALSE) +
  geom_text(data = labs_right,
            aes(label = sub(" .*", "", county)), hjust = -0.25,
            size = 3.8, fontface = "bold", show.legend = FALSE) +
  scale_colour_manual(values = c("Cuyahoga (Cleveland)" = "#2a78d6",
                                 "Wayne (Detroit)"      = "#eb6834")) +
  scale_x_continuous(breaks = 1:4,
                     labels = c("Q1\nfewest carless", "Q2", "Q3",
                                "Q4\nmost carless"),
                     expand = expansion(mult = c(0.08, 0.22))) +
  scale_y_continuous(limits = c(0, 32), expand = expansion(mult = c(0, 0.05))) +
  labs(x = NULL, y = "Children in private school (% of enrolled)",
       title = "Private schooling by neighborhood car access",
       subtitle = paste("Census tracts grouped into quartiles within each county.",
                        "ACS 2019-2023.\nAcross these quartiles median tract income",
                        "falls from about $104,000 to $35,000 in Cuyahoga\nand from",
                        "$97,000 to $35,000 in Wayne.")) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none",
        panel.grid.minor = element_blank(),
        panel.grid.major.x = element_blank(),
        plot.title = element_text(face = "bold", size = 13))

p_school
ggsave("figures/fig4_school_quartiles.png", p_school,
       width = 7.5, height = 5, dpi = 300)
sink(); close(out)
