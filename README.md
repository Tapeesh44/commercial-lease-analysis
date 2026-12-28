# # Commercial Building Leased to Adidas: Lease & Investment Analysis (MySQL)
## Power BI Dashboard

![Dashboard](Dashboard.png)

Built in Power BI Desktop from the MySQL output (monthly schedule, cost lines, contractor bids).
DAX measures: net cash flow, cumulative net cash, payback month and year-1 DSCR.

| Metric | Result |
|---|---|
| Total project cost | ₹1.30 crore |
| Debt service coverage, year 1 | 3.14x (rising to 4.86x) |
| Owner's own money paid back | Month 34 |
| Contractor saving vs. most expensive bid | ₹19 lakh |

The `.pbix` file is in this repo. Open it in Power BI Desktop (free) to explore the visuals.
**Author:** Tapeesh Kumar · **Tools:** MySQL 8 (CTEs, recursive CTEs, window functions) · **Currency:** INR

## The project
A 3-level commercial building (basement + two upper floors) was built in 2023–24 on an owned 2,000 sq ft plot in Ayodhya, Uttar Pradesh. The two upper floors (3,200 sq ft) are leased for 10 years to Adidas, which paid for its own interior fit-out. The basement is used by the owner's family business.

I handled the cost analysis, material sourcing comparison, contractor comparison, and the loan-payback analysis. This repository rebuilds that analysis as a SQL database.

**Question:** What did the building cost, what does the lease earn after property tax and loan payments, and how quickly does it pay back?

## Key findings
| Measure | Result |
|---|---|
| Total project cost (land excluded) | ₹1,30,40,640 |
| Loan / owner money | ₹70,00,000 / ₹60,40,640 |
| Materials saved by comparing suppliers | ₹2,29,920 (5.5%) |
| Chosen contractor vs next-cheapest like-for-like bid | ₹73,600 lower, with full scope |
| Starting rent vs local market | ₹87.50 vs ₹72 per sq ft/month (+21.5%) |
| Debt service coverage (rent − property tax ÷ EMI) | 3.14× in year 1, rising to 4.86× |
| Cumulative rent covers the loan amount | Month 25 |
| Net cash flow repays the owner's own money | Month 34 |
| Return on cost, leased floors (year 1) | 42.4% (2.4-year simple payback) |
| Return on cost, whole building (year 1) | 27.5% (3.6-year simple payback) |

**The lease trade-off.** In a city with heavy new commercial supply, the owner accepted a 15% rent increase every 3 years rather than 5% a year. That gives up about ₹21.5 lakh over 10 years, but it secured an above-market starting rent, a 10-year national tenant and no fit-out cost to the owner, which sharply cuts vacancy risk.

## Database
| Table | Contents |
|---|---|
| `assumptions` | Model inputs (build rates, cost shares, allocation) |
| `building_levels` | Area, build rate and use of each level |
| `cost_items` | Project cost by category |
| `materials` | Quantities, first quotes vs negotiated rates |
| `contractor_bids` | Four bids, adjusted to like-for-like scope |
| `lease`, `loan`, `property_tax`, `market_comps` | Lease terms, loan terms, tax, local rents |
| `monthly_schedule` | 120 months of rent, tax and loan amortization (generated with a recursive CTE) |

## Analysis queries
1. Project cost by category (share and per sq ft)
2. Cost allocation between leased floors and basement
3. Material sourcing savings
4. Contractor comparison (RANK on like-for-like cost)
5. Rent under the actual clause vs a 5%-a-year alternative
6. Annual cash flow and DSCR
7. Payback milestones (running totals with window functions)
8. Return on cost and simple payback
9. Achieved rent vs market

## Data notes
- Costs are 2023 **planning estimates** from my cost model; final actuals were not recorded.
- Contractor bids are illustrative of the comparison method.
- Lease and loan start dates are assumed as January 2024.
- Cost allocation to the leased floors (58.8%) follows actual build cost; it is conservative because most finishing went to the basement.
- Returns are before loan interest and income tax. The security deposit (₹16.8 lakh) is refundable and is not counted as income.

## Run it
```sql
SOURCE commercial_lease_analysis.sql;
```
