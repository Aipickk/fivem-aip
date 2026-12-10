-- EN: Optional: tables are created automatically on first start.
-- FR : Facultatif : les tables sont créées automatiquement au premier démarrage.

CREATE TABLE IF NOT EXISTS aip_commerces (
        id VARCHAR(20) NOT NULL PRIMARY KEY,
        owner VARCHAR(64) NOT NULL,
        owner_name VARCHAR(100) DEFAULT NULL,
        name VARCHAR(60) DEFAULT NULL,
        balance INT NOT NULL DEFAULT 0,
        is_open TINYINT(1) NOT NULL DEFAULT 1);

CREATE TABLE IF NOT EXISTS aip_commerces_employees (
        shop_id VARCHAR(20) NOT NULL,
        identifier VARCHAR(64) NOT NULL,
        name VARCHAR(100) DEFAULT NULL,
        grade TINYINT NOT NULL DEFAULT 1,
        PRIMARY KEY (shop_id, identifier));

CREATE TABLE IF NOT EXISTS aip_commerces_prices (
        shop_id VARCHAR(20) NOT NULL,
        item VARCHAR(100) NOT NULL,
        price INT NOT NULL,
        PRIMARY KEY (shop_id, item));

CREATE TABLE IF NOT EXISTS aip_commerces_logs (
        id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        shop_id VARCHAR(20) NOT NULL,
        kind VARCHAR(20) NOT NULL,
        text VARCHAR(255) NOT NULL,
        amount INT NOT NULL DEFAULT 0,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX (shop_id));
