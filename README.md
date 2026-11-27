# RedFlag — The Fraud Files
> **"A Production-Grade Financial Fraud Detection Engine in Pure MySQL 8. No ML. No Python. No Excuses."**

---

## 📌 Executive Summary
**RedFlag** is an advanced SQL-driven transaction surveillance engine designed to mirror real-time fraud monitoring at leading Indian payment aggregators and fintechs (such as Razorpay, Cred, PhonePe, and Slice).

Analyzing **200,000 transactions** across a 6-month period (January–June 2024), this engine detects **12 distinct financial crime patterns** spanning bot automation, card testing sweeps, money laundering syndicates, merchant collusion rings, account takeovers, and geographic impossibilities.

---

## 🛡️ The 12 Fraud Detection Patterns

| Tier | Pattern | Core SQL Mechanics | Suspect Threshold | Expected Suspects |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 1** | **P1: Velocity Fraud** | `GROUP BY user_id, DATE(txn_time)`, `HAVING COUNT(*) >= 30` | 30+ txns in a single calendar day | **52 user-days** (~45–55) |
| **Tier 1** | **P2: Round-Amount Clustering** | `WHERE amount IN (...)`, `GROUP BY`, `HAVING COUNT(*) >= 15` | 15+ txns in exact round denominations | **Exactly 25 users** |
| **Tier 1** | **P3: Card Testing** | `WHERE amount < 10`, `GROUP BY user, date`, `HAVING >= 30` | 30+ micro-txns (< ₹10) in 24 hours | **Exactly 20 users** |
| **Tier 1** | **P4: Failed-Then-Succeeded** | Self-Join / Window on `status`, `amount`, `INTERVAL 2 MINUTE` | 20+ FAILED txns followed by SUCCESS in 2 min | **Exactly 25 users** |
| **Tier 1** | **P5: Odd-Hour Concentration** | `HOUR(txn_time) IN (2,3,4)`, conditional ratio in `HAVING` | 30+ total txns with $\ge$80% between 2 AM–5 AM | **Exactly 20 users** |
| **Tier 2** | **P6: Mule Accounts** | Correlated `EXISTS` subquery (`CREDIT` $\rightarrow$ `DEBIT` $\ge 70\%$) | 5+ rapid pass-through liquidations in 30 min | **Exactly 30 users** |
| **Tier 2** | **P7: Refund Abuse** | Conditional aggregation, `REFUND / TOTAL > 0.40` | 20+ txns with $>40\%$ refund chargeback rate | **25 users** (24–25) |
| **Tier 2** | **P8: Merchant Collusion** | Multi-step CTEs, `ROW_NUMBER() OVER (PARTITION BY)` | Top 5 users drive $>60\%$ of merchant GMV | **Exactly 15 merchants** (IDs 1–15) |
| **Tier 2** | **P9: Structuring (Smurfing)** | `WHERE amount = 9999.00`, `HAVING COUNT(*) >= 10` | 10+ txns at exactly ₹9,999 (sub-KYC limit) | **Exactly 20 users** |
| **Tier 2** | **P10: Dormant-Then-Active** | `LAG(txn_time) OVER()`, `TIMESTAMPDIFF(DAY, ...) >= 90` | 90+ days inactivity + 15+ rapid transactions | **26 users** (25–27) |
| **Tier 3** | **P11: Velocity Spike** | Multi-level CTEs, monthly aggregations, peak/avg ratio | Peak monthly count $\ge 20$ & peak/avg $\ge 5.0\times$ | **38 users** (35–45) |
| **Tier 3** | **P12: Geographic Impossibility** | `LAG(city)`, `LAG(txn_time)`, `TIMESTAMPDIFF(MINUTE) <= 60` | Consecutive txns in different cities $\le 60$ min | **Exactly 15 users** |

---

## 💻 Tech Stack & Architecture
* **Database Engine:** MySQL 8.0+
* **Analytical Techniques:**
  - Common Table Expressions (CTEs)
  - Window Functions (`LAG() OVER()`, `ROW_NUMBER() OVER()`)
  - Temporal Arithmetic (`TIMESTAMPDIFF`, `DATE_ADD`, `DATE_FORMAT`, `HOUR`)
  - Conditional Aggregation (`SUM(CASE WHEN ...)`, `HAVING`)
  - Correlated Subqueries & Self-Joins

---

## 🚀 How to Run the Submission
1. Open **MySQL Workbench** (or any MySQL 8 client).
2. Ensure the `redflag` database is imported:
   ```sql
   SELECT COUNT(*) FROM redflag.transactions; -- Returns ~200,000
   ```
3. Open `RedFlag_YOURNAME.sql`.
4. Replace `[YOURNAME]` with your actual name in the file header.
5. Execute each pattern sequentially or run the entire script.

---

## 👤 Author
- **Student Name:** [YOURNAME]
- **Batch:** Data Science Program October 2026 Batch
- **Project:** RedFlag — The Fraud Files (Minor Project 03)
