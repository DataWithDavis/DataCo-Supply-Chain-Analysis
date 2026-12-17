# DataCo Supply Chain – Delivery & Profitability Analysis

> The Python and SQL analysis is complete. The Power BI dashboard is still in progress.

## Executive summary
- **57.3% of deliveries are late because First and Second Class promise 1 and 2 days but take 2 and 4.** Promising realistic times would cut late deliveries to 34.1%, about 40% fewer.
- **Lateness is the same in every market, region and segment**, so regional fixes would not help.
- **10 products bring almost 90% of the $3.81M profit.** Only 2 of 118 products lose money overall.
- **New customers have almost stopped coming.** 96% of 2017 sales came from returning customers.
- **All $0.74M of suspected fraud was paid by bank transfer.**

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
│   └── processed/                 # supply_chain_clean.csv, made by 01_cleaning.ipynb
├── notebooks/
│   ├── 01_cleaning.ipynb          # raw data -> clean CSV (46 columns)
│   └── 02_analysis.ipynb          # delivery, profit, customer and fraud analysis, charts, conclusions
├── sql/
│   ├── 01_create_table.sql        # create the MySQL table and load the clean CSV
│   └── 02_business_questions.sql  # 18 business questions in SQL (incl. CTEs and window functions)
├── powerbi/                       # Power BI dashboard (.pbix), in progress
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
- The late rate stayed between 55% and 59% every month from 2015 to 2017.
- If First Class promised 2 days and Second Class 4 days, **late deliveries would fall from 57.3% to 34.1%** (both numbers use the same rule: late = took more days than promised).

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
- **New customers have almost stopped**: from about 1,600 a month in early 2015 to 14 in September 2017. In 2017, 96% of sales came from returning customers. Sales are flat only because existing customers keep buying.

![New customers per month](images/new_customers_per_month.png)

### Suspected fraud
- 1,488 orders (4,062 items, $0.74M) are flagged as suspected fraud.
- **All of them were paid by bank transfer**: 8.1% of transfer items are flagged, and 0% of cash, debit or other payments. The rate is about the same in every market.

![Suspected fraud by payment type](images/fraud_by_payment.png)

## Recommendations
1. **Change the First and Second Class promise to 2 and 4 days**, or fix whatever makes those modes slower than promised. This would cut late deliveries by about 40%.
2. **Do not spend on regional fixes.** Lateness is the same in every market and region.
3. **Protect the top 10 products** (stock, supply, pricing). They earn almost 90% of the profit. Review the price of the two SOLE ellipticals and of Strength Training, the only places that lose money or barely make any.
4. **Check how item cost is recorded before acting on losses.** 1 in 5 items loses money at random, sometimes more than its own price. Cutting products or discounts will not fix that.
5. **Invest in winning new customers.** Almost no new customers arrived in 2017, so losing a few big repeat customers would show straight away in sales.
6. **Add extra checks to bank-transfer payments.** All suspected fraud comes from this one payment type.
7. **Check the data from October 2017 onward with the data owner.** Orders suddenly have only one item each, which looks like a change in how the data was recorded.
