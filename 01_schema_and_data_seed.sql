-- ============================================================================
-- Capstone Project 2: Supplier Performance & ABC Inventory Optimization
-- Production Schema & Seed Data Script
-- Target Engine: SQLite / DBeaver
-- ============================================================================

BEGIN TRANSACTION;

DROP TABLE IF EXISTS fact_inventory_levels;
DROP TABLE IF EXISTS fact_purchase_receipts;
DROP TABLE IF EXISTS dim_products;
DROP TABLE IF EXISTS dim_suppliers;

-- 1. Dimension: Suppliers (5 Key Regional & Global Vendors)
CREATE TABLE dim_suppliers (
    supplier_id     VARCHAR(10) PRIMARY KEY,
    supplier_name   VARCHAR(100) NOT NULL,
    supplier_tier   VARCHAR(20) NOT NULL,
    country         VARCHAR(50) NOT NULL
);

INSERT INTO dim_suppliers VALUES
('SUP-101', 'Apex Industrial Valves', 'Tier 1', 'Canada'),
('SUP-102', 'Borealis Steel Inc.', 'Tier 1', 'Canada'),
('SUP-103', 'Pacific Polymer Solutions', 'Tier 2', 'USA'),
('SUP-104', 'Global Pipe & Equipment', 'Tier 1', 'USA'),
('SUP-105', 'Nordic Pump Systems', 'Tier 2', 'Germany');

-- 2. Dimension: Products (12 Core Industrial SKUs)
CREATE TABLE dim_products (
    product_id      VARCHAR(10) PRIMARY KEY,
    product_name    VARCHAR(100) NOT NULL,
    category        VARCHAR(50) NOT NULL,
    unit_cost_cad   REAL NOT NULL
);

INSERT INTO dim_products VALUES
('SKU-8001', 'Centrifugal Mud Pump Heavy Duty 500HP', 'Heavy Machinery', 18500.00),
('SKU-8002', 'Submersible Hydraulic Drive Motor', 'Heavy Machinery', 12400.00),
('SKU-8003', 'High-Pressure Ball Valve 4-Inch', 'Valves & Fittings', 1250.00),
('SKU-8004', 'API Gate Valve 6-Inch Class 600', 'Valves & Fittings', 2100.00),
('SKU-8005', 'Structural Steel Beam Heavy I-Type', 'Structural Steel', 450.00),
('SKU-8006', 'Galvanized Steel Plate Sheet 1/2in', 'Structural Steel', 210.00),
('SKU-8007', 'Seamless Carbon Steel Pipe 12-Inch', 'Piping Systems', 320.00),
('SKU-8008', 'Flanged Pipe Connector Joint 8-Inch', 'Piping Systems', 175.00),
('SKU-8009', 'Industrial Polymer Resin Resin-A', 'Chemical Polymers', 85.00),
('SKU-8010', 'Polyethylene Pipe Coating Gel 20L', 'Chemical Polymers', 42.00),
('SKU-8011', 'High-Tensile Flange Bolt Kit M16', 'Hardware & Fasteners', 18.50),
('SKU-8012', 'Neoprene Gasket Seal Set 4-Inch', 'Hardware & Fasteners', 12.00);

-- 3. Fact: Purchase Receipts (Exactly 40 Receipts - 1:N Cardinality)
CREATE TABLE fact_purchase_receipts (
    receipt_id           VARCHAR(15) PRIMARY KEY,
    po_id                VARCHAR(15) NOT NULL,
    supplier_id          VARCHAR(10) NOT NULL,
    product_id           VARCHAR(10) NOT NULL,
    order_date           DATE NOT NULL,
    promised_date        DATE NOT NULL,
    actual_delivery_date DATE NOT NULL,
    ordered_qty          INT NOT NULL,
    received_qty         INT NOT NULL,
    rejected_qty         INT NOT NULL,
    total_spend_cad      REAL NOT NULL,
    FOREIGN KEY (supplier_id) REFERENCES dim_suppliers(supplier_id),
    FOREIGN KEY (product_id) REFERENCES dim_products(product_id)
);

INSERT INTO fact_purchase_receipts VALUES
-- SKU-8001 (Heavy Mud Pump - Class A Candidate)
('REC-7001', 'PO-3001', 'SUP-105', 'SKU-8001', '2026-01-05', '2026-01-25', '2026-02-05', 4, 4, 1, 74000.00),
('REC-7002', 'PO-3008', 'SUP-105', 'SKU-8001', '2026-01-20', '2026-02-10', '2026-02-22', 5, 5, 0, 92500.00),
('REC-7003', 'PO-3015', 'SUP-105', 'SKU-8001', '2026-02-01', '2026-02-22', '2026-03-05', 6, 6, 1, 111000.00),
('REC-7004', 'PO-3023', 'SUP-105', 'SKU-8001', '2026-02-15', '2026-03-08', '2026-03-20', 4, 4, 0, 74000.00),

-- SKU-8002 (Hydraulic Motor - Class A Candidate)
('REC-7005', 'PO-3002', 'SUP-105', 'SKU-8002', '2026-01-06', '2026-01-28', '2026-02-10', 5, 5, 0, 62000.00),
('REC-7006', 'PO-3012', 'SUP-105', 'SKU-8002', '2026-01-25', '2026-02-15', '2026-02-28', 8, 8, 2, 99200.00),
('REC-7007', 'PO-3026', 'SUP-105', 'SKU-8002', '2026-02-18', '2026-03-10', '2026-03-23', 6, 6, 1, 74400.00),

-- SKU-8003 (High-Pressure Ball Valve - Class B Candidate)
('REC-7008', 'PO-3004', 'SUP-101', 'SKU-8003', '2026-01-10', '2026-01-24', '2026-01-24', 30, 30, 0, 37500.00),
('REC-7009', 'PO-3016', 'SUP-101', 'SKU-8003', '2026-02-02', '2026-02-16', '2026-02-15', 40, 40, 1, 50000.00),
('REC-7010', 'PO-3029', 'SUP-101', 'SKU-8003', '2026-02-20', '2026-03-06', '2026-03-05', 35, 35, 0, 43750.00),
('REC-7011', 'PO-3036', 'SUP-101', 'SKU-8003', '2026-03-01', '2026-03-15', '2026-03-15', 50, 50, 0, 62500.00),

-- SKU-8004 (API Gate Valve - Class A Candidate)
('REC-7012', 'PO-3003', 'SUP-101', 'SKU-8004', '2026-01-08', '2026-01-22', '2026-01-20', 25, 25, 0, 52500.00),
('REC-7013', 'PO-3010', 'SUP-101', 'SKU-8004', '2026-01-22', '2026-02-05', '2026-02-04', 30, 30, 0, 63000.00),
('REC-7014', 'PO-3020', 'SUP-101', 'SKU-8004', '2026-02-10', '2026-02-24', '2026-02-23', 20, 20, 0, 42000.00),

-- SKU-8005 (Steel Beam - Class B Candidate)
('REC-7015', 'PO-3005', 'SUP-102', 'SKU-8005', '2026-01-12', '2026-01-26', '2026-02-02', 80, 80, 2, 36000.00),
('REC-7016', 'PO-3014', 'SUP-102', 'SKU-8005', '2026-01-28', '2026-02-12', '2026-02-18', 100, 100, 3, 45000.00),
('REC-7017', 'PO-3027', 'SUP-102', 'SKU-8005', '2026-02-16', '2026-03-02', '2026-03-08', 90, 90, 1, 40500.00),
('REC-7018', 'PO-3037', 'SUP-102', 'SKU-8005', '2026-03-02', '2026-03-16', '2026-03-22', 110, 110, 2, 49500.00),

-- SKU-8006 (Steel Sheet - Class B Candidate)
('REC-7019', 'PO-3007', 'SUP-102', 'SKU-8006', '2026-01-15', '2026-01-29', '2026-01-27', 120, 120, 1, 25200.00),
('REC-7020', 'PO-3022', 'SUP-102', 'SKU-8006', '2026-02-12', '2026-02-26', '2026-02-25', 150, 150, 2, 31500.00),
('REC-7021', 'PO-3031', 'SUP-102', 'SKU-8006', '2026-02-22', '2026-03-08', '2026-03-07', 130, 130, 0, 27300.00),

-- SKU-8007 (Carbon Steel Pipe - Class B Candidate)
('REC-7022', 'PO-3006', 'SUP-104', 'SKU-8007', '2026-01-14', '2026-01-28', '2026-01-28', 100, 100, 1, 32000.00),
('REC-7023', 'PO-3018', 'SUP-104', 'SKU-8007', '2026-02-05', '2026-02-19', '2026-02-19', 120, 120, 2, 38400.00),
('REC-7024', 'PO-3033', 'SUP-104', 'SKU-8007', '2026-02-24', '2026-03-10', '2026-03-10', 110, 110, 1, 35200.00),

-- SKU-8008 (Pipe Connector - Class C Tail Spend)
('REC-7025', 'PO-3009', 'SUP-104', 'SKU-8008', '2026-01-21', '2026-02-04', '2026-02-11', 80, 80, 0, 14000.00),
('REC-7026', 'PO-3025', 'SUP-104', 'SKU-8008', '2026-02-15', '2026-03-01', '2026-03-08', 100, 100, 0, 17500.00),
('REC-7027', 'PO-3038', 'SUP-104', 'SKU-8008', '2026-03-03', '2026-03-17', '2026-03-24', 90, 90, 0, 15750.00),

-- SKU-8009 (Polymer Resin - Class C Tail Spend)
('REC-7028', 'PO-3011', 'SUP-103', 'SKU-8009', '2026-01-24', '2026-02-07', '2026-02-07', 150, 140, 5, 11900.00),
('REC-7029', 'PO-3028', 'SUP-103', 'SKU-8009', '2026-02-18', '2026-03-04', '2026-03-04', 200, 190, 8, 16150.00),
('REC-7030', 'PO-3034', 'SUP-103', 'SKU-8009', '2026-02-25', '2026-03-11', '2026-03-11', 180, 170, 6, 14450.00),
('REC-7031', 'PO-3039', 'SUP-103', 'SKU-8009', '2026-03-05', '2026-03-19', '2026-03-19', 220, 210, 9, 17850.00),

-- SKU-8010 (Coating Gel - Class C Tail Spend)
('REC-7032', 'PO-3013', 'SUP-103', 'SKU-8010', '2026-01-26', '2026-02-09', '2026-02-09', 200, 200, 10, 8400.00),
('REC-7033', 'PO-3030', 'SUP-103', 'SKU-8010', '2026-02-20', '2026-03-06', '2026-03-06', 250, 250, 12, 10500.00),
('REC-7034', 'PO-3040', 'SUP-103', 'SKU-8010', '2026-03-06', '2026-03-20', '2026-03-20', 300, 300, 15, 12600.00),

-- SKU-8011 (Flange Bolts - Class C Tail Spend)
('REC-7035', 'PO-3017', 'SUP-104', 'SKU-8011', '2026-02-03', '2026-02-17', '2026-02-17', 300, 300, 4, 5550.00),
('REC-7036', 'PO-3032', 'SUP-104', 'SKU-8011', '2026-02-22', '2026-03-08', '2026-03-08', 400, 400, 6, 7400.00),
('REC-7037', 'PO-3041', 'SUP-104', 'SKU-8011', '2026-03-08', '2026-03-22', '2026-03-22', 350, 350, 5, 6475.00),

-- SKU-8012 (Gaskets - Class C Tail Spend)
('REC-7038', 'PO-3019', 'SUP-103', 'SKU-8012', '2026-02-08', '2026-02-22', '2026-02-22', 250, 250, 15, 3000.00),
('REC-7039', 'PO-3035', 'SUP-103', 'SKU-8012', '2026-02-25', '2026-03-11', '2026-03-11', 300, 300, 18, 3600.00),
('REC-7040', 'PO-3042', 'SUP-103', 'SKU-8012', '2026-03-10', '2026-03-24', '2026-03-24', 350, 350, 20, 4200.00);

-- 4. Fact: Warehouse Inventory Status (4 Distribution Hubs)
CREATE TABLE fact_inventory_levels (
    inventory_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id          VARCHAR(10) NOT NULL,
    warehouse_location  VARCHAR(50) NOT NULL,
    current_stock_qty   INT NOT NULL,
    avg_daily_demand    REAL NOT NULL,
    lead_time_days      INT NOT NULL,
    safety_stock_qty    INT NOT NULL,
    FOREIGN KEY (product_id) REFERENCES dim_products(product_id)
);

INSERT INTO fact_inventory_levels (product_id, warehouse_location, current_stock_qty, avg_daily_demand, lead_time_days, safety_stock_qty) VALUES
('SKU-8001', 'Calgary Main Hub', 2, 0.2, 35, 3),        -- Stockout Risk (Below Safety Stock)
('SKU-8002', 'Edmonton Depot', 1, 0.1, 40, 2),          -- Stockout Risk (Below Safety Stock)
('SKU-8003', 'Calgary Main Hub', 45, 2.5, 12, 15),      -- Optimal
('SKU-8004', 'Edmonton Depot', 15, 1.2, 14, 10),       -- Reorder Triggered
('SKU-8005', 'Edmonton Depot', 120, 5.0, 18, 40),       -- Optimal
('SKU-8006', 'Edmonton Depot', 90, 3.5, 12, 25),       -- Optimal
('SKU-8007', 'Vancouver Terminal', 18, 4.0, 14, 30),    -- Stockout Risk (Below Safety Stock)
('SKU-8008', 'Vancouver Terminal', 40, 3.0, 14, 20),    -- Reorder Triggered
('SKU-8009', 'Saskatoon Warehouse', 600, 8.0, 15, 60),  -- OVERSTOCKED (Excess Working Capital)
('SKU-8010', 'Saskatoon Warehouse', 950, 10.0, 12, 70), -- OVERSTOCKED (Excess Working Capital)
('SKU-8011', 'Edmonton Depot', 400, 15.0, 8, 100),      -- Optimal
('SKU-8012', 'Vancouver Terminal', 1200, 20.0, 7, 120); -- OVERSTOCKED (Excess Working Capital)

COMMIT;
