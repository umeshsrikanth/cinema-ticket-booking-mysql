-- ============================================================
-- CINEMA TICKET BOOKING SYSTEM
-- MySQL 8.0+
-- Project 12 | Corrected database implementation
-- Run this file in MySQL Workbench or the MySQL command line.
-- ============================================================

DROP DATABASE IF EXISTS cinema_ticket_booking;
CREATE DATABASE cinema_ticket_booking;
USE cinema_ticket_booking;

-- ------------------------------------------------------------
-- 1. TABLES
-- ------------------------------------------------------------

CREATE TABLE movies (
    movie_id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    genre VARCHAR(60) NOT NULL,
    language VARCHAR(40) NOT NULL,
    duration_minutes SMALLINT UNSIGNED NOT NULL,
    release_date DATE,
    certificate VARCHAR(10),
    CHECK (duration_minutes > 0)
);

CREATE TABLE theatres (
    theatre_id INT AUTO_INCREMENT PRIMARY KEY,
    theatre_name VARCHAR(120) NOT NULL,
    city VARCHAR(80) NOT NULL,
    address VARCHAR(255),
    phone VARCHAR(20)
);

CREATE TABLE screens (
    screen_id INT AUTO_INCREMENT PRIMARY KEY,
    theatre_id INT NOT NULL,
    screen_name VARCHAR(40) NOT NULL,
    total_seats INT UNSIGNED NOT NULL,
    cleaning_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 20,
    UNIQUE (theatre_id, screen_name),
    FOREIGN KEY (theatre_id) REFERENCES theatres(theatre_id),
    CHECK (total_seats > 0)
);

CREATE TABLE seat_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name ENUM('Silver','Gold','Recliner') NOT NULL UNIQUE,
    price_multiplier DECIMAL(5,2) NOT NULL,
    CHECK (price_multiplier > 0)
);

CREATE TABLE seats (
    seat_id INT AUTO_INCREMENT PRIMARY KEY,
    screen_id INT NOT NULL,
    seat_number VARCHAR(10) NOT NULL,
    row_label VARCHAR(5) NOT NULL,
    seat_category_id INT NOT NULL,
    UNIQUE (screen_id, seat_number),
    FOREIGN KEY (screen_id) REFERENCES screens(screen_id),
    FOREIGN KEY (seat_category_id) REFERENCES seat_categories(category_id)
);

CREATE TABLE shows (
    show_id INT AUTO_INCREMENT PRIMARY KEY,
    movie_id INT NOT NULL,
    screen_id INT NOT NULL,
    show_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    base_price DECIMAL(10,2) NOT NULL,
    show_status ENUM('Scheduled','Cancelled','Completed') NOT NULL DEFAULT 'Scheduled',
    FOREIGN KEY (movie_id) REFERENCES movies(movie_id),
    FOREIGN KEY (screen_id) REFERENCES screens(screen_id),
    CHECK (end_time > start_time),
    CHECK (base_price >= 0)
);

CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(20),
    city VARCHAR(80),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE memberships (
    membership_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    membership_type ENUM('Silver','Gold','Platinum') NOT NULL,
    discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    CHECK (discount_percent BETWEEN 0 AND 100),
    CHECK (valid_to >= valid_from)
);

CREATE TABLE bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    show_id INT NOT NULL,
    booking_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    adults TINYINT UNSIGNED NOT NULL DEFAULT 1,
    children_under_5 TINYINT UNSIGNED NOT NULL DEFAULT 0,
    discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
    ticket_subtotal DECIMAL(10,2) NOT NULL DEFAULT 0,
    snack_total DECIMAL(10,2) NOT NULL DEFAULT 0,
    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    booking_status ENUM('Pending','Confirmed','Cancelled') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id),
    CHECK (adults > 0),
    CHECK (discount_percent BETWEEN 0 AND 100)
);

CREATE TABLE booking_seats (
    booking_seat_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    show_id INT NOT NULL,
    seat_id INT NOT NULL,
    seat_price DECIMAL(10,2) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    active_show_id INT GENERATED ALWAYS AS (CASE WHEN is_active = 1 THEN show_id ELSE NULL END) STORED,
    active_seat_id INT GENERATED ALWAYS AS (CASE WHEN is_active = 1 THEN seat_id ELSE NULL END) STORED,
    UNIQUE KEY uq_active_show_seat (active_show_id, active_seat_id),
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id),
    FOREIGN KEY (seat_id) REFERENCES seats(seat_id),
    CHECK (seat_price >= 0)
);

CREATE TABLE payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    payment_mode ENUM('UPI','Card','Cash','NetBanking') NOT NULL,
    payment_status ENUM('Paid','Failed','Refunded') NOT NULL DEFAULT 'Paid',
    transaction_ref VARCHAR(100) UNIQUE,
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    CHECK (amount >= 0)
);

CREATE TABLE snack_items (
    snack_id INT AUTO_INCREMENT PRIMARY KEY,
    snack_name VARCHAR(100) NOT NULL UNIQUE,
    unit_price DECIMAL(8,2) NOT NULL,
    active TINYINT(1) NOT NULL DEFAULT 1,
    CHECK (unit_price >= 0)
);

CREATE TABLE snack_orders (
    snack_order_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    snack_id INT NOT NULL,
    quantity SMALLINT UNSIGNED NOT NULL,
    unit_price DECIMAL(8,2) NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    FOREIGN KEY (snack_id) REFERENCES snack_items(snack_id),
    CHECK (quantity > 0)
);

CREATE TABLE seat_holds (
    hold_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    show_id INT NOT NULL,
    seat_id INT NOT NULL,
    held_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME NOT NULL,
    hold_status ENUM('Active','Expired','Converted','Released') NOT NULL DEFAULT 'Active',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id),
    FOREIGN KEY (seat_id) REFERENCES seats(seat_id),
    INDEX idx_hold_expiry (hold_status, expires_at)
);

CREATE TABLE refunds (
    refund_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    refund_amount DECIMAL(10,2) NOT NULL,
    refund_reason VARCHAR(255) NOT NULL,
    refund_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    refund_status ENUM('Processed','Pending') NOT NULL DEFAULT 'Processed',
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    CHECK (refund_amount >= 0)
);

-- ------------------------------------------------------------
-- 2. FUNCTIONS
-- ------------------------------------------------------------

DELIMITER $$

CREATE FUNCTION fn_ticket_price(p_show_id INT, p_seat_category VARCHAR(20))
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_base DECIMAL(10,2);
    DECLARE v_multiplier DECIMAL(5,2);
    SELECT sh.base_price, sc.price_multiplier
      INTO v_base, v_multiplier
      FROM shows sh
      JOIN seats st ON st.screen_id = sh.screen_id
      JOIN seat_categories sc ON sc.category_id = st.seat_category_id
     WHERE sh.show_id = p_show_id
       AND sc.category_name = p_seat_category
     LIMIT 1;
    RETURN ROUND(v_base * v_multiplier, 2);
END$$

CREATE FUNCTION fn_seats_left(p_show_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_booked INT DEFAULT 0;
    DECLARE v_held INT DEFAULT 0;

    SELECT COUNT(*) INTO v_total
      FROM shows sh JOIN seats s ON s.screen_id = sh.screen_id
     WHERE sh.show_id = p_show_id;

    SELECT COUNT(*) INTO v_booked
      FROM booking_seats bs
      JOIN bookings b ON b.booking_id = bs.booking_id
     WHERE bs.show_id = p_show_id
       AND bs.is_active = 1
       AND b.booking_status IN ('Pending','Confirmed');

    SELECT COUNT(*) INTO v_held
      FROM seat_holds h
     WHERE h.show_id = p_show_id
       AND h.hold_status = 'Active'
       AND h.expires_at > NOW();

    RETURN GREATEST(v_total - v_booked - v_held, 0);
END$$

-- ------------------------------------------------------------
-- 3. TRIGGERS (7)
-- ------------------------------------------------------------

-- 1. Prevent booking a seat that is already booked or actively held.
CREATE TRIGGER trg_before_insert_booking_seats
BEFORE INSERT ON booking_seats
FOR EACH ROW
BEGIN
    DECLARE v_screen INT;
    DECLARE v_show_screen INT;
    DECLARE v_hold_count INT DEFAULT 0;

    SELECT screen_id INTO v_screen FROM seats WHERE seat_id = NEW.seat_id;
    SELECT screen_id INTO v_show_screen FROM shows WHERE show_id = NEW.show_id;

    IF v_screen IS NULL OR v_screen <> v_show_screen THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seat does not belong to the screen for this show';
    END IF;

    SELECT COUNT(*) INTO v_hold_count
      FROM seat_holds
     WHERE show_id = NEW.show_id
       AND seat_id = NEW.seat_id
       AND hold_status = 'Active'
       AND expires_at > NOW()
       AND customer_id <> (
           SELECT customer_id FROM bookings WHERE booking_id = NEW.booking_id
       );

    IF v_hold_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seat is temporarily held by another customer';
    END IF;
END$$

-- 2. Free all seats when a booking is cancelled.
CREATE TRIGGER trg_after_update_booking_cancel
AFTER UPDATE ON bookings
FOR EACH ROW
BEGIN
    IF NEW.booking_status = 'Cancelled' AND OLD.booking_status <> 'Cancelled' THEN
        UPDATE booking_seats
           SET is_active = 0
         WHERE booking_id = NEW.booking_id;
        UPDATE seat_holds
           SET hold_status = 'Released'
         WHERE customer_id = NEW.customer_id
           AND show_id = NEW.show_id
           AND hold_status = 'Active';
    END IF;
END$$

-- 3. Reject overlapping shows and cleaning-time clashes on the same screen.
CREATE TRIGGER trg_before_insert_shows
BEFORE INSERT ON shows
FOR EACH ROW
BEGIN
    DECLARE v_cleaning INT DEFAULT 20;
    DECLARE v_conflicts INT DEFAULT 0;

    SELECT cleaning_minutes INTO v_cleaning
      FROM screens WHERE screen_id = NEW.screen_id;

    SELECT COUNT(*) INTO v_conflicts
      FROM shows old_show
     WHERE old_show.screen_id = NEW.screen_id
       AND old_show.show_date = NEW.show_date
       AND old_show.show_status <> 'Cancelled'
       AND NEW.start_time < ADDTIME(old_show.end_time, SEC_TO_TIME(v_cleaning * 60))
       AND NEW.end_time > SUBTIME(old_show.start_time, SEC_TO_TIME(v_cleaning * 60));

    IF v_conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Show overlaps another show or its cleaning interval';
    END IF;
END$$

-- 4. Apply valid membership discount before booking creation.
CREATE TRIGGER trg_before_insert_bookings
BEFORE INSERT ON bookings
FOR EACH ROW
BEGIN
    DECLARE v_discount DECIMAL(5,2) DEFAULT 0;
    SELECT COALESCE(MAX(discount_percent), 0)
      INTO v_discount
      FROM memberships
     WHERE customer_id = NEW.customer_id
       AND CURDATE() BETWEEN valid_from AND valid_to;
    SET NEW.discount_percent = v_discount;
END$$

-- 5. Add snack order value to the booking total.
CREATE TRIGGER trg_after_insert_snack_orders
AFTER INSERT ON snack_orders
FOR EACH ROW
BEGIN
    UPDATE bookings
       SET snack_total = snack_total + (NEW.quantity * NEW.unit_price),
           total_amount = ROUND((ticket_subtotal * (1 - discount_percent / 100))
                                + snack_total + (NEW.quantity * NEW.unit_price), 2)
     WHERE booking_id = NEW.booking_id;
END$$

-- 6. Cancel all bookings and create refunds when a show is cancelled.
CREATE TRIGGER trg_after_update_show_cancel
AFTER UPDATE ON shows
FOR EACH ROW
BEGIN
    IF NEW.show_status = 'Cancelled' AND OLD.show_status <> 'Cancelled' THEN
        INSERT INTO refunds (booking_id, refund_amount, refund_reason)
        SELECT b.booking_id,
               COALESCE(SUM(p.amount), b.total_amount),
               'Show cancelled by theatre'
          FROM bookings b
          LEFT JOIN payments p
            ON p.booking_id = b.booking_id AND p.payment_status = 'Paid'
         WHERE b.show_id = NEW.show_id
           AND b.booking_status <> 'Cancelled'
         GROUP BY b.booking_id, b.total_amount;

        UPDATE bookings
           SET booking_status = 'Cancelled'
         WHERE show_id = NEW.show_id
           AND booking_status <> 'Cancelled';

        UPDATE payments p
        JOIN bookings b ON b.booking_id = p.booking_id
           SET p.payment_status = 'Refunded'
         WHERE b.show_id = NEW.show_id
           AND p.payment_status = 'Paid';
    END IF;
END$$

-- 7. Recalculate the booking subtotal whenever a seat is added.
CREATE TRIGGER trg_after_insert_booking_seats
AFTER INSERT ON booking_seats
FOR EACH ROW
BEGIN
    UPDATE bookings b
       SET ticket_subtotal = (
               SELECT COALESCE(SUM(bs.seat_price),0)
               FROM booking_seats bs
               WHERE bs.booking_id = NEW.booking_id
           ),
           total_amount = ROUND(
               (SELECT COALESCE(SUM(bs.seat_price),0)
                  FROM booking_seats bs
                 WHERE bs.booking_id = NEW.booking_id)
               * (1 - b.discount_percent / 100) + b.snack_total, 2
           )
     WHERE b.booking_id = NEW.booking_id;
END$$

-- ------------------------------------------------------------
-- 4. INDEXES (7 explicit project indexes)
-- ------------------------------------------------------------

CREATE INDEX idx_shows_screen_datetime ON shows(screen_id, show_date, start_time);
CREATE INDEX idx_bookings_customer ON bookings(customer_id);
CREATE INDEX idx_bookings_show_status ON bookings(show_id, booking_status);
CREATE INDEX idx_booking_seats_booking ON booking_seats(booking_id);
CREATE INDEX idx_shows_movie_date ON shows(movie_id, show_date);
CREATE INDEX idx_snack_orders_booking ON snack_orders(booking_id);
CREATE INDEX idx_memberships_customer_validity ON memberships(customer_id, valid_to);

DELIMITER ;

-- ------------------------------------------------------------
-- 5. SAMPLE DATA
-- ------------------------------------------------------------

INSERT INTO seat_categories(category_name, price_multiplier) VALUES
('Silver',1.00),('Gold',1.35),('Recliner',1.80);

INSERT INTO movies(title,genre,language,duration_minutes,release_date,certificate) VALUES
('The Last Horizon','Action','English',140,'2026-01-10','UA'),
('Laugh Track','Comedy','Telugu',125,'2026-02-14','U'),
('Ocean Secrets','Drama','Hindi',132,'2026-03-05','UA'),
('Galaxy Run','Sci-Fi','English',150,'2026-04-01','UA'),
('Family Weekend','Family','Telugu',118,'2026-05-12','U');

INSERT INTO theatres(theatre_name,city,address,phone) VALUES
('PVR Central','Visakhapatnam','Central Mall, Visakhapatnam','9000000001'),
('INOX Marina','Visakhapatnam','Marina Mall, Visakhapatnam','9000000002'),
('CineSquare','Vijayawada','MG Road, Vijayawada','9000000003');

INSERT INTO screens(theatre_id,screen_name,total_seats,cleaning_minutes) VALUES
(1,'Screen 1',12,20),(1,'Screen 2',12,20),(2,'Screen 1',12,15),(3,'Screen 1',12,20);

-- 12 seats per screen: 4 Silver, 4 Gold, 4 Recliner
INSERT INTO seats(screen_id,seat_number,row_label,seat_category_id)
SELECT sc.screen_id, CONCAT(r.row_label, n.seat_no),
       r.row_label, r.category_id
FROM screens sc
CROSS JOIN (
    SELECT 'A' row_label, 1 category_id UNION ALL
    SELECT 'B', 2 UNION ALL
    SELECT 'C', 3
) r
CROSS JOIN (
    SELECT 1 seat_no UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
) n;

INSERT INTO customers(customer_name,email,phone,city) VALUES
('Aarav Kumar','aarav@example.com','9000010001','Visakhapatnam'),
('Meera Reddy','meera@example.com','9000010002','Visakhapatnam'),
('Rahul Sharma','rahul@example.com','9000010003','Vijayawada'),
('Sana Khan','sana@example.com','9000010004','Hyderabad'),
('Kiran Das','kiran@example.com','9000010005','Visakhapatnam'),
('Priya Rao','priya@example.com','9000010006','Vijayawada');

INSERT INTO memberships(customer_id,membership_type,discount_percent,valid_from,valid_to) VALUES
(1,'Gold',10,CURDATE() - INTERVAL 30 DAY,CURDATE() + INTERVAL 180 DAY),
(2,'Silver',5,CURDATE() - INTERVAL 10 DAY,CURDATE() + INTERVAL 90 DAY),
(3,'Platinum',15,CURDATE() - INTERVAL 60 DAY,CURDATE() + INTERVAL 365 DAY),
(4,'Gold',10,CURDATE() - INTERVAL 365 DAY,CURDATE() - INTERVAL 1 DAY);

-- Shows are on different screens/times to avoid scheduling conflicts.
INSERT INTO shows(movie_id,screen_id,show_date,start_time,end_time,base_price) VALUES
(1,1,CURDATE() + INTERVAL 1 DAY,'10:00:00','12:20:00',180),
(2,1,CURDATE() + INTERVAL 1 DAY,'13:00:00','15:05:00',150),
(3,2,CURDATE() + INTERVAL 1 DAY,'10:30:00','12:42:00',160),
(4,3,CURDATE() + INTERVAL 1 DAY,'18:00:00','20:30:00',200),
(5,4,CURDATE() + INTERVAL 2 DAY,'17:00:00','18:58:00',140),
(1,2,CURDATE() + INTERVAL 2 DAY,'14:00:00','16:20:00',190),
(2,3,CURDATE() + INTERVAL 3 DAY,'11:00:00','13:05:00',155),
(3,4,CURDATE() + INTERVAL 3 DAY,'15:00:00','17:12:00',165);

INSERT INTO snack_items(snack_name,unit_price) VALUES
('Popcorn Large',180),('Cola',90),('Nachos',150),('Combo Meal',250);

-- Sample bookings and seat allocations.
INSERT INTO bookings(customer_id,show_id,adults,children_under_5,booking_status)
VALUES (1,1,2,1,'Confirmed'),(2,1,2,0,'Confirmed'),
       (3,2,2,0,'Confirmed'),(4,3,1,1,'Confirmed'),
       (5,4,3,0,'Confirmed'),(6,5,2,0,'Confirmed'),
       (1,6,2,0,'Confirmed'),(2,7,1,0,'Confirmed');

INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 1,1,seat_id,fn_ticket_price(1,'Silver') FROM seats WHERE screen_id=1 AND seat_number IN ('A1','A2');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 2,1,seat_id,fn_ticket_price(1,'Gold') FROM seats WHERE screen_id=1 AND seat_number IN ('B1','B2');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 3,2,seat_id,fn_ticket_price(2,'Silver') FROM seats WHERE screen_id=1 AND seat_number IN ('A1','A2');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 4,3,seat_id,fn_ticket_price(3,'Gold') FROM seats WHERE screen_id=2 AND seat_number IN ('B1');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 5,4,seat_id,fn_ticket_price(4,'Recliner') FROM seats WHERE screen_id=3 AND seat_number IN ('C1','C2','C3');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 6,5,seat_id,fn_ticket_price(5,'Silver') FROM seats WHERE screen_id=4 AND seat_number IN ('A1','A2');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 7,6,seat_id,fn_ticket_price(6,'Gold') FROM seats WHERE screen_id=2 AND seat_number IN ('B2','B3');
INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
SELECT 8,7,seat_id,fn_ticket_price(7,'Silver') FROM seats WHERE screen_id=3 AND seat_number IN ('A1');
SET SQL_SAFE_UPDATES = 0;
UPDATE bookings b
JOIN (
    SELECT booking_id, SUM(seat_price) AS subtotal
    FROM booking_seats GROUP BY booking_id
) x ON x.booking_id=b.booking_id
SET b.ticket_subtotal=x.subtotal,
    b.total_amount=ROUND(x.subtotal*(1-b.discount_percent/100),2);

SET SQL_SAFE_UPDATES = 1;

-- Snack orders are added before payment so the payment amount includes
-- discounted tickets plus snacks.
INSERT INTO snack_orders(booking_id,snack_id,quantity,unit_price) VALUES
(1,1,1,180),(1,2,2,90),(2,3,1,150),(3,1,2,180),
(4,2,1,90),(5,4,1,250),(6,1,1,180),(7,3,2,150);

INSERT INTO payments(booking_id,amount,payment_mode,payment_status,transaction_ref) VALUES
(1,684.00,'UPI','Paid','TXN-1001'),
(2,611.70,'Card','Paid','TXN-1002'),
(3,615.00,'UPI','Paid','TXN-1003'),
(4,306.00,'Cash','Paid','TXN-1004'),
(5,1330.00,'Card','Paid','TXN-1005'),
(6,460.00,'UPI','Paid','TXN-1006'),
(7,761.70,'NetBanking','Paid','TXN-1007'),
(8,147.25,'UPI','Paid','TXN-1008');

-- ------------------------------------------------------------
-- 6. VIEWS (8)
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW v_show_seat_map AS
SELECT sh.show_id, sh.show_date, sh.start_time, sc.screen_name,
       s.seat_id, s.seat_number, cat.category_name,
       CASE
         WHEN EXISTS (
           SELECT 1 FROM booking_seats bs
           JOIN bookings b ON b.booking_id=bs.booking_id
           WHERE bs.show_id=sh.show_id AND bs.seat_id=s.seat_id
             AND bs.is_active=1 AND b.booking_status IN ('Pending','Confirmed')
         ) THEN 'Booked'
         WHEN EXISTS (
           SELECT 1 FROM seat_holds h WHERE h.show_id=sh.show_id
             AND h.seat_id=s.seat_id AND h.hold_status='Active'
             AND h.expires_at>NOW()
         ) THEN 'Held'
         ELSE 'Available'
       END AS seat_status
FROM shows sh
JOIN screens sc ON sc.screen_id=sh.screen_id
JOIN seats s ON s.screen_id=sh.screen_id
JOIN seat_categories cat ON cat.category_id=s.seat_category_id;

CREATE OR REPLACE VIEW v_movie_collections AS
SELECT m.movie_id,m.title,COALESCE(SUM(p.amount),0) AS total_collection
FROM movies m
LEFT JOIN shows sh ON sh.movie_id=m.movie_id
LEFT JOIN bookings b ON b.show_id=sh.show_id
LEFT JOIN payments p ON p.booking_id=b.booking_id AND p.payment_status='Paid'
GROUP BY m.movie_id,m.title;

CREATE OR REPLACE VIEW v_customer_bookings AS
SELECT c.customer_id,c.customer_name,b.booking_id,b.booking_date,
       m.title,sh.show_date,b.total_amount,b.booking_status
FROM customers c
JOIN bookings b ON b.customer_id=c.customer_id
JOIN shows sh ON sh.show_id=b.show_id
JOIN movies m ON m.movie_id=sh.movie_id;

CREATE OR REPLACE VIEW v_upcoming_shows AS
SELECT sh.show_id,m.title,t.theatre_name,sc.screen_name,
       sh.show_date,sh.start_time,sh.end_time,fn_seats_left(sh.show_id) AS seats_left
FROM shows sh
JOIN movies m ON m.movie_id=sh.movie_id
JOIN screens sc ON sc.screen_id=sh.screen_id
JOIN theatres t ON t.theatre_id=sc.theatre_id
WHERE sh.show_status='Scheduled' AND sh.show_date>=CURDATE();

CREATE OR REPLACE VIEW v_seat_category_revenue AS
SELECT t.theatre_id,t.theatre_name,cat.category_name,
       COALESCE(SUM(bs.seat_price),0) AS seat_revenue,
       COUNT(bs.booking_seat_id) AS seats_sold
FROM theatres t
JOIN screens sc ON sc.theatre_id=t.theatre_id
JOIN shows sh ON sh.screen_id=sc.screen_id
JOIN seats s ON s.screen_id=sc.screen_id
JOIN seat_categories cat ON cat.category_id=s.seat_category_id
LEFT JOIN booking_seats bs ON bs.show_id=sh.show_id AND bs.seat_id=s.seat_id AND bs.is_active=1
GROUP BY t.theatre_id,t.theatre_name,cat.category_name;

CREATE OR REPLACE VIEW v_cancelled_shows AS
SELECT sh.show_id,m.title,t.theatre_name,sh.show_date,sh.start_time,
       COUNT(DISTINCT b.booking_id) AS cancelled_bookings,
       COALESCE(SUM(r.refund_amount),0) AS refunds_total
FROM shows sh
JOIN movies m ON m.movie_id=sh.movie_id
JOIN screens sc ON sc.screen_id=sh.screen_id
JOIN theatres t ON t.theatre_id=sc.theatre_id
LEFT JOIN bookings b ON b.show_id=sh.show_id AND b.booking_status='Cancelled'
LEFT JOIN refunds r ON r.booking_id=b.booking_id
WHERE sh.show_status='Cancelled'
GROUP BY sh.show_id,m.title,t.theatre_name,sh.show_date,sh.start_time;

CREATE OR REPLACE VIEW v_snack_sales AS
SELECT sh.show_id,m.title,sh.show_date,
       COALESCE(SUM(so.quantity*so.unit_price),0) AS snack_revenue,
       COALESCE(SUM(so.quantity),0) AS items_sold
FROM shows sh
JOIN movies m ON m.movie_id=sh.movie_id
LEFT JOIN bookings b ON b.show_id=sh.show_id
LEFT JOIN snack_orders so ON so.booking_id=b.booking_id
GROUP BY sh.show_id,m.title,sh.show_date;

CREATE OR REPLACE VIEW v_member_activity AS
SELECT c.customer_id,c.customer_name,
       COALESCE(ba.total_bookings,0) AS total_bookings,
       COALESCE(ba.total_spend,0) AS total_spend,
       ma.membership_type,
       ma.membership_valid_to
FROM customers c
LEFT JOIN (
    SELECT customer_id,COUNT(*) AS total_bookings,
           SUM(total_amount) AS total_spend
    FROM bookings
    WHERE booking_status <> 'Cancelled'
    GROUP BY customer_id
) ba ON ba.customer_id=c.customer_id
LEFT JOIN (
    SELECT customer_id,
           SUBSTRING_INDEX(
               GROUP_CONCAT(membership_type ORDER BY valid_to DESC, membership_id DESC),
               ',',1
           ) AS membership_type,
           MAX(valid_to) AS membership_valid_to
    FROM memberships
    GROUP BY customer_id
) ma ON ma.customer_id=c.customer_id;

-- ------------------------------------------------------------
-- 7. STORED PROCEDURES (8)
-- ------------------------------------------------------------

DELIMITER $$

CREATE PROCEDURE sp_schedule_show(
    IN p_movie_id INT, IN p_screen_id INT, IN p_show_date DATE,
    IN p_start_time TIME, IN p_end_time TIME, IN p_base_price DECIMAL(10,2)
)
BEGIN
    INSERT INTO shows(movie_id,screen_id,show_date,start_time,end_time,base_price)
    VALUES(p_movie_id,p_screen_id,p_show_date,p_start_time,p_end_time,p_base_price);
    SELECT LAST_INSERT_ID() AS new_show_id;
END$$

CREATE PROCEDURE sp_book_seats(
    IN p_customer_id INT, IN p_show_id INT,
    IN p_adults TINYINT, IN p_children_under_5 TINYINT,
    IN p_seat_ids JSON, IN p_payment_mode VARCHAR(20)
)
BEGIN
    DECLARE v_booking_id INT;
    DECLARE v_required INT;
    DECLARE v_given INT;
    DECLARE v_valid INT DEFAULT 0;
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_discount DECIMAL(5,2);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_show_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_seat_ids IS NULL OR JSON_TYPE(p_seat_ids) <> 'ARRAY' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Seat IDs must be supplied as a JSON array';
    END IF;
    IF p_adults IS NULL OR p_adults < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='At least one adult seat is required';
    END IF;
    IF p_payment_mode NOT IN ('UPI','Card','Cash','NetBanking') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid payment mode';
    END IF;

    SET v_required=p_adults;
    SET v_given=JSON_LENGTH(p_seat_ids);
    IF v_given<>v_required THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Provide exactly one seat for each adult';
    END IF;

    SELECT show_status INTO v_show_status
    FROM shows WHERE show_id=p_show_id;
    IF v_show_status IS NULL OR v_show_status <> 'Scheduled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Show does not exist or is not scheduled';
    END IF;

    SELECT COUNT(*) INTO v_valid
    FROM JSON_TABLE(p_seat_ids,'$[*]' COLUMNS(seat_id INT PATH '$' ERROR ON ERROR)) j
    JOIN seats s ON s.seat_id=j.seat_id
    JOIN shows sh ON sh.show_id=p_show_id AND sh.screen_id=s.screen_id;

    IF v_valid <> v_given THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='One or more seat IDs are invalid or belong to another screen';
    END IF;

    START TRANSACTION;
    INSERT INTO bookings(customer_id,show_id,adults,children_under_5,booking_status)
    VALUES(p_customer_id,p_show_id,p_adults,p_children_under_5,'Pending');
    SET v_booking_id=LAST_INSERT_ID();

    INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
    SELECT v_booking_id,p_show_id,j.seat_id,
           ROUND(sh.base_price*cat.price_multiplier,2)
    FROM JSON_TABLE(p_seat_ids,'$[*]' COLUMNS(seat_id INT PATH '$' ERROR ON ERROR)) j
    JOIN seats s ON s.seat_id=j.seat_id
    JOIN seat_categories cat ON cat.category_id=s.seat_category_id
    JOIN shows sh ON sh.show_id=p_show_id AND sh.screen_id=s.screen_id;

    SELECT COALESCE(SUM(seat_price),0) INTO v_subtotal
    FROM booking_seats WHERE booking_id=v_booking_id;

    SELECT discount_percent INTO v_discount
    FROM bookings WHERE booking_id=v_booking_id;

    SET v_total=ROUND(v_subtotal*(1-v_discount/100),2);

    UPDATE bookings
       SET ticket_subtotal=v_subtotal,
           total_amount=v_total,
           booking_status='Confirmed'
     WHERE booking_id=v_booking_id;

    INSERT INTO payments(booking_id,amount,payment_mode,payment_status,transaction_ref)
    VALUES(v_booking_id,v_total,p_payment_mode,'Paid',
           CONCAT('AUTO-',v_booking_id,'-',UNIX_TIMESTAMP()));

    UPDATE seat_holds
       SET hold_status='Converted'
     WHERE customer_id=p_customer_id AND show_id=p_show_id
       AND hold_status='Active'
       AND seat_id IN (SELECT seat_id FROM booking_seats WHERE booking_id=v_booking_id);

    COMMIT;
    SELECT v_booking_id AS booking_id,'Confirmed' AS booking_status;
END$$

CREATE PROCEDURE sp_cancel_booking(IN p_booking_id INT, IN p_reason VARCHAR(255))
BEGIN
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_status VARCHAR(20);
    SELECT booking_status INTO v_status
    FROM bookings WHERE booking_id=p_booking_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Booking ID does not exist';
    ELSEIF v_status='Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Booking is already cancelled';
    END IF;

    SELECT COALESCE(SUM(amount),0) INTO v_amount
      FROM payments WHERE booking_id=p_booking_id AND payment_status='Paid';
    UPDATE bookings SET booking_status='Cancelled' WHERE booking_id=p_booking_id;
    INSERT INTO refunds(booking_id,refund_amount,refund_reason)
    VALUES(p_booking_id,v_amount,COALESCE(p_reason,'Customer cancellation'));
    UPDATE payments SET payment_status='Refunded'
     WHERE booking_id=p_booking_id AND payment_status='Paid';
END$$

CREATE PROCEDURE sp_daily_collection(IN p_theatre_id INT, IN p_collection_date DATE)
BEGIN
    SELECT t.theatre_name,p_collection_date AS collection_date,
           COALESCE(SUM(p.amount),0) AS total_collection
    FROM theatres t
    LEFT JOIN screens sc ON sc.theatre_id=t.theatre_id
    LEFT JOIN shows sh ON sh.screen_id=sc.screen_id AND sh.show_date=p_collection_date
    LEFT JOIN bookings b ON b.show_id=sh.show_id
    LEFT JOIN payments p ON p.booking_id=b.booking_id AND p.payment_status='Paid'
    WHERE t.theatre_id=p_theatre_id
    GROUP BY t.theatre_name;
END$$

CREATE PROCEDURE sp_hold_seats(
    IN p_customer_id INT, IN p_show_id INT,
    IN p_seat_ids JSON, IN p_hold_minutes INT
)
BEGIN
    DECLARE v_seat_id INT;
    DECLARE v_i INT DEFAULT 0;
    DECLARE v_n INT DEFAULT 0;
    DECLARE v_screen_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_seat_ids IS NULL OR JSON_TYPE(p_seat_ids) <> 'ARRAY'
       OR JSON_LENGTH(p_seat_ids)=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Provide at least one seat ID in a JSON array';
    END IF;
    IF p_hold_minutes IS NULL OR p_hold_minutes < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hold duration must be at least one minute';
    END IF;

    SELECT screen_id INTO v_screen_id
    FROM shows
    WHERE show_id=p_show_id AND show_status='Scheduled';
    IF v_screen_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Show does not exist or is not scheduled';
    END IF;

    SET v_n=JSON_LENGTH(p_seat_ids);
    START TRANSACTION;
    WHILE v_i<v_n DO
        SET v_seat_id=CAST(JSON_UNQUOTE(JSON_EXTRACT(p_seat_ids,CONCAT('$[',v_i,']'))) AS UNSIGNED);

        IF NOT EXISTS (SELECT 1 FROM seats WHERE seat_id=v_seat_id AND screen_id=v_screen_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='A requested seat does not belong to this show screen';
        END IF;

        IF EXISTS (
            SELECT 1 FROM booking_seats bs
            JOIN bookings b ON b.booking_id=bs.booking_id
            WHERE bs.show_id=p_show_id AND bs.seat_id=v_seat_id
              AND bs.is_active=1 AND b.booking_status IN ('Pending','Confirmed')
        ) OR EXISTS (
            SELECT 1 FROM seat_holds
            WHERE show_id=p_show_id AND seat_id=v_seat_id
              AND hold_status='Active' AND expires_at>NOW()
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='One or more requested seats are unavailable';
        END IF;

        INSERT INTO seat_holds(customer_id,show_id,seat_id,expires_at)
        VALUES(p_customer_id,p_show_id,v_seat_id,
               DATE_ADD(NOW(),INTERVAL p_hold_minutes MINUTE));
        SET v_i=v_i+1;
    END WHILE;
    COMMIT;
    SELECT 'Seats held temporarily' AS result, p_hold_minutes AS hold_minutes;
END$$

CREATE PROCEDURE sp_release_expired_holds()
BEGIN
    UPDATE seat_holds
       SET hold_status='Expired'
     WHERE hold_status='Active' AND expires_at<=NOW();
    SELECT ROW_COUNT() AS holds_released;
END$$

CREATE PROCEDURE sp_cancel_show(IN p_show_id INT, IN p_reason VARCHAR(255))
BEGIN
    UPDATE shows SET show_status='Cancelled' WHERE show_id=p_show_id;
    -- The show cancellation trigger cancels its bookings and creates refunds.
    SELECT p_show_id AS show_id, p_reason AS cancellation_reason, 'Cancelled' AS status;
END$$

CREATE PROCEDURE sp_add_snacks(
    IN p_booking_id INT, IN p_snack_id INT, IN p_quantity INT
)
BEGIN
    DECLARE v_price DECIMAL(8,2);
    SELECT unit_price INTO v_price FROM snack_items
     WHERE snack_id=p_snack_id AND active=1;
    IF v_price IS NULL OR p_quantity<1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid snack or quantity';
    END IF;
    INSERT INTO snack_orders(booking_id,snack_id,quantity,unit_price)
    VALUES(p_booking_id,p_snack_id,p_quantity,v_price);
    SELECT p_booking_id AS booking_id, p_quantity*v_price AS snack_amount;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- 8. MANDATORY REPORTING + SCENARIO QUESTIONS (12)
-- Run each query separately when demonstrating the project.
-- ------------------------------------------------------------

-- Q1. Seat occupancy percentage for every show; list movies whose
-- weekly average occupancy is above 80%, with number of full shows.
WITH show_occupancy AS (
    SELECT sh.show_id,m.title,sh.show_date,
           COUNT(s.seat_id) AS capacity,
           COUNT(bs.booking_seat_id) AS booked_seats,
           ROUND(100*COUNT(bs.booking_seat_id)/NULLIF(COUNT(s.seat_id),0),2) AS occupancy_pct
    FROM shows sh
    JOIN movies m ON m.movie_id=sh.movie_id
    JOIN seats s ON s.screen_id=sh.screen_id
    LEFT JOIN booking_seats bs ON bs.show_id=sh.show_id
         AND bs.seat_id=s.seat_id AND bs.is_active=1
    GROUP BY sh.show_id,m.title,sh.show_date
)
SELECT title,ROUND(AVG(occupancy_pct),2) AS weekly_avg_occupancy,
       SUM(occupancy_pct=100) AS full_shows
FROM show_occupancy
WHERE show_date>=CURDATE()-INTERVAL 7 DAY
GROUP BY title
HAVING AVG(occupancy_pct)>80;

-- Q2. Weekly collection per movie, rank movies within each theatre,
-- and show each movie's share of theatre total.
WITH movie_theatre_collection AS (
    SELECT t.theatre_id,t.theatre_name,m.movie_id,m.title,
           SUM(p.amount) AS collection
    FROM theatres t
    JOIN screens sc ON sc.theatre_id=t.theatre_id
    JOIN shows sh ON sh.screen_id=sc.screen_id
    JOIN movies m ON m.movie_id=sh.movie_id
    JOIN bookings b ON b.show_id=sh.show_id
    JOIN payments p ON p.booking_id=b.booking_id AND p.payment_status='Paid'
    WHERE sh.show_date>=CURDATE()-INTERVAL 7 DAY
    GROUP BY t.theatre_id,t.theatre_name,m.movie_id,m.title
)
SELECT theatre_name,title,collection,
       RANK() OVER(PARTITION BY theatre_id ORDER BY collection DESC) AS movie_rank,
       ROUND(100*collection/SUM(collection) OVER(PARTITION BY theatre_id),2) AS theatre_share_pct
FROM movie_theatre_collection;

-- Q3. Revenue share of Silver, Gold and Recliner seats for each theatre,
-- and category earning the most per seat.
WITH category_totals AS (
    SELECT t.theatre_id,t.theatre_name,cat.category_name,
           SUM(bs.seat_price) AS revenue,COUNT(bs.booking_seat_id) AS seats_sold
    FROM theatres t
    JOIN screens sc ON sc.theatre_id=t.theatre_id
    JOIN shows sh ON sh.screen_id=sc.screen_id
    JOIN seats s ON s.screen_id=sc.screen_id
    JOIN seat_categories cat ON cat.category_id=s.seat_category_id
    LEFT JOIN booking_seats bs ON bs.show_id=sh.show_id
         AND bs.seat_id=s.seat_id AND bs.is_active=1
    GROUP BY t.theatre_id,t.theatre_name,cat.category_name
)
SELECT theatre_name,category_name,revenue,seats_sold,
       ROUND(100*revenue/NULLIF(SUM(revenue) OVER(PARTITION BY theatre_id),0),2) AS revenue_share_pct,
       ROUND(revenue/NULLIF(seats_sold,0),2) AS revenue_per_seat,
       RANK() OVER(PARTITION BY theatre_id ORDER BY revenue/NULLIF(seats_sold,0) DESC) AS category_rank
FROM category_totals;

-- Q4. Customers who booked four or more shows in one month,
-- their spend and favourite genre.
WITH customer_month AS (
    SELECT c.customer_id,c.customer_name,
           DATE_FORMAT(b.booking_date,'%Y-%m') AS booking_month,
           COUNT(DISTINCT b.show_id) AS shows_booked,
           SUM(b.total_amount) AS total_spend
    FROM customers c
    JOIN bookings b ON b.customer_id=c.customer_id
    WHERE b.booking_status<>'Cancelled'
    GROUP BY c.customer_id,c.customer_name,DATE_FORMAT(b.booking_date,'%Y-%m')
),
genre_counts AS (
    SELECT c.customer_id,DATE_FORMAT(b.booking_date,'%Y-%m') AS booking_month,
           m.genre,COUNT(*) AS genre_count,
           ROW_NUMBER() OVER(PARTITION BY c.customer_id,DATE_FORMAT(b.booking_date,'%Y-%m')
                             ORDER BY COUNT(*) DESC,m.genre) AS rn
    FROM customers c
    JOIN bookings b ON b.customer_id=c.customer_id
    JOIN shows sh ON sh.show_id=b.show_id
    JOIN movies m ON m.movie_id=sh.movie_id
    WHERE b.booking_status<>'Cancelled'
    GROUP BY c.customer_id,DATE_FORMAT(b.booking_date,'%Y-%m'),m.genre
)
SELECT cm.customer_name,cm.booking_month,cm.shows_booked,cm.total_spend,gc.genre AS favourite_genre
FROM customer_month cm
JOIN genre_counts gc ON gc.customer_id=cm.customer_id
 AND gc.booking_month=cm.booking_month AND gc.rn=1
WHERE cm.shows_booked>=4;

-- Q5. Shows where snack revenue per ticket is above overall average;
-- compare the same show time on other days.
WITH ticket_counts AS (
    SELECT show_id,COUNT(*) AS tickets
    FROM booking_seats
    WHERE is_active=1
    GROUP BY show_id
),
snack_totals AS (
    SELECT b.show_id,SUM(so.quantity*so.unit_price) AS snack_revenue
    FROM bookings b
    JOIN snack_orders so ON so.booking_id=b.booking_id
    GROUP BY b.show_id
),
show_snacks AS (
    SELECT sh.show_id,sh.movie_id,sh.start_time,sh.show_date,
           COALESCE(tc.tickets,0) AS tickets,
           COALESCE(st.snack_revenue,0) AS snack_revenue,
           COALESCE(st.snack_revenue,0)/NULLIF(tc.tickets,0) AS snack_per_ticket
    FROM shows sh
    LEFT JOIN ticket_counts tc ON tc.show_id=sh.show_id
    LEFT JOIN snack_totals st ON st.show_id=sh.show_id
),
overall_avg AS (SELECT AVG(snack_per_ticket) AS avg_snack_per_ticket FROM show_snacks)
SELECT ss.*,AVG(ss.snack_per_ticket) OVER(PARTITION BY ss.movie_id,ss.start_time) AS same_time_avg
FROM show_snacks ss CROSS JOIN overall_avg oa
WHERE ss.snack_per_ticket>oa.avg_snack_per_ticket;

-- Q6. Busiest time slots by weekday and lowest-occupancy slot for each screen.
WITH slot_stats AS (
    SELECT sc.screen_id,sc.screen_name,
           DAYNAME(sh.show_date) AS weekday_name,sh.start_time,
           COUNT(DISTINCT sh.show_id) AS show_count,
           ROUND(100*SUM(COALESCE(booked.booked_count,0))/NULLIF(SUM(sc.total_seats),0),2) AS occupancy_pct
    FROM shows sh
    JOIN screens sc ON sc.screen_id=sh.screen_id
    LEFT JOIN (
        SELECT show_id,COUNT(*) AS booked_count
        FROM booking_seats WHERE is_active=1 GROUP BY show_id
    ) booked ON booked.show_id=sh.show_id
    GROUP BY sc.screen_id,sc.screen_name,DAYNAME(sh.show_date),sh.start_time
)
SELECT *,RANK() OVER(PARTITION BY weekday_name ORDER BY occupancy_pct DESC) AS weekday_busy_rank,
         RANK() OVER(PARTITION BY screen_id ORDER BY occupancy_pct ASC) AS screen_low_rank
FROM slot_stats;

-- Q7. Consecutive shows on the same screen where the gap is shorter
-- than required cleaning time, with shortfall in minutes.
WITH ordered_shows AS (
    SELECT sh.*,sc.cleaning_minutes,
           LEAD(sh.start_time) OVER(PARTITION BY sh.screen_id,sh.show_date ORDER BY sh.start_time) AS next_start
    FROM shows sh JOIN screens sc ON sc.screen_id=sh.screen_id
)
SELECT show_id,screen_id,show_date,end_time,next_start,cleaning_minutes,
       GREATEST(cleaning_minutes-TIMESTAMPDIFF(MINUTE,
           CONCAT(show_date,' ',end_time),CONCAT(show_date,' ',next_start)),0) AS shortfall_minutes
FROM ordered_shows
WHERE next_start IS NOT NULL
  AND TIMESTAMPDIFF(MINUTE,CONCAT(show_date,' ',end_time),
                    CONCAT(show_date,' ',next_start))<cleaning_minutes;

-- Q8. Two customers choose the same seat for the same show:
-- unique generated-column index + trigger reject the second active booking.
-- Test by attempting a duplicate INSERT into booking_seats; expect duplicate-key error.
-- Example:
-- INSERT INTO booking_seats(booking_id,show_id,seat_id,seat_price)
-- VALUES(2,1,(SELECT seat_id FROM seats WHERE screen_id=1 AND seat_number='A1'),180);

-- Q9. Expire a 10-minute seat hold and show the seat available again.
-- Call: CALL sp_hold_seats(1,1,JSON_ARRAY(3),10);
-- After 10 minutes call: CALL sp_release_expired_holds();
-- Check: SELECT * FROM v_show_seat_map WHERE show_id=1 AND seat_number='A3';

-- Q10. Cancel a show; cancel all bookings and create refunds in one operation.
-- Call: CALL sp_cancel_show(7,'Projector fault'); -- Show 7 has sample booking 8.
-- Check: SELECT * FROM v_cancelled_shows;

-- Q11. Membership discount before renewal and after renewal.
-- Trigger applies discount only when CURDATE() is between valid_from and valid_to.
-- Test with a customer whose membership valid_to is yesterday, then renew it
-- by updating valid_to to a future date and create a new booking.

-- Q12. Booking 3 adults and 1 child under 5 requires only 3 seats;
-- booking with 2 available seats must be rejected by the procedure validation.
-- Example valid call (use 3 available seat IDs for the selected show):
-- CALL sp_book_seats(1,1,3,1,JSON_ARRAY(3,4,7),'UPI');
-- Invalid call with only 2 seat IDs:
-- CALL sp_book_seats(1,1,3,1,JSON_ARRAY(3,4),'UPI'); -- Expected to fail: only 2 seats.

-- ------------------------------------------------------------
-- 9. USEFUL DEMONSTRATION QUERIES
-- ------------------------------------------------------------
-- SELECT * FROM v_show_seat_map ORDER BY show_id, seat_number;
-- SELECT * FROM v_movie_collections ORDER BY total_collection DESC;
-- SELECT * FROM v_customer_bookings;
-- SELECT * FROM v_upcoming_shows;
-- SELECT * FROM v_seat_category_revenue;
-- SELECT * FROM v_cancelled_shows;
-- SELECT * FROM v_snack_sales;
-- SELECT * FROM v_member_activity ORDER BY total_spend DESC;
-- CALL sp_daily_collection(1,CURDATE()+INTERVAL 1 DAY);
-- SELECT fn_seats_left(1);
-- SELECT fn_ticket_price(1,'Gold');

SELECT
    c.customer_id,
    c.customer_name,
    DATE_FORMAT(b.booking_date, '%Y-%m') AS booking_month,
    COUNT(DISTINCT b.show_id) AS shows_booked,
    SUM(b.total_amount) AS total_spend
FROM customers c
JOIN bookings b
    ON c.customer_id = b.customer_id
WHERE b.booking_status <> 'Cancelled'
GROUP BY
    c.customer_id,
    c.customer_name,
    DATE_FORMAT(b.booking_date, '%Y-%m')
ORDER BY shows_booked DESC;

SELECT
    customer_id,
    COUNT(DISTINCT show_id) AS total_shows
FROM bookings
WHERE booking_status <> 'Cancelled'
GROUP BY customer_id
HAVING COUNT(DISTINCT show_id) >= 4;

WITH ordered_shows AS (
    SELECT
        sh.*,
        sc.cleaning_minutes,
        LEAD(sh.start_time) OVER (
            PARTITION BY sh.screen_id, sh.show_date
            ORDER BY sh.start_time
        ) AS next_start
    FROM shows sh
    JOIN screens sc
        ON sh.screen_id = sc.screen_id
)
SELECT
    show_id,
    screen_id,
    show_date,
    end_time,
    next_start,
    cleaning_minutes,
    TIMESTAMPDIFF(
        MINUTE,
        CONCAT(show_date, ' ', end_time),
        CONCAT(show_date, ' ', next_start)
    ) AS actual_gap
FROM ordered_shows
WHERE next_start IS NOT NULL;

SELECT
    show_id,
    screen_id,
    show_date,
    start_time,
    end_time
FROM shows
WHERE screen_id = 1
AND show_date = CURDATE() + INTERVAL 1 DAY
ORDER BY start_time;