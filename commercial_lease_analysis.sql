/* =====================================================================
   COMMERCIAL BUILDING & RETAIL LEASE - INVESTMENT ANALYSIS (SQL)
   Author: Tapeesh Kumar
   Location: Ayodhya, Uttar Pradesh, India | Currency: INR
   ---------------------------------------------------------------------
   Project: A 3-level building (basement + floors 1-2) built 2023-24 on a
   2,000 sq ft owned plot. Floors 1-2 are leased for 10 years to Adidas,
   which funded its own interior fit-out. The basement
   is used by the owner's family business.

   Question: What did the building cost, what does the lease earn after
   property tax and loan payments, and how quickly does it pay back?

   DATA NOTE: All cost figures are 2023 planning estimates from my cost
   model (no final actuals). Contractor quotes are illustrative. Lease
   start date and loan start date are assumed as January 2024.
   Written for MySQL 8.0+ (also runs on MariaDB 10.5+).
   ===================================================================== */

DROP DATABASE IF EXISTS commercial_lease;
CREATE DATABASE commercial_lease;
USE commercial_lease;

/* ---------------------------------------------------------------------
   1. TABLES
   --------------------------------------------------------------------- */

CREATE TABLE assumptions (
    param   VARCHAR(60) PRIMARY KEY,
    value   DECIMAL(14,4) NOT NULL,
    unit    VARCHAR(30),
    source  VARCHAR(20) DEFAULT 'Estimate'
);

CREATE TABLE building_levels (
    level_name      VARCHAR(20) PRIMARY KEY,
    built_up_sqft   INT NOT NULL,
    build_rate      DECIMAL(10,2) NOT NULL,     -- INR per sq ft
    use_type        VARCHAR(30) NOT NULL
);

CREATE TABLE cost_items (
    item_id     INT AUTO_INCREMENT PRIMARY KEY,
    cost_group  VARCHAR(30) NOT NULL,           -- Building contract / Soft costs
    category    VARCHAR(60) NOT NULL,
    amount      DECIMAL(14,2) NOT NULL,
    note        VARCHAR(120)
);

CREATE TABLE materials (
    material          VARCHAR(30) PRIMARY KEY,
    unit              VARCHAR(15),
    per_sqft_basement DECIMAL(8,2),
    per_sqft_upper    DECIMAL(8,2),
    quantity          INT NOT NULL,
    first_quote_rate  DECIMAL(10,2) NOT NULL,   -- UP average
    chosen_rate       DECIMAL(10,2) NOT NULL    -- negotiated, Faizabad supplier
);

CREATE TABLE contractor_bids (
    contractor      VARCHAR(20) PRIMARY KEY,
    rate_per_sqft   DECIMAL(10,2),
    quote           DECIMAL(14,2) NOT NULL,
    like_for_like   DECIMAL(14,2) NOT NULL,     -- adjusted to the same full scope
    scope_note      VARCHAR(120),
    chosen          BOOLEAN DEFAULT FALSE
);

CREATE TABLE lease (
    lease_id        INT PRIMARY KEY,
    tenant          VARCHAR(50),
    floors          VARCHAR(30),
    leased_sqft     INT,
    start_date      DATE,
    term_months     INT,
    start_rent      DECIMAL(14,2),              -- per month
    step_pct        DECIMAL(6,4),               -- 0.15 = 15%
    step_every_months INT,
    deposit_months  INT,
    fitout_paid_by  VARCHAR(20)
);

CREATE TABLE loan (
    loan_id      INT PRIMARY KEY,
    principal    DECIMAL(14,2),
    annual_rate  DECIMAL(6,4),
    term_months  INT,
    start_date   DATE
);

CREATE TABLE property_tax (
    applies_to     VARCHAR(30) PRIMARY KEY,
    annual_tax     DECIMAL(14,2),
    note           VARCHAR(120)
);

CREATE TABLE market_comps (
    comp_id          INT PRIMARY KEY,
    description      VARCHAR(80),
    rent_per_sqft    DECIMAL(10,2)              -- per month
);

/* ---------------------------------------------------------------------
   2. DATA
   --------------------------------------------------------------------- */

INSERT INTO assumptions (param, value, unit) VALUES
('plot_area',                2000,     'sq ft'),
('ground_coverage',          0.80,     'share'),
('upper_build_rate',         2160,     'INR per sq ft'),
('basement_premium',         0.40,     'share'),
('adidas_cost_share',        0.5882,   'share of cost'),   -- split by build cost
('basement_rent_saved',      20,       'INR per sq ft/month'),
('labour_share',             0.25,     'share of contract'),
('electrical_share',         0.07,     'share of contract'),
('plumbing_fire_share',      0.05,     'share of contract'),
('contractor_margin',        0.08,     'share of contract'),
('contingency',              0.05,     'share of contract'),
('gst_on_contract_if_extra', 0.18,     'share of contract');

INSERT INTO building_levels VALUES
('Basement', 1600, 3024, 'Family business'),
('Floor 1',  1600, 2160, 'Leased - Adidas'),
('Floor 2',  1600, 2160, 'Leased - Adidas');

INSERT INTO cost_items (cost_group, category, amount, note) VALUES
('Building contract', 'Cement, steel, bricks, sand, aggregate', 3925600, 'Materials only'),
('Building contract', 'Other foundation and structure',         950000,  'Digging, dewatering, waterproofing, shoring'),
('Building contract', 'Electrical',                             822528,  'Materials'),
('Building contract', 'Plumbing, drainage, fire',               587520,  'Materials'),
('Building contract', 'Finishing',                              1587120, 'Mostly basement; stairs and common areas'),
('Building contract', 'Labour, all trades',                     2937600, NULL),
('Building contract', 'Contractor margin',                      940032,  NULL),
('Soft costs',        'Permits and labour cess',                232704,  NULL),
('Soft costs',        'Design, soil test, supervision',         470016,  NULL),
('Soft costs',        'Contingency',                            587520,  NULL);

INSERT INTO materials VALUES
('Cement',    '50 kg bag', 0.75, 0.45,  2640, 345.00, 330.00),
('TMT steel', 'kg',        8.00, 4.00, 25600,  58.60,  55.35),
('Bricks',    'piece',     4.00,12.00, 44800,  12.00,  11.00),
('River sand','cu ft',     2.50, 2.00, 10400,  79.50,  76.00),
('Aggregate', 'cu ft',     2.60, 1.40,  8640,  44.00,  41.00);

INSERT INTO contractor_bids VALUES
('Contractor A', 2250, 10800000, 11824000, 'Excludes basement digging, shoring, waterproofing (+640/sq ft)', FALSE),
('Contractor B', 2448, 11750400, 11750400, 'Full scope',                                                 TRUE),
('Contractor C', 2600, 12480000, 12480000, 'Full scope',                                                 FALSE),
('Contractor D', 2850, 13680000, 13680000, 'Full scope, premium finishes',                               FALSE);

INSERT INTO lease VALUES
(1, 'Adidas', 'Floors 1-2', 3200, '2024-01-01', 120,
 280000, 0.15, 36, 6, 'Tenant');

INSERT INTO loan VALUES
(1, 7000000, 0.08, 120, '2024-01-01');

INSERT INTO property_tax VALUES
('Leased floors', 105408, 'ARV = 3,200 sq ft x 3 x 3 (commercial) x 12; tax 30.5%'),
('Basement',       52704, 'ARV = 1,600 sq ft x 3 x 3 x 12; tax 30.5%');

INSERT INTO market_comps VALUES
(1, 'Local commercial listings, Ayodhya (average)', 72.00);

/* ---------------------------------------------------------------------
   3. MONTHLY SCHEDULE (rent + loan amortization), built with a
      recursive CTE: 120 months of rent, property tax, EMI split
   --------------------------------------------------------------------- */

CREATE TABLE monthly_schedule (
    month_no        INT PRIMARY KEY,
    period_start    DATE,
    lease_year      INT,
    rent            DECIMAL(14,2),
    property_tax    DECIMAL(14,2),      -- whole building, paid by owner
    emi             DECIMAL(14,2),
    interest        DECIMAL(14,2),
    principal_paid  DECIMAL(14,2),
    closing_balance DECIMAL(14,2)
);

-- EMI = P * r * (1+r)^n / ((1+r)^n - 1)
SET @r   = (SELECT annual_rate / 12 FROM loan WHERE loan_id = 1);
SET @n   = (SELECT term_months    FROM loan WHERE loan_id = 1);
SET @P   = (SELECT principal      FROM loan WHERE loan_id = 1);
SET @emi = ROUND(@P * @r * POW(1 + @r, @n) / (POW(1 + @r, @n) - 1), 2);
SET @tax_month = (SELECT SUM(annual_tax) FROM property_tax) / 12;

INSERT INTO monthly_schedule
WITH RECURSIVE sched AS (
    SELECT 1 AS month_no,
           CAST(@P AS DECIMAL(14,2))                     AS opening,
           CAST(ROUND(@P * @r, 2) AS DECIMAL(14,2))      AS interest
    UNION ALL
    SELECT month_no + 1,
           CAST(opening - (@emi - interest) AS DECIMAL(14,2)),
           CAST(ROUND((opening - (@emi - interest)) * @r, 2) AS DECIMAL(14,2))
    FROM sched
    WHERE month_no < @n
)
SELECT s.month_no,
       DATE_ADD(l.start_date, INTERVAL s.month_no - 1 MONTH),
       FLOOR((s.month_no - 1) / 12) + 1,
       ROUND(l.start_rent * POW(1 + l.step_pct, FLOOR((s.month_no - 1) / l.step_every_months)), 2),
       ROUND(@tax_month, 2),
       @emi,
       s.interest,
       @emi - s.interest,
       GREATEST(s.opening - (@emi - s.interest), 0)
FROM sched s
CROSS JOIN lease l
WHERE l.lease_id = 1;

/* =====================================================================
   4. ANALYSIS QUERIES
   ===================================================================== */

-- Q1. Total project cost by category: share of total and cost per sq ft
SELECT cost_group,
       category,
       amount,
       ROUND(100 * amount / SUM(amount) OVER (), 1)                       AS pct_of_total,
       ROUND(amount / (SELECT SUM(built_up_sqft) FROM building_levels), 0) AS per_sqft
FROM cost_items
ORDER BY cost_group, amount DESC;

-- Q2. Cost allocation: leased floors vs basement (split by build cost)
SELECT SUM(amount)                                                  AS total_project_cost,
       ROUND(SUM(amount) * (SELECT value FROM assumptions
                            WHERE param = 'adidas_cost_share'), 0)  AS leased_floors_cost,
       (SELECT principal FROM loan)                                 AS loan,
       SUM(amount) - (SELECT principal FROM loan)                   AS owner_money
FROM cost_items;

-- Q3. Material sourcing: savings from comparing suppliers
SELECT material,
       quantity,
       first_quote_rate,
       chosen_rate,
       ROUND(quantity * first_quote_rate, 0)                    AS cost_first_quote,
       ROUND(quantity * chosen_rate, 0)                         AS cost_chosen,
       ROUND(quantity * (first_quote_rate - chosen_rate), 0)    AS saving,
       ROUND(100 * (first_quote_rate - chosen_rate) / first_quote_rate, 1) AS saving_pct
FROM materials
UNION ALL
SELECT 'TOTAL', NULL, NULL, NULL,
       ROUND(SUM(quantity * first_quote_rate), 0),
       ROUND(SUM(quantity * chosen_rate), 0),
       ROUND(SUM(quantity * (first_quote_rate - chosen_rate)), 0),
       ROUND(100 * SUM(quantity * (first_quote_rate - chosen_rate))
                 / SUM(quantity * first_quote_rate), 1)
FROM materials;

-- Q4. Contractor comparison on a like-for-like (same full scope) basis
SELECT contractor,
       quote,
       like_for_like,
       RANK() OVER (ORDER BY like_for_like)                     AS rank_like_for_like,
       like_for_like - (SELECT like_for_like FROM contractor_bids WHERE chosen)
                                                                AS vs_chosen,
       scope_note,
       chosen
FROM contractor_bids
ORDER BY like_for_like;

-- Q5. Annual rent: actual clause (15% every 3 years) vs 5% a year
WITH yearly AS (
    SELECT lease_year, SUM(rent) AS rent_actual
    FROM monthly_schedule
    GROUP BY lease_year
)
SELECT lease_year,
       rent_actual,
       ROUND(l.start_rent * 12 * POW(1.05, lease_year - 1), 0)               AS rent_5pct_alt,
       ROUND(rent_actual - l.start_rent * 12 * POW(1.05, lease_year - 1), 0) AS difference,
       SUM(rent_actual) OVER (ORDER BY lease_year)                           AS cumulative_rent
FROM yearly CROSS JOIN lease l
ORDER BY lease_year;

-- Q6. Annual cash flow and debt service coverage ratio (DSCR)
SELECT lease_year,
       SUM(rent)                                         AS rent,
       SUM(property_tax)                                 AS property_tax,
       SUM(emi)                                          AS debt_service,
       SUM(interest)                                     AS interest,
       SUM(principal_paid)                               AS principal_repaid,
       SUM(rent - property_tax - emi)                    AS net_cash_flow,
       ROUND(SUM(rent - property_tax) / SUM(emi), 2)     AS dscr,
       ROUND(100 * SUM(rent - property_tax - emi) / SUM(rent), 1) AS pct_of_rent_kept,
       MIN(closing_balance)                              AS loan_balance_end
FROM monthly_schedule
GROUP BY lease_year
ORDER BY lease_year;

-- Q7. Milestones: when rent repays the loan amount, and when net cash
--     flow repays the owner's own money (security deposit excluded:
--     it is refundable, not income)
WITH running AS (
    SELECT month_no, period_start,
           SUM(rent)                            OVER (ORDER BY month_no) AS cum_rent,
           SUM(rent - property_tax - emi)       OVER (ORDER BY month_no) AS cum_net_cash
    FROM monthly_schedule
)
SELECT 'Cumulative rent covers loan amount' AS milestone,
       MIN(month_no) AS month_no, MIN(period_start) AS reached_on
FROM running WHERE cum_rent >= (SELECT principal FROM loan)
UNION ALL
SELECT 'Net cash flow repays owner money',
       MIN(month_no), MIN(period_start)
FROM running
WHERE cum_net_cash >= (SELECT SUM(amount) FROM cost_items) - (SELECT principal FROM loan);

-- Q8. Return on cost, year 1 (before interest and income tax)
WITH yr1 AS (SELECT SUM(rent) AS rent FROM monthly_schedule WHERE lease_year = 1),
     cost AS (SELECT SUM(amount) AS total FROM cost_items)
SELECT 'Leased floors' AS view_of,
       ROUND(c.total * a.value, 0)                                   AS cost_assigned,
       y.rent - t.annual_tax                                         AS income_after_tax,
       ROUND(100 * (y.rent - t.annual_tax) / (c.total * a.value), 1) AS return_on_cost_pct,
       ROUND((c.total * a.value) / (y.rent - t.annual_tax), 1)       AS simple_payback_years
FROM yr1 y, cost c,
     (SELECT value FROM assumptions WHERE param = 'adidas_cost_share') a,
     (SELECT annual_tax FROM property_tax WHERE applies_to = 'Leased floors') t
UNION ALL
SELECT 'Whole building (incl. basement rent saved)',
       c.total,
       y.rent - (SELECT SUM(annual_tax) FROM property_tax) + 1600 * s.value * 12,
       ROUND(100 * (y.rent - (SELECT SUM(annual_tax) FROM property_tax) + 1600 * s.value * 12) / c.total, 1),
       ROUND(c.total / (y.rent - (SELECT SUM(annual_tax) FROM property_tax) + 1600 * s.value * 12), 1)
FROM yr1 y, cost c,
     (SELECT value FROM assumptions WHERE param = 'basement_rent_saved') s;

-- Q9. Achieved rent vs local market
SELECT l.start_rent / l.leased_sqft                                AS achieved_rent_per_sqft,
       m.rent_per_sqft                                             AS market_rent_per_sqft,
       ROUND(100 * (l.start_rent / l.leased_sqft - m.rent_per_sqft)
                 / m.rent_per_sqft, 1)                             AS premium_over_market_pct,
       l.start_rent * l.deposit_months                             AS security_deposit
FROM lease l CROSS JOIN market_comps m;
