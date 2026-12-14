CREATE TABLE platform_audit (
    id SERIAL PRIMARY KEY,
    event_name VARCHAR(50) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO platform_audit (event_name) VALUES ('Database initialized via CI');
