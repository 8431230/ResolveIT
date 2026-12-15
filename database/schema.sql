-- ============================================================
-- ResolveIT Database Setup & Migration Script (MySQL 8.0+)
-- Safe and idempotent: preserves all existing users and tickets.
-- ============================================================

CREATE DATABASE IF NOT EXISTS resolveit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE resolveit;

-- 1. Users table: stores standard users (USER) and administrators (ADMIN)
CREATE TABLE IF NOT EXISTS users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'USER',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2. Complaints table: stores IT support tickets and latest resolution summary
CREATE TABLE IF NOT EXISTS complaints (
    complaint_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    assigned_admin_id INT NULL,
    title VARCHAR(150) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(50),
    priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
    status VARCHAR(30) NOT NULL DEFAULT 'Pending',
    admin_response TEXT NULL,
    resolution_notes TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    CONSTRAINT fk_complaints_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_complaints_assigned_admin
        FOREIGN KEY (assigned_admin_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3. Ticket responses / history table: audit trail of admin triage & responses
CREATE TABLE IF NOT EXISTS ticket_responses (
    response_id INT PRIMARY KEY AUTO_INCREMENT,
    complaint_id INT NOT NULL,
    admin_id INT NOT NULL,
    status_from VARCHAR(30),
    status_to VARCHAR(30) NOT NULL,
    priority_to VARCHAR(20) NOT NULL,
    admin_response TEXT NULL,
    resolution_notes TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_response_complaint
        FOREIGN KEY (complaint_id) REFERENCES complaints(complaint_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_response_admin
        FOREIGN KEY (admin_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4. Safe idempotent column & constraint migration for existing databases
DROP PROCEDURE IF EXISTS resolveit_migrate_schema;
DELIMITER $$
CREATE PROCEDURE resolveit_migrate_schema()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'users' AND COLUMN_NAME = 'created_at'
    ) THEN
        ALTER TABLE users ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND COLUMN_NAME = 'assigned_admin_id'
    ) THEN
        ALTER TABLE complaints ADD COLUMN assigned_admin_id INT NULL AFTER user_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND COLUMN_NAME = 'admin_response'
    ) THEN
        ALTER TABLE complaints ADD COLUMN admin_response TEXT NULL AFTER status;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND COLUMN_NAME = 'resolution_notes'
    ) THEN
        ALTER TABLE complaints ADD COLUMN resolution_notes TEXT NULL AFTER admin_response;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND COLUMN_NAME = 'updated_at'
    ) THEN
        ALTER TABLE complaints ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND COLUMN_NAME = 'resolved_at'
    ) THEN
        ALTER TABLE complaints ADD COLUMN resolved_at TIMESTAMP NULL AFTER updated_at;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
        WHERE CONSTRAINT_SCHEMA = 'resolveit' AND TABLE_NAME = 'complaints' AND CONSTRAINT_NAME = 'fk_complaints_assigned_admin'
    ) THEN
        ALTER TABLE complaints
            ADD CONSTRAINT fk_complaints_assigned_admin
            FOREIGN KEY (assigned_admin_id) REFERENCES users(user_id)
            ON UPDATE CASCADE ON DELETE SET NULL;
    END IF;
END$$
DELIMITER ;

CALL resolveit_migrate_schema();
DROP PROCEDURE IF EXISTS resolveit_migrate_schema;

-- ============================================================
-- Optional: Initialize or promote the first Admin account
-- Or run CLI: com.resolveit.connection.CreateAdmin
-- ============================================================
-- UPDATE users SET role = 'ADMIN' WHERE email = 'admin@example.com';
