# HR Attrition Analysis Project

A data-driven investigation into employee turnover patterns using SQL diagnostic analysis. This project identifies the root causes of attrition and provides actionable recommendations for retention strategies.

## Project Overview

**Objective:** Understand WHY employees leave and identify high-risk groups for targeted intervention.

**Dataset:** 1,470 employee records with 35 attributes covering demographics, compensation, job satisfaction, and career progression.

**Key Question:** What combination of factors best predicts employee attrition?

---

## Key Findings

### 1. Overtime is the Primary Attrition Multiplier

Overtime doesn't just add to attrition risk. It multiplies everything else.

| Group | Attrition Rate |
|-------|---------------|
| Young + Low Income + Overtime | 64% |
| Young + Low Income + No Overtime | 28% |

Remove overtime from the equation, and attrition drops by more than half. This holds across all demographics and income levels.

### 2. Salary Hikes Matter More Than Promotions

Promotions without meaningful raises don't retain employees. They notice.

| Hike Category | Attrition Rate |
|--------------|----------------|
| Low Hike (≤12%) | 15.79% |
| Medium Hike (13-17%) | 12.73% |
| High Hike (18%+) | 5.05% |

A 3x difference between low and high hikes. The promotion itself isn't the retention lever. The compensation that comes with it is.

### 3. Pay Position Relative to Peers

Employees compare themselves to colleagues at the same level. Being underpaid relative to peers correlates strongly with leaving.

| Pay Position | Attrition Rate |
|-------------|----------------|
| Below Peers (>15% under) | 14.00% |
| Slightly Below Peers | 12.73% |
| At or Above Peers | 8.89% |

### 4. Critical Data Correction Discovered

During analysis, I discovered that `YearsSinceLastPromotion = 0` means **"Never Promoted"**, not "Recently Promoted" as commonly assumed.

**Evidence:** Employees with 10+ years tenure at Job Level 1 had `YearsSinceLastPromotion = 0`. They couldn't have been recently promoted. They were never promoted.

This correction invalidates many analyses that assumed the opposite interpretation.

### 5. Commute Distance is a Red Herring

Commute distance only matters when employees are already stretched thin. Remove overtime, and attrition drops to 11-19% regardless of distance.

The real issue isn't how far people travel. It's whether they have energy left when they get home.

---

## Data Cleaning Process

### Issues Identified

| Issue | Rows Affected | Severity |
|-------|--------------|----------|
| Missing MonthlyIncome | 3 rows (3, 8, 949) | High |
| Missing Department | 1 row (9) | Medium |
| Row 8 - Multiple Missing Fields | 1 row | High |
| Missing JobSatisfaction | 1 row (19) | Medium |
| Missing MonthlyRate | 2 rows (25, 105) | Medium |

### Cleaning Steps

1. **Missing Value Assessment**
   - Used `COUNTBLANK()` to identify gaps across all 35 columns
   - Row 8 had extensive missing data (7+ fields) and was removed
   
2. **MonthlyIncome Imputation**
   - Used median imputation grouped by Department and JobLevel
   - More robust than mean due to income distribution skewness

3. **Duplicate Check**
   - Verified EmployeeNumber uniqueness
   - No duplicates found

4. **Data Validation**
   - Confirmed logical consistency (YearsAtCompany ≥ YearsInCurrentRole)
   - Validated categorical values (Attrition: Yes/No only)
   - Checked numeric ranges (Age: 18-60, reasonable)

5. **Export**
   - Cleaned dataset saved as `Human_Resources - Cleaned.csv`

---

## Project Structure

```
├── Human_Resources.csv              # Original dataset
├── Human_Resources - Cleaned.csv    # Cleaned dataset for analysis
├── Diagnostic_Analysis_Final.sql    # Main analysis queries (corrected)
├── EDA_SQL_Queries.sql             # Exploratory data analysis
├── Data_Cleaning_Guide_Excel.md    # Step-by-step cleaning instructions
├── Data_Quality_Assessment_Summary.md
└── README.md                        # This file
```

---

## SQL Queries Overview

### Diagnostic Analysis (`Diagnostic_Analysis_Final.sql`)

| Query | Purpose |
|-------|---------|
| 1.1 | Overtime + Age + Income impact on attrition |
| 1.2 | Overtime + Distance + Work-Life Balance |
| 2.1 | Salary hike impact on recently promoted employees |
| 2.2 | Pay position relative to peers |
| 3.1 | Promotion status by job level (corrected logic) |
| 3.2 | Never promoted vs actually promoted comparison |
| 4 | Manager relationship + job satisfaction |
| 5 | Pay equity analysis using z-scores |
| Comprehensive | Employee-level export with risk scoring |

### Risk Scoring Model

Each employee receives a risk score (0-25 scale) based on validated factors:

| Factor | Points | Rationale |
|--------|--------|-----------|
| Overtime = Yes | 4 | Strongest predictor |
| Low Job Satisfaction (≤2) | 3 | High impact |
| Promoted with Low Hike | 3 | Title without pay = flight risk |
| Age < 30 | 2 | Higher mobility |
| Low Income (<5000) | 2 | Financial pressure |
| Below Peers (>15%) | 2 | Pay inequity |
| Poor Work-Life Balance | 2 | Burnout risk |
| Never Promoted + 5yr tenure | 2 | Career stagnation |
| 5+ years since promotion | 2 | Career stagnation |
| Poor Manager Relationship | 1 | Contributing factor |
| Poor Environment | 1 | Contributing factor |
| No Stock Options | 1 | Less vested interest |

**Risk Levels:**
- CRITICAL: Score ≥ 12
- HIGH: Score ≥ 8
- MEDIUM: Score ≥ 5
- LOW: Score < 5

---

## How to Run

### Prerequisites
- MySQL 8.0+ or compatible SQL database
- Dataset loaded into `employees` table

### Steps

1. **Load the cleaned dataset**
   ```sql
   -- Create table and import Human_Resources - Cleaned.csv
   ```

2. **Run diagnostic queries**
   ```sql
   -- Execute Diagnostic_Analysis_Final.sql
   ```

3. **Export for dashboard**
   - Run the comprehensive employee-level query
   - Export results to CSV
   - Import into your visualization tool

---

## Recommendations

Based on the analysis findings:

1. **Reduce overtime for young, low-income employees** - This single intervention targets the highest-risk group (64% attrition).

2. **Ensure promotions come with raises above 12%** - Title changes without meaningful compensation don't retain people.

3. **Address pay equity gaps** - Employees know when they're underpaid relative to peers. Close the gaps proactively.

4. **Create promotion pathways for long-tenured employees** - Never being promoted after 5+ years signals career dead-end.

5. **Don't rely on remote/hybrid policies alone** - If overtime stays, burnout follows people home.

---

## Tools Used

- **Data Cleaning:** Microsoft Excel
- **Analysis:** MySQL / SQL
- **Documentation:** Markdown

---

## Lessons Learned

1. **Question your assumptions.** The `YearsSinceLastPromotion = 0` interpretation was wrong in the original analysis. Always validate what field values actually mean.

2. **Look at the raw data.** The correction came from noticing that 10-year employees at Level 1 had values of 0. That didn't make sense for "recently promoted."

3. **Sample sizes matter.** Some high attrition rates came from groups with only 3-6 employees. Those percentages are noise.

4. **Correlation isn't causation, but patterns tell stories.** Overtime consistently appeared in high-attrition segments. That's a signal worth acting on.

---

## Author

Portfolio Project - HR Analytics / Employee Attrition Analysis

---

## License

This project uses the IBM HR Analytics Employee Attrition dataset, available under CC BY 4.0.
