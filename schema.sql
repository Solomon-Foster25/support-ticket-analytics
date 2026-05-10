-- Support Ticket Analytics Database Schema
-- Models a typical SaaS support operation

DROP TABLE IF EXISTS ticket_events;
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS agents;
DROP TABLE IF EXISTS products;

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    tier TEXT CHECK(tier IN ('Free', 'Pro', 'Enterprise'))
);

CREATE TABLE agents (
    agent_id INTEGER PRIMARY KEY,
    agent_name TEXT NOT NULL,
    team TEXT CHECK(team IN ('Tier 1', 'Tier 2', 'Tier 3')),
    hire_date DATE NOT NULL
);

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    company_name TEXT NOT NULL,
    plan TEXT CHECK(plan IN ('Free', 'Pro', 'Enterprise')),
    signup_date DATE NOT NULL
);

CREATE TABLE tickets (
    ticket_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    agent_id INTEGER,
    product_id INTEGER NOT NULL,
    subject TEXT NOT NULL,
    priority TEXT CHECK(priority IN ('Low', 'Medium', 'High', 'Urgent')),
    status TEXT CHECK(status IN ('Open', 'In Progress', 'Resolved', 'Closed', 'Escalated')),
    created_at DATETIME NOT NULL,
    resolved_at DATETIME,
    csat_score INTEGER CHECK(csat_score BETWEEN 1 AND 5),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (agent_id) REFERENCES agents(agent_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE ticket_events (
    event_id INTEGER PRIMARY KEY,
    ticket_id INTEGER NOT NULL,
    event_type TEXT CHECK(event_type IN ('created', 'assigned', 'escalated', 'resolved', 'reopened')),
    event_at DATETIME NOT NULL,
    notes TEXT,
    FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
);

CREATE INDEX idx_tickets_status ON tickets(status);
CREATE INDEX idx_tickets_priority ON tickets(priority);
CREATE INDEX idx_tickets_created ON tickets(created_at);
