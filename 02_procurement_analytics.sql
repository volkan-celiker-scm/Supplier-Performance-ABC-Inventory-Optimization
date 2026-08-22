-- SQL Query 1: Pareto (80/20) Dynamic ABC Classification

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



-- SQL Query 2: Supplier Defect Rate & Lead-Time Reliability Scorecard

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
