-- ============================================================
-- Support Ticket Analytics - Investigation & Reporting Queries
-- ============================================================
-- These queries answer the kind of questions a TSE or support
-- manager asks every day: where are we slow, which customers
-- are struggling, which products have quality issues, etc.

-- ------------------------------------------------------------
-- 1. Ticket volume and resolution rate by priority
-- ------------------------------------------------------------
-- Quick health check: how are we doing across priority levels?
SELECT
    priority,
    COUNT(*) AS total_tickets,
    SUM(CASE WHEN status IN ('Resolved', 'Closed') THEN 1 ELSE 0 END) AS resolved,
    ROUND(
        100.0 * SUM(CASE WHEN status IN ('Resolved', 'Closed') THEN 1 ELSE 0 END) / COUNT(*),
        1
    ) AS resolution_rate_pct
FROM tickets
GROUP BY priority
ORDER BY
    CASE priority
        WHEN 'Urgent' THEN 1
        WHEN 'High' THEN 2
        WHEN 'Medium' THEN 3
        WHEN 'Low' THEN 4
    END;

-- ------------------------------------------------------------
-- 2. Average time-to-resolution by priority (in hours)
-- ------------------------------------------------------------
-- Are we hitting our SLAs? Urgent should resolve fastest.
SELECT
    priority,
    COUNT(*) AS resolved_count,
    ROUND(
        AVG((julianday(resolved_at) - julianday(created_at)) * 24),
        1
    ) AS avg_resolution_hours,
    ROUND(
        MIN((julianday(resolved_at) - julianday(created_at)) * 24),
        1
    ) AS fastest_hours,
    ROUND(
        MAX((julianday(resolved_at) - julianday(created_at)) * 24),
        1
    ) AS slowest_hours
FROM tickets
WHERE resolved_at IS NOT NULL
GROUP BY priority
ORDER BY avg_resolution_hours;

-- ------------------------------------------------------------
-- 3. Top 10 customers by ticket volume
-- ------------------------------------------------------------
-- Which customers are hammering support? They may need a CSM check-in
-- or a product training session.
SELECT
    c.company_name,
    c.plan,
    COUNT(t.ticket_id) AS ticket_count,
    ROUND(AVG(t.csat_score), 2) AS avg_csat,
    SUM(CASE WHEN t.priority IN ('High', 'Urgent') THEN 1 ELSE 0 END) AS high_priority_count
FROM customers c
JOIN tickets t ON c.customer_id = t.customer_id
GROUP BY c.customer_id, c.company_name, c.plan
ORDER BY ticket_count DESC
LIMIT 10;

-- ------------------------------------------------------------
-- 4. Agent performance: tickets handled, resolution time, CSAT
-- ------------------------------------------------------------
-- Performance review fuel. Who's crushing it, who needs coaching?
SELECT
    a.agent_name,
    a.team,
    COUNT(t.ticket_id) AS tickets_handled,
    ROUND(
        AVG((julianday(t.resolved_at) - julianday(t.created_at)) * 24),
        1
    ) AS avg_resolution_hours,
    ROUND(AVG(t.csat_score), 2) AS avg_csat,
    SUM(CASE WHEN t.csat_score = 5 THEN 1 ELSE 0 END) AS five_star_ratings
FROM agents a
LEFT JOIN tickets t ON a.agent_id = t.agent_id AND t.resolved_at IS NOT NULL
GROUP BY a.agent_id, a.agent_name, a.team
ORDER BY a.team, avg_csat DESC;

-- ------------------------------------------------------------
-- 5. Product health: which products generate the most pain?
-- ------------------------------------------------------------
-- Engineering wants to know where to invest.
SELECT
    p.product_name,
    p.tier,
    COUNT(t.ticket_id) AS ticket_count,
    SUM(CASE WHEN t.priority IN ('High', 'Urgent') THEN 1 ELSE 0 END) AS critical_tickets,
    ROUND(AVG(t.csat_score), 2) AS avg_csat,
    SUM(CASE WHEN t.status = 'Escalated' THEN 1 ELSE 0 END) AS escalations
FROM products p
JOIN tickets t ON p.product_id = t.product_id
GROUP BY p.product_id, p.product_name, p.tier
ORDER BY critical_tickets DESC;

-- ------------------------------------------------------------
-- 6. Monthly ticket trend (last 6 months)
-- ------------------------------------------------------------
-- Are we trending up or down? Time-series for capacity planning.
SELECT
    strftime('%Y-%m', created_at) AS month,
    COUNT(*) AS tickets_created,
    SUM(CASE WHEN priority = 'Urgent' THEN 1 ELSE 0 END) AS urgent,
    SUM(CASE WHEN priority = 'High' THEN 1 ELSE 0 END) AS high,
    SUM(CASE WHEN status = 'Escalated' THEN 1 ELSE 0 END) AS escalated
FROM tickets
GROUP BY strftime('%Y-%m', created_at)
ORDER BY month;

-- ------------------------------------------------------------
-- 7. Unresolved tickets aging report (open > 7 days)
-- ------------------------------------------------------------
-- The "what's stuck?" query. Every TSE needs this one.
SELECT
    t.ticket_id,
    t.subject,
    t.priority,
    t.status,
    c.company_name,
    a.agent_name,
    ROUND(julianday('now') - julianday(t.created_at), 1) AS days_open
FROM tickets t
JOIN customers c ON t.customer_id = c.customer_id
LEFT JOIN agents a ON t.agent_id = a.agent_id
WHERE t.status NOT IN ('Resolved', 'Closed')
  AND julianday('now') - julianday(t.created_at) > 7
ORDER BY
    CASE t.priority
        WHEN 'Urgent' THEN 1
        WHEN 'High' THEN 2
        WHEN 'Medium' THEN 3
        WHEN 'Low' THEN 4
    END,
    days_open DESC;

-- ------------------------------------------------------------
-- 8. Customers above average ticket volume (subquery)
-- ------------------------------------------------------------
-- Finding outliers using a subquery.
SELECT
    c.company_name,
    c.plan,
    COUNT(t.ticket_id) AS ticket_count
FROM customers c
JOIN tickets t ON c.customer_id = t.customer_id
GROUP BY c.customer_id, c.company_name, c.plan
HAVING COUNT(t.ticket_id) > (
    SELECT AVG(ticket_count)
    FROM (
        SELECT COUNT(*) AS ticket_count
        FROM tickets
        GROUP BY customer_id
    )
)
ORDER BY ticket_count DESC;

-- ------------------------------------------------------------
-- 9. Escalation rate by Tier 1 agent (CTE)
-- ------------------------------------------------------------
-- Who's escalating too much? Maybe needs more training, or
-- maybe they're catching real issues. CTE for readability.
WITH agent_stats AS (
    SELECT
        a.agent_id,
        a.agent_name,
        COUNT(t.ticket_id) AS total_tickets,
        SUM(CASE WHEN t.status = 'Escalated' THEN 1 ELSE 0 END) AS escalated_tickets
    FROM agents a
    JOIN tickets t ON a.agent_id = t.agent_id
    WHERE a.team = 'Tier 1'
    GROUP BY a.agent_id, a.agent_name
)
SELECT
    agent_name,
    total_tickets,
    escalated_tickets,
    ROUND(100.0 * escalated_tickets / total_tickets, 1) AS escalation_rate_pct
FROM agent_stats
ORDER BY escalation_rate_pct DESC;

-- ------------------------------------------------------------
-- 10. CSAT correlation: does plan tier affect satisfaction?
-- ------------------------------------------------------------
-- Are paying customers happier? They probably should be.
SELECT
    c.plan,
    COUNT(t.ticket_id) AS resolved_tickets,
    ROUND(AVG(t.csat_score), 2) AS avg_csat,
    ROUND(
        100.0 * SUM(CASE WHEN t.csat_score >= 4 THEN 1 ELSE 0 END) / COUNT(t.ticket_id),
        1
    ) AS positive_csat_pct
FROM customers c
JOIN tickets t ON c.customer_id = t.customer_id
WHERE t.csat_score IS NOT NULL
GROUP BY c.plan
ORDER BY
    CASE c.plan
        WHEN 'Enterprise' THEN 1
        WHEN 'Pro' THEN 2
        WHEN 'Free' THEN 3
    END;
