library(tidyverse)

# HMD now requires session-based auth. We use a pre-authenticated cookie file.
# Cookie file path passed as env var HMD_COOKIE_FILE

cookie_file <- Sys.getenv("HMD_COOKIE_FILE", "/tmp/hmd_cookies4.txt")

countries <- c("ESP", "SWE", "GBRTENW", "FRATNP", "JPN")

download_hmd_file <- function(country, item, cookie_file) {
  url <- paste0("https://www.mortality.org/File/GetDocument/hmd.v6/", country, "/STATS/", item)
  tmp <- tempfile()
  system2("curl", c("-s", "-L", "-b", cookie_file, "-o", tmp, shQuote(url)))
  lines <- readLines(tmp, warn = FALSE)
  unlink(tmp)
  # Skip header lines (first 2 lines are metadata + column names)
  header_end <- min(which(grepl("^\\s+\\d{4}", lines))) - 1
  col_names <- trimws(strsplit(lines[header_end], "\\s{2,}")[[1]])
  data <- read_table(paste(lines[-(1:(header_end - 1))], collapse = "\n"),
                     show_col_types = FALSE)
  data
}

# Download population and deaths for each country
pop_all <- map_dfr(countries, function(cntry) {
  message("Downloading population: ", cntry)
  df <- download_hmd_file(cntry, "Population.txt", cookie_file)
  df$country <- cntry
  df
})

deaths_all <- map_dfr(countries, function(cntry) {
  message("Downloading deaths: ", cntry)
  df <- download_hmd_file(cntry, "Deaths_1x1.txt", cookie_file)
  df$country <- cntry
  df
})

write_csv(pop_all, "data/hmd_population.csv")
write_csv(deaths_all, "data/hmd_deaths_1x1.csv")

message("Download complete. Pop rows: ", nrow(pop_all), ", Deaths rows: ", nrow(deaths_all))
