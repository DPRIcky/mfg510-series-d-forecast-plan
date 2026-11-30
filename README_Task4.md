# MFG 510 Group Project (Series D): what the problem is, and what Task 4 does

## 1. The problem in one paragraph

We are given 20 years of monthly demand for one product (Series D). We pretend it is the end of **June 2024**, forecast **July–December 2024** with three methods, and turn each forecast into a production plan for a factory. Then we "reveal" the real demand for those six months and see **how much money each plan actually made**. The question the professor wants answered:

> **Does the forecast with the lowest MAPE (the "most accurate" one) also give the plan that makes the most profit?**

Spoiler from the way the problem is built: **not necessarily**. Being off by 20 units in one direction can cost much more than being off by 20 units in the other direction, and MAPE treats both the same.

---

## 2. The factory (our numbers)

| Item | Value |
|---|---|
| Profit per unit sold | **$40** |
| Cost per unit left in inventory at the end of a month | **$5** per month |
| Capacity (Series D) | **680 units per month** at most |
| Starting inventory | 0 |
| Demand not filled in its month | **lost** (no backorders in the base case) |

Actual demand for the six hidden months (from the CSV):

| Month | Jul | Aug | Sep | Oct | Nov | Dec |
|---|---|---|---|---|---|---|
| Actual demand Aₜ | 669 | **716** | 582 | 605 | 647 | **709** |

**August and December are above capacity (680).** You cannot make 716 units in August. The only way to sell more in August is to make extra units in July and store them. This is the key to the whole project.

---

## 3. The four steps and who does what

| Step | What happens | Who |
|---|---|---|
| 1. Forecast | Two classical methods (e.g., exponential smoothing, regression) + the neural network from the starter notebook forecast Jul–Dec 2024 using **only** data up to June 2024. Compute MAD and MAPE for each. | Ainsley (classical), Neel (network + MAD/MAPE table) |
| 2. Plan | For each forecast, solve an LP: "if demand were exactly this forecast, how much should we produce each month?" → three plans X₁…X₆. Also solve it with the actual demand → the **best possible profit**. | Jeremy (MATLAB/CVX) |
| 3. Evaluate | Keep each plan's production fixed, play it against the **actual** demand month by month, and compute the real profit. | **Me (Task 4)** |
| 4. Improve | Try one change on one plan (backorders, plan for a bit more demand, or re-plan the last 3 months) and see whether it reduces the cost. | Jeremy + me |
| Open question | Same forecasts, different decision: a warehouse ordering with the EOQ formula. How much do the forecast errors cost there? | **Me** + Neel |

---

## 4. My part, step 3: evaluate

### 4.1 The month-by-month rule

For each month t, with the plan's production Xₜ fixed:

1. **Available** = inventory left from last month + Xₜ
2. **Sales** = the smaller of actual demand and available
3. **Lost sales** = actual demand − sales
4. **End inventory** = available − sales

**Profit of the plan** = 40 × (total sales) − 5 × (sum of the six end inventories)

### 4.2 Best possible profit and cost of the forecast error

- **Best possible profit**: the LP solved with the *actual* demand (as if we had known the future). For Series D this is **$155,920.00**: produce 680 in July (sell 669, store 11 for August), August still loses 25 units because even 680 + 11 < 716, store 29 units from November for December.
- **Cost of the forecast error** = best possible profit − profit of the plan. Always ≥ 0.
- The 25 units lost in August are **not** part of anyone's cost, because even the perfect plan loses them.

### 4.3 Why MAPE may not rank the plans by profit

- **Forecast too low** → we produce too little → **lost sales, $40 per unit**.
- **Forecast too high** → we produce too much → **inventory, $5 per unit per month** (and the extra units often get sold next month anyway).
- So under-forecasting costs about **8 times more** than over-forecasting. MAPE treats a 5% miss above and a 5% miss below as equal.
- Capacity adds a second effect: before August and December, a forecast that is a bit **high** makes the plan build stock in advance, which is exactly what the perfect plan does. A forecast that is "closer on average" but low in July misses that.
- Errors in a month where the plan is stuck at capacity anyway (680) may cost **nothing**, because the plan would produce 680 either way.

To answer the question properly on the slide, we have to say **in which month** each plan lost money, **why** (lost sales or inventory), and **how many dollars**. The notebook prints exactly this split (Cell 8).

---

## 5. My part, the open question: EOQ warehouse

Same forecasts, but now a warehouse with no capacity limit orders lots of Q units. Setup cost A = $400 per order, holding h = $5 per unit per month.

- D_f = average of the six forecasts; D_a = average of the six actual demands = **654.67**
- Lot size the warehouse uses: Q = √(2·A·D_f / h). Best lot size: Q\* = √(2·A·D_a / h) = **323.65**
- Monthly cost: C(Q) = h·Q/2 + A·D_a/Q. C(Q\*) = **$1,618.23 per month**
- Cost of the forecast error = 6 × (C(Q) − C(Q\*)), and as a percent of 6 × C(Q\*)

**Why the warehouse barely cares:** the EOQ cost curve is very flat near its minimum. The cost ratio is ½(Q/Q\* + Q\*/Q), and Q depends on the **square root** of demand. A 2% error in D_f changes Q by about 1% and the cost by about 0.005%, i.e., cents. Also, the warehouse only uses the **average** of the six months, so errors in individual months that cancel out cost it nothing, while the production plan pays for every month separately.

**Our own calculation (required):** the notebook computes how wrong D_f would have to be for the warehouse to lose the same *percent* as our production plan (it comes out to tens of percent), plus a "flat forecast" test: a forecast equal to the true average every month costs the warehouse $0 but costs the plan thousands.

---

## 6. What the notebook `Task4_Evaluate_EOQ.ipynb` does, cell by cell

| Cell | What it does |
|---|---|
| 1 | Settings: file names, capacity 680, $40, $5, EOQ numbers |
| 2 | Two functions: `evaluate_plan` (the month-by-month rule) and `solve_plan` (the step 2 LP in cvxpy) |
| 3 | **Self-test** with the 3-month example in the guide (must give $11,500 and $11,700) |
| 4 | Loads the actual demand of Jul–Dec 2024 |
| 5 | Loads the three forecasts from the teammates' files, computes MAD, MAPE, bias. **If the files are missing it uses placeholder forecasts and prints a warning.** |
| 6 | Builds the three plans with the LP (or reads Jeremy's `plans.csv` and checks it), and the best possible profit |
| 7 | Step 3: month-by-month table and profit for every plan, plus the LP check required by the guide |
| 8 | Answers the question: MAPE rank vs profit rank, and each plan's cost split by month into lost-sales $ and inventory $ |
| 9 | Figure for the slide: lost sales and end inventory by month |
| 10 | EOQ: Q, Q\*, C(Q), C(Q\*), the 6-month cost, and the ratio check |
| 11 | Side-by-side comparison: warehouse cost vs plan cost, in $ and % |
| 12 | Our own calculations for open question (d) |
| 13 | Step 4 helpers (off until the team chooses the change) |
| 14 | Saves all tables to `task4_outputs/` for the slides |

**Status (2026-11-30): the notebook runs on the real team data.** Inputs: `classical_forecasts.csv` (Regression + DES, extracted from Anshley's Excel), `Neel/network_forecast.csv`, `Jeremey/plans-2.csv` (Jeremy's MATLAB/CVX plans for all three forecasts; they match the notebook's LP to 0.0000 units). Placeholder outputs were deleted.

---

## 7. Files I need from the team

| File | From | Format |
|---|---|---|
| `neel/network_forecast.csv` | Neel | **Received.** Written by the starter notebook with Series D. MAD 26.60, MAPE 3.98%. |
| `ainsley/classical_forecasts.csv` (or in this folder) | Ainsley | Columns: `month`, then one column per method, named after the method (e.g., `month,TES,Regression`). 6 rows, Jul–Dec 2024, **not rounded**. |
| `plans.csv` (optional, for cross-check) | Jeremy | Columns: `month`, then `X_<method name>` with the same names as above (e.g., `X_TES,X_Regression,X_Network`), plus his best possible profit. |

---

## 8. Questions the professor may ask me (be ready)

- *Why is the best possible profit $155,920 and not 40 × 3,928?* Because 25 units in August cannot be made in time even with July's spare capacity, and the stored units (11 + 29) cost $5 each.
- *Why is a low forecast worse than a high one?* $40 lost per missing unit vs $5 per extra unit per month.
- *Why did the plan with the lowest MAPE (not) make the most money?* Point to the month and the dollars in Cell 8.
- *Why is the EOQ cost so small?* Flat cost curve + square root + only the average matters.
- *What would change if capacity were higher (e.g., 750)?* No month would be above capacity, no need to build stock ahead, the best plan would lose nothing, and the plans' costs would come mostly from under-forecasting in each month.
- *What if holding cost were $40 instead of $5?* Over-forecasting would become as expensive as under-forecasting, and MAPE would rank the plans better.
