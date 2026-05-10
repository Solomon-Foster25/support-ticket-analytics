# Support Ticket Analytics

A SQL analytics project simulating a SaaS customer support operation. The database models customers, agents, products, and tickets with full event history, and the queries answer the questions a support team actually asks: where are we slow, which customers are struggling, which products generate the most pain, and how are agents performing.

## Project Overview

Built to demonstrate practical SQL skills relevant to technical support and analytics roles, including:

- Schema design with foreign keys, constraints, and indexes
- Multi-table JOINs across 5 related tables
- Aggregations, window-style calculations, and conditional counting
- CTEs (Common Table Expressions) and subqueries
- Date/time analysis and aging reports
- SLA and CSAT metric calculations

## Tech Stack

- **SQLite** for the database
- **Python** for data generation
- **SQL** for analysis (10 documented queries)

## Schema

Five tables modeling a typical SaaS support operation:

- `products` — catalog of supported products with plan tiers
- `agents` — support agents organized by tier (Tier 1/2/3)
- `customers` — companies on Free/Pro/Enterprise plans
- `tickets` — support tickets with priority, status, CSAT scores
- `ticket_events` — full event log (created, assigned, escalated, resolved)

The seeded database contains 5 products, 7 agents, 50 customers, 500 tickets, and 1,400+ events spanning 6 months.

## Sample Queries

The `queries.sql` file contains 10 analysis queries answering real support questions:

1. **Resolution rate by priority** — health check across priority tiers
2. **Average time-to-resolution** — SLA tracking with min/max ranges
3. **Top customers by ticket volume** — identifying customers who may need CSM intervention
4. **Agent performance dashboard** — tickets handled, resolution time, CSAT
5. **Product health report** — which products generate the most critical tickets
6. **Monthly ticket trend** — time-series analysis for capacity planning
7. **Aging report** — unresolved tickets open more than 7 days
8. **Above-average customers** — outlier detection using nested subqueries
9. **Tier 1 escalation rate** — coaching opportunities surfaced via CTE
10. **CSAT by plan tier** — satisfaction analysis across customer segments

## Example Output

**Resolution time by priority:**
```
Urgent  | 4.4 hours avg  (1.0 min - 8.0 max)
High    | 15.0 hours avg (4.0 min - 24.0 max)
Medium  | 39.6 hours avg (8.0 min - 72.0 max)
Low     | 95.2 hours avg (24.0 min - 168.0 max)
```

**Aging report (top urgent issues):**
```
Ticket 335 | API rate limit questions    | Weyland-Yutani | 167 days open
Ticket 429 | SAML configuration error    | Compu-Global   | 145 days open
Ticket 113 | Cannot invite new users     | Frosty Palace  | 128 days open
```

## Setup

```bash
# Generate the database
python3 seed.py

# Run all queries
sqlite3 support.db < queries.sql

# Or run interactively
sqlite3 support.db
```

## Project Structure

```
support-ticket-analytics/
├── schema.sql      # Table definitions and indexes
├── seed.py         # Synthetic data generator
├── queries.sql     # 10 analysis queries with documentation
├── support.db      # Generated SQLite database
└── README.md
```

## What This Demonstrates

This project mirrors the day-to-day work of a Technical Support Engineer or Support Analyst: investigating customer issues, querying internal databases to find root causes, and generating reports for engineering and leadership. The schema is realistic enough to extend with additional features like SLA breach tracking, agent shift scheduling, or knowledge base linking.
