# Religion-in-Italy-2036
# Religion in Europe, 2036 — Italy Case Study

This repository investigates what religion in Italy will look like in **2036** across three core dimensions—**believing**, **belonging**, and **practising**—using six waves of Integrated Values Surveys (EVS/WVS) data from **1981 to 2018** ($N = 10,174$).

## What Was Done

1. **Pre-Analysis Forecast (`MY_FORECAST`):** Recorded an initial intuitive prediction for Italy's 2036 religious landscape prior to inspecting the data.
2. **Data Integration & Cohort Analysis (R):** Merged the EVS Trend File (`ZA7503`) and WVS Trend File (`v4.1`), filtered for Italy (`S003 == 380`), and calculated survey-weighted trends across waves and five birth cohorts (`Pre-1945` through `1990+`).
3. **Model Validation (2018 Back-Cast):** Tested a logit-linear trend model trained on 1981–2009 waves against actual 2018 survey results—predicting formal belonging within **1.4 percentage points** (`76.0%` vs. `77.4%`) and capturing the post-2009 acceleration in declining church attendance.
4. **2036 Projections & Visuals:** Generated 2036 forecast ranges (90% intervals) alongside three charts tracking historical trajectories, generational differences, and back-cast accuracy.
5. **2036 Scenario & Data Guide:** Summarized the findings into a general-reader scenario and documented how to download and merge the source datasets.

## Key Findings (2036 Forecast Ranges)

* **Believing (Belief in God):** `66.8% – 95.2%` (midpoint `86.4%`) — remains high as personalized, non-institutional faith endures.
* **Belonging (Religious Affiliation):** `43.0% – 81.8%` (midpoint `64.8%`) — steady long-term decline driven by generational replacement.
* **Practising (At Least Monthly Attendance):** `32.3% – 53.7%` (midpoint `42.7%`) — steepest drop since 2009, increasingly concentrated among older cohorts.

## Repository Contents

* **`MY_FORECAST`** — Plain-text file containing the initial pre-analysis forecast written and committed as the very first step before inspecting any survey data.
* **`README.md`** — Project overview, key findings summary, and guide to all files in the repository.
* **`Scenario_2036.pdf`** — Formatted one-page narrative report written for a general audience explaining what religion in Italy will look like in 2036 and why.
* **`chart1_forecast_2036.png`** — Line and error-bar visualization showing historical trends (1981–2018) alongside 2036 logit-trend projections and 90% forecast intervals.
* **`chart2_cohorts_2018.png`** — Grouped bar chart comparing believing, belonging, and monthly practice across five Italian birth cohorts (`Pre-1945` to `1990+`) in the 2018 wave.
* **`chart3_backcast_selftest.png`** — Model validation plot comparing 2018 back-cast predictions (trained on 1981–2009 data) against actual 2018 survey results with 95% prediction intervals.
* **`data_acquisition_and_reproduction_guide.md`** — Step-by-step instructions for registering with GESIS/WVSA, downloading the raw EVS and WVS datasets, merging them, and understanding the variable coding.
* **`italy_religion_2036.R`** — Complete, reproducible R script for data cleaning, survey-weighted wave and cohort calculations, back-cast self-testing, 2036 forecasting, and chart generation.
