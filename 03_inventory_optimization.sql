-- SQL Query 3: Inventory Optimization Engine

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
    
    -- SCM Math 1: Days of Supply (DOS)
    ROUND(i.current_stock_qty / i.avg_daily_demand, 1) AS days_of_supply,
    
    -- SCM Math 2: Dynamic Reorder Point (ROP = Demand * Lead Time + Safety Stock)
    ROUND((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty, 1) AS reorder_point_rop,
    
    -- SCM Math 3: Replenishment & Stock Health Status
    CASE 
        WHEN i.current_stock_qty <= i.safety_stock_qty THEN '🔴 CRITICAL: Stockout Risk'
        WHEN i.current_stock_qty <= ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty) THEN '🟡 REORDER TRIGGERED'
        WHEN i.current_stock_qty > (2 * ((i.avg_daily_demand * i.lead_time_days) + i.safety_stock_qty)) THEN '🔵 OVERSTOCKED (Capital Bloat)'
        ELSE '🟢 OPTIMAL'
    END AS inventory_health_status,
    
    -- SCM Math 4: Excess Working Capital Locked in Overstocked Items (CAD)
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
