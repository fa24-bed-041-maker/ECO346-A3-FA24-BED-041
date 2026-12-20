# ==============================================================================
# ECO346: Data Visualization Techniques for Economists
# Assignment 3 — Fall 2026
# Student: FA24-BED-041
# Focus Country: k = ((41 - 1) mod 217) + 1 = 41 (Republic of the Congo / COG)
# ==============================================================================

# --- 0. LIBRARIES ---
library(sf)
library(dplyr)
library(readr)
library(tidyr)
library(ggplot2)
library(scales)
library(patchwork)
library(cartogram)

if (!dir.exists("figures")) dir.create("figures")

# --- 1. LOAD DATA DIRECTLY FROM COURSE REPOSITORY ---
base_url <- "https://raw.githubusercontent.com/rafi-amiruddin/DVTE/main/data/"

world     <- st_read(paste0(base_url, "geo/world_ne110.gpkg"), quiet = TRUE)
solar     <- read_csv(paste0(base_url, "external/owid_energy_solar.csv"), show_col_types = FALSE)
countries <- read_csv(paste0(base_url, "countries.csv"), show_col_types = FALSE)
wdi       <- read_csv(paste0(base_url, "wdi_multi.csv"), show_col_types = FALSE)

# Focus country (FA24-BED-041 => k = 41)
k <- ((41 - 1) %% 217) + 1
focus_row <- countries[k, ]
focus_iso <- focus_row$iso3[1]

cat("\n=== FOCUS COUNTRY (k = 41) ===\n")
print(focus_row)

# Remove Antarctica for mapping and area comparisons
world_no_ant <- world %>% filter(ADMIN != "Antarctica")

# ==============================================================================
# QUESTION 1: Joining data to a world map
# ==============================================================================

# Q1.1: Filter 2023 solar_share_elec and remove aggregates
solar_2023 <- solar %>%
  filter(
    year == 2023,
    !is.na(solar_share_elec),
    !is.na(iso_code),
    iso_code != "",
    !startsWith(iso_code, "OWID_")
  )

cat("\n=== Q1.1 ===\nRemaining countries in 2023:", nrow(solar_2023), "\n")

# Q1.2: Join on ISO_A3, ISO_A3_EH, ADM0_A3
j_iso    <- world %>% left_join(solar_2023, by = c("ISO_A3" = "iso_code"))
j_iso_eh <- world %>% left_join(solar_2023, by = c("ISO_A3_EH" = "iso_code"))
j_adm0   <- world %>% left_join(solar_2023, by = c("ADM0_A3" = "iso_code"))

cat("\n=== Q1.2: Map units with a value (out of", nrow(world), ") ===\n")
cat("  ISO_A3   :", sum(!is.na(j_iso$solar_share_elec)), "\n")
cat("  ISO_A3_EH:", sum(!is.na(j_iso_eh$solar_share_elec)), "\n")
cat("  ADM0_A3  :", sum(!is.na(j_adm0$solar_share_elec)), "\n")

# Q1.3: Anti-joins using best key (ISO_A3_EH)
best_key <- "ISO_A3_EH"

missed_by_iso <- world %>%
  st_drop_geometry() %>%
  filter(
    ISO_A3 %in% c("-99", NA) |
      !(ISO_A3 %in% solar_2023$iso_code)
  ) %>%
  filter(ISO_A3_EH %in% solar_2023$iso_code) %>%
  select(ADMIN, ISO_A3, ISO_A3_EH, ADM0_A3)

cat("\n=== Q1.3: Missed by ISO_A3 but matched by ISO_A3_EH ===\n")
print(missed_by_iso)

missing_map_units <- world_no_ant %>%
  st_drop_geometry() %>%
  anti_join(solar_2023, by = setNames("iso_code", best_key)) %>%
  select(ADMIN, ISO_A3, ISO_A3_EH, ADM0_A3)

missing_data_rows <- solar_2023 %>%
  anti_join(st_drop_geometry(world), by = c("iso_code" = best_key))

cat("\n=== Q1.3: Map units (excl. Antarctica) with NO value:", nrow(missing_map_units), "===\n")
print(missing_map_units)

cat("\n=== Q1.3: Data rows with NO map unit:", nrow(missing_data_rows), "===\n")
print(head(missing_data_rows %>% select(country, iso_code, solar_share_elec), 15))

# Q1.4: Focus country check
cat("\n=== Q1.4: Focus Country (Republic of the Congo / COG) ===\n")
print(solar_2023 %>% filter(iso_code == focus_iso) %>% select(country, iso_code, year, solar_share_elec))
print(st_drop_geometry(world) %>% filter(ISO_A3_EH == focus_iso) %>% select(ADMIN, ISO_A3, ISO_A3_EH, ADM0_A3))

# Q1.5: Map 2023 solar share in Equal Earth (EPSG:8857)
map_q1_eq <- world_no_ant %>%
  left_join(solar_2023, by = setNames("iso_code", best_key)) %>%
  st_transform(crs = "EPSG:8857")

p_q1 <- ggplot(map_q1_eq) +
  geom_sf(aes(fill = solar_share_elec), color = "white", linewidth = 0.15) +
  scale_fill_distiller(
    palette = "YlOrRd",
    direction = 1,
    na.value = "grey80",
    name = "Solar share (%)",
    labels = label_number(suffix = "%")
  ) +
  labs(
    title = "Solar Share of Electricity Generation (2023)",
    subtitle = "Projection: Equal Earth (EPSG:8857) | Source: Our World in Data",
    caption = "Antarctica excluded. Gray = No data."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "bottom",
    legend.key.width = unit(1.8, "cm"),
    panel.grid.major = element_line(color = "grey90", linewidth = 0.25)
  )

ggsave("figures/q1_solar_2023_equal_earth.svg", plot = p_q1, width = 10, height = 5.5)

# ==============================================================================
# QUESTION 2: Projections change what a map says
# ==============================================================================

# Q2.1: Continent area shares in Web Mercator (EPSG:3857) vs Equal Earth (EPSG:8857)
area_merc <- world_no_ant %>%
  st_transform(crs = "EPSG:3857") %>%
  mutate(area_m2 = as.numeric(st_area(geom))) %>%
  st_drop_geometry() %>%
  group_by(CONTINENT) %>%
  summarise(merc_area = sum(area_m2, na.rm = TRUE), .groups = "drop") %>%
  mutate(web_mercator_pct = round(100 * merc_area / sum(merc_area), 1))

area_eq <- world_no_ant %>%
  st_transform(crs = "EPSG:8857") %>%
  mutate(area_m2 = as.numeric(st_area(geom))) %>%
  st_drop_geometry() %>%
  group_by(CONTINENT) %>%
  summarise(eq_area = sum(area_m2, na.rm = TRUE), .groups = "drop") %>%
  mutate(equal_earth_pct = round(100 * eq_area / sum(eq_area), 1))

area_table <- area_merc %>%
  select(CONTINENT, web_mercator_pct) %>%
  left_join(area_eq %>% select(CONTINENT, equal_earth_pct), by = "CONTINENT") %>%
  arrange(desc(equal_earth_pct))

cat("\n=== Q2.1: Continent Area Share (%) ===\n")
print(area_table)

# Q2.2: Side-by-side comparison map
map_q1_merc <- world_no_ant %>%
  left_join(solar_2023, by = setNames("iso_code", best_key)) %>%
  st_transform(crs = "EPSG:3857")

p_merc <- ggplot(map_q1_merc) +
  geom_sf(aes(fill = solar_share_elec), color = "white", linewidth = 0.12) +
  scale_fill_distiller(
    palette = "YlOrRd",
    direction = 1,
    na.value = "grey80",
    name = "Solar share (%)",
    labels = label_number(suffix = "%")
  ) +
  coord_sf(ylim = c(-7500000, 18500000)) +
  labs(title = "Web Mercator (EPSG:3857)", caption = "Gray = No data") +
  theme_minimal(base_size = 9) +
  theme(legend.position = "bottom", axis.text = element_blank(), axis.ticks = element_blank())

p_eq_side <- ggplot(map_q1_eq) +
  geom_sf(aes(fill = solar_share_elec), color = "white", linewidth = 0.12) +
  scale_fill_distiller(
    palette = "YlOrRd",
    direction = 1,
    na.value = "grey80",
    name = "Solar share (%)",
    labels = label_number(suffix = "%")
  ) +
  labs(title = "Equal Earth (EPSG:8857)", caption = "Gray = No data") +
  theme_minimal(base_size = 9) +
  theme(legend.position = "bottom", axis.text = element_blank(), axis.ticks = element_blank())

p_q2 <- (p_merc | p_eq_side) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Solar Share of Electricity Generation (2023): Projection Comparison",
    subtitle = "Source: Our World in Data | Antarctica excluded",
    theme = theme(plot.title = element_text(face = "bold", size = 12))
  ) & theme(legend.position = "bottom", legend.key.width = unit(1.5, "cm"))

ggsave("figures/q2_projection_comparison.svg", plot = p_q2, width = 12, height = 5.5)

# ==============================================================================
# QUESTION 3: Mapping change (2013 to 2023)
# ==============================================================================

# Q3.1: Change in percentage points (2023 minus 2013)
solar_13_23 <- solar %>%
  filter(
    year %in% c(2013, 2023),
    !is.na(solar_share_elec),
    !is.na(iso_code),
    iso_code != "",
    !startsWith(iso_code, "OWID_")
  ) %>%
  select(iso_code, country, year, solar_share_elec) %>%
  pivot_wider(names_from = year, values_from = solar_share_elec, names_prefix = "y_") %>%
  filter(!is.na(y_2013) & !is.na(y_2023)) %>%
  mutate(change_pp = y_2023 - y_2013)

map_q3 <- world_no_ant %>%
  left_join(solar_13_23, by = setNames("iso_code", best_key)) %>%
  st_transform(crs = "EPSG:8857")

q3_on_map <- map_q3 %>% st_drop_geometry() %>% filter(!is.na(change_pp))

cat("\n=== Q3.1: Change 2013 to 2023 (percentage points) ===\n")
cat("Countries on map with a change:", nrow(q3_on_map), "\n")
cat("Countries showing a fall (< 0):", sum(q3_on_map$change_pp < 0), "\n")
cat("Largest increase:\n")
print(q3_on_map %>% slice_max(change_pp, n = 1) %>% select(ADMIN, ISO_A3_EH, y_2013, y_2023, change_pp))
cat("Focus country change:\n")
print(q3_on_map %>% filter(ISO_A3_EH == focus_iso) %>% select(ADMIN, ISO_A3_EH, y_2013, y_2023, change_pp))

# Q3.2: Diverging palette centered at 0
max_abs <- max(abs(q3_on_map$change_pp), na.rm = TRUE)

p_q3 <- ggplot(map_q3) +
  geom_sf(aes(fill = change_pp), color = "white", linewidth = 0.15) +
  scale_fill_distiller(
    palette = "RdBu",
    direction = 1,
    limits = c(-max_abs, max_abs),
    na.value = "grey80",
    name = "Change (pp)",
    labels = label_number(suffix = " pp")
  ) +
  labs(
    title = "Change in Solar Share of Electricity Generation (2013–2023)",
    subtitle = "Projection: Equal Earth (EPSG:8857) | Source: Our World in Data",
    caption = "Percentage points (2023 minus 2013). Antarctica excluded. Gray = No data."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "bottom",
    legend.key.width = unit(1.8, "cm"),
    panel.grid.major = element_line(color = "grey90", linewidth = 0.25)
  )

ggsave("figures/q3_solar_change_2013_2023.svg", plot = p_q3, width = 10, height = 5.5)

# ==============================================================================
# BONUS: Population-Weighted Dorling Cartogram (2023)
# ==============================================================================

pop_2023 <- wdi %>%
  filter(year == 2023) %>%
  select(iso3, pop = matches("pop", ignore.case = TRUE)) %>%
  slice_head(n = nrow(.))

dorling_data <- map_q1_eq %>%
  left_join(pop_2023, by = c("ISO_A3_EH" = "iso3")) %>%
  filter(!is.na(pop) & pop > 0)

dorling_sf <- cartogram_dorling(dorling_data, weight = "pop", k = 5)

p_bonus <- ggplot(dorling_sf) +
  geom_sf(aes(fill = solar_share_elec), color = "white", linewidth = 0.25) +
  scale_fill_distiller(
    palette = "YlOrRd",
    direction = 1,
    na.value = "grey80",
    name = "Solar share (%)",
    labels = label_number(suffix = "%")
  ) +
  labs(
    title = "Solar Share of Electricity (2023): Population Cartogram",
    subtitle = "Circle size = 2023 population | Projection: Equal Earth | Source: OWID & WDI",
    caption = "Gray = No solar data for 2023."
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "bottom", legend.key.width = unit(1.8, "cm"))

ggsave("figures/bonus_dorling_2023.svg", plot = p_bonus, width = 10, height = 6)

cat("\nALL DONE! All 4 SVG figures saved in 'figures/'.\n")
