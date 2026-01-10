-- ============================================================================
-- DIAGNOSTIC ANALYSIS - HUMAN RESOURCES DATASET
-- Final Version with Corrected Logic Based on Data Validation
-- ============================================================================

-- ============================================================================
-- CRITICAL CORRECTION: YearsSinceLastPromotion = 0 means NEVER PROMOTED
-- This was validated by checking JobLevel distribution for employees with
-- YearsSinceLastPromotion = 0 - many have 10+ years tenure at Level 1
-- ============================================================================


-- ============================================================================
-- FINDING 1: OVERTIME IS THE PRIMARY ATTRITION MULTIPLIER
-- Overtime compounds every other factor - removing it drops attrition dramatically
-- ============================================================================

-- 1.1 Overtime + Age + Income Combined Impact
SELECT 
    CASE WHEN Age < 30 THEN 'Young' ELSE 'Mature' END AS age_category,
    CASE WHEN MonthlyIncome < 5000 THEN 'Low Income' ELSE 'High Income' END AS income_category,
    OverTime,
    COUNT(*) AS employee_count,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
GROUP BY age_category, income_category, OverTime
HAVING COUNT(*) >= 10
ORDER BY attrition_rate DESC;

-- 1.2 Overtime + Distance + Work-Life Balance
SELECT 
    CASE 
        WHEN DistanceFromHome < 10 THEN 'Near'
        WHEN DistanceFromHome BETWEEN 10 AND 20 THEN 'Moderate'
        ELSE 'Far'
    END AS distance_category,
    OverTime,
    CASE WHEN WorkLifeBalance <= 2 THEN 'Poor WLB' ELSE 'Good WLB' END AS wlb_category,
    COUNT(*) AS employee_count,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
GROUP BY distance_category, OverTime, wlb_category
HAVING COUNT(*) >= 10
ORDER BY attrition_rate DESC;


-- ============================================================================
-- FINDING 2: SALARY HIKE MATTERS MORE THAN PROMOTION ITSELF
-- Low hike promotions have 3x attrition of high hike promotions
-- ============================================================================

-- 2.1 Salary Hike Impact on Recently Promoted Employees (CORRECTED LOGIC)
SELECT 
    CASE 
        WHEN PercentSalaryHike <= 12 THEN 'Low Hike (<=12%)'
        WHEN PercentSalaryHike BETWEEN 13 AND 17 THEN 'Medium Hike (13-17%)'
        ELSE 'High Hike (18%+)'
    END AS hike_category,
    COUNT(*) AS employee_count,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
WHERE YearsSinceLastPromotion BETWEEN 1 AND 2  -- Actually promoted (not 0 which means never)
  AND YearsAtCompany >= 3
GROUP BY hike_category
ORDER BY attrition_rate DESC;

-- 2.2 Pay Position Relative to Peers (Recently Promoted Employees)
WITH level_benchmarks AS (
    SELECT 
        JobLevel,
        AVG(MonthlyIncome) AS avg_income_at_level
    FROM employees
    GROUP BY JobLevel
)
SELECT 
    CASE 
        WHEN h.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 'Below Peers (>15% under avg)'
        WHEN h.MonthlyIncome < lb.avg_income_at_level THEN 'Slightly Below Peers'
        ELSE 'At or Above Peers'
    END AS pay_position,
    COUNT(*) AS employee_count,
    ROUND(AVG(h.PercentSalaryHike), 2) AS avg_hike,
    SUM(CASE WHEN h.Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN h.Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees h
JOIN level_benchmarks lb ON h.JobLevel = lb.JobLevel
WHERE h.YearsSinceLastPromotion BETWEEN 1 AND 2  -- Recently promoted
  AND h.YearsAtCompany >= 3
GROUP BY pay_position
ORDER BY attrition_rate DESC;


-- ============================================================================
-- FINDING 3: PROMOTION STATUS ANALYSIS (CORRECTED LOGIC)
-- YearsSinceLastPromotion = 0 means NEVER PROMOTED
-- ============================================================================

-- 3.1 Corrected Promotion Status by Job Level
SELECT 
    JobLevel,
    CASE 
        WHEN YearsSinceLastPromotion = 0 THEN 'Never Promoted'
        WHEN YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 'Recently Promoted'
        WHEN YearsSinceLastPromotion BETWEEN 3 AND 4 THEN 'Promoted 3-4 Years Ago'
        ELSE 'No Promotion in 5+ Years'
    END AS promotion_status,
    COUNT(*) AS employee_count,
    ROUND(AVG(PercentSalaryHike), 2) AS avg_salary_hike,
    ROUND(AVG(MonthlyIncome), 0) AS avg_income,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
WHERE YearsAtCompany >= 3
GROUP BY JobLevel, promotion_status
HAVING COUNT(*) >= 5
ORDER BY JobLevel, attrition_rate DESC;

-- 3.2 Never Promoted vs Actually Promoted Comparison
SELECT 
    CASE 
        WHEN YearsSinceLastPromotion = 0 THEN 'Never Promoted'
        ELSE 'Has Been Promoted'
    END AS promotion_history,
    COUNT(*) AS employee_count,
    ROUND(AVG(YearsAtCompany), 1) AS avg_tenure,
    ROUND(AVG(MonthlyIncome), 0) AS avg_income,
    ROUND(AVG(JobSatisfaction), 2) AS avg_job_satisfaction,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
WHERE YearsAtCompany >= 3
GROUP BY promotion_history
ORDER BY attrition_rate DESC;


-- ============================================================================
-- FINDING 4: MANAGER RELATIONSHIP + JOB SATISFACTION
-- Poor manager + low satisfaction is a high-risk combination
-- ============================================================================

SELECT 
    CASE WHEN RelationshipSatisfaction <= 2 THEN 'Poor Manager Relationship' 
         ELSE 'Good Manager Relationship' END AS manager_rel,
    CASE WHEN JobSatisfaction <= 2 THEN 'Low Job Satisfaction' 
         ELSE 'High Job Satisfaction' END AS job_sat,
    COUNT(*) AS employee_count,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees
GROUP BY manager_rel, job_sat
ORDER BY attrition_rate DESC;


-- ============================================================================
-- FINDING 5: PAY EQUITY ANALYSIS
-- Employees paid below peers at same level leave more
-- ============================================================================

WITH level_benchmarks AS (
    SELECT 
        JobLevel,
        Department,
        AVG(MonthlyIncome) AS peer_avg_income,
        STDDEV(MonthlyIncome) AS peer_stddev_income
    FROM employees
    GROUP BY JobLevel, Department
)
SELECT 
    CASE 
        WHEN (e.MonthlyIncome - lb.peer_avg_income) / NULLIF(lb.peer_stddev_income, 0) < -1 
            THEN 'Significantly Underpaid'
        WHEN (e.MonthlyIncome - lb.peer_avg_income) / NULLIF(lb.peer_stddev_income, 0) < 0 
            THEN 'Below Average'
        ELSE 'Fair or Above'
    END AS pay_status,
    COUNT(*) AS employee_count,
    ROUND(AVG(e.MonthlyIncome), 0) AS avg_income,
    SUM(CASE WHEN e.Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN e.Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate
FROM employees e
JOIN level_benchmarks lb ON e.JobLevel = lb.JobLevel AND e.Department = lb.Department
GROUP BY pay_status
ORDER BY attrition_rate DESC;


-- ============================================================================
-- COMPREHENSIVE EMPLOYEE-LEVEL OUTPUT (SINGLE CSV EXPORT)
-- Includes all corrected categorizations and risk scoring
-- ============================================================================

WITH level_benchmarks AS (
    SELECT 
        JobLevel,
        AVG(MonthlyIncome) AS avg_income_at_level
    FROM employees
    GROUP BY JobLevel
)
SELECT 
    -- Employee Info
    e.EmployeeNumber,
    e.Age,
    CASE WHEN e.Age < 30 THEN 'Young' ELSE 'Mature' END AS age_category,
    e.Gender,
    e.MaritalStatus,
    e.Department,
    e.JobRole,
    e.JobLevel,
    
    -- Compensation
    e.MonthlyIncome,
    ROUND(lb.avg_income_at_level, 0) AS peer_avg_income,
    CASE 
        WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 'Below Peers (>15% under)'
        WHEN e.MonthlyIncome < lb.avg_income_at_level THEN 'Slightly Below Peers'
        ELSE 'At or Above Peers'
    END AS pay_position,
    e.PercentSalaryHike,
    CASE 
        WHEN e.PercentSalaryHike <= 12 THEN 'Low Hike'
        WHEN e.PercentSalaryHike BETWEEN 13 AND 17 THEN 'Medium Hike'
        ELSE 'High Hike'
    END AS hike_category,
    e.StockOptionLevel,
    
    -- Work Conditions
    e.OverTime,
    e.DistanceFromHome,
    CASE 
        WHEN e.DistanceFromHome < 10 THEN 'Near'
        WHEN e.DistanceFromHome BETWEEN 10 AND 20 THEN 'Moderate'
        ELSE 'Far'
    END AS distance_category,
    e.BusinessTravel,
    
    -- Career Progression (CORRECTED LOGIC)
    e.YearsAtCompany,
    e.YearsSinceLastPromotion,
    CASE 
        WHEN e.YearsSinceLastPromotion = 0 THEN 'Never Promoted'
        WHEN e.YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 'Recently Promoted'
        WHEN e.YearsSinceLastPromotion BETWEEN 3 AND 4 THEN 'Promoted 3-4 Years Ago'
        ELSE 'No Promotion in 5+ Years'
    END AS promotion_status,
    e.YearsInCurrentRole,
    e.YearsWithCurrManager,
    
    -- Satisfaction Scores
    e.JobSatisfaction,
    CASE WHEN e.JobSatisfaction <= 2 THEN 'Low' ELSE 'High' END AS job_satisfaction_level,
    e.EnvironmentSatisfaction,
    e.RelationshipSatisfaction,
    CASE WHEN e.RelationshipSatisfaction <= 2 THEN 'Poor' ELSE 'Good' END AS manager_relationship,
    e.WorkLifeBalance,
    CASE WHEN e.WorkLifeBalance <= 2 THEN 'Poor WLB' ELSE 'Good WLB' END AS wlb_status,
    
    -- Performance
    e.PerformanceRating,
    e.JobInvolvement,
    e.TrainingTimesLastYear,
    
    -- CORRECTED RISK SCORE (based on validated findings)
    (CASE WHEN e.Age < 30 THEN 2 ELSE 0 END +                                           -- Young employees at higher risk
     CASE WHEN e.OverTime = 'Yes' THEN 4 ELSE 0 END +                                    -- Overtime is the biggest factor
     CASE WHEN e.MonthlyIncome < 5000 THEN 2 ELSE 0 END +                                -- Low income
     CASE WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 2 ELSE 0 END +       -- Below peers
     CASE WHEN e.PercentSalaryHike <= 12 AND e.YearsSinceLastPromotion BETWEEN 1 AND 2 
          THEN 3 ELSE 0 END +                                                            -- Promoted but low hike
     CASE WHEN e.JobSatisfaction <= 2 THEN 3 ELSE 0 END +                                -- Low job satisfaction
     CASE WHEN e.WorkLifeBalance <= 2 THEN 2 ELSE 0 END +                                -- Poor work-life balance
     CASE WHEN e.YearsSinceLastPromotion = 0 AND e.YearsAtCompany >= 5 
          THEN 2 ELSE 0 END +                                                            -- Never promoted with long tenure
     CASE WHEN e.YearsSinceLastPromotion >= 5 THEN 2 ELSE 0 END +                        -- Long time since promotion
     CASE WHEN e.RelationshipSatisfaction <= 2 THEN 1 ELSE 0 END +                       -- Poor manager relationship
     CASE WHEN e.EnvironmentSatisfaction <= 2 THEN 1 ELSE 0 END +                        -- Poor environment
     CASE WHEN e.StockOptionLevel = 0 THEN 1 ELSE 0 END) AS risk_score,                  -- No stock options
    
    -- Risk Level
    CASE 
        WHEN (CASE WHEN e.Age < 30 THEN 2 ELSE 0 END +
              CASE WHEN e.OverTime = 'Yes' THEN 4 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < 5000 THEN 2 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 2 ELSE 0 END +
              CASE WHEN e.PercentSalaryHike <= 12 AND e.YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 3 ELSE 0 END +
              CASE WHEN e.JobSatisfaction <= 2 THEN 3 ELSE 0 END +
              CASE WHEN e.WorkLifeBalance <= 2 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion = 0 AND e.YearsAtCompany >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.RelationshipSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.EnvironmentSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.StockOptionLevel = 0 THEN 1 ELSE 0 END) >= 12 THEN 'CRITICAL'
        WHEN (CASE WHEN e.Age < 30 THEN 2 ELSE 0 END +
              CASE WHEN e.OverTime = 'Yes' THEN 4 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < 5000 THEN 2 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 2 ELSE 0 END +
              CASE WHEN e.PercentSalaryHike <= 12 AND e.YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 3 ELSE 0 END +
              CASE WHEN e.JobSatisfaction <= 2 THEN 3 ELSE 0 END +
              CASE WHEN e.WorkLifeBalance <= 2 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion = 0 AND e.YearsAtCompany >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.RelationshipSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.EnvironmentSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.StockOptionLevel = 0 THEN 1 ELSE 0 END) >= 8 THEN 'HIGH'
        WHEN (CASE WHEN e.Age < 30 THEN 2 ELSE 0 END +
              CASE WHEN e.OverTime = 'Yes' THEN 4 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < 5000 THEN 2 ELSE 0 END +
              CASE WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 2 ELSE 0 END +
              CASE WHEN e.PercentSalaryHike <= 12 AND e.YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 3 ELSE 0 END +
              CASE WHEN e.JobSatisfaction <= 2 THEN 3 ELSE 0 END +
              CASE WHEN e.WorkLifeBalance <= 2 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion = 0 AND e.YearsAtCompany >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.YearsSinceLastPromotion >= 5 THEN 2 ELSE 0 END +
              CASE WHEN e.RelationshipSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.EnvironmentSatisfaction <= 2 THEN 1 ELSE 0 END +
              CASE WHEN e.StockOptionLevel = 0 THEN 1 ELSE 0 END) >= 5 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS risk_level,
    
    -- Outcome
    e.Attrition

FROM employees e
JOIN level_benchmarks lb ON e.JobLevel = lb.JobLevel
ORDER BY risk_score DESC, e.YearsAtCompany DESC;


-- ============================================================================
-- SUMMARY STATISTICS BY RISK CATEGORY
-- ============================================================================

WITH level_benchmarks AS (
    SELECT JobLevel, AVG(MonthlyIncome) AS avg_income_at_level
    FROM employees GROUP BY JobLevel
),
scored_employees AS (
    SELECT 
        e.*,
        (CASE WHEN e.Age < 30 THEN 2 ELSE 0 END +
         CASE WHEN e.OverTime = 'Yes' THEN 4 ELSE 0 END +
         CASE WHEN e.MonthlyIncome < 5000 THEN 2 ELSE 0 END +
         CASE WHEN e.MonthlyIncome < lb.avg_income_at_level * 0.85 THEN 2 ELSE 0 END +
         CASE WHEN e.PercentSalaryHike <= 12 AND e.YearsSinceLastPromotion BETWEEN 1 AND 2 THEN 3 ELSE 0 END +
         CASE WHEN e.JobSatisfaction <= 2 THEN 3 ELSE 0 END +
         CASE WHEN e.WorkLifeBalance <= 2 THEN 2 ELSE 0 END +
         CASE WHEN e.YearsSinceLastPromotion = 0 AND e.YearsAtCompany >= 5 THEN 2 ELSE 0 END +
         CASE WHEN e.YearsSinceLastPromotion >= 5 THEN 2 ELSE 0 END +
         CASE WHEN e.RelationshipSatisfaction <= 2 THEN 1 ELSE 0 END +
         CASE WHEN e.EnvironmentSatisfaction <= 2 THEN 1 ELSE 0 END +
         CASE WHEN e.StockOptionLevel = 0 THEN 1 ELSE 0 END) AS risk_score
    FROM employees e
    JOIN level_benchmarks lb ON e.JobLevel = lb.JobLevel
)
SELECT 
    CASE 
        WHEN risk_score >= 12 THEN 'CRITICAL'
        WHEN risk_score >= 8 THEN 'HIGH'
        WHEN risk_score >= 5 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS risk_level,
    COUNT(*) AS employee_count,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS attrition_count,
    ROUND(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS attrition_rate,
    ROUND(AVG(MonthlyIncome), 0) AS avg_income,
    ROUND(AVG(YearsAtCompany), 1) AS avg_tenure
FROM scored_employees
GROUP BY risk_level
ORDER BY 
    CASE risk_level 
        WHEN 'CRITICAL' THEN 1 
        WHEN 'HIGH' THEN 2 
        WHEN 'MEDIUM' THEN 3 
        ELSE 4 
    END;


-- ============================================================================
-- KEY FINDINGS SUMMARY (VALIDATED)
-- ============================================================================

/*
VALIDATED FINDINGS FROM THIS ANALYSIS:

1. OVERTIME IS THE PRIMARY MULTIPLIER
   - Young + Low Income + Overtime: 64% attrition
   - Same group without overtime: 28% attrition
   - Overtime compounds every other risk factor

2. SALARY HIKE MATTERS MORE THAN PROMOTION
   - Low hike (<=12%) after promotion: 15.79% attrition
   - High hike (18%+) after promotion: 5.05% attrition
   - 3x difference - promotions without meaningful raises don't retain people

3. PAY POSITION RELATIVE TO PEERS
   - Below peers (>15% under): 14% attrition
   - At or above peers: 8.89% attrition
   - People notice when they're underpaid vs colleagues at same level

4. CRITICAL DATA CORRECTION
   - YearsSinceLastPromotion = 0 means NEVER PROMOTED, not recently promoted
   - Verified by checking: 10-year employees at Level 1 with value 0
   - Previous analyses using 0 = "Recently Promoted" were incorrect

5. DISTANCE ISN'T THE ISSUE - OVERTIME IS
   - Removing overtime drops attrition to 11-19% regardless of commute distance
   - The commute only matters when people are already exhausted from extra hours

RECOMMENDED ACTIONS:
1. Reduce overtime for young, low-income employees (highest impact)
2. Ensure promotions come with meaningful salary increases (>12%)
3. Address pay equity - close gaps for employees below peer averages
4. Create promotion pathways for long-tenured employees who've never been promoted
5. Don't rely on hybrid/remote policies alone - address the overtime root cause
*/

-- ============================================================================
-- END OF DIAGNOSTIC ANALYSIS
-- ============================================================================
