# DataCo Supply Chain – Delivery & Profitability Analysis

## Executive summary
- **57.3% of deliveries are late because First and Second Class promise 1 and 2 days but take 2 and 4.** Promising realistic times would cut late deliveries to 34.1%, about 4,600 fewer late orders a year, at almost no cost.
- **Lateness costs nothing we can measure.** It is the same in every market, region and segment, and late orders bring the same profit and the same repeat orders as on-time ones. So an expensive delivery fix is not justified.
- **10 products bring almost 90% of the $3.81M profit**, about $1.2M a year. Only 2 of 118 products lose money overall.
- **Three patterns that look like findings come from how the dataset was made:** all suspected fraud is bank transfer because each order status belongs to one payment type, new customers "stop" because the data uses a fixed group of customers until October 2017, and the markets sell in turns (in 26 of 37 months only one market has orders).

## Business problem
More than half of DataCo's orders are delivered late. This project finds **where and why deliveries are delayed**, checks **where the business makes and loses money**, looks at **customers** and **suspected-fraud orders**, and gives **clear recommendations** to the business.

## Dataset
- **Source:** [DataCo Smart Supply Chain for Big Data Analysis (Kaggle)](https://www.kaggle.com/datasets/shashwatwork/dataco-smart-supply-chain-for-big-data-analysis)
- **File used:** `DataCoSupplyChainDataset.csv` (180,519 rows × 53 columns, Jan 2015 – Jan 2018). One row is one item in an order.
- The data files are not stored in this repository because of their size. To run the project, download them from Kaggle and place them in `data/raw/`.

## Tools
Python (Pandas, Matplotlib) → MySQL → Power BI → GitHub

## Project structure
```
DataCo-Supply-Chain-Analysis/
├── data/
│   ├── raw/                       # original Kaggle files (not uploaded to GitHub)
│   └── processed/                 # supply_chain_clean.csv (from 01) and the 3 Power BI files (from 03)
├── notebooks/
│   ├── 01_cleaning.ipynb          # raw data -> clean CSV (46 columns)
│   ├── 02_analysis.ipynb          # delivery, profit, customer and fraud analysis, charts, conclusions
│   └── 03_powerbi_data.ipynb      # clean CSV -> small, ready-to-load files for Power BI (star schema)
├── sql/
│   ├── 01_create_table.sql        # load the clean CSV, then split it into a star schema (fact + products + customers)
│   └── 02_business_questions.sql  # 19 business questions in SQL (incl. CTEs and window functions)
├── powerbi/
│   ├── DataCo.pbip                # open this in Power BI Desktop
│   ├── DataCo.SemanticModel/      # data model: tables, relationships, DAX measures
│   └── DataCo.Report/             # the 3 report pages and the colour theme
├── images/                        # charts used in this README
├── requirements.txt
└── README.md
```

## How to run
1. Clone this repository.
2. Install the libraries: `pip install -r requirements.txt`
3. Download the dataset from Kaggle into `data/raw/`.
4. Run `notebooks/01_cleaning.ipynb`, then `notebooks/02_analysis.ipynb`.
5. Optional: in MySQL, run `sql/01_create_table.sql` (change the file path in it first), then `sql/02_business_questions.sql`.
6. Power BI: run `notebooks/03_powerbi_data.ipynb`, open `powerbi/DataCo.pbip` in Power BI Desktop, set the `CsvPath` parameter (Home → Transform data ▾ → Edit parameters) to your `data/processed/powerbi_data.csv`, then click **Refresh**.

## Power BI dashboard
Three pages, built on the same rules as the notebooks and the SQL (only real orders; months with complete data for trends; all orders for fraud). Every headline number matches the analysis below.

| Page | What it shows |
|---|---|
| **Overview** | Sales, profit, margin, late %, orders; monthly sales; late % by shipping mode; top 10 products vs the rest |
| **Deliveries** | Late % today vs with realistic promises; promised vs actual days by shipping mode; late % by market and by month |
| **Customers & Fraud** | Customers, new customers per month, suspected fraud by payment type, margin by discount band |

Every page has the same **Market** and **Year** filters, synced: a choice on one page applies to all three.

![Dashboard - Overview](images/dashboard_overview.png)
![Dashboard - Deliveries](images/dashboard_deliveries.png)
![Dashboard - Customers and fraud](images/dashboard_customers.png)

**Data model (star schema):**

| Table | Type | One row per | Joined on |
|---|---|---|---|
| `SupplyChain` | fact | order item (180,519) | - |
| `Products` | dimension | product (118) | `product_id` |
| `Customers` | dimension | customer (20,652) | `customer_id` |
| `Calendar` | date dimension | day, Jan 2015 - Jan 2018 | `order_day` |

Power BI's automatic date tables are turned off, so all dates go through `Calendar`. 14 DAX measures, for example `Late % With New Promise`, which re-checks every item against the new 2- and 4-day promise.

**Fast refresh:** the extra columns (top 10 product group, each customer's first order month, discount band order) and the dimension tables are made in `notebooks/03_powerbi_data.ipynb` before loading, so Power BI only reads three CSV files.

## Data cleaning
- Kept 35 of the 53 columns and gave them short `snake_case` names. Dropped columns that copy another column (for example, `Benefit per order` = `Order Profit Per Order`), hidden columns (email and password are all `XXXXXXXXX`), empty columns (`Product Description`) and personal details.
- Removed extra spaces in names and replaced `EE. UU.` with `United States`.
- Added columns for the analysis: `delay_days`, year/month/quarter/weekday, `discount_band`, `is_loss`.
- **Cancelled and suspected-fraud orders** (7,754 items) were never shipped or paid. They are marked with `is_valid_order = 0`, left out of the delivery and profit analysis, and studied on their own.
- From October 2017 every order has **only one item** (before, about 3). Orders per month do not drop, but items and sales fall by more than half. Those months are marked with `is_complete_period = 0` and left out of the time trends.

> **Note on the data:** DataCo is a partly synthetic dataset. This explains why late rates and margins are so even across markets, regions, products and segments. The findings are about patterns in this dataset, not a real company.

## Key insights

### Deliveries
**57.3% of items are delivered late**, by 1.6 days on average. The cause is the **shipping-mode promise**, not the region:

| Shipping mode | Promised days | Actual days | Late |
|---|---|---|---|
| First Class | 1 | 2 | 100.0% |
| Second Class | 2 | 4 | 79.8% |
| Same Day | 0 | 0.5 | 47.9% |
| Standard Class | 4 | 4 | 39.8% |

![Late deliveries by shipping mode](images/late_by_shipping_mode.png)
![Promised vs actual days](images/promised_vs_actual_days.png)

- Every market is 57–58% late, every region 52–60%, and every customer segment about 57%.
- **But the markets do not sell at the same time.** In 26 of the 37 months only one market has orders (LATAM first, then Europe, Pacific Asia, USCA and Africa); all five overlap only from August 2016 to January 2017. So a market comparison is partly a comparison of time periods. The delivery conclusion still holds because the late rate is also flat over time, but market-by-year results should not be used.
- The late rate stayed between 55% and 59% every month from 2015 to 2017.
- If First Class promised 2 days and Second Class 4 days, **late deliveries would fall from 57.3% to 34.1%**, about 4,600 fewer late orders a year (both numbers use the same rule: late = took more days than promised).
- **Late deliveries do not make customers leave.** 33.0% of on-time orders and 32.9% of late orders are followed by another order within 90 days. Customers whose first order was late come back as often (95.3%) as those whose first order was on time (94.8%).

![Late deliveries by market](images/late_by_market.png)
![Late deliveries per month](images/late_by_month.png)

### Profit
- **$31.64M in sales and $3.81M in profit**, a 12.0% margin.
- 18.7% of items are sold at a loss ($3.71M), but this happens **evenly in every product**: about 16–20% of each product's items.
- **The losses look random.** The loss rate is 18–19% in every shipping mode, market, segment, payment type, quantity, weekday and discount band. The gun safe is always sold at one price but has 157 different profit ratios, and 6,017 items lost more than their own sale price. This points to how cost is recorded, not to a business decision.
- **Only 2 of 118 products lose money overall**: the SOLE E25 and E35 ellipticals, together about $1,100.
- **The business depends on 10 products.** They bring 90% of sales and 89.5% of profit. The Field & Stream gun safe alone made $0.73M profit.
- The margin is almost the same in every market (11.6%–12.4%). The weakest categories are small: Strength Training (0.5%) and Men's Clothing (4.9%).
- **Discounts do not lower the margin**: 11.9%–12.4% in every discount band. Profit per item is lower with big discounts only because the sale is smaller.
- Late deliveries do not lower profit: $21.62 per late item vs $22.58 per on-time item.
- Sales were flat at about $0.8–1.0M a month from 2015 to September 2017.

![Top 10 products by profit](images/top10_profit_products.png)
![Top 10 categories by profit](images/profit_by_category.png)
![Monthly sales](images/sales_by_month.png)
![Profit margin by discount](images/margin_by_discount.png)
![Profit ratio of every item](images/profit_ratio_histogram.png)

### Orders and customers
- 62,897 orders with 2.7 items each. Every order ships with one mode, so the late rate per order is the same 57.3% as per item.
- 12,296 customers placed 4.5 orders each on average, and only 5.3% bought once. Customers with 4+ orders bring 82% of sales.
- New customers fall from about 1,600 a month in early 2015 to 14 in September 2017, and 96% of 2017 sales came from returning customers.
- **But this is probably how the dataset was made, not the market.** Until September 2017 only 1–2% of orders come from new customers; from October 2017 it jumps to 96–100%. Customers 1 to about 12,400 buy all through 2015–2017, and every higher customer number first appears in October 2017. It looks like a fixed group of customers followed by a change in recording.

![New customers per month](images/new_customers_per_month.png)

### Suspected fraud
- 1,488 orders (4,062 items, $0.74M) are flagged as suspected fraud, all paid by bank transfer (8.1% of transfer items, 0% of other payments).
- **This is a rule of the dataset, not a fraud pattern.** Every order status belongs to exactly one payment type: CLOSED is always cash, COMPLETE and ON_HOLD always debit, and CANCELED, PENDING, PROCESSING and SUSPECTED_FRAUD always bank transfer. A cash or debit order cannot be flagged at all, so this should not be used to set payment checks.

![Suspected fraud by payment type](images/fraud_by_payment.png)

## Recommendations
1. **Promise what the shipping modes really deliver: 2 days for First Class, 4 for Second Class.** Late deliveries fall from 57% to 34%, about 4,600 fewer late orders a year, for the cost of changing the promise. Do not pay for faster shipping or regional fixes: lateness is the same everywhere and does not lower profit or repeat orders.
2. **Protect the top 10 products.** They earn about $1.2M of the $1.26M profit a year, so every 1% of their sales lost costs about $12,000 profit a year. Keep them in stock and watch their prices first.
3. **Fix how item cost is recorded before acting on losses.** About $1.26M a year is booked as losses on single items, spread at random across products, markets and discounts. Until the cost data is right, cutting products or discounts would be guesswork.

**Raise with the data owner:** from October 2017 every order has one item and almost every order has a new customer number, each order status is tied to one payment type, and the markets sell in turns instead of at the same time. These look like changes in how the data was recorded or generated, and they decide whether the customer and fraud results can be used.
