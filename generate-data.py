"""
MartCart-style e-commerce data generator for the SQL portfolio project.
Seed 42, so anyone can reproduce the exact same dataset.

Covers 2023-01-01 to 2025-12-31, Pakistani context:
cities, PKR prices, COD / JazzCash / Easypaisa / cards.

Writes 02_seed_data.sql next to this script.
Run:  python3 generate_data.py
"""
import random
from datetime import date, timedelta

random.seed(42)

OUT = "02_seed_data.sql"

CITIES = ["Karachi", "Lahore", "Islamabad", "Rawalpindi",
          "Faisalabad", "Multan", "Peshawar", "Quetta"]
CITY_W = [0.28, 0.24, 0.14, 0.10, 0.09, 0.06, 0.06, 0.03]

FIRST = ["Ahmed", "Bilal", "Fatima", "Ayesha", "Usman", "Zainab", "Hassan",
         "Maryam", "Ali", "Sana", "Omar", "Hira", "Hamza", "Noor", "Daniyal",
         "Mahnoor", "Saad", "Iqra", "Talha", "Rabia", "Faisal", "Nida",
         "Yasir", "Sadia", "Imran", "Kiran", "Waqas", "Mehwish", "Arslan",
         "Laiba"]
LAST = ["Khan", "Ahmed", "Malik", "Hussain", "Ali", "Shah", "Qureshi",
        "Butt", "Chaudhry", "Raza", "Iqbal", "Nawaz", "Siddiqui", "Farooq",
        "Akhtar", "Javed", "Aslam", "Yousuf", "Mirza", "Sheikh"]

# (category, [product, low price, high price])
CATALOG = {
    "Electronics": [
        ("Wireless Earbuds", 2500, 12000), ("Bluetooth Speaker", 3000, 15000),
        ("Smartphone", 35000, 180000), ("Laptop", 85000, 320000),
        ("LED TV 32 inch", 42000, 65000), ("LED TV 43 inch", 65000, 120000),
        ("Air Conditioner 1.5 Ton", 110000, 220000), ("Refrigerator", 75000, 210000),
        ("Washing Machine", 55000, 130000), ("Microwave Oven", 22000, 55000),
        ("Air Fryer", 15000, 45000), ("Electric Kettle", 2500, 9000),
        ("Power Bank 20000mAh", 3500, 12000), ("Smart Watch", 6000, 35000),
        ("Gaming Mouse", 2500, 15000), ("Mechanical Keyboard", 8000, 30000),
        ("CCTV Camera", 4500, 18000), ("UPS 1000VA", 28000, 65000),
        ("Steam Iron", 4000, 15000), ("Hair Dryer", 3000, 12000)],
    "Fashion": [
        ("Lawn Suit 3PC", 2500, 9000), ("Kurti", 1500, 6000),
        ("Shalwar Kameez", 3000, 12000), ("Jeans", 2500, 9000),
        ("T-Shirt", 800, 3500), ("Hoodie", 2000, 8000),
        ("Sneakers", 4000, 18000), ("Sandals", 1200, 6000),
        ("Handbag", 2000, 12000), ("Leather Wallet", 1200, 6000),
        ("Sunglasses", 1500, 9000), ("Mens Watch", 5000, 45000),
        ("Abaya", 3500, 12000), ("Dupatta", 800, 3500),
        ("Formal Shirt", 2000, 8000), ("Blazer", 8000, 30000),
        ("Socks Pack of 5", 600, 2000), ("Cap", 800, 3000),
        ("Winter Scarf", 1000, 4500), ("Denim Jacket", 4000, 15000)],
    "Grocery": [
        ("Basmati Rice 5kg", 2200, 4500), ("Cooking Oil 5L", 2800, 5500),
        ("Atta 10kg", 1200, 2200), ("Sugar 5kg", 700, 1200),
        ("Tea 900g", 1200, 2500), ("Milk Powder 800g", 1500, 3200),
        ("Biscuits Pack", 200, 800), ("Dates 1kg", 1200, 3500),
        ("Lentils 2kg", 500, 1500), ("Spices Pack", 800, 2500),
        ("Honey 500g", 1500, 4500), ("Jam 450g", 400, 1200),
        ("Instant Noodles Pack", 300, 900), ("Pasta 1kg", 400, 1200),
        ("Canned Tomatoes", 300, 900), ("Salt 1kg", 100, 300),
        ("Ghee 5kg", 4500, 9000), ("Dry Fruits Mix 1kg", 2500, 8000),
        ("Green Tea 100g", 500, 1800), ("Flour 5kg", 600, 1200)],
    "Home & Kitchen": [
        ("Dinner Set 72pc", 12000, 45000), ("Bed Sheet Double", 1500, 8000),
        ("Curtains Pair", 2500, 12000), ("LED Bulb Pack of 4", 1000, 3500),
        ("Wall Clock", 1500, 8000), ("Pressure Cooker 5L", 4500, 15000),
        ("Non-stick Frying Pan", 2000, 8000), ("Water Bottle 1L", 500, 2500),
        ("Lunch Box", 800, 3000), ("Towel Set", 1200, 5000),
        ("Pillow Pair", 1000, 4500), ("Winter Blanket", 3000, 12000),
        ("Sofa Cover", 2500, 10000), ("Table Lamp", 2000, 9000),
        ("Storage Box", 800, 3500), ("Mop Set", 1200, 4500),
        ("Broom", 300, 900), ("Dustbin", 800, 3000),
        ("Door Mat", 600, 2500), ("Tea Set 6 Cups", 2500, 10000)],
    "Beauty": [
        ("Face Wash", 500, 2500), ("Moisturizer", 800, 3500),
        ("Shampoo 400ml", 600, 2500), ("Hair Oil 200ml", 500, 2000),
        ("Lipstick", 600, 3500), ("Foundation", 1200, 6000),
        ("Perfume 100ml", 2500, 15000), ("Sunscreen SPF 50", 1000, 4000),
        ("Face Mask Pack", 400, 2000), ("Nail Polish", 300, 1500),
        ("Kajal", 300, 1200), ("Blush", 800, 3500),
        ("Face Serum", 1500, 8000), ("Body Lotion", 700, 3000),
        ("Hand Cream", 400, 1800), ("Face Scrub", 600, 2500),
        ("Toner", 800, 3000), ("Eyeliner", 500, 2000),
        ("Makeup Brush Set", 1200, 6000), ("Hair Serum", 900, 4000)],
    "Sports": [
        ("Cricket Bat", 3000, 25000), ("Cricket Ball", 400, 2000),
        ("Football", 1500, 8000), ("Badminton Racket", 2000, 12000),
        ("Gym Gloves", 800, 3500), ("Yoga Mat", 1200, 5000),
        ("Dumbbells 5kg Pair", 3000, 12000), ("Skipping Rope", 400, 1500),
        ("Running Shoes", 5000, 25000), ("Sports Socks Pack", 600, 2000),
        ("Gym Water Bottle", 500, 2500), ("Gym Bag", 1500, 8000),
        ("Tennis Racket", 4000, 18000), ("Hockey Stick", 2500, 12000),
        ("Volleyball", 1200, 6000), ("Basketball", 1500, 8000),
        ("Cricket Helmet", 3000, 15000), ("Knee Support", 800, 3500),
        ("Treadmill", 85000, 250000), ("Exercise Cycle", 35000, 120000)],
}

PAYMENT_METHODS = ["Cash on Delivery", "JazzCash", "Easypaisa",
                   "Debit Card", "Bank Transfer"]
PAYMENT_W = [0.42, 0.18, 0.14, 0.16, 0.10]

STATUS_W = [("Delivered", 0.85), ("Cancelled", 0.08),
            ("Returned", 0.04), ("Processing", 0.03)]


def esc(s):
    return s.replace("'", "''")


def season_mult(d):
    """Seasonality: Ramadan/Eid (Mar-Apr), 11.11 (Nov), winter/Dec."""
    m = d.month
    if m == 11:
        return 1.6
    if m == 3:
        return 1.5
    if m == 4:
        return 1.4
    if m == 12:
        return 1.3
    if m == 6:
        return 1.25
    if m in (1, 2):
        return 0.85
    return 1.0


def year_base(year):
    # Business is growing: 2023 slowest, 2025 fastest.
    return {2023: 1.6, 2024: 2.3, 2025: 3.1}[year]


lines = []
lines.append("-- Seed data generated by generate_data.py (seed 42).")
lines.append("-- Covers 2023-01-01 to 2025-12-31. Re-run the script to reproduce.")
lines.append("")

# ---- customers (250) ----
customers = []
for cid in range(1, 251):
    fn = random.choice(FIRST)
    ln = random.choice(LAST)
    city = random.choices(CITIES, weights=CITY_W)[0]
    signup = date(2022, 1, 1) + timedelta(days=random.randint(0, 1095))
    email = f"{fn.lower()}.{ln.lower()}{cid}@example.com"
    customers.append((cid, fn, ln, email, city, signup))
    lines.append(
        f"INSERT INTO customers VALUES ({cid}, '{fn}', '{ln}', "
        f"'{email}', '{city}', '{signup}');")
lines.append("")

# ---- categories + products (120) ----
products = []  # (id, name, cat_id, price, cost)
pid = 0
for cat_id, (cat, items) in enumerate(CATALOG.items(), start=1):
    lines.append(
        f"INSERT INTO categories VALUES ({cat_id}, '{cat}');")
    for name, lo, hi in items:
        pid += 1
        price = random.randint(lo // 100, hi // 100) * 100
        cost = round(price * random.uniform(0.60, 0.75))
        stock = random.randint(5, 200)
        products.append((pid, name, cat_id, price, cost))
        lines.append(
            f"INSERT INTO products VALUES ({pid}, '{esc(name)}', {cat_id}, "
            f"{price}, {cost}, {stock});")
lines.append("")

# Frequent buyers: 30 customers place half the orders.
heavy = random.sample(range(1, 251), 30)

# ---- orders + items + payments + reviews ----
order_id = 0
item_id = 0
pay_id = 0
rev_id = 0
start = date(2023, 1, 1)
end = date(2025, 12, 31)
day = start
while day <= end:
    lam = year_base(day.year) * season_mult(day)
    n_orders = random.randint(0, int(lam * 2) + 1)
    for _ in range(n_orders):
        order_id += 1
        if random.random() < 0.5:
            cid = random.choice(heavy)
        else:
            cid = random.randint(1, 250)
        status = random.choices(
            [s for s, _ in STATUS_W], weights=[w for _, w in STATUS_W])[0]
        lines.append(
            f"INSERT INTO orders VALUES ({order_id}, {cid}, '{day}', "
            f"'{status}');")
        n_items = random.choices([1, 2, 3, 4], weights=[0.45, 0.30, 0.15, 0.10])[0]
        chosen = random.sample(products, n_items)
        order_total = 0
        for prod in chosen:
            item_id += 1
            qty = random.choices([1, 2, 3], weights=[0.70, 0.20, 0.10])[0]
            order_total += qty * prod[3]
            lines.append(
                f"INSERT INTO order_items VALUES ({item_id}, {order_id}, "
                f"{prod[0]}, {qty}, {prod[3]});")
        if status != "Cancelled":
            pay_id += 1
            method = random.choices(PAYMENT_METHODS, weights=PAYMENT_W)[0]
            pdate = day + timedelta(days=random.randint(0, 2))
            pstatus = "Refunded" if status == "Returned" else "Completed"
            lines.append(
                f"INSERT INTO payments VALUES ({pay_id}, {order_id}, "
                f"'{method}', {order_total}, '{pdate}', '{pstatus}');")
        if status == "Delivered" and random.random() < 0.30:
            rev_id += 1
            prod = random.choice(chosen)
            rating = random.choices([5, 4, 3, 2, 1],
                                    weights=[0.45, 0.30, 0.15, 0.06, 0.04])[0]
            rdate = day + timedelta(days=random.randint(1, 14))
            lines.append(
                f"INSERT INTO product_reviews VALUES ({rev_id}, {prod[0]}, "
                f"{cid}, {rating}, '{rdate}');")
    day += timedelta(days=1)

with open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print(f"orders: {order_id}, order_items: {item_id}, "
      f"payments: {pay_id}, reviews: {rev_id}, products: {pid}")
