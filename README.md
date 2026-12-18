# DataCo Supply Chain – Delivery & Profitability Analysis

## Executive summary
- 57.3% of deliveries are late, mostly because First Class promises 1 day and takes 2, and Second Class promises 2 days and takes 4. If DataCo promised realistic times, late deliveries would drop to 34.1%. That is about 4,600 fewer late orders a year, and it costs almost nothing.
- I couldn't find any cost of being late. The late rate is the same in every market, region and segment, and late orders bring the same profit and the same repeat orders as on-time ones. That makes an expensive delivery fix hard to justify.
- 10 products bring almost 90% of the $3.81M profit, about $1.2M a year. Only 2 of the 118 products lose money overall.
- Three things looked like findings at first but come from how the dataset was made. All suspected fraud is bank transfer because each order status belongs to one payment type. New customers seem to "stop" because the data uses a fixed group of customers until October 2017. And the markets sell in turns: in 26 of 37 months only one market has orders.

## Business problem
More than half of DataCo's orders arrive late. I wanted to find out where and why deliveries are late, where the business makes and loses money, and what the customer and suspected-fraud data say, and then turn that into recommendations the business can act on.

## Dataset
- **Source:** [DataCo Smart Supply Chain for Big Data Analysis (Kaggle)](https://www.kaggle.com/datasets/shashwatwork/dataco-smart-supply-chain-for-big-data-analysis)
- **File used:** `DataCoSupplyChainDataset.csv` (180,519 rows × 53 columns, Jan 2015 – Jan 2018). Each row is one item in an order.
- The data files are too big for this repository. Download them from Kaggle and put them in `data/raw/` to run the project.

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
6. Power BI: run `notebooks/03_powerbi_data.ipynb`, then open `powerbi/DataCo.pbip` in Power BI Desktop. Set the `CsvPath` parameter (Home → Transform data ▾ → Edit parameters) to your `data/processed/powerbi_data.csv` and click **Refresh**.

## Power BI dashboard
The dashboard has three pages and follows the same rules as the notebooks and the SQL: only real orders, only months with complete data for trends, and all orders for fraud. The headline numbers match the analysis below.

| Page | What it shows |
|---|---|
| Overview | Sales, profit, margin, late %, orders; monthly sales; late % by shipping mode; top 10 products vs the rest |
| Deliveries | Late % today vs with realistic promises; promised vs actual days by shipping mode; late % by market and by month |
| Customers & Fraud | Customers, new customers per month, suspected fraud by payment type, margin by discount band |

Each page has a Market and a Year filter. They are synced, so if you pick Europe on one page, the other two pages show Europe as well.

![Dashboard - Overview](images/dashboard_overview.png)
![Dashboard - Deliveries](images/dashboard_deliveries.png)
![Dashboard - Customers and fraud](images/dashboard_customers.png)

The data model is a star schema:

| Table | Type | One row per | Joined on |
|---|---|---|---|
| `SupplyChain` | fact | order item (180,519) | - |
| `Products` | dimension | product (118) | `product_id` |
| `Customers` | dimension | customer (20,652) | `customer_id` |
| `Calendar` | date dimension | day, Jan 2015 - Jan 2018 | `order_day` |

I turned off Power BI's automatic date tables, so every date goes through `Calendar`. There are 14 DAX measures. One example is `Late % With New Promise`, which checks every item again against a 2-day promise for First Class and 4 days for Second Class.

To keep the refresh fast, `notebooks/03_powerbi_data.ipynb` builds the dimension tables and the extra columns (the top 10 product group, each customer's first order month and the discount band order) before loading. Power BI then only has to read three CSV files.

## Data cleaning
- I kept 35 of the 53 columns and gave them short `snake_case` names. I dropped columns that copy another column (for example, `Benefit per order` is the same as `Order Profit Per Order`), hidden columns (email and password are all `XXXXXXXXX`), the empty `Product Description` column and personal details.
- I removed extra spaces in names and replaced `EE. UU.` with `United States`.
- I added columns for the analysis: `delay_days`, year/month/quarter/weekday, `discount_band` and `is_loss`.
- Cancelled and suspected-fraud orders (7,754 items) were never shipped or paid. I marked them with `is_valid_order = 0`, left them out of the delivery and profit analysis and looked at them on their own.
- From October 2017 every order has only one item, where before it was about 3. The number of orders per month stays the same, but items and sales fall by more than half. I marked those months with `is_complete_period = 0` and left them out of the time trends.

> **Note on the data:** DataCo is a partly synthetic dataset, which is why late rates and margins are so even across markets, regions, products and segments. The findings describe patterns in this dataset, not a real company.

## Key insights

### Deliveries
57.3% of items are delivered late, by 1.6 days on average. The cause is what each shipping mode promises. The region has little to do with it.

| Shipping mode | Promised days | Actual days | Late |
|---|---|---|---|
| First Class | 1 | 2 | 100.0% |
| Second Class | 2 | 4 | 79.8% |
| Same Day | 0 | 0.5 | 47.9% |
| Standard Class | 4 | 4 | 39.8% |

![Late deliveries by shipping mode](images/late_by_shipping_mode.png)
![Promised vs actual days](images/promised_vs_actual_days.png)

- Every market is 57–58% late, every region 52–60%, and every customer segment about 57%.
- The markets don't sell at the same time, though. In 26 of the 37 months only one market has orders (LATAM first, then Europe, Pacific Asia, USCA and Africa). All five only overlap from August 2016 to January 2017, so comparing markets partly means comparing time periods. The delivery conclusion still holds because the late rate is also flat over time, but I wouldn't use results by market and year.
- The late rate stayed between 55% and 59% every month from 2015 to 2017.
- If First Class promised 2 days and Second Class 4 days, late deliveries would fall from 57.3% to 34.1%, about 4,600 fewer late orders a year. Both numbers use the same rule: an order is late if it took more days than promised.
- Late deliveries don't seem to drive customers away. 33.0% of on-time orders and 32.9% of late orders are followed by another order within 90 days. Customers whose first order was late came back about as often (95.3%) as those whose first order was on time (94.8%).

![Late deliveries by market](images/late_by_market.png)
![Late deliveries per month](images/late_by_month.png)

### Profit
- Sales were $31.64M and profit $3.81M, a 12.0% margin.
- 18.7% of items are sold at a loss ($3.71M), and this happens evenly across products: about 16–20% of each product's items.
- The losses look random. The loss rate is 18–19% in every shipping mode, market, segment, payment type, quantity, weekday and discount band. The gun safe always sells at the same price but has 157 different profit ratios, and 6,017 items lost more than their own sale price. My guess is that this comes from how cost is recorded and has nothing to do with business decisions.
- Only 2 of the 118 products lose money overall: the SOLE E25 and E35 ellipticals, which lost about $1,100 between them.
- The business depends on 10 products, which bring 90% of sales and 89.5% of profit. The Field & Stream gun safe alone made $0.73M profit.
- The margin is almost the same in every market (11.6%–12.4%). The weakest categories are small ones: Strength Training (0.5%) and Men's Clothing (4.9%).
- Discounts don't lower the margin, which is 11.9%–12.4% in every discount band. Profit per item is lower with big discounts only because the sale is smaller.
- Late deliveries don't lower profit either: $21.62 per late item vs $22.58 per on-time item.
- Sales were flat at about $0.8–1.0M a month from 2015 to September 2017.

![Top 10 products by profit](images/top10_profit_products.png)
![Top 10 categories by profit](images/profit_by_category.png)
![Monthly sales](images/sales_by_month.png)
![Profit margin by discount](images/margin_by_discount.png)
![Profit ratio of every item](images/profit_ratio_histogram.png)

### Orders and customers
- There are 62,897 orders with 2.7 items each. Every order ships with one mode, so the late rate per order is the same 57.3% as per item.
- 12,296 customers placed 4.5 orders each on average, and only 5.3% bought once. Customers with 4 or more orders bring 82% of sales.
- New customers fall from about 1,600 a month in early 2015 to 14 in September 2017, and 96% of 2017 sales came from returning customers.
- I think this comes from how the dataset was built and says little about the market. Until September 2017 only 1–2% of orders come from new customers, and from October 2017 that jumps to 96–100%. Customers 1 to about 12,400 buy all through 2015–2017, and every higher customer number first appears in October 2017. It looks like a fixed group of customers, followed by a change in how orders were recorded.

![New customers per month](images/new_customers_per_month.png)

### Suspected fraud
- 1,488 orders (4,062 items, $0.74M) are flagged as suspected fraud. All of them were paid by bank transfer (8.1% of transfer items, 0% of other payments).
- That comes from a rule in the dataset. Every order status belongs to exactly one payment type: CLOSED is always cash, COMPLETE and ON_HOLD are always debit, and CANCELED, PENDING, PROCESSING and SUSPECTED_FRAUD are always bank transfer. A cash or debit order can't be flagged at all, so I wouldn't use this to decide which payments to check.

![Suspected fraud by payment type](images/fraud_by_payment.png)

## Recommendations
1. **Promise what the shipping modes really deliver: 2 days for First Class and 4 for Second Class.** Late deliveries would fall from 57% to 34%, about 4,600 fewer late orders a year, and the only cost is changing the promise. I wouldn't pay for faster shipping or regional fixes, because lateness is the same everywhere and doesn't lower profit or repeat orders.
2. **Protect the top 10 products.** They earn about $1.2M of the $1.26M profit a year, so every 1% of their sales lost costs about $12,000 profit a year. Keep them in stock and watch their prices first.
3. **Fix how item cost is recorded before acting on losses.** About $1.26M a year is booked as losses on single items, spread at random across products, markets and discounts. Until the cost data is right, cutting products or discounts would be guesswork.

I'd also raise a few things with the data owner. From October 2017 every order has one item and almost every order has a new customer number. Each order status is tied to one payment type. And the markets sell in turns instead of at the same time. These look like changes in how the data was recorded or generated, and they decide whether the customer and fraud results can be trusted.
