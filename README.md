# HMD Population Discrepancies

Examining intercensal population estimate drift using Human Mortality Database data. For each country, sex, age, and year, we compute:

```
expected_pop(age, year) = actual_pop(age-1, year-1) - deaths(age-1, year-1)
discrepancy = actual_pop(age, year) - expected_pop(age, year)
```

The residual captures net migration plus census correction error. Countries with weaker intercensal estimation show **decadal striation** — population estimates drift between censuses, then snap back when the next census recalibrates them.

## Key finding

Spain shows unusually pronounced decadal striation compared to Sweden, England & Wales, France, and Japan. The pattern aligns precisely with Spanish census years (1970, 1981, 1991, 2001, 2011), suggesting intercensal population estimates become substantially disconnected from reality between censuses.

A secondary finding: above age 80, the HMD switches from census-based population counts to the Kannisto-Thatcher extinct/near-extinct cohort method. This produces a visible discontinuity in the discrepancy pattern at age 80 across all countries.

## Output

| Plot | Description |
|------|-------------|
| `heatmap_all_countries.png` | Lexis-surface heatmap of discrepancy % for all 5 countries, by sex |
| `heatmap_spain_detail.png` | Spain detail with census years marked (ages 10–90) |
| `heatmap_spain_old_age.png` | Spain with Kannisto-Thatcher boundary at age 80 (ages 10–105) |
| `timeseries_discrepancy.png` | Mean absolute discrepancy by year, per country |
| `barplot_age_band_comparison.png` | Median discrepancy comparing 10–79 vs 80+ age bands |

## How to replicate

### Prerequisites

- **R** (tested on 4.1.1) with packages: `tidyverse`, `HMDHFDplus`, `scales`
- **curl** (for HMD authentication)
- A free **Human Mortality Database** account: register at [mortality.org](https://www.mortality.org)

### Step 1: Authenticate with HMD

The HMD website uses session-based authentication. You need to obtain a session cookie:

```bash
# Get login page and extract CSRF token
curl -s -c cookies.txt "https://www.mortality.org/Account/Login" > login.html

# Extract the anti-forgery token
TOKEN=$(grep -o '__RequestVerificationToken" type="hidden" value="[^"]*"' login.html \
  | sed 's/.*value="//' | sed 's/"$//')

# Log in (replace with your credentials)
curl -s -L \
  -c cookies_auth.txt \
  -b cookies.txt \
  -X POST "https://www.mortality.org/Account/Login" \
  -d "Email=YOUR_EMAIL&Password=YOUR_PASSWORD&__RequestVerificationToken=$TOKEN" \
  -o /dev/null

rm login.html cookies.txt
```

### Step 2: Download data

```bash
HMD_COOKIE_FILE=cookies_auth.txt Rscript scripts/01_download_hmd.R
```

This downloads 1x1 population and death data for Spain, Sweden, England & Wales, France, and Japan into `data/`.

### Step 3: Compute discrepancies

```bash
Rscript scripts/02_compute_discrepancies.R
```

Outputs `data/discrepancies.csv` with columns: country, sex, age, year, actual population, expected population, discrepancy, and discrepancy as a percentage.

### Step 4: Generate plots

```bash
Rscript scripts/03_visualise.R
```

Outputs five PNG files to `output/`.

## Data source

Human Mortality Database. University of California, Berkeley (USA), and Max Planck Institute for Demographic Research (Germany). Available at [www.mortality.org](https://www.mortality.org).

Methods reference: Wilmoth, J.R., Andreev, K., Jdanov, D., Glei, D.A., Riffe, T. et al. *Methods Protocol for the Human Mortality Database*. Available at https://www.mortality.org/Public/Docs/MethodsProtocol.pdf
