"""
Seed data generator for the Support Ticket Analytics database.
Creates realistic synthetic data spanning 6 months of support operations.
"""
import sqlite3
import random
from datetime import datetime, timedelta

random.seed(42)  # Reproducible data

conn = sqlite3.connect('support.db')
cur = conn.cursor()

# Load schema
with open('schema.sql', 'r') as f:
    cur.executescript(f.read())

# Products
products = [
    (1, 'Analytics Dashboard', 'Pro'),
    (2, 'API Gateway', 'Enterprise'),
    (3, 'Email Integration', 'Free'),
    (4, 'Reporting Suite', 'Pro'),
    (5, 'SSO Add-on', 'Enterprise'),
]
cur.executemany('INSERT INTO products VALUES (?, ?, ?)', products)

# Agents
agents = [
    (1, 'Maya Chen', 'Tier 1', '2024-01-15'),
    (2, 'James Okafor', 'Tier 1', '2024-03-20'),
    (3, 'Priya Patel', 'Tier 1', '2024-06-10'),
    (4, 'Diego Ramirez', 'Tier 2', '2023-08-05'),
    (5, 'Sarah Kim', 'Tier 2', '2023-11-12'),
    (6, 'Marcus Webb', 'Tier 3', '2022-05-18'),
    (7, 'Lena Volkov', 'Tier 3', '2022-09-01'),
]
cur.executemany('INSERT INTO agents VALUES (?, ?, ?, ?)', agents)

# Customers (50 of them)
companies = ['Acme Corp', 'Globex', 'Initech', 'Umbrella', 'Hooli', 'Pied Piper',
             'Stark Industries', 'Wayne Enterprises', 'Cyberdyne', 'Wonka Industries',
             'Soylent', 'Tyrell Corp', 'Weyland-Yutani', 'Massive Dynamic', 'Oscorp',
             'Aperture Science', 'Black Mesa', 'Vault-Tec', 'InGen', 'Gringotts',
             'Dunder Mifflin', 'Vandelay', 'Bluth Company', 'Pendant Publishing',
             'Sterling Cooper', 'Los Pollos Hermanos', 'Buy More', 'Pawnee Parks',
             'Sabre', 'Prestige Worldwide', 'Krusty Krab', 'Planet Express',
             'Hudsucker Industries', 'Spacely Sprockets', 'Cogswell Cogs',
             'Genco Olive Oil', 'Bluestar Airlines', 'Teldar Paper', 'Anderson Tape',
             'Wernham Hogg', 'Reynholm Industries', 'Paper Street Soap', 'Compu-Global',
             'Kwik-E-Mart', 'Globo Gym', 'Average Joe Gym', 'Slate Magazine',
             'Frosty Palace', 'Mooby Corp', 'Quick Stop']

plans = ['Free', 'Pro', 'Enterprise']
plan_weights = [0.5, 0.35, 0.15]

customers_data = []
for i, company in enumerate(companies, 1):
    plan = random.choices(plans, weights=plan_weights)[0]
    days_ago = random.randint(30, 730)
    signup = (datetime.now() - timedelta(days=days_ago)).strftime('%Y-%m-%d')
    customers_data.append((i, company, plan, signup))
cur.executemany('INSERT INTO customers VALUES (?, ?, ?, ?)', customers_data)

# Tickets - 6 months of data, ~500 tickets
ticket_subjects = [
    ('Cannot log in to dashboard', 'Analytics Dashboard'),
    ('API returning 500 errors', 'API Gateway'),
    ('SSO login redirect loop', 'SSO Add-on'),
    ('Email integration not syncing', 'Email Integration'),
    ('Report export failing', 'Reporting Suite'),
    ('Password reset email not received', 'Analytics Dashboard'),
    ('API rate limit questions', 'API Gateway'),
    ('Dashboard loading slowly', 'Analytics Dashboard'),
    ('SAML configuration error', 'SSO Add-on'),
    ('Missing data in monthly report', 'Reporting Suite'),
    ('Webhook events not firing', 'API Gateway'),
    ('Calendar sync broken', 'Email Integration'),
    ('Cannot invite new users', 'Analytics Dashboard'),
    ('Billing question about Pro plan', 'Analytics Dashboard'),
    ('CSV export corrupted', 'Reporting Suite'),
]

priorities = ['Low', 'Medium', 'High', 'Urgent']
priority_weights = [0.3, 0.4, 0.2, 0.1]
statuses = ['Resolved', 'Closed', 'Open', 'In Progress', 'Escalated']
status_weights = [0.55, 0.25, 0.08, 0.07, 0.05]

product_lookup = {p[1]: p[0] for p in products}

tickets_data = []
events_data = []
event_id = 1

for ticket_id in range(1, 501):
    subject, product_name = random.choice(ticket_subjects)
    product_id = product_lookup[product_name]
    customer_id = random.randint(1, 50)
    priority = random.choices(priorities, weights=priority_weights)[0]
    status = random.choices(statuses, weights=status_weights)[0]

    # Created within last 180 days
    days_ago = random.randint(1, 180)
    hours_ago = random.randint(0, 23)
    created = datetime.now() - timedelta(days=days_ago, hours=hours_ago)

    # Agent assignment - higher priority more likely to get senior agent
    if priority == 'Urgent':
        agent_id = random.choice([4, 5, 6, 7])
    elif priority == 'High':
        agent_id = random.choice([2, 3, 4, 5, 6])
    else:
        agent_id = random.randint(1, 7)

    # Resolution time depends on priority
    if status in ('Resolved', 'Closed'):
        if priority == 'Urgent':
            resolution_hours = random.randint(1, 8)
        elif priority == 'High':
            resolution_hours = random.randint(4, 24)
        elif priority == 'Medium':
            resolution_hours = random.randint(8, 72)
        else:
            resolution_hours = random.randint(24, 168)
        resolved = created + timedelta(hours=resolution_hours)
        # CSAT skewed positive but not perfect
        csat = random.choices([1, 2, 3, 4, 5], weights=[0.05, 0.08, 0.15, 0.32, 0.40])[0]
    else:
        resolved = None
        csat = None

    tickets_data.append((
        ticket_id, customer_id, agent_id, product_id, subject,
        priority, status,
        created.strftime('%Y-%m-%d %H:%M:%S'),
        resolved.strftime('%Y-%m-%d %H:%M:%S') if resolved else None,
        csat
    ))

    # Generate event log
    events_data.append((event_id, ticket_id, 'created', created.strftime('%Y-%m-%d %H:%M:%S'), None))
    event_id += 1

    assigned_at = created + timedelta(minutes=random.randint(5, 120))
    events_data.append((event_id, ticket_id, 'assigned', assigned_at.strftime('%Y-%m-%d %H:%M:%S'), f'Assigned to agent {agent_id}'))
    event_id += 1

    if status == 'Escalated':
        esc_at = created + timedelta(hours=random.randint(2, 24))
        events_data.append((event_id, ticket_id, 'escalated', esc_at.strftime('%Y-%m-%d %H:%M:%S'), 'Escalated to Tier 2'))
        event_id += 1

    if resolved:
        events_data.append((event_id, ticket_id, 'resolved', resolved.strftime('%Y-%m-%d %H:%M:%S'), None))
        event_id += 1

cur.executemany('INSERT INTO tickets VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', tickets_data)
cur.executemany('INSERT INTO ticket_events VALUES (?, ?, ?, ?, ?)', events_data)

conn.commit()

# Verify
print("Database seeded successfully.")
print(f"Products: {cur.execute('SELECT COUNT(*) FROM products').fetchone()[0]}")
print(f"Agents: {cur.execute('SELECT COUNT(*) FROM agents').fetchone()[0]}")
print(f"Customers: {cur.execute('SELECT COUNT(*) FROM customers').fetchone()[0]}")
print(f"Tickets: {cur.execute('SELECT COUNT(*) FROM tickets').fetchone()[0]}")
print(f"Events: {cur.execute('SELECT COUNT(*) FROM ticket_events').fetchone()[0]}")

conn.close()
