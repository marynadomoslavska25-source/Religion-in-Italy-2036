library(haven)
library(dplyr)

# Об'єднуємо EVS та WVS в один масив
ivs <- bind_rows(ZA7503_v3_0_0, Trends_VS_1981_2022_Spss_v4_1)

#Витягуємо дані для Італії
italy_data <- ivs %>% filter(S003 == 380)

1----------#Checking Waves and duplicates
library(dplyr)
table(italy_data$S020, italy_data$S001)


2----------#Clean Variables & Create Cohorts
italy_clean <- italy_data %>%
  # If Step 1 shows identical counts in 2018 for S001==1 and S001==2, uncomment the next line:
  # filter(!(S020 == 2018 & S001 == 1)) %>%
  select(S020, S017, X002, F025, F028, F050) %>%
  mutate(across(c(X002, F025, F028, F050), ~ ifelse(as.numeric(.) < 0, NA, as.numeric(.)))) %>%
  mutate(
    believing = ifelse(F050 == 1, 1, 0),   # Believes in God (%)
    belonging = ifelse(F025 > 0, 1, 0),    # Belongs to a denomination (%)
    practice  = ifelse(F028 <= 4, 1, 0),   # Attends services at least monthly (%)
    weight    = ifelse(is.na(S017), 1, as.numeric(S017)),
    cohort    = case_when(
      X002 < 1945 ~ "Pre-1945",
      X002 <= 1959 ~ "1945-1959",
      X002 <= 1974 ~ "1960-1974",
      X002 <= 1989 ~ "1975-1989",
      X002 >= 1990 ~ "1990+",
      TRUE ~ NA_character_
    )
  )


3--------#Summary Table by Wave (Part 1a)
by_wave <- italy_clean %>%
  group_by(S020) %>%
  summarise(
    n = n(),
    believing = round(weighted.mean(believing, weight, na.rm = TRUE) * 100, 1),
    belonging = round(weighted.mean(belonging, weight, na.rm = TRUE) * 100, 1),
    practice  = round(weighted.mean(practice,  weight, na.rm = TRUE) * 100, 1)
  )

print(by_wave)


4--------#Summary Table by Birth Cohort (Part 1b)
by_cohort <- italy_clean %>%
  filter(!is.na(cohort)) %>%
  group_by(S020, cohort) %>%
  summarise(
    n = n(),
    believing = round(weighted.mean(believing, weight, na.rm = TRUE) * 100, 1),
    belonging = round(weighted.mean(belonging, weight, na.rm = TRUE) * 100, 1),
    practice  = round(weighted.mean(practice,  weight, na.rm = TRUE) * 100, 1),
    .groups = "drop"
  )

print(by_cohort, n = 40)



5--------#Back-Cast Self-Test (Deliverable #3)
# Split data: train on waves before 2018, test on 2018
train_data  <- by_wave %>% filter(S020 < 2018)
actual_2018 <- by_wave %>% filter(S020 == 2018)

backcast_test <- lapply(c("believing", "belonging", "practice"), function(dim) {
  # Transform % to log-odds (logit) so predictions stay strictly between 0% and 100%
  train_data$y_logit <- qlogis(train_data[[dim]] / 100)
  model <- lm(y_logit ~ S020, data = train_data)
  
  # Predict 2018 with 95% prediction interval
  pred_logit <- predict(model, newdata = data.frame(S020 = 2018), interval = "prediction")
  pred_pct   <- plogis(pred_logit) * 100
  actual_pct <- actual_2018[[dim]]
  
  data.frame(
    Dimension     = dim,
    Actual_2018   = actual_pct,
    Predicted_2018 = round(pred_pct[1], 1),
    Low_95        = round(pred_pct[2], 1),
    High_95       = round(pred_pct[3], 1),
    Error_pp      = round(pred_pct[1] - actual_pct, 1)
  )
}) %>% bind_rows()

print(backcast_test)


6------#Forecast to 2036 with a Range (Deliverable #2)
# Method 1: Period Trend Model (1981-2018 projected to 2036 with 90% confidence range)
trend_2036 <- lapply(c("believing", "belonging", "practice"), function(dim) {
  by_wave$y_logit <- qlogis(by_wave[[dim]] / 100)
  model <- lm(y_logit ~ S020, data = by_wave)
  
  pred_logit <- predict(model, newdata = data.frame(S020 = 2036), interval = "confidence", level = 0.90)
  pred_pct   <- plogis(pred_logit) * 100
  
  data.frame(
    Dimension    = dim,
    Actual_2018  = by_wave[[dim]][by_wave$S020 == 2018],
    Trend_Mid    = round(pred_pct[1], 1),
    Trend_Low    = round(pred_pct[2], 1),
    Trend_High   = round(pred_pct[3], 1)
  )
}) %>% bind_rows()

print(trend_2036)

# Method 2: Cohort Replacement Check (2018 cohorts aged 18 years into 2036)
# Drops Pre-1945 (aged 91+ in 2036) and adds a new 2005-2018 birth cohort matching the 1990+ rate
cohorts_2018 <- by_cohort %>% filter(S020 == 2018)
print(cohorts_2018)



7--------#Print Your Results & Create One Clean Chart
library(ggplot2)
library(tidyr)

# 1. Print your exact numbers for the report
print(by_wave)
print(backcast_test)
print(trend_2036)

# 2. Plot historical trends (1981-2018) + 2036 forecast range
plot_hist <- by_wave %>%
  select(S020, believing, belonging, practice) %>%
  pivot_longer(-S020, names_to = "Dimension", values_to = "Pct")

ggplot(plot_hist, aes(x = S020, y = Pct, color = Dimension)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  geom_point(data = trend_2036, aes(x = 2036, y = Trend_Mid, color = Dimension), size = 4, shape = 17) +
  geom_errorbar(data = trend_2036, aes(x = 2036, y = Trend_Mid, ymin = Trend_Low, ymax = Trend_High, color = Dimension), width = 1.5, linewidth = 1) +
  scale_x_continuous(breaks = c(1981, 1990, 1999, 2005, 2009, 2018, 2036), limits = c(1980, 2038)) +
  ylim(0, 100) +
  labs(
    title = "Religion in Italy (1981–2018) & Forecast to 2036",
    subtitle = "Weighted % from EVS/WVS (triangles = 2036 logit-trend projection with 90% range)",
    x = "Year", y = "Percentage of Adult Population (%)"
  ) +
  theme_minimal()


--------FixingDATA
# 1. Re-run clean summary with F028 <= 3 (at least once a month, excluding holiday-only)
by_wave <- italy_clean %>%
  mutate(practice = ifelse(F028 <= 3, 1, 0)) %>%
  group_by(S020) %>%
  summarise(
    S020 = as.numeric(first(S020)),
    n = n(),
    believing = round(weighted.mean(believing, weight, na.rm = TRUE) * 100, 1),
    belonging = round(weighted.mean(belonging, weight, na.rm = TRUE) * 100, 1),
    practice  = round(weighted.mean(practice,  weight, na.rm = TRUE) * 100, 1)
  )

print(by_wave)

# 2. Re-run Back-cast (2018) & 2036 Forecast
train_data  <- by_wave %>% filter(S020 < 2018)
actual_2018 <- by_wave %>% filter(S020 == 2018)

backcast_test <- lapply(c("believing", "belonging", "practice"), function(dim) {
  df_tmp <- train_data %>% filter(!is.na(.data[[dim]])) %>% mutate(y_logit = qlogis(.data[[dim]] / 100))
  model <- lm(y_logit ~ S020, data = df_tmp)
  pred_pct <- plogis(predict(model, newdata = data.frame(S020 = 2018), interval = "prediction")) * 100
  data.frame(Dimension = dim, Actual_2018 = actual_2018[[dim]], Predicted_2018 = round(pred_pct[1], 1),
             Low_95 = round(pred_pct[2], 1), High_95 = round(pred_pct[3], 1),
             Error_pp = round(pred_pct[1] - actual_2018[[dim]], 1))
}) %>% bind_rows()

trend_2036 <- lapply(c("believing", "belonging", "practice"), function(dim) {
  df_tmp <- by_wave %>% filter(!is.na(.data[[dim]])) %>% mutate(y_logit = qlogis(.data[[dim]] / 100))
  model <- lm(y_logit ~ S020, data = df_tmp)
  pred_pct <- plogis(predict(model, newdata = data.frame(S020 = 2036), interval = "confidence", level = 0.90)) * 100
  data.frame(Dimension = dim, Actual_2018 = actual_2018[[dim]], Trend_Mid = round(pred_pct[1], 1),
             Trend_Low = round(pred_pct[2], 1), Trend_High = round(pred_pct[3], 1))
}) %>% bind_rows() %>%
  # Offset x slightly at 2036 so error bars don't overlap
  mutate(x_pos = c(2035.3, 2036.0, 2036.7))

print(backcast_test)
print(trend_2036)

# 3. Clean Plot (connected lines + separated 2036 ranges)
plot_hist <- by_wave %>%
  select(S020, believing, belonging, practice) %>%
  pivot_longer(-S020, names_to = "Dimension", values_to = "Pct") %>%
  filter(!is.na(Pct))

ggplot(plot_hist, aes(x = S020, y = Pct, color = Dimension)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  geom_segment(data = trend_2036, aes(x = 2018, xend = x_pos, y = Actual_2018, yend = Trend_Mid, color = Dimension),
               linetype = "dashed", linewidth = 0.9) +
  geom_point(data = trend_2036, aes(x = x_pos, y = Trend_Mid, color = Dimension), size = 4, shape = 17) +
  geom_errorbar(data = trend_2036, aes(x = x_pos, y = Trend_Mid, ymin = Trend_Low, ymax = Trend_High, color = Dimension),
                width = 1.0, linewidth = 1) +
  scale_x_continuous(breaks = c(1981, 1990, 1999, 2005, 2009, 2018, 2036), limits = c(1980, 2038.5)) +
  ylim(0, 100) +
  labs(
    title = "Religion in Italy (1981–2018) & Forecast to 2036",
    subtitle = "Weighted % from EVS/WVS (dashed lines & triangles = 2036 logit-trend projection with 90% range)",
    x = "Year", y = "Percentage of Adult Population (%)"
  ) +
  theme_minimal()



------------Extra check
# 1. Print all summary tables in full
print(by_wave)
print(by_cohort, n = 30)
print(backcast_test)
print(trend_2036)

# 2. Sanity-check missing values (NAs) per wave so we know sample sizes are valid
italy_clean %>%
  mutate(practice = ifelse(F028 <= 3, 1, 0)) %>%
  group_by(S020) %>%
  summarise(
    total_n      = n(),
    valid_believ = sum(!is.na(believing)),
    valid_belong = sum(!is.na(belonging)),
    valid_pract  = sum(!is.na(practice)),
    valid_cohort = sum(!is.na(cohort))
  )

---------Check
# 1. Update italy_clean and by_cohort so practice uses F028 <= 3 consistently
italy_clean <- italy_clean %>%
  mutate(practice = ifelse(F028 <= 3, 1, 0))

by_cohort <- italy_clean %>%
  filter(!is.na(cohort)) %>%
  group_by(S020, cohort) %>%
  summarise(
    n = n(),
    believing = round(weighted.mean(believing, weight, na.rm = TRUE) * 100, 1),
    belonging = round(weighted.mean(belonging, weight, na.rm = TRUE) * 100, 1),
    practice  = round(weighted.mean(practice,  weight, na.rm = TRUE) * 100, 1),
    .groups = "drop"
  )

# 2. Print all three result tables
print(by_wave)
print(backcast_test)
print(trend_2036)



---------Charts
library(ggplot2)
library(dplyr)
library(tidyr)

# ==============================================================================
# CHART 1: 1981-2018 Trends & 2036 Forecast Range (Fixed Subtitle)
# ==============================================================================
p1 <- ggplot(plot_hist, aes(x = S020, y = Pct, color = Dimension)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  geom_segment(data = trend_2036,
               aes(x = 2018, xend = x_pos, y = Actual_2018, yend = Trend_Mid, color = Dimension),
               linetype = "dashed", linewidth = 0.9) +
  geom_point(data = trend_2036, aes(x = x_pos, y = Trend_Mid, color = Dimension), size = 4, shape = 17) +
  geom_errorbar(data = trend_2036,
                aes(x = x_pos, y = Trend_Mid, ymin = Trend_Low, ymax = Trend_High, color = Dimension),
                width = 1.0, linewidth = 1) +
  scale_x_continuous(breaks = c(1981, 1990, 1999, 2005, 2009, 2018, 2036), limits = c(1980, 2038.5)) +
  ylim(0, 100) +
  labs(
    title = "Religion in Italy (1981–2018) & Forecast to 2036",
    subtitle = "Weighted % from EVS/WVS (triangles = 2036 projection, bars = 90% range)",
    x = "Year", y = "Percentage of Adult Population (%)"
  ) +
  theme_minimal(base_size = 12)

print(p1)
ggsave("chart1_forecast_2036.png", p1, width = 8.5, height = 5, dpi = 300)

# ==============================================================================
# CHART 2: Generational / Birth Cohort Breakdown in 2018 (Deliverable #1)
# ==============================================================================
cohort_plot_data <- by_cohort %>%
  filter(S020 == 2018) %>%
  select(cohort, believing, belonging, practice) %>%
  pivot_longer(-cohort, names_to = "Dimension", values_to = "Pct") %>%
  mutate(cohort = factor(cohort, levels = c("Pre-1945", "1945-1959", "1960-1974", "1975-1989", "1990+")))

p2 <- ggplot(cohort_plot_data, aes(x = cohort, y = Pct, fill = Dimension)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.65) +
  geom_text(aes(label = paste0(Pct, "%")),
            position = position_dodge(width = 0.75), vjust = -0.4, size = 3.2) +
  ylim(0, 105) +
  labs(
    title = "Religious Believing, Belonging, and Practice by Birth Cohort (Italy, 2018)",
    subtitle = "Younger cohorts drive secularization: sharp drop in monthly practice and affiliation",
    x = "Birth Cohort", y = "Percentage within Cohort (%)"
  ) +
  theme_minimal(base_size = 12)

print(p2)
ggsave("chart2_cohorts_2018.png", p2, width = 8.5, height = 5, dpi = 300)

# ==============================================================================
# CHART 3: Back-Cast Self-Test — Predicted vs. Actual 2018 (Deliverable #3)
# ==============================================================================
p3 <- ggplot(backcast_test, aes(x = Dimension)) +
  geom_errorbar(aes(ymin = Low_95, ymax = High_95), width = 0.15, linewidth = 1, color = "gray50") +
  geom_point(aes(y = Predicted_2018, shape = "Back-cast Prediction (1981–2009 model)"), size = 4, color = "#D95F02") +
  geom_point(aes(y = Actual_2018, shape = "Actual 2018 Survey Value"), size = 4, color = "#1B9E77") +
  ylim(0, 105) +
  labs(
    title = "Self-Test: Back-Casting Italy's 2018 Wave from 1981–2009 Data",
    subtitle = "Bars show 95% prediction intervals; belonging was within 1.4 pp, while practice dipped faster post-2009",
    x = "Dimension", y = "Percentage of Adult Population (%)", shape = ""
  ) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")

print(p3)
ggsave("chart3_backcast_selftest.png", p3, width = 8.5, height = 5, dpi = 300)
