# Data Guide: Integrated Values Surveys (EVS/WVS 1981–2022)

This guide explains how to locate, download, merge, and prepare the survey datasets used in the **"Religion in Europe, 2036"** project so anyone can reproduce this analysis or adapt it for another European country.

---

## 1. Overview of the Data

To analyze long-term religious trends across multiple decades (at least 3 survey waves), this project uses the **Integrated Values Surveys (IVS) 1981–2022**, which combines harmonized longitudinal data from two major cross-national survey programs:

* **European Values Study (EVS):** Longitudinal Trend File (1981–2017/2020)
* **World Values Survey (WVS):** Time-Series Trend File (1981–2022)

> **Important Licensing Note:** Because EVS and WVS distribute their multi-wave trend files under separate data-archive agreements, they cannot be redistributed directly in this repository. Both datasets are **free for academic and non-commercial use** after quick registration.

---

## 2. Step-by-Step Download Instructions

### Step A: Download the WVS Trend File & Documentation (from WVSA)
1. Go to the **World Values Survey Association (WVSA)** website: [worldvaluessurvey.org](https://www.worldvaluessurvey.org/)
2. Navigate to **Data & Documentation** $\rightarrow$ **Data Download** $\rightarrow$ **Joint EVS/WVS** $\rightarrow$ **Building the IVS 1981–2022** (or search for *WVS Trend File 1981–2022 v4.1*).
3. Log in or register a free account.
4. Under **WVS data download**, download the SPSS format (`.sav`):
   * `WVS_Trend_1981_2022_v4.1 SPSS` (saves as `F00011409-Trends_VS_1981_2022_sav_v4_1.zip`)
5. Under **IVS documentation**, download the two reference spreadsheets:
   * `EVS_WVS_ParticipatingCountries.xlsx` — Lists which countries participated in which waves so you can verify that your chosen country has $\ge 3$ waves.
   * `Common_EVS_WVS_Dictionary_IVS.xlsx` — Master codebook mapping harmonized variable names and values across both surveys.

### Step B: Download the EVS Trend File (from GESIS)
1. Go to the **GESIS Data Archive** (`search.gesis.org`) and search for study **`ZA7503`** (*EVS Trend File 1981–2017*).
2. Log in or register a free GESIS account.
3. Download the matching SPSS format (`.sav`) so variable metadata and missing-value labels align seamlessly with the WVS file:
   * `ZA7503_v3-0-0.sav.zip` (SPSS Dataset)

---

## 3. Setting Up Your Local Folder

Unzip both downloaded archives into your local project directory (e.g., inside a `data/` folder that is listed in `.gitignore`). You should have two raw `.sav` files:

* `ZA7503_v3-0-0.sav` (EVS Trend File: ~224,434 observations)
* `Trends_VS_1981_2022_sav_v4_1.sav` (WVS Trend File: ~442,473 observations)

---

## 4. Merging and Filtering in R

Use the `haven` and `dplyr` packages in R to read both SPSS files and stack them into the combined **IVS (1981–2022)** dataset (~666,907 observations across 846 variables):

```r
library(haven)
library(dplyr)

# 1. Load both SPSS (.sav) trend files
evs <- read_sav("data/ZA7503_v3-0-0.sav")
wvs <- read_sav("data/Trends_VS_1981_2022_sav_v4_1.sav")

# 2. Stack into the Integrated Values Surveys (IVS) 1981-2022
ivs <- bind_rows(evs, wvs)

# 3. Filter to your target European country using ISO 3166-1 numeric codes (S003)
# Example: Italy = 380 (6 waves: 1981, 1990, 1999, 2005, 2009, 2018; N = 10,174)
country_data <- ivs %>% filter(S003 == 380)

# 4. Verify waves and check for duplicate respondents across WVS (1) and EVS (2)
table(country_data$S020, country_data$S001)
```

### Common European Country Codes (`S003`)
If you want to adapt this workflow to another European country with 3+ survey waves, replace `380` with one of these ISO numeric codes:
* **Germany:** `276`
* **France:** `250`
* **Spain:** `724`
* **Great Britain:** `826`
* **Sweden:** `752`
* **Netherlands:** `528`
* **Romania:** `642`
* **Hungary:** `348`

---

## 5. Key Harmonized Variables Used

In `.sav` format, survey non-responses (*"Don't know"*, *"No answer"*, *"Not asked"*) are coded as negative integers (`-1` to `-5`) and must be converted to `NA` prior to analysis.

| Role | Variable | Description | Harmonized Values & Recoding |
| :--- | :--- | :--- | :--- |
| **Country** | `S003` | ISO 3166-1 numeric country code | `380` = Italy |
| **Survey Source** | `S001` | Study origin | `1` = EVS, `2` = WVS |
| **Survey Year** | `S020` | Year of fieldwork | `1981` – `2022` |
| **Weight** | `S017` | Equilibrated / sampling weight | Numeric weight applied in weighted means |
| **Birth Year** | `X002` | Respondent's year of birth | Used to group respondents into birth cohorts |
| **Believing** | `F050` | *"Do you believe in God?"* | `1` = Yes, `0` = No (`F050 == 1`) |
| **Belonging** | `F025` | Religious denomination | `0` = None, `1+` = Affiliated (`F025 > 0`) |
| **Practising** | `F028` | Attendance at religious services | `1` = >1/week, `2` = Weekly, `3` = Monthly (`F028 <= 3` = at least monthly) |