-- MariaDB Database Schema DDL for MedPanel

CREATE DATABASE IF NOT EXISTS medpanel CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE medpanel;

-- -----------------------------------------------------
-- Table: users
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('admin', 'reseller', 'user') NOT NULL DEFAULT 'user',
    two_factor_secret VARCHAR(255) NULL,
    two_factor_confirmed_at TIMESTAMP NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_user_email (email)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: api_tokens
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS api_tokens (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    user_id CHAR(36) NOT NULL,
    name VARCHAR(255) NOT NULL,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    abilities JSON NULL,
    expires_at TIMESTAMP NULL,
    last_used_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_tokens_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: ssh_keys
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS ssh_keys (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    user_id CHAR(36) NOT NULL,
    label VARCHAR(255) NOT NULL,
    public_key TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_ssh_keys_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: servers
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS servers (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    name VARCHAR(255) NOT NULL,
    ip_address VARCHAR(45) NOT NULL UNIQUE,
    ssh_port INT NOT NULL DEFAULT 22,
    agent_port INT NOT NULL DEFAULT 2089,
    agent_token VARCHAR(255) NOT NULL, -- Encrypted Token
    status ENUM('active', 'offline', 'provisioning', 'error') NOT NULL DEFAULT 'provisioning',
    os_info VARCHAR(255) NULL,
    cpu_cores INT NULL,
    ram_total BIGINT NULL,
    disk_total BIGINT NULL,
    last_ping_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_server_ip (ip_address)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: websites
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS websites (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    server_id CHAR(36) NOT NULL,
    domain VARCHAR(255) NOT NULL UNIQUE,
    aliases JSON NULL, -- Subdomains or alternative names
    root_directory VARCHAR(255) NOT NULL,
    php_version VARCHAR(10) NOT NULL DEFAULT '8.2',
    ssl_enabled TINYINT(1) NOT NULL DEFAULT 0,
    status ENUM('active', 'suspended', 'creating') NOT NULL DEFAULT 'creating',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_websites_server FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_website_domain (domain)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: databases
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS databases (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    server_id CHAR(36) NOT NULL,
    name VARCHAR(64) NOT NULL,
    db_user VARCHAR(64) NOT NULL,
    db_password VARCHAR(255) NOT NULL, -- Encrypted DB password
    db_type ENUM('mysql', 'mariadb') NOT NULL DEFAULT 'mariadb',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_databases_server FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    UNIQUE KEY uq_server_db_name (server_id, name)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: ssl_certificates
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS ssl_certificates (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    website_id CHAR(36) NOT NULL,
    domain VARCHAR(255) NOT NULL,
    provider ENUM('letsencrypt', 'custom') NOT NULL DEFAULT 'letsencrypt',
    certificate_chain TEXT NOT NULL,
    private_key TEXT NOT NULL, -- Encrypted Private Key
    expires_at TIMESTAMP NOT NULL,
    auto_renew TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_ssl_certs_website FOREIGN KEY (website_id) REFERENCES websites(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: monitoring_metrics
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS monitoring_metrics (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    server_id CHAR(36) NOT NULL,
    cpu_usage FLOAT NOT NULL,
    ram_usage FLOAT NOT NULL,
    disk_usage FLOAT NOT NULL,
    network_in BIGINT UNSIGNED NOT NULL,
    network_out BIGINT UNSIGNED NOT NULL,
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_metrics_server FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_metrics_server_recorded (server_id, recorded_at)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: backups
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS backups (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    server_id CHAR(36) NOT NULL,
    website_id CHAR(36) NULL,
    backup_type ENUM('full', 'files', 'database') NOT NULL DEFAULT 'full',
    status ENUM('pending', 'running', 'completed', 'failed') NOT NULL DEFAULT 'pending',
    destination ENUM('local', 's3', 'sftp') NOT NULL DEFAULT 'local',
    file_path VARCHAR(255) NOT NULL,
    file_size BIGINT UNSIGNED NOT NULL DEFAULT 0,
    completed_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_backups_server FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    CONSTRAINT fk_backups_website FOREIGN KEY (website_id) REFERENCES websites(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: audit_logs
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_logs (
    id CHAR(36) NOT NULL PRIMARY KEY, -- UUID
    user_id CHAR(36) NULL,
    action VARCHAR(255) NOT NULL,
    target_type VARCHAR(50) NOT NULL,
    target_id CHAR(36) NULL,
    ip_address VARCHAR(45) NOT NULL,
    user_agent TEXT NOT NULL,
    payload JSON NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_audit_user_action (user_id, action)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- DNS: PowerDNS MariaDB Schema (Native DNSSEC)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS domains (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL UNIQUE,
    master VARCHAR(128) NULL,
    last_check INT NULL,
    type VARCHAR(6) NOT NULL, -- 'MASTER' or 'SLAVE'
    notified_serial INT UNSIGNED NULL,
    account VARCHAR(40) NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS records (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    domain_id INT NULL,
    name VARCHAR(255) NULL,
    type VARCHAR(10) NULL, -- 'A', 'AAAA', 'TXT', 'MX', etc.
    content VARCHAR(64000) NULL,
    ttl INT NULL,
    prio INT NULL,
    disabled TINYINT(1) DEFAULT 0,
    ordername VARCHAR(255) BINARY NULL,
    auth TINYINT(1) DEFAULT 1,
    CONSTRAINT fk_records_domain FOREIGN KEY (domain_id) REFERENCES domains(id) ON DELETE CASCADE,
    INDEX rec_name_index (name),
    INDEX nametype_index (name, type),
    INDEX idx_domain_id (domain_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS cryptokeys (
    id INT AUTO_INCREMENT PRIMARY KEY,
    domain_id INT NOT NULL,
    flags INT NOT NULL,
    active TINYINT(1) DEFAULT 1,
    published TINYINT(1) DEFAULT 1,
    content TEXT NULL,
    CONSTRAINT fk_crypto_domain FOREIGN KEY (domain_id) REFERENCES domains(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- MAIL SERVER: Postfix / Dovecot Schema
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS mail_domains (
    id CHAR(36) NOT NULL PRIMARY KEY,
    domain VARCHAR(255) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS mail_accounts (
    id CHAR(36) NOT NULL PRIMARY KEY,
    domain_id CHAR(36) NOT NULL,
    username VARCHAR(128) NOT NULL,
    password_hash VARCHAR(255) NOT NULL, -- Dovecot crypt hashes
    quota_kb INT NOT NULL DEFAULT 1048576, -- 1GB default
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mail_accounts_domain FOREIGN KEY (domain_id) REFERENCES mail_domains(id) ON DELETE CASCADE,
    UNIQUE KEY uq_email (username, domain_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS mail_aliases (
    id CHAR(36) NOT NULL PRIMARY KEY,
    domain_id CHAR(36) NOT NULL,
    source VARCHAR(128) NOT NULL,
    destination TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mail_aliases_domain FOREIGN KEY (domain_id) REFERENCES mail_domains(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- BACKUPS: Storage Credentials
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS backup_destinations (
    id CHAR(36) NOT NULL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    type ENUM('local', 's3', 'backblaze') NOT NULL DEFAULT 'local',
    bucket_name VARCHAR(255) NULL,
    endpoint VARCHAR(255) NULL,
    access_key VARCHAR(255) NULL,
    secret_key VARCHAR(255) NULL,
    region VARCHAR(100) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

