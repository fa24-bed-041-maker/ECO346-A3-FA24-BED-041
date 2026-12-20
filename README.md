# ECO346 Assignment 3 — Fall 2026

**Registration Number:** FA24-BED-041  
**Focus Country:** k = ((41 - 1) mod 217) + 1 = **41** → **Republic of the Congo (COG)**

This repository contains my R code and SVG maps for Assignment 3 on joining spatial data, comparing map projections, and visualizing changes in solar electricity share (2013–2023).

---

## Question 1: Joining Data to a World Map

- **Remaining countries (2023):** After filtering `owid_energy_solar.csv` to 2023, dropping missing `solar_share_elec` values, and removing blank or `OWID_` aggregate codes, **210** countries remain.
- **Join comparison (out of 177 map units):**
  - `ISO_A3`: **167** matched
  - `ISO_A3_EH`: **169** matched *(best key)*
  - `ADM0_A3`: **167** matched
- **Anti-joins using `ISO_A3_EH`:**
  - **Map units without data (excluding Antarctica) — 7:** Western Sahara, French Southern and Antarctic Lands, Lesotho, Ukraine, Northern Cyprus, Somaliland, and Kosovo.
  - **Data rows without a map unit:** **41**
  - **Why these mismatches happen:** The standard `ISO_A3` column misses **Norway** and **France** because Natural Earth puts `-99` for some countries with overseas territories or complex borders, whereas `ISO_A3_EH` fixes those codes. The 41 unmatched data rows are mostly small islands and microstates that are too small to be drawn on the 1:110m world map.
- **Focus country (Republic of the Congo / COG):** Its 2023 solar share of electricity is **0.187%**, and it matches cleanly to the `Republic of the Congo` polygon on the map.
- **Figure:** `figures/q1_solar_2023_equal_earth.svg`

---

## Question 2: Projections Change What a Map Says

- **Continent share of total area (excluding Antarctica):**

| Continent | Web Mercator (EPSG:3857) | Equal Earth (EPSG:8857) |
| :--- | :---: | :---: |
| Asia | 14.4% | 23.1% |
| Africa | 10.2% | 22.2% |
| North America | 34.6% | 18.1% |
| Europe | 31.1% | 17.1% |
| South America | 6.4% | 13.2% |
| Oceania | 3.3% | 6.3% |
| Seven seas (open ocean) | 0.0% | 0.0% |

- **Figure:** `figures/q2_projection_comparison.svg`
- **Which projection a choropleth should use:** A choropleth map should use an equal-area projection like **Equal Earth (EPSG:8857)** because we naturally judge importance by how big a region looks. In Web Mercator, high-latitude areas are heavily stretched: **Europe** takes up **31.1%** of the map area (instead of **17.1%**), while **Africa** shrinks to **10.2%** (instead of **22.2%**). That makes Europe look over three times larger than Africa, which distorts the global picture. Equal Earth keeps every continent proportional to its actual size.

---

## Question 3: Mapping Change (2013–2023)

- **Summary numbers (2023 minus 2013, in percentage points):**
  - **Countries on map with change data:** **169**
  - **Countries showing a decrease (< 0):** **1**
  - **Largest increase:** **Palestine** (+**40** pp, from 0% to 40%)
  - **Focus country (Republic of the Congo):** +**0.187** pp (from 0% to 0.187%)
- **Figure:** `figures/q3_solar_change_2013_2023.svg`
- **Why I used a diverging palette:** Since the change values cross zero—with **1** country going down and the rest staying flat or increasing—a diverging palette (`RdBu`) centered at zero works best. It uses two contrasting colors to clearly separate the decline from growth, while a sequential palette would blend that drop into the same light shade as zero and small increases.

---

## Bonus: Dorling Cartogram (2023)

- **Figure:** `figures/bonus_dorling_2023.svg`
- **What it shows that the Question 1 map hides:** A regular world map sizes countries by land area, so huge countries with fewer people (like Russia or Canada) stand out while densely populated nations look small. By sizing circles according to 2023 population, this Dorling cartogram brings the focus to where most people actually live—making populous countries like China and India stand out so we can better see solar adoption at a human scale.
