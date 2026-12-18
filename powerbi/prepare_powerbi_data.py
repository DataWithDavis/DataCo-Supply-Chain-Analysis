"""Make small, ready-to-load files for the Power BI dashboard (a star schema).

Run from the project root after notebooks/01_cleaning.ipynb:
    python powerbi/prepare_powerbi_data.py
Writes to data/processed/:
    powerbi_data.csv  one row per order item (the fact table)
    products.csv      one row per product
    customers.csv     one row per customer
Doing the extra columns here keeps the Power BI refresh to plain CSV reads, which is much faster.
"""
import csv
from collections import defaultdict

SRC = "data/processed/supply_chain_clean.csv"
OUT = "data/processed/"
FACT = ["payment_type", "days_real", "days_scheduled", "is_late", "customer_id", "market", "order_region",
        "order_country", "order_date", "order_id", "discount_band", "quantity", "net_sales", "profit",
        "order_status", "shipping_mode", "delay_days", "order_year", "order_year_month", "is_loss",
        "is_complete_period", "is_valid_order", "product_id"]
BANDS = ["0-4%", "5-9%", "10-13%", "15-25%"]

with open(SRC, encoding="utf-8", newline="") as f:
    rows = list(csv.DictReader(f))


def write(name, records):
    with open(OUT + name, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(records[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(records)
    print(f"Saved {len(records):,} rows to {OUT + name}")


# Top 10 products by profit on real orders; the rest become one group
profit = defaultdict(float)
for r in rows:
    if r["is_valid_order"] == "1":
        profit[r["product_id"]] += float(r["profit"])
top10 = set(sorted(profit, key=profit.get, reverse=True)[:10])
others = len({r["product_id"] for r in rows}) - len(top10)

products = {}
for r in rows:
    products[r["product_id"]] = {
        "product_id": r["product_id"],
        "product_name": r["product_name"],
        "category_name": r["category_name"],
        "product_group": r["product_name"] if r["product_id"] in top10 else f"Other {others} products",
    }

# Month of each customer's first real order (dates are ISO text, so text min = earliest)
first = {}
for r in rows:
    c = r["customer_id"]
    if r["is_valid_order"] == "1" and (c not in first or r["order_date"] < first[c]):
        first[c] = r["order_date"]

customers = {}
for r in rows:
    customers[r["customer_id"]] = {
        "customer_id": r["customer_id"],
        "customer_segment": r["customer_segment"],
        "first_order_ym": first.get(r["customer_id"], "")[:7],  # blank if the customer has no real order
    }

fact = []
for r in rows:
    row = {k: r[k] for k in FACT}
    row["discount_order"] = BANDS.index(r["discount_band"])
    row["order_day"] = r["order_date"][:10]  # date without time, joins to the Calendar table
    fact.append(row)

# one name per product id, so the Products table has a clean key
assert len(top10) == 10 and len(products) == len({r["product_name"] for r in rows})
write("powerbi_data.csv", fact)
write("products.csv", list(products.values()))
write("customers.csv", list(customers.values()))
