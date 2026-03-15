library(tidyverse)

discrepancies <- read_csv("data/discrepancies.csv", show_col_types = FALSE)

# Known census years for each country
census_years <- tribble(
  ~country, ~census_year,
  "ESP", 1970, "ESP", 1981, "ESP", 1991, "ESP", 2001, "ESP", 2011,
  "SWE", 1960, "SWE", 1965, "SWE", 1970, "SWE", 1975, "SWE", 1980,
  "SWE", 1985, "SWE", 1990,
  "GBRTENW", 1971, "GBRTENW", 1981, "GBRTENW", 1991, "GBRTENW", 2001, "GBRTENW", 2011,
  "FRATNP", 1968, "FRATNP", 1975, "FRATNP", 1982, "FRATNP", 1990, "FRATNP", 1999, "FRATNP", 2006,
  "JPN", 1970, "JPN", 1975, "JPN", 1980, "JPN", 1985, "JPN", 1990,
  "JPN", 1995, "JPN", 2000, "JPN", 2005, "JPN", 2010, "JPN", 2015
)

country_labels <- c(
  ESP = "Spain", SWE = "Sweden", GBRTENW = "England & Wales",
  FRATNP = "France", JPN = "Japan"
)

# Plot 1: Heatmap of discrepancy % by age and year, faceted by country and sex
# This should show the decadal striation pattern

p1 <- discrepancies |>
  filter(Age >= 10, Age <= 90) |>
  ggplot(aes(x = Year, y = Age, fill = discrepancy_pct)) +
  geom_tile() +
  scale_fill_gradient2(
    low = "#2166ac", mid = "white", high = "#b2182b",
    midpoint = 0, limits = c(-10, 10), oob = scales::squish,
    name = "Discrepancy (%)"
  ) +
  facet_grid(sex ~ country_label) +
  theme_minimal(base_size = 11) +
  labs(
    title = "Population discrepancy: actual vs expected from prior year",
    subtitle = "Expected = Pop(age-1, year-1) - Deaths(age-1, year-1). Residual = migration + census correction.",
    x = "Year", y = "Age"
  ) +
  theme(
    panel.grid = element_blank(),
    strip.text = element_text(face = "bold")
  )

ggsave("output/heatmap_all_countries.png", p1, width = 16, height = 8, dpi = 150)

# Plot 2: Spain only, larger, with census year lines
p2 <- discrepancies |>
  filter(country == "ESP", Age >= 10, Age <= 90) |>
  ggplot(aes(x = Year, y = Age, fill = discrepancy_pct)) +
  geom_tile() +
  geom_vline(
    data = census_years |> filter(country == "ESP"),
    aes(xintercept = census_year),
    colour = "black", linetype = "dashed", linewidth = 0.5
  ) +
  scale_fill_gradient2(
    low = "#2166ac", mid = "white", high = "#b2182b",
    midpoint = 0, limits = c(-10, 10), oob = scales::squish,
    name = "Discrepancy (%)"
  ) +
  facet_wrap(~sex) +
  theme_minimal(base_size = 12) +
  labs(
    title = "Spain: Population discrepancy with census years marked",
    subtitle = "Dashed lines = census years. Vertical striation = census recalibration of intercensal drift.",
    x = "Year", y = "Age"
  ) +
  theme(
    panel.grid = element_blank(),
    strip.text = element_text(face = "bold")
  )

ggsave("output/heatmap_spain_detail.png", p2, width = 12, height = 7, dpi = 150)

# Plot 3: Mean absolute discrepancy by year, per country (aggregated over age/sex)
p3 <- discrepancies |>
  filter(Age >= 10, Age <= 90) |>
  group_by(country_label, Year) |>
  summarise(mean_abs_pct = mean(abs(discrepancy_pct), na.rm = TRUE), .groups = "drop") |>
  ggplot(aes(x = Year, y = mean_abs_pct, colour = country_label)) +
  geom_line(linewidth = 0.8) +
  theme_minimal(base_size = 12) +
  labs(
    title = "Mean absolute population discrepancy by year",
    subtitle = "Higher values indicate larger gap between actual and expected population counts",
    x = "Year", y = "Mean |discrepancy| (%)",
    colour = "Country"
  )

ggsave("output/timeseries_discrepancy.png", p3, width = 10, height = 6, dpi = 150)

# Plot 4: Full age range heatmap for Spain, showing the old-age method boundary
# HMD uses Kannisto-Thatcher extinct/near-extinct cohort methods for ages 80+
# instead of census-based population estimates. This should produce a visible
# discontinuity in the discrepancy pattern at ~age 80.
p4 <- discrepancies |>
  filter(country == "ESP", Age >= 10, Age <= 105) |>
  ggplot(aes(x = Year, y = Age, fill = discrepancy_pct)) +
  geom_tile() +
  geom_hline(yintercept = 80, colour = "black", linetype = "dashed", linewidth = 0.5) +
  geom_vline(
    data = census_years |> filter(country == "ESP"),
    aes(xintercept = census_year),
    colour = "grey30", linetype = "dotted", linewidth = 0.4
  ) +
  scale_fill_gradient2(
    low = "#2166ac", mid = "white", high = "#b2182b",
    midpoint = 0, limits = c(-15, 15), oob = scales::squish,
    name = "Discrepancy (%)"
  ) +
  facet_wrap(~sex) +
  theme_minimal(base_size = 12) +
  annotate("text", x = 1915, y = 83, label = "Kannisto-Thatcher\nmethod boundary",
           size = 3, hjust = 0, fontface = "italic") +
  labs(
    title = "Spain: Population discrepancy including old-age method boundary",
    subtitle = "Horizontal dashed line = age 80 (HMD switches from census-based to extinct cohort method).\nDotted lines = census years.",
    x = "Year", y = "Age"
  ) +
  theme(
    panel.grid = element_blank(),
    strip.text = element_text(face = "bold")
  )

ggsave("output/heatmap_spain_old_age.png", p4, width = 14, height = 8, dpi = 150)

# Plot 5: Mean absolute discrepancy by age band, comparing above/below 80
p5 <- discrepancies |>
  filter(Age >= 10) |>
  mutate(age_band = if_else(Age < 80, "10-79 (census-based)", "80+ (Kannisto-Thatcher)")) |>
  group_by(country_label, age_band) |>
  summarise(
    median_abs_pct = median(abs(discrepancy_pct), na.rm = TRUE),
    .groups = "drop"
  ) |>
  ggplot(aes(x = reorder(country_label, median_abs_pct), y = median_abs_pct, fill = age_band)) +
  geom_col(position = "dodge") +
  coord_flip() +
  theme_minimal(base_size = 12) +
  labs(
    title = "Median absolute discrepancy by country and age band",
    subtitle = "Old-age (80+) estimates use extinct cohort methods, not census counts",
    x = NULL, y = "Median |discrepancy| (%)",
    fill = "Age band"
  )

ggsave("output/barplot_age_band_comparison.png", p5, width = 10, height = 6, dpi = 150)

message("Plots saved to output/")
