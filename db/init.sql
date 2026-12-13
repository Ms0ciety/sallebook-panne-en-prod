-- Création des tables et des données de départ.
-- Ce script est exécuté par PostgreSQL au PREMIER démarrage (base vide).

CREATE TABLE IF NOT EXISTS salles (
    code     VARCHAR(10) PRIMARY KEY,
    capacite INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS reservations (
    id      SERIAL PRIMARY KEY,
    salle   VARCHAR(10) NOT NULL REFERENCES salles(code),
    creneau VARCHAR(40) NOT NULL,
    email   VARCHAR(120) NOT NULL
);

INSERT INTO salles (code, capacite) VALUES
    ('A101', 12), ('B204', 30), ('C302', 20), ('LABO', 16), ('AMPHI', 120)
ON CONFLICT DO NOTHING;
