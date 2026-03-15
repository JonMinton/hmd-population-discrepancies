library(tidyverse)

pop <- read_csv("data/hmd_population.csv", show_col_types = FALSE) |>
  filter(Age != "110+") |>
  mutate(Age = as.integer(Age)) |>
  filter(!is.na(Year), !is.na(Age))

deaths <- read_csv("data/hmd_deaths_1x1.csv", show_col_types = FALSE) |>
  filter(Age != "110+") |>
  mutate(Age = as.integer(Age)) |>
  filter(!is.na(Year), !is.na(Age))

country_labels <- c(
  ESP = "Spain", SWE = "Sweden", GBRTENW = "England & Wales",
  FRATNP = "France", JPN = "Japan"
)

# Reshape to long
pop_long <- pop |>
  select(country, Year, Age, Female, Male) |>
  pivot_longer(cols = c(Female, Male), names_to = "sex", values_to = "population")

deaths_long <- deaths |>
  select(country, Year, Age, Female, Male) |>
  pivot_longer(cols = c(Female, Male), names_to = "sex", values_to = "deaths")

# For each (country, sex, age, year), compute:
# expected_pop(a, t) = actual_pop(a-1, t-1) - deaths(a-1, t-1)
# discrepancy = actual_pop(a, t) - expected_pop(a, t)

# Join current population with previous year's pop and deaths at age-1
prev <- pop_long |>
  inner_join(deaths_long, by = c("country", "Year", "Age", "sex")) |>
  mutate(next_age = Age + 1L, next_year = Year + 1L) |>
  select(country, sex, next_age, next_year, pop_prev = population, deaths_prev = deaths)

current <- pop_long |>
  rename(pop_current = population)

discrepancies <- current |>
  inner_join(prev, by = c("country", "sex", "Age" = "next_age", "Year" = "next_year")) |>
  mutate(
    expected_pop = pop_prev - deaths_prev,
    discrepancy = pop_current - expected_pop,
    discrepancy_pct = 100 * discrepancy / expected_pop
  ) |>
  select(country, sex, Age, Year, pop_current, expected_pop, discrepancy, discrepancy_pct) |>
  mutate(country_label = country_labels[country])

write_csv(discrepancies, "data/discrepancies.csv")

cat("Rows:", nrow(discrepancies), "\n")

# Summary stats
discrepancies |>
  group_by(country_label) |>
  summarise(
    mean_abs_pct = mean(abs(discrepancy_pct), na.rm = TRUE),
    median_abs_pct = median(abs(discrepancy_pct), na.rm = TRUE),
    .groups = "drop"
  ) |>
  arrange(desc(mean_abs_pct)) |>
  print()

message("Discrepancy computation complete.")
