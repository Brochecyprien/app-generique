
CREATE TABLE IF NOT EXISTS items (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT
);


INSERT INTO items (name, description) VALUES
    ('Premier item', 'Description du premier item de test')
ON CONFLICT DO NOTHING;

INSERT INTO items (name, description) VALUES
    ('Deuxième item', 'Description du deuxième item de test')
ON CONFLICT DO NOTHING;
