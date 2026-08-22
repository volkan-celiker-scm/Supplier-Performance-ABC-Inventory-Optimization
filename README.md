# 📊 Supplier Performance Scorecard & ABC Inventory Optimization

<br>

## 📌 Executive Summary & Business Scenario
An industrial distributor operating across Western Canadian hubs (**Calgary, Edmonton, Vancouver, and Saskatoon**) experienced inventory imbalances: high holding costs on slow-moving tail spend parts occurring alongside stockouts on high-cost capital equipment. Additionally, unmonitored supplier defect rates and transit delays inflated the total cost of ownership.

This project builds an end-to-end **Data-Driven Supply Chain Control Tower** using **SQL and Power BI**. The system categorizes inventory spend via **Pareto 80/20 ABC Classification**, evaluates vendor reliability, calculates dynamic **Reorder Points (ROP)** and **Days of Supply (DOS)**, and quantifies **excess working capital bloat** ($CAD).

<br>

## 🛠️ Data Architecture & Star Schema

To optimize query execution and enable dynamic DAX slicing, raw ERP transactional data was modeled into a **4-table Star Schema** ($1:*$ cardinality):

![Star Schema Data Model](data_model_schema.png)

### Schema Characteristics:
* **Fact Tables:** `fact_purchase_receipts` (40 Procurement Receipts) & `fact_inventory_levels` (12 Hub Records)
* **Dimension Tables:** `dim_suppliers` (5 Tiered Vendors) & `dim_products` (12 Core Industrial SKUs)
* **Filter Direction:** Strict single-direction filter propagation from dimension master tables to transactional fact tables.

<br>

## 📊 Executive Control Tower Dashboard

![Supplier Performance & Inventory Health Dashboard](dashboard_screenshot.png)

### Key Analytical Findings:
1. **Pareto Spend Concentration:** **Class A items** (top 80% spend) comprise **5 out of 12 SKUs (~41% of catalog)**, driving **75.56%** of enterprise procurement spend ($1.47M CAD total). Heavy machinery (`SKU-8001` Mud Pump @ $18,500/unit) dominates capital requirements.
2. **Supplier Risk Identification:** 
   * *Nordic Pump Systems (`SUP-105`):* Highest spend vendor ($587,100 CAD), but averages a **+12.1 day lead-time delay**, triggering **HIGH RISK** status.
   * *Pacific Polymer Solutions (`SUP-103`):* Exhibits a **5.00% Quality Defect Rate** (118 rejected units out of 2,360 received), exceeding the 3.0% contractual high-risk threshold.
   * *Apex Industrial Valves (`SUP-101`):* Achieved **100% On-Time Delivery** and a **0.43% Defect Rate**, serving as the benchmark Tier 1 vendor.
3. **Working Capital & Stockout Exposure:**
   * *Critical Stockout Risks:* Capital pumps (`SKU-8001` in Calgary and `SKU-8002` in Edmonton) sit below safety stock thresholds with **Days of Supply (DOS) < 10 days** against vendor lead times of **35–40 days**.
   * *Capital Lockup:* Overstocked Class C items (`SKU-8009`, `SKU-8010`, `SKU-8012` in Saskatoon and Vancouver) hold stock exceeding $2 \times \text{ROP}$, locking **$52,500 CAD** in idle working capital.

<br>

## 🔑 Production SQL Analytics Engine

### 1. Dynamic Pareto (80/20) ABC Spend Engine
Aggregates multi-order spend per SKU and computes running cumulative spend percentages via SQL Window Functions:

```sql
WITH sku_spend_summary AS (
    SELECT 
        p.product_id,
        p.product_name,
        p.category,
        COUNT(r.receipt_id) AS total_orders,
        SUM(r.total_spend_cad) AS product_total_spend
    FROM fact_purchase_receipts r
    JOIN dim_products p ON r.product_id = p.product_id
    GROUP BY p.product_id, p.product_name, p.category
),
running_spend_calc AS (
    SELECT 
        product_id,
        product_name,
        category,
        total_orders,
        product_total_spend,
        SUM(product_total_spend) OVER (
            ORDER BY product_total_spend DESC 
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_spend,
        SUM(product_total_spend) OVER () AS grand_total_spend
    FROM sku_spend_summary
),
pareto_percentage_calc AS (
    SELECT 
        product_id,
        product_name,
        category,
        total_orders,
        product_total_spend,
        ROUND((cumulative_spend / grand_total_spend) * 100, 2) AS cumulative_spend_pct
    FROM running_spend_calc
)
SELECT 
    product_id,
    product_name,
    category,
    total_orders,
    ROUND(product_total_spend, 2) AS total_spend_cad,
    cumulative_spend_pct || '%' AS cumulative_spend_pct,
    CASE 
        WHEN cumulative_spend_pct <= 80.0 THEN 'Class A (Top 80% Spend)'
        WHEN cumulative_spend_pct <= 95.0 THEN 'Class B (Next 15% Spend)'
        ELSE 'Class C (Tail 5% Spend)'
    END AS abc_classification
FROM pareto_percentage_calc
ORDER BY product_total_spend DESC;

```

### 2. Supplier Defect Rate & Lead-Time Reliability Scorecard

Evaluates supplier quality defect rates, transit delays, and categorizes contractual vendor risk:

```sql
WITH supplier_performance_base AS (
    SELECT 
        s.supplier_id,
        s.supplier_name,
        s.supplier_tier,
        COUNT(r.receipt_id) AS total_orders,
        SUM(r.ordered_qty) AS total_ordered_qty,
        SUM(r.received_qty) AS total_received_qty,
        SUM(r.rejected_qty) AS total_rejected_qty,
        SUM(r.total_spend_cad) AS total_procurement_spend,
        AVG(julianday(r.actual_delivery_date) - julianday(r.promised_date)) AS avg_delay_days,
        SUM(CASE WHEN julianday(r.actual_delivery_date) > julianday(r.promised_date) THEN 1 ELSE 0 END) AS late_orders
    FROM fact_purchase_receipts r
    JOIN dim_suppliers s ON r.supplier_id = s.supplier_id
    GROUP BY s.supplier_id, s.supplier_name, s.supplier_tier
)
SELECT 
    supplier_name,
    supplier_tier,
    total_orders,
    ROUND(total_procurement_spend, 2) AS total_spend_cad,
    total_received_qty,
    total_rejected_qty,
    ROUND((CAST(total_rejected_qty AS REAL) / total_received_qty) * 100, 2) || '%' AS defect_rate_pct,
    ROUND(((total_orders - late_orders) * 100.0) / total_orders, 1) || '%' AS on_time_delivery_pct,
    ROUND(avg_delay_days, 1) AS avg_lead_time_delay_days,
    CASE 
        WHEN (CAST(total_rejected_qty AS REAL) / total_received_qty) > 0.03 OR avg_delay_days > 5 THEN 'HIGH RISK (Contract Audit Required)'
        WHEN avg_delay_days > 0 OR (CAST(total_rejected_qty AS REAL) / total_received_qty) > 0.01 THEN 'MODERATE RISK (Monitor Performance)'
        ELSE 'LOW RISK (Preferred Tier 1 Supplier)'
    END AS vendor_risk_status
FROM supplier_performance_base
ORDER BY total_procurement_spend DESC;

```

### 3. SCM Inventory Optimization Engine (ROP, DOS & Excess Capital)

Calculates replenishment math across warehouse locations to isolate stockout threats and capital bloat:

```sql
WITH sku_pareto_base AS (
    SELECT 
        p.product_id,
        p.product_name,
        p.category,
        p.unit_cost_cad,
        SUM(r.total_spend_cad) AS product_total_spend,
        ROUND((SUM(SUM(r.total_spend_cad)) OVER (
            ORDER BY SUM(r.total_spend_cad) DESC 
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) / SUM(SUM(r.total_spend_cad)) OVER ()) * 100, 2) AS cumulative_spend_pct
    FROM fact_purchase_receipts r
    JOIN dim_products p ON r.product_id = p.product_id
    GROUP BY p.product_id, p.product_name, p.category, p.unit_cost_cad
),
pareto_classified AS (
    SELECT 
        product_id,
        product_name,
        category,
        unit_cost_cad,
        product_total_spend,
        CASE 
            WHEN cumulative_spend_pct <= 80.0 THEN 'Class A'
            WHEN cumulative_spend_pct <= 95.0 THEN 'Class B'
            ELSE 'Class C'
        END AS abc_class
    FROM sku_pareto_base
)
SELECT 
    i.warehouse_location,
    p.abc_class,
    i.product_id,
    p.product_name,
    i.current_stock_qty,
    i.avg_daily_demand,
    i.lead_time_days,
    i.safety_stock_qty,
    ROUND(i.current_stock_qty / i.avg_daily_demand, 1) AS days_of_supply,
    ROUND((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty, 1) AS reorder_point_rop,
    CASE 
        WHEN i.current_stock_qty <= i.safety_stock_qty THEN '🔴 CRITICAL: Stockout Risk'
        WHEN i.current_stock_qty <= ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty) THEN '🟡 REORDER TRIGGERED'
        WHEN i.current_stock_qty > (2 * ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty)) THEN '🔵 OVERSTOCKED (Capital Bloat)'
        ELSE '🟢 OPTIMAL'
    END AS inventory_health_status,
    CASE 
        WHEN i.current_stock_qty > (2 * ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty)) 
        THEN ROUND((i.current_stock_qty - (2 * ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty))) * p.unit_cost_cad, 2)
        ELSE 0.00
    END AS excess_capital_locked_cad
FROM fact_inventory_levels i
JOIN pareto_classified p ON i.product_id = p.product_id
ORDER BY 
    CASE abc_class WHEN 'Class A' THEN 1 WHEN 'Class B' THEN 2 ELSE 3 END,
    excess_capital_locked_cad DESC;

```

<br>

## 💡 Strategic Recommendations for Procurement & Operations

* **Vendor SLA Enforcement:** Issue a formal contract audit to *Nordic Pump Systems* to establish a localized stocking buffer in Calgary, reducing transit lead times from 35 days to 12 days.
* **Quality Volume Re-Allocation:** Shift polymer purchase orders away from *Pacific Polymer Solutions* (5.00% defect rate) to qualified Tier 1 suppliers until root-cause manufacturing audits are passed.
* **Working Capital Rebalancing:** Execute an immediate drawdown on overstocked Class C inventory in Saskatoon and Vancouver to recover **$52,500 CAD** in locked operating capital, reallocating funds to secure emergency safety stock for Class A Mud Pumps in Calgary.

<br>

## 📁 Repository Structure

```text
.
├── README.md                           <-- Executive Case Study
├── 01_schema_and_data_seed.sql         <-- Relational Database DDL & 40-Receipt Seed Data
├── 02_procurement_analytics.sql        <-- Pareto ABC & Supplier Scorecard SQL Engine
├── 03_inventory_optimization.sql       <-- ROP, DOS & Working Capital SQL Engine
├── Supplier_Scorecard_Inventory_Optimization.pbix <-- Interactive Power BI Report
├── dashboard_screenshot.png            <-- Executive Power BI Layout Visual
├── data_model_schema.png               <-- Star Schema Architecture Visual
├── dim_suppliers.csv                   <-- Raw Dimension: Suppliers
├── dim_products.csv                    <-- Raw Dimension: Industrial SKUs
├── fact_purchase_receipts.csv          <-- Raw Fact: Procurement Transactions
└── fact_inventory_levels.csv           <-- Raw Fact: Warehouse Inventory Levels

```
