CREATE DATABASE IF NOT EXISTS dapkicks
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE dapkicks;

CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NOT NULL,
  password VARCHAR(255) NOT NULL,
  role ENUM('admin', 'customer') NOT NULL DEFAULT 'customer',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS categories (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  description TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categories_name (name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS products (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id INT UNSIGNED NOT NULL,
  name VARCHAR(150) NOT NULL,
  description TEXT NULL,
  price DECIMAL(10,2) NOT NULL,
  stock INT UNSIGNED NOT NULL DEFAULT 0,
  image_url VARCHAR(2048) NULL,
  image_public_id VARCHAR(255) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_products_category (category_id),
  KEY idx_products_name (name),
  CONSTRAINT chk_products_price CHECK (price > 0),
  CONSTRAINT fk_products_category
    FOREIGN KEY (category_id) REFERENCES categories (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS orders (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id INT UNSIGNED NOT NULL,
  total_price DECIMAL(12,2) NOT NULL,
  status ENUM('pending', 'processing', 'shipped', 'completed', 'cancelled')
    NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_orders_user_created (user_id, created_at),
  KEY idx_orders_status (status),
  CONSTRAINT chk_orders_total CHECK (total_price >= 0),
  CONSTRAINT fk_orders_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_items (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id INT UNSIGNED NOT NULL,
  product_id INT UNSIGNED NOT NULL,
  quantity INT UNSIGNED NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id),
  KEY idx_order_items_order (order_id),
  KEY idx_order_items_product (product_id),
  CONSTRAINT chk_order_items_quantity CHECK (quantity > 0),
  CONSTRAINT chk_order_items_price CHECK (price > 0),
  CONSTRAINT fk_order_items_order
    FOREIGN KEY (order_id) REFERENCES orders (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_order_items_product
    FOREIGN KEY (product_id) REFERENCES products (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

INSERT IGNORE INTO categories (name, description) VALUES
  ('Running', 'Sepatu sneakers untuk lari dan aktivitas outdoor'),
  ('Lifestyle', 'Sepatu sneakers kasual untuk penggunaan sehari-hari'),
  ('Basketball', 'Sepatu sneakers untuk aktivitas basket dan olahraga indoor'),
  ('Casual', 'Sepatu sneakers ringan untuk gaya santai'),
  ('Training', 'Sepatu sneakers serbaguna untuk latihan dan gym');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Air Max Red', 'Sneakers running merah dengan bantalan kaki yang nyaman.', 1899000.00, 18,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5816.png', NULL
FROM categories c
WHERE c.name = 'Running'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Air Max Red');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Adidas Ultraboost White', 'Sneakers putih responsif untuk lari harian dan olahraga.', 2350000.00, 15,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5823.png', NULL
FROM categories c
WHERE c.name = 'Running'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Adidas Ultraboost White');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Revolution Black', 'Sneakers hitam ringan dengan desain sporty dan fleksibel.', 1299000.00, 22,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5815.png', NULL
FROM categories c
WHERE c.name = 'Running'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Revolution Black');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Puma Velocity Gray', 'Sneakers running abu-abu dengan sol empuk untuk latihan.', 1450000.00, 14,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5814.png', NULL
FROM categories c
WHERE c.name = 'Running'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Puma Velocity Gray');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'New Balance Fresh Foam', 'Sneakers running biru dengan kenyamanan tinggi sepanjang hari.', 1799000.00, 16,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5813.png', NULL
FROM categories c
WHERE c.name = 'Running'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'New Balance Fresh Foam');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Converse Chuck Classic', 'Sneakers kanvas lifestyle klasik dengan tampilan timeless.', 999000.00, 25,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5812.png', NULL
FROM categories c
WHERE c.name = 'Lifestyle'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Converse Chuck Classic');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Dunk Low White', 'Sneakers lifestyle putih dengan siluet low-top modern.', 1790000.00, 12,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5811.png', NULL
FROM categories c
WHERE c.name = 'Lifestyle'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Dunk Low White');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Vans Old Skool Navy', 'Sneakers navy bergaya streetwear dengan side stripe ikonik.', 1150000.00, 20,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5810.png', NULL
FROM categories c
WHERE c.name = 'Lifestyle'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Vans Old Skool Navy');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Adidas Samba Beige', 'Sneakers lifestyle berwarna krem dengan sentuhan retro.', 1650000.00, 17,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5809.png', NULL
FROM categories c
WHERE c.name = 'Lifestyle'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Adidas Samba Beige');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Reebok Club C White', 'Sneakers lifestyle putih bersih untuk tampilan kasual elegan.', 1399000.00, 19,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5808.png', NULL
FROM categories c
WHERE c.name = 'Lifestyle'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Reebok Club C White');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Jordan Basketball', 'Sneakers basketball high-top dengan dukungan pergelangan kaki.', 2499000.00, 10,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5807.png', NULL
FROM categories c
WHERE c.name = 'Basketball'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Jordan Basketball');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Adidas Harden Vol', 'Sneakers basketball hitam dengan traksi kuat dan stabilitas baik.', 2299000.00, 11,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5806.png', NULL
FROM categories c
WHERE c.name = 'Basketball'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Adidas Harden Vol');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Under Armour Curry', 'Sneakers basketball ringan untuk pergerakan cepat di lapangan.', 2199000.00, 13,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5805.png', NULL
FROM categories c
WHERE c.name = 'Basketball'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Under Armour Curry');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Puma Triple Mid', 'Sneakers mid-top serbaguna dengan desain sporty modern.', 1890000.00, 14,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5827.png', NULL
FROM categories c
WHERE c.name = 'Basketball'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Puma Triple Mid');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'All Star Canvas Black', 'Sneakers casual kanvas hitam yang ringan dan mudah dipadukan.', 899000.00, 28,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5826.png', NULL
FROM categories c
WHERE c.name = 'Casual'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'All Star Canvas Black');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Air Force 1', 'Sneakers putih populer dengan desain low-top yang bersih.', 1999000.00, 18,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5825.png', NULL
FROM categories c
WHERE c.name = 'Casual'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Air Force 1');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Adidas Stan Smith', 'Sneakers casual putih minimalis untuk gaya sehari-hari.', 1599000.00, 21,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5824.png', NULL
FROM categories c
WHERE c.name = 'Casual'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Adidas Stan Smith');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Nike Metcon Training', 'Sneakers training stabil untuk latihan kekuatan dan HIIT.', 2150000.00, 13,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5822.png', NULL
FROM categories c
WHERE c.name = 'Training'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Nike Metcon Training');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Adidas Dropset Gym', 'Sneakers gym dengan stabilitas tinggi dan bantalan fleksibel.', 2050000.00, 12,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5821.png', NULL
FROM categories c
WHERE c.name = 'Training'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Adidas Dropset Gym');

INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
SELECT c.id, 'Puma Fuse Training', 'Sneakers training kokoh untuk latihan beban dan functional fitness.', 1950000.00, 15,
       'https://pngimg.com/uploads/running_shoes/running_shoes_PNG5820.png', NULL
FROM categories c
WHERE c.name = 'Training'
  AND NOT EXISTS (SELECT 1 FROM products p WHERE p.name = 'Puma Fuse Training');

UPDATE products
SET image_url = CASE name
  WHEN 'Nike Air Max Red' THEN 'assets/sneakers/nike_air_max_red.png'
  WHEN 'Adidas Ultraboost White' THEN 'assets/sneakers/adidas_ultraboost_white.png'
  WHEN 'Nike Revolution Black' THEN 'assets/sneakers/nike_revolution_black.png'
  WHEN 'Puma Velocity Gray' THEN 'assets/sneakers/puma_velocity_gray.png'
  WHEN 'New Balance Fresh Foam' THEN 'assets/sneakers/new_balance_fresh_foam.png'
  WHEN 'Converse Chuck Classic' THEN 'assets/sneakers/converse_chuck_classic.png'
  WHEN 'Nike Dunk Low White' THEN 'assets/sneakers/nike_dunk_low_white.png'
  WHEN 'Vans Old Skool Navy' THEN 'assets/sneakers/vans_old_skool_navy.png'
  WHEN 'Adidas Samba Beige' THEN 'assets/sneakers/adidas_samba_beige.png'
  WHEN 'Reebok Club C White' THEN 'assets/sneakers/reebok_club_c_white.png'
  WHEN 'Nike Jordan Basketball' THEN 'assets/sneakers/nike_jordan_basketball.png'
  WHEN 'Adidas Harden Vol' THEN 'assets/sneakers/adidas_harden_vol.png'
  WHEN 'Under Armour Curry' THEN 'assets/sneakers/under_armour_curry.png'
  WHEN 'Puma Triple Mid' THEN 'assets/sneakers/puma_triple_mid.png'
  WHEN 'All Star Canvas Black' THEN 'assets/sneakers/all_star_canvas_black.png'
  WHEN 'Nike Air Force 1' THEN 'assets/sneakers/nike_air_force_1.png'
  WHEN 'Adidas Stan Smith' THEN 'assets/sneakers/adidas_stan_smith.png'
  WHEN 'Nike Metcon Training' THEN 'assets/sneakers/nike_metcon_training.png'
  WHEN 'Adidas Dropset Gym' THEN 'assets/sneakers/adidas_dropset_gym.png'
  WHEN 'Puma Fuse Training' THEN 'assets/sneakers/puma_fuse_training.png'
END
WHERE name IN (
  'Nike Air Max Red', 'Adidas Ultraboost White', 'Nike Revolution Black',
  'Puma Velocity Gray', 'New Balance Fresh Foam', 'Converse Chuck Classic',
  'Nike Dunk Low White', 'Vans Old Skool Navy', 'Adidas Samba Beige',
  'Reebok Club C White', 'Nike Jordan Basketball', 'Adidas Harden Vol',
  'Under Armour Curry', 'Puma Triple Mid', 'All Star Canvas Black',
  'Nike Air Force 1', 'Adidas Stan Smith', 'Nike Metcon Training',
  'Adidas Dropset Gym', 'Puma Fuse Training'
);
