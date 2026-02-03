-- ============================
-- NETTOYAGE (ordre inverse des dépendances)
-- ============================

DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS slots_garage CASCADE;
DROP TABLE IF EXISTS paiements CASCADE;
DROP TABLE IF EXISTS reparation_interventions CASCADE;
DROP TABLE IF EXISTS reparations CASCADE;
DROP TABLE IF EXISTS interventions CASCADE;
DROP TABLE IF EXISTS voitures CASCADE;
DROP TABLE IF EXISTS utilisateurs CASCADE;

-- ============================
-- TABLE : utilisateurs
-- ============================

CREATE TABLE utilisateurs (
    id_utilisateur     SERIAL PRIMARY KEY,
    nom                VARCHAR(100) NOT NULL,
    email              VARCHAR(150) UNIQUE NOT NULL,
    mot_de_passe       VARCHAR(255) NOT NULL,
    role               VARCHAR(20) NOT NULL CHECK (role IN ('CLIENT', 'GARAGE')),
    date_creation      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================
-- TABLE : voitures
-- ============================

CREATE TABLE voitures (
    id_voiture         SERIAL PRIMARY KEY,
    id_utilisateur     INT NOT NULL,
    marque             VARCHAR(100) NOT NULL,
    modele             VARCHAR(100) NOT NULL,
    immatriculation    VARCHAR(50) UNIQUE NOT NULL,
    date_creation      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_voiture_utilisateur
        FOREIGN KEY (id_utilisateur)
        REFERENCES utilisateurs(id_utilisateur)
        ON DELETE CASCADE
);

-- ============================
-- TABLE : interventions (fixes)
-- ============================

CREATE TABLE interventions (
    id_intervention    SERIAL PRIMARY KEY,
    nom                VARCHAR(100) NOT NULL,
    prix               NUMERIC(10,2) NOT NULL CHECK (prix >= 0),
    duree_seconde      INT NOT NULL CHECK (duree_seconde > 0)
);

-- ============================
-- TABLE : reparations
-- ============================

CREATE TABLE reparations (
    id_reparation      SERIAL PRIMARY KEY,
    id_voiture         INT NOT NULL,
    statut             VARCHAR(30) NOT NULL 
        CHECK (statut IN ('EN_ATTENTE', 'EN_REPARATION', 'TERMINEE', 'PAYEE')),
    slot_reparation    INT CHECK (slot_reparation IN (1, 2)),
    date_creation      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    date_fin           TIMESTAMP,

    CONSTRAINT fk_reparation_voiture
        FOREIGN KEY (id_voiture)
        REFERENCES voitures(id_voiture)
        ON DELETE CASCADE
);

-- ============================
-- TABLE : reparation_interventions
-- ============================

CREATE TABLE reparation_interventions (
    id_reparation_intervention  SERIAL PRIMARY KEY,
    id_reparation               INT NOT NULL,
    id_intervention             INT NOT NULL,
    statut                      VARCHAR(30) NOT NULL
        CHECK (statut IN ('EN_ATTENTE', 'EN_COURS', 'TERMINEE')),
    progression                 INT DEFAULT 0 CHECK (progression BETWEEN 0 AND 100),

    CONSTRAINT fk_ri_reparation
        FOREIGN KEY (id_reparation)
        REFERENCES reparations(id_reparation)
        ON DELETE CASCADE,

    CONSTRAINT fk_ri_intervention
        FOREIGN KEY (id_intervention)
        REFERENCES interventions(id_intervention)
);

-- ============================
-- TABLE : paiements
-- ============================

CREATE TABLE paiements (
    id_paiement        SERIAL PRIMARY KEY,
    id_reparation      INT NOT NULL,
    montant            NUMERIC(10,2) NOT NULL CHECK (montant >= 0),
    statut             VARCHAR(30) NOT NULL 
        CHECK (statut IN ('EN_ATTENTE', 'PAYE')),
    methode            VARCHAR(30),
    date_paiement      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_paiement_reparation
        FOREIGN KEY (id_reparation)
        REFERENCES reparations(id_reparation)
        ON DELETE CASCADE
);

-- ============================
-- TABLE : slots_garage
-- ============================

CREATE TABLE slots_garage (
    id_slot        SERIAL PRIMARY KEY,
    type_slot      VARCHAR(20) NOT NULL 
        CHECK (type_slot IN ('REPARATION', 'ATTENTE')),
    id_reparation  INT UNIQUE,
    occupe         BOOLEAN DEFAULT false,

    CONSTRAINT fk_slot_reparation
        FOREIGN KEY (id_reparation)
        REFERENCES reparations(id_reparation)
        ON DELETE SET NULL
);

-- ============================
-- TABLE : notifications
-- ============================

CREATE TABLE notifications (
    id_notification    SERIAL PRIMARY KEY,
    id_utilisateur     INT NOT NULL,
    message            TEXT NOT NULL,
    lu                 BOOLEAN DEFAULT false,
    date_creation      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notification_utilisateur
        FOREIGN KEY (id_utilisateur)
        REFERENCES utilisateurs(id_utilisateur)
        ON DELETE CASCADE
);

-- ============================
-- DONNÉES INITIALES
-- ============================

-- Utilisateur GARAGE par défaut
INSERT INTO utilisateurs (nom, email, mot_de_passe, role)
VALUES ('Garage Central', 'garage@garage.com', 'garage123', 'GARAGE');

-- Slots du garage : 2 réparation + 1 attente
INSERT INTO slots_garage (type_slot) VALUES
('REPARATION'),
('REPARATION'),
('ATTENTE');

-- 8 interventions fixes
INSERT INTO interventions (nom, prix, duree_seconde) VALUES
('Frein', 120.00, 300),
('Vidange', 80.00, 240),
('Filtre', 40.00, 180),
('Batterie', 150.00, 360),
('Amortisseurs', 300.00, 600),
('Embrayage', 500.00, 900),
('Pneus', 200.00, 420),
('Système de refroidissement', 350.00, 720);
