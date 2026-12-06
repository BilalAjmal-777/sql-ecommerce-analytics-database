-- ============================================================
-- MartCart E-commerce Analytics Database
-- Schema (01_schema.sql)
--
-- Standard SQL, verified on SQLite 3.45.
-- Dates are TEXT in YYYY-MM-DD (ISO) so the same file also runs
-- on MySQL 8+ and PostgreSQL with almost no changes.
-- Money is REAL, in PKR.
-- ============================================================

PRAGMA foreign_keys = ON;

-- Customers of the store. One row per customer.
CREATE TABLE customers (
    customer_id   INTEGER PRIMARY KEY,
    first_name    TEXT NOT NULL,
    last_name     TEXT NOT NULL,
    email         TEXT NOT NULL UNIQUE,
    city          TEXT NOT NULL,
    signup_date   TEXT NOT NULL
);

-- Product categories (Electronics, Fashion, Grocery, ...).
CREATE TABLE categories (
    category_id   INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL UNIQUE
);

-- Products. unit_price is the selling price, cost_price what we paid.
CREATE TABLE products (
    product_id   INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id  INTEGER NOT NULL,
    unit_price   REAL NOT NULL CHECK (unit_price > 0),
    cost_price   REAL NOT NULL CHECK (cost_price > 0),
    stock_qty    INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (category_id) REFERENCES categories (category_id)
);

-- Orders. One row per order. Status: Delivered, Cancelled,
-- Returned, Processing.
CREATE TABLE orders (
    order_id     INTEGER PRIMARY KEY,
    customer_id  INTEGER NOT NULL,
    order_date   TEXT NOT NULL,
    status       TEXT NOT NULL CHECK (status IN
                     ('Delivered', 'Cancelled', 'Returned', 'Processing')),
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

-- Order lines. unit_price is frozen at order time, so later price
-- changes do not rewrite history.
CREATE TABLE order_items (
    order_item_id INTEGER PRIMARY KEY,
    order_id      INTEGER NOT NULL,
    product_id    INTEGER NOT NULL,
    quantity      INTEGER NOT NULL CHECK (quantity > 0),
    unit_price    REAL NOT NULL CHECK (unit_price > 0),
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id)
);

-- Payments. One row per paid order. Cancelled orders have no payment.
-- Returned orders are marked Refunded.
CREATE TABLE payments (
    payment_id     INTEGER PRIMARY KEY,
    order_id       INTEGER NOT NULL,
    payment_method TEXT NOT NULL CHECK (payment_method IN
                       ('Cash on Delivery', 'JazzCash', 'Easypaisa',
                        'Debit Card', 'Bank Transfer')),
    amount         REAL NOT NULL CHECK (amount > 0),
    payment_date   TEXT NOT NULL,
    status         TEXT NOT NULL CHECK (status IN ('Completed', 'Refunded')),
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

-- Product reviews, left by customers on delivered orders.
CREATE TABLE product_reviews (
    review_id    INTEGER PRIMARY KEY,
    product_id   INTEGER NOT NULL,
    customer_id  INTEGER NOT NULL,
    rating       INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_date  TEXT NOT NULL,
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

-- Indexes for the joins the analysis queries use most.
CREATE INDEX idx_orders_customer ON orders (customer_id);
CREATE INDEX idx_orders_date ON orders (order_date);
CREATE INDEX idx_items_order ON order_items (order_id);
CREATE INDEX idx_items_product ON order_items (product_id);
CREATE INDEX idx_payments_order ON payments (order_id);
CREATE INDEX idx_reviews_product ON product_reviews (product_id);
