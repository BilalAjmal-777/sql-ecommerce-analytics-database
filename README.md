# E-commerce Analytics Database - SQL Project

Hi, I am Bilal Ajmal, a Data Science graduate from UET Taxila. This is my
second portfolio project, a SQL analytics database for a Pakistani online
store. The Excel dashboard (project 1) answered the same kind of questions
from a spreadsheet. This project answers them from a proper relational
database, with 22 queries that use CTEs and window functions, so the logic
is readable and the numbers are reproducible from the raw tables.

## What this project does

It answers the questions a store owner actually asks:

- How much did we sell, and is it growing month to month?
- Which category and which products make the money?
- Who are the best customers, and who stopped buying?
- Which payment methods do customers actually use?
- Where does the profit come from, not just the revenue?

Every query is written against the raw tables. There are no hardcoded
totals anywhere. If the data changes, the answers change with it.

## The dataset

I generated the data myself with a Python script (`generate_data.py`,
seed 42, so anyone can reproduce it). It covers three years, January 2023
to December 2025.

- **Customers:** 250, from 8 cities (Karachi, Lahore, Islamabad,
  Rawalpindi, Faisalabad, Multan, Peshawar, Quetta).
- **Products:** 120 across 6 categories (Electronics, Fashion, Grocery,
  Home & Kitchen, Beauty, Sports).
- **Orders:** 3,076. **Order items:** 5,837. **Payments:** 2,824.
  **Reviews:** 753.
- **Payment methods:** Cash on Delivery, JazzCash, Easypaisa,
  Debit Card, Bank Transfer.
- **Order status:** Delivered, Cancelled, Returned, Processing.

I built seasonality into the data on purpose, the same way I did in the
Excel project. Sales rise in March and April for Ramadan and Eid, again in
June for Eid al-Adha, and in November for 11.11 and in December for winter
shopping. The business also grows year to year: 2025 sells more than 2024,
which sells more than 2023. The monthly trend query (Q1) shows this
clearly. Real data has a shape to it, and a flat dataset would teach
nothing about trend analysis.

### Revenue means delivered orders only

This is a decision, and I want it written down. Cancelled orders never
paid, and returned orders were refunded, so counting them as revenue would
be wrong. Every revenue query in `03_queries.sql` filters
`WHERE o.status = 'Delivered'`. The payments table agrees with this:
cancelled orders have no payment row, and returned orders are marked
Refunded. If you want gross order value instead, drop the filter and the
numbers change, which is exactly why the rule is stated here.

## Key numbers (delivered orders)

- **Total revenue:** PKR 99,372,800
- **Delivered orders:** 2,617
- **Average order value:** PKR 37,972
- **Date range:** 2023-01-01 to 2025-12-31
- **Top product by revenue:** Refrigerator

## How the database is organised

Seven tables, one fact and the rest dimensions and lookups:

- **orders** (fact): one row per order, with customer, date and status.
- **order_items** (fact): one row per product in an order. The unit price
  is frozen at order time, so a later price change does not rewrite
  history. This is the table every revenue query reads.
- **customers:** who bought, from which city, and when they signed up.
- **products:** what we sell, its category, selling price, cost price and
  stock. The cost price is what makes the profit query (Q22) possible.
- **categories:** the 6 product categories.
- **payments:** how each paid order was paid, and whether it was refunded.
- **product_reviews:** ratings left on delivered orders.

Relationships are enforced with foreign keys, and the indexes cover the
joins the queries use most (orders by customer and date, items by order
and product, payments by order, reviews by product).

## The 22 queries

`03_queries.sql` is grouped by the question, not by the technique, but the
techniques are the point of the project:

- **Window functions:** running totals (Q1), month-over-month growth with
  LAG (Q7), category rank per year with RANK (Q9), best product per
  category with ROW_NUMBER (Q10), RFM quartiles with NTILE (Q11),
  cumulative revenue share for the Pareto check (Q17).
- **CTEs:** every multi-step question is built as a CTE first (monthly
  totals, first orders, customer revenue) and then queried, so each step
  can be read and tested on its own.
- **Cohort retention (Q13):** customers grouped by their first-order
  month, then counted again 1, 2 and 3 months later. This is the hardest
  query in the file and the most useful one for the business.
- **RFM segmentation (Q11):** recency, frequency and monetary value in
  quartiles, labelled Champions, Loyal, At risk and Lost. The labels are
  simple rules on the quartile scores, and I say so in the query.

## How to run it

You need SQLite 3.25 or newer (for window functions). No server, no
setup.

```bash
sqlite3 ecommerce.db < 01_schema.sql
sqlite3 ecommerce.db < 02_seed_data.sql
sqlite3 ecommerce.db < 03_queries.sql
```

One practical note: loading `02_seed_data.sql` directly takes a few
minutes, because SQLite commits every INSERT separately. Wrapping it in
one transaction loads it in about a second:

```bash
(echo "BEGIN TRANSACTION;"; cat 02_seed_data.sql; echo "COMMIT;") \
  | sqlite3 ecommerce.db
```

To rebuild the seed data from scratch:

```bash
python3 generate_data.py
```

The script uses seed 42, so it writes the exact same `02_seed_data.sql`
every time. The SQL is standard SQL and the same files run on MySQL 8+
and PostgreSQL with almost no changes (dates are ISO text, money is REAL,
and the only SQLite-specific bit is `AUTOINCREMENT`, which this schema
does not use).

## Files in this folder

- `01_schema.sql` - the 7 tables, constraints and indexes.
- `02_seed_data.sql` - the generated data (12,866 INSERT statements).
- `03_queries.sql` - the 22 analysis queries.
- `generate_data.py` - the data generator, so the whole thing is
  reproducible.
- `ecommerce.db` - the built database, ready to query.
- `README.md` - this file.

## What I learned

- Window functions change how you think about a query. The running total
  and the month-over-month growth are one line each with OVER, and the
  same question without them is a self-join that is hard to read and easy
  to get wrong. Once I wrote Q1 and Q7, I stopped writing self-joins.
- CTEs are for humans, not for the database. The cohort query (Q13) is
  three CTEs: first order, activity, then the pivot. Each CTE is one idea,
  and I can run each one on its own to check it. A single nested query
  doing the same thing would be correct and unreadable.
- Revenue is a definition before it is a number. Deciding that revenue
  means delivered orders only, and writing it down, changed several query
  results. If that rule had stayed in my head, someone else running these
  queries would have counted refunds as sales.
- A few customers do most of the spending. The Pareto query (Q17) is the
  one I would show a store owner first: the top 20% of customers bring
  69.6% of the revenue, so keeping them matters more than finding new ones.
- Reviews are thin data. 753 reviews on 2,612 delivered orders means
  most buyers never rate anything, so the average rating by category (Q19)
  is a weak signal and I would not make a pricing decision on it alone.

## Limitations (honest ones)

- The data is generated, not real. The shapes (growth, seasonality, COD
  dominance) are realistic for Pakistan, but no real store's numbers look
  exactly like this.
- There is no delivery or discount data, so I cannot answer questions
  about delivery time or the effect of discounts. Those would need two
  more tables.
- The churn proxy (Q20) is a 90-day silence rule, not real churn. A
  customer who buys twice a year looks churned in a 90-day window.
- The RFM segments are quartile rules I chose, not a model. They are a
  starting point for targeting, not a prediction.

## What is next

- Project 3 in this portfolio is the Data Cleaning & ETL Pipeline: the
  same store, but with messy source data, staging tables, cleaning views
  and stored procedures.
- After that, the Power BI Executive Sales Dashboard, which will visualise
  these same numbers.
