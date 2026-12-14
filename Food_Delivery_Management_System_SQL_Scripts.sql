-- FOOD DELIVERY MANAGEMENT SYSTEM
-- Consolidated SQL submission script based on the user's Phase 1-4 project documents.
-- Target: MySQL 8.0.16+
--
-- Included topics (as checked in the submission form):
-- 1) Normalized relational schema (12 tables designed to BCNF)
-- 2) Constraints: PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK, NOT NULL, ENUM
-- 3) Stored procedures and functions
-- 4) Triggers
-- 5) Cursors
-- 6) Transactions (START TRANSACTION, COMMIT, ROLLBACK in stored programs)
--
-- Not added as separate deliverables because they were unchecked:
-- Views, Indexing, Joins & Subqueries.
--
-- IMPORTANT:
-- Run this script once on a fresh schema. It creates the database and tables,
-- inserts the Phase 3 sample records, creates Phase 4 helper tables and programs.
-- Do not re-run the INSERT section on a database that already contains the sample rows.

CREATE DATABASE IF NOT EXISTS food_delivery_management;
USE food_delivery_management;

-- NORMALIZATION NOTE:
-- The Phase 3 design decomposes the 68-attribute universal relation into
-- 12 relations: Customer, Address, Restaurant, Category, Menu_Item, Coupon,
-- Orders, Order_Item, Payment, Delivery_Partner, Delivery and Review.
-- The project documents justify the resulting relations as BCNF.
--
-- The SQL DDL below implements the normalized relations and their constraints.

CREATE TABLE Customer (
Customer_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
First_Name VARCHAR(50) NOT NULL,
Last_Name VARCHAR(50) NOT NULL,
Email VARCHAR(100) NOT NULL UNIQUE,
Phone VARCHAR(15) NOT NULL UNIQUE,
Date_Joined DATE NOT NULL DEFAULT (CURRENT_DATE),
Customer_Status ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;
CREATE TABLE Address (
Address_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Customer_ID INT UNSIGNED NOT NULL,
House_No VARCHAR(20),
Street VARCHAR(100) NOT NULL,
Landmark VARCHAR(100),
City VARCHAR(50) NOT NULL,
State VARCHAR(50) NOT NULL,
Pincode CHAR(6) NOT NULL,

Address_Type ENUM('Home', 'Work', 'Other') NOT NULL DEFAULT 'Home',
FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Restaurant (
Restaurant_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Restaurant_Name VARCHAR(100) NOT NULL,
Phone VARCHAR(15) NOT NULL,
Email VARCHAR(100),
Cuisine_Type VARCHAR(50) NOT NULL,
Restaurant_Address VARCHAR(255) NOT NULL,
Opening_Time TIME NOT NULL,
Closing_Time TIME NOT NULL,
Restaurant_Status ENUM('Active', 'Inactive', 'Suspended') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;
CREATE TABLE Category (
Category_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Category_Name VARCHAR(50) NOT NULL,
Category_Description VARCHAR(255),
Category_Status ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;
CREATE TABLE Menu_Item (
Item_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Restaurant_ID INT UNSIGNED NOT NULL,
Category_ID INT UNSIGNED NOT NULL,
Item_Name VARCHAR(100) NOT NULL,
Description VARCHAR(255),
Price DECIMAL(8,2) NOT NULL,
Veg_NonVeg ENUM('Veg', 'Non-Veg') NOT NULL,
Availability_Status ENUM('Available', 'Unavailable') NOT NULL DEFAULT 'Available',
Preparation_Time SMALLINT UNSIGNED,
CHECK (Price > 0),
FOREIGN KEY (Restaurant_ID) REFERENCES Restaurant(Restaurant_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID)
ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Coupon (
Coupon_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Coupon_Code VARCHAR(20) NOT NULL UNIQUE,
Description VARCHAR(255),
Discount_Type ENUM('Percentage', 'Flat') NOT NULL,
Discount_Value DECIMAL(8,2) NOT NULL,
Minimum_Order_Value DECIMAL(8,2) NOT NULL DEFAULT 0,
Maximum_Discount DECIMAL(8,2),
Valid_From DATE NOT NULL,
Valid_To DATE NOT NULL,
Usage_Limit INT UNSIGNED,
Coupon_Status ENUM('Active', 'Expired', 'Disabled') NOT NULL DEFAULT 'Active',
CHECK (Valid_To >= Valid_From)
) ENGINE=InnoDB;
CREATE TABLE Orders (
Order_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Customer_ID INT UNSIGNED NOT NULL,
Restaurant_ID INT UNSIGNED NOT NULL,
Coupon_ID INT UNSIGNED NULL,

Order_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
Order_Status ENUM('Placed', 'Accepted', 'Preparing', 'Ready', 'Picked_Up', 'Delivered', 'Cancelled')
NOT NULL DEFAULT 'Placed',
Subtotal DECIMAL(10,2) NOT NULL DEFAULT 0,
Delivery_Charge DECIMAL(8,2) NOT NULL DEFAULT 0,
Discount DECIMAL(10,2) NOT NULL DEFAULT 0,
Tax DECIMAL(10,2) NOT NULL DEFAULT 0,
Total_Amount DECIMAL(12,2) GENERATED ALWAYS AS (Subtotal + Delivery_Charge + Tax - Discount) STORED,
Special_Instructions VARCHAR(255),
CHECK (Subtotal + Delivery_Charge + Tax - Discount >= 0),
FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Restaurant_ID) REFERENCES Restaurant(Restaurant_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Coupon_ID) REFERENCES Coupon(Coupon_ID)
ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;
CREATE TABLE Order_Item (
Order_Item_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Order_ID INT UNSIGNED NOT NULL,
Item_ID INT UNSIGNED NOT NULL,
Quantity SMALLINT UNSIGNED NOT NULL,
Unit_Price DECIMAL(8,2) NOT NULL,
Item_Total DECIMAL(10,2) GENERATED ALWAYS AS (Quantity * Unit_Price) STORED,
Item_Special_Request VARCHAR(255),
CHECK (Quantity > 0),
FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
ON UPDATE CASCADE ON DELETE CASCADE,
FOREIGN KEY (Item_ID) REFERENCES Menu_Item(Item_ID)
ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Payment (
Payment_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Order_ID INT UNSIGNED NOT NULL UNIQUE,
Payment_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
Amount DECIMAL(10,2) NOT NULL,
Payment_Method VARCHAR(20) NOT NULL,
Payment_Status ENUM('Pending', 'Successful', 'Failed', 'Refunded') NOT NULL DEFAULT 'Pending',
Transaction_Reference VARCHAR(50),
CHECK (Amount >= 0),
FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Delivery_Partner (
Partner_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
First_Name VARCHAR(50) NOT NULL,
Last_Name VARCHAR(50) NOT NULL,
Phone VARCHAR(15) NOT NULL,
Vehicle_Type VARCHAR(20) NOT NULL,
Vehicle_Number VARCHAR(15) NOT NULL,
Partner_Status ENUM('Available', 'Assigned', 'Offline', 'Suspended') NOT NULL,
Joining_Date DATE NOT NULL
) ENGINE=InnoDB;
CREATE TABLE Delivery (
Delivery_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Order_ID INT UNSIGNED NOT NULL UNIQUE,
Partner_ID INT UNSIGNED NOT NULL,

Pickup_Time DATETIME,
Estimated_Delivery_Time DATETIME,
Actual_Delivery_Time DATETIME,
Delivery_Status ENUM('Assigned', 'Picked_Up', 'Out_for_Delivery', 'Delivered', 'Failed',
'Cancelled') NOT NULL DEFAULT 'Assigned',
FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Partner_ID) REFERENCES Delivery_Partner(Partner_ID)
ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Review (
Review_ID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
Customer_ID INT UNSIGNED NOT NULL,
Restaurant_ID INT UNSIGNED NOT NULL,
Order_ID INT UNSIGNED NOT NULL UNIQUE,
Rating TINYINT UNSIGNED NOT NULL,
Review_Text VARCHAR(1000),
Review_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
Review_Status ENUM('Published', 'Hidden', 'Removed') NOT NULL DEFAULT 'Published',
CHECK (Rating BETWEEN 1 AND 5),
FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Restaurant_ID) REFERENCES Restaurant(Restaurant_ID)
ON UPDATE CASCADE ON DELETE RESTRICT,
FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- SAMPLE DATA
INSERT INTO Customer (Customer_ID, First_Name, Last_Name, Email, Phone, Date_Joined, Customer_Status)
VALUES
(1, 'Aarav', 'Sharma', 'aarav.sharma@example.com', '9876500001', '2025-01-10', 'Active'),
(2, 'Priya', 'Singh', 'priya.singh@example.com', '9876500002', '2025-02-14', 'Active'),
(3, 'Rohan', 'Verma', 'rohan.verma@example.com', '9876500003', '2025-03-05', 'Active'),
(4, 'Neha', 'Gupta', 'neha.gupta@example.com', '9876500004', '2025-04-20', 'Inactive');
INSERT INTO Address (Address_ID, Customer_ID, House_No, Street, Landmark, City, State, Pincode,
Address_Type) VALUES
(1, 1, 'H-12', 'Sector 17', 'Near Plaza', 'Chandigarh', 'Chandigarh', '160017', 'Home'),
(2, 1, 'Flat 5B', 'Phase 5', 'Near Tech Park', 'Mohali', 'Punjab', '160059', 'Work'),
(3, 2, '221', 'Sector 9', 'Main Market', 'Panchkula', 'Haryana', '134109', 'Home'),
(4, 3, '45', 'VIP Road', 'Near Metro Mall', 'Zirakpur', 'Punjab', '140603', 'Home');
INSERT INTO Restaurant (Restaurant_ID, Restaurant_Name, Phone, Email, Cuisine_Type, Restaurant_Address,
Opening_Time, Closing_Time, Restaurant_Status) VALUES
(1, 'Spice Junction', '0172-2700001', 'spicejunction@example.com', 'North Indian', 'SCO 45, Sector 17,
Chandigarh', '10:00:00', '23:00:00', 'Active'),
(2, 'Tandoori Nights', '0172-2700002', 'tandoorinights@example.com', 'Mughlai & Fast Food', 'Phase 5,
Mohali', '11:00:00', '23:30:00', 'Active');
INSERT INTO Category (Category_ID, Category_Name, Category_Description, Category_Status) VALUES
(1, 'North Indian', 'Curries, biryanis, and breads', 'Active'),
(2, 'Fast Food', 'Burgers, wraps, and quick snacks', 'Active'),
(3, 'Beverages', 'Cold coffees, shakes, and soft drinks', 'Active');
INSERT INTO Menu_Item (Item_ID, Restaurant_ID, Category_ID, Item_Name, Description, Price, Veg_NonVeg,

Availability_Status, Preparation_Time) VALUES
(1, 1, 1, 'Paneer Butter Masala', 'Cottage cheese in rich tomato gravy', 280.00, 'Veg', 'Available',
20),
(2, 1, 1, 'Chicken Biryani', 'Aromatic basmati rice with spiced chicken', 340.00, 'Non-Veg',
'Available', 25),
(3, 2, 2, 'Veg Burger', 'Crispy patty burger with cheese', 150.00, 'Veg', 'Available', 12),
(4, 2, 1, 'Masala Dosa', 'South Indian crispy crepe with potato filling', 140.00, 'Veg', 'Unavailable',
15),
(5, 1, 3, 'Cold Coffee', 'Chilled blended coffee with ice cream', 110.00, 'Veg', 'Available', 8);
INSERT INTO Coupon (Coupon_ID, Coupon_Code, Description, Discount_Type, Discount_Value,
Minimum_Order_Value, Maximum_Discount, Valid_From, Valid_To, Usage_Limit, Coupon_Status) VALUES
(1, 'WELCOME50', 'Flat Rs 50 off on orders above Rs 250', 'Flat', 50.00, 250.00, NULL, '2025-01-01',
'2026-12-31', 500, 'Active'),
(2, 'SAVE20', '20% off up to Rs 100', 'Percentage', 20.00, 300.00, 100.00, '2025-01-01', '2026-12-31',
200, 'Active');
INSERT INTO Orders (Order_ID, Customer_ID, Restaurant_ID, Coupon_ID, Order_DateTime, Order_Status,
Subtotal, Delivery_Charge, Discount, Tax, Special_Instructions) VALUES
(1, 1, 1, 1, '2026-10-01 13:15:00', 'Delivered', 620.00, 40.00, 50.00, 31.00, 'Less spicy'),
(2, 2, 2, NULL, '2026-10-02 19:30:00', 'Picked_Up', 300.00, 30.00, 0.00, 15.00, 'Ring doorbell'),
(3, 3, 1, NULL, '2026-10-03 12:10:00', 'Placed', 280.00, 40.00, 0.00, 14.00, NULL),
(4, 1, 1, NULL, '2026-10-05 20:45:00', 'Delivered', 260.00, 35.00, 0.00, 13.00, 'Extra napkins');
INSERT INTO Order_Item (Order_Item_ID, Order_ID, Item_ID, Quantity, Unit_Price, Item_Special_Request)
VALUES
(1, 1, 1, 1, 280.00, NULL),
(2, 1, 2, 1, 340.00, 'Extra raita'),
(3, 2, 3, 2, 150.00, 'No onions'),
(4, 3, 1, 1, 280.00, NULL),
(5, 4, 1, 1, 260.00, 'Historical price Rs 260');
INSERT INTO Payment (Payment_ID, Order_ID, Payment_DateTime, Amount, Payment_Method, Payment_Status,
Transaction_Reference) VALUES
(1, 1, '2026-10-01 13:16:00', 641.00, 'UPI', 'Successful', 'UPI9001001'),
(2, 2, '2026-10-02 19:31:00', 345.00, 'Card', 'Successful', 'CRD9001002'),
(3, 4, '2026-10-05 20:46:00', 308.00, 'Wallet', 'Successful', 'WLT9001004');
INSERT INTO Delivery_Partner (Partner_ID, First_Name, Last_Name, Phone, Vehicle_Type, Vehicle_Number,
Partner_Status, Joining_Date) VALUES
(1, 'Vikram', 'Gill', '9811100001', 'Bike', 'CH01AB1234', 'Available', '2024-06-01'),
(2, 'Manpreet', 'Kaur', '9811100002', 'Scooter', 'PB65CD5678', 'Assigned', '2024-08-15');
INSERT INTO Delivery (Delivery_ID, Order_ID, Partner_ID, Pickup_Time, Estimated_Delivery_Time,
Actual_Delivery_Time, Delivery_Status) VALUES
(1, 1, 1, '2026-10-01 13:35:00', '2026-10-01 14:05:00', '2026-10-01 13:58:00', 'Delivered'),
(2, 2, 2, '2026-10-02 19:50:00', '2026-10-02 20:20:00', NULL, 'Out_for_Delivery'),
(3, 4, 1, '2026-10-05 21:05:00', '2026-10-05 21:35:00', '2026-10-05 21:30:00', 'Delivered');
INSERT INTO Review (Review_ID, Customer_ID, Restaurant_ID, Order_ID, Rating, Review_Text, Review_Date,
Review_Status) VALUES
(1, 1, 1, 1, 5, 'Rich paneer gravy and hot biryani!', '2026-10-01 15:00:00', 'Published'),
(2, 1, 1, 4, 4, 'Delivered right on time.', '2026-10-05 22:15:00', 'Published');

-- PHASE 4: HELPER TABLES, STORED FUNCTIONS, PROCEDURES, CURSORS AND TRIGGERS

USE food_delivery_management;
CREATE TABLE Restaurant_Summary (
  Restaurant_ID     INT UNSIGNED PRIMARY KEY,
  Restaurant_Name   VARCHAR(100) NOT NULL,
  Total_Orders      INT NOT NULL DEFAULT 0,
  Delivered_Orders  INT NOT NULL DEFAULT 0,
  Total_Revenue     DECIMAL(12,2) NOT NULL DEFAULT 0,
  Avg_Rating        DECIMAL(3,2) NULL,
  Performance_Grade VARCHAR(20) NOT NULL,
  Generated_At      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (Restaurant_ID) REFERENCES Restaurant(Restaurant_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Order_Status_Log (
  Log_ID     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  Order_ID   INT UNSIGNED NOT NULL,
  Old_Status VARCHAR(20) NOT NULL,
  New_Status VARCHAR(20) NOT NULL,
  Changed_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Changed_By VARCHAR(100) NOT NULL
) ENGINE=InnoDB;
USE food_delivery_management;
DELIMITER $$
-- FUNCTION 1 : fn_calculate_discount
DROP FUNCTION IF EXISTS fn_calculate_discount$$
CREATE FUNCTION fn_calculate_discount(p_coupon_id INT UNSIGNED, p_subtotal DECIMAL(10,2))
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_type    VARCHAR(20);
    DECLARE v_value   DECIMAL(8,2);
    DECLARE v_min     DECIMAL(8,2);
    DECLARE v_max     DECIMAL(8,2);
    DECLARE v_from    DATE;
    DECLARE v_to      DATE;
    DECLARE v_status  VARCHAR(20);
    DECLARE v_discount DECIMAL(10,2) DEFAULT 0;
    DECLARE v_found   TINYINT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    IF p_coupon_id IS NULL OR p_subtotal IS NULL OR p_subtotal <= 0 THEN
        RETURN 0.00;
    END IF;
    SELECT Discount_Type, Discount_Value, Minimum_Order_Value, Maximum_Discount,
           Valid_From, Valid_To, Coupon_Status
      INTO v_type, v_value, v_min, v_max, v_from, v_to, v_status
      FROM Coupon WHERE Coupon_ID = p_coupon_id;
    IF v_found = 0 THEN RETURN 0.00; END IF;                       -- coupon does not exist
    IF v_status <> 'Active' THEN RETURN 0.00; END IF;              -- expired / disabled
    IF CURDATE() NOT BETWEEN v_from AND v_to THEN RETURN 0.00; END IF;
    IF p_subtotal < v_min THEN RETURN 0.00; END IF;                -- minimum order value not met
    IF v_type = 'Percentage' THEN
        SET v_discount = ROUND(p_subtotal * v_value / 100, 2);
        IF v_max IS NOT NULL AND v_discount > v_max THEN SET v_discount = v_max; END IF;
    ELSE
        SET v_discount = v_value;
    END IF;
    IF v_discount > p_subtotal THEN SET v_discount = p_subtotal; END IF;
    RETURN v_discount;
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- FUNCTION 2 : fn_delivery_duration
DROP FUNCTION IF EXISTS fn_delivery_duration$$
CREATE FUNCTION fn_delivery_duration(p_delivery_id INT UNSIGNED)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_pickup  DATETIME;
    DECLARE v_actual  DATETIME;
    DECLARE v_found   TINYINT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    IF p_delivery_id IS NULL THEN RETURN -1; END IF;
    SELECT Pickup_Time, Actual_Delivery_Time INTO v_pickup, v_actual
      FROM Delivery WHERE Delivery_ID = p_delivery_id;
    IF v_found = 0 OR v_pickup IS NULL OR v_actual IS NULL OR v_actual < v_pickup THEN
        RETURN -1;                 -- -1 = not found / not delivered yet / invalid times
    END IF;
    RETURN TIMESTAMPDIFF(MINUTE, v_pickup, v_actual);
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- PROCEDURE 1 : sp_add_order_item
DROP PROCEDURE IF EXISTS sp_add_order_item$$
CREATE PROCEDURE sp_add_order_item(
    IN  p_order_id INT UNSIGNED,
    IN  p_item_id  INT UNSIGNED,
    IN  p_quantity INT,
    OUT p_status   VARCHAR(150))
BEGIN
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_order_rest   INT UNSIGNED;
    DECLARE v_coupon       INT UNSIGNED;
    DECLARE v_item_rest    INT UNSIGNED;
    DECLARE v_price        DECIMAL(8,2);
    DECLARE v_avail        VARCHAR(20);
    DECLARE v_subtotal     DECIMAL(10,2);
    DECLARE v_discount     DECIMAL(10,2);
    DECLARE v_msg          TEXT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_status = CONCAT('ERROR: ', v_msg);
    END;
    START TRANSACTION;
    SELECT Order_Status, Restaurant_ID, Coupon_ID INTO v_order_status, v_order_rest, v_coupon
      FROM Orders WHERE Order_ID = p_order_id FOR UPDATE;
    IF v_order_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order does not exist';
    END IF;
    IF v_order_status <> 'Placed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Items can be added only while order status is Placed';
    END IF;
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity must be greater than zero';
    END IF;
    SELECT Restaurant_ID, Price, Availability_Status INTO v_item_rest, v_price, v_avail
      FROM Menu_Item WHERE Item_ID = p_item_id;
    IF v_price IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Menu item does not exist';
    END IF;
    IF v_avail <> 'Available' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Menu item is currently unavailable';
    END IF;
    IF v_item_rest <> v_order_rest THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Item belongs to a different restaurant than the order';
    END IF;
    -- 1) add the line item at the current menu price
    INSERT INTO Order_Item (Order_ID, Item_ID, Quantity, Unit_Price)
    VALUES (p_order_id, p_item_id, p_quantity, v_price);
    -- 2) recalculate subtotal, coupon discount and 5% tax
    SELECT SUM(Item_Total) INTO v_subtotal FROM Order_Item WHERE Order_ID = p_order_id;
    SET v_discount = fn_calculate_discount(v_coupon, v_subtotal);
    UPDATE Orders
       SET Subtotal = v_subtotal,
           Discount = v_discount,
           Tax      = ROUND(v_subtotal * 0.05, 2)
     WHERE Order_ID = p_order_id;
    COMMIT;
    SET p_status = CONCAT('SUCCESS: item added, new subtotal = ', v_subtotal);
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- PROCEDURE 2 : sp_assign_delivery_partner
DROP PROCEDURE IF EXISTS sp_assign_delivery_partner$$
CREATE PROCEDURE sp_assign_delivery_partner(
    IN  p_order_id   INT UNSIGNED,
    OUT p_partner_id INT UNSIGNED,
    OUT p_status     VARCHAR(150))
BEGIN
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_msg          TEXT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_partner_id = NULL;
        SET p_status = CONCAT('ERROR: ', v_msg);
    END;
    SET p_partner_id = NULL;
    START TRANSACTION;
    SELECT Order_Status INTO v_order_status FROM Orders WHERE Order_ID = p_order_id FOR UPDATE;
    IF v_order_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order does not exist';
    END IF;
    IF v_order_status NOT IN ('Accepted','Preparing','Ready') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order is not ready for delivery assignment';
    END IF;
    IF EXISTS (SELECT 1 FROM Delivery WHERE Order_ID = p_order_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A delivery is already assigned to this order';
    END IF;
    SELECT Partner_ID INTO p_partner_id FROM Delivery_Partner
     WHERE Partner_Status = 'Available' ORDER BY Partner_ID LIMIT 1 FOR UPDATE;
    IF p_partner_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No delivery partner is available right now';
    END IF;
    INSERT INTO Delivery (Order_ID, Partner_ID, Estimated_Delivery_Time, Delivery_Status)
    VALUES (p_order_id, p_partner_id, DATE_ADD(NOW(), INTERVAL 45 MINUTE), 'Assigned');
    UPDATE Delivery_Partner SET Partner_Status = 'Assigned' WHERE Partner_ID = p_partner_id;
    COMMIT;
    SET p_status = CONCAT('SUCCESS: partner ', p_partner_id, ' assigned to order ', p_order_id);
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- CURSOR PROGRAM 1 : sp_cursor_expire_coupons
DROP PROCEDURE IF EXISTS sp_cursor_expire_coupons$$
CREATE PROCEDURE sp_cursor_expire_coupons(OUT p_expired_count INT)
BEGIN
    DECLARE v_id    INT UNSIGNED;
    DECLARE v_code  VARCHAR(20);
    DECLARE v_to    DATE;
    DECLARE v_done  TINYINT DEFAULT 0;
    DECLARE v_msg   TEXT;
    DECLARE cur_coupon CURSOR FOR
        SELECT Coupon_ID, Coupon_Code, Valid_To FROM Coupon
         WHERE Coupon_Status = 'Active' AND Valid_To < CURDATE();
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_expired_count = -1;
        SELECT CONCAT('ERROR: ', v_msg) AS error_message;
    END;
    SET p_expired_count = 0;
    START TRANSACTION;
    OPEN cur_coupon;
    read_loop: LOOP
        FETCH cur_coupon INTO v_id, v_code, v_to;
        IF v_done = 1 THEN LEAVE read_loop; END IF;
        UPDATE Coupon SET Coupon_Status = 'Expired' WHERE Coupon_ID = v_id;
        SET p_expired_count = p_expired_count + 1;
        SELECT CONCAT('Coupon ', v_code, ' expired on ', v_to, ' -> status set to Expired') AS action_log;
    END LOOP;
    CLOSE cur_coupon;
    COMMIT;
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- CURSOR PROGRAM 2 : sp_cursor_restaurant_summary
DROP PROCEDURE IF EXISTS sp_cursor_restaurant_summary$$
CREATE PROCEDURE sp_cursor_restaurant_summary()
BEGIN
    DECLARE v_rid    INT UNSIGNED;
    DECLARE v_rname  VARCHAR(100);
    DECLARE v_done   TINYINT DEFAULT 0;
    DECLARE v_total  INT;
    DECLARE v_deliv  INT;
    DECLARE v_rev    DECIMAL(12,2);
    DECLARE v_avg    DECIMAL(3,2);
    DECLARE v_grade  VARCHAR(20);
    DECLARE v_msg    TEXT;
    DECLARE cur_rest CURSOR FOR
        SELECT Restaurant_ID, Restaurant_Name FROM Restaurant ORDER BY Restaurant_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        ROLLBACK;
        SELECT CONCAT('ERROR: ', v_msg) AS error_message;
    END;
    START TRANSACTION;
    DELETE FROM Restaurant_Summary;
    OPEN cur_rest;
    rest_loop: LOOP
        FETCH cur_rest INTO v_rid, v_rname;
        IF v_done = 1 THEN LEAVE rest_loop; END IF;
        SELECT COUNT(*),
               COALESCE(SUM(Order_Status = 'Delivered'), 0),
               COALESCE(SUM(CASE WHEN Order_Status = 'Delivered' THEN Total_Amount END), 0)
          INTO v_total, v_deliv, v_rev
          FROM Orders WHERE Restaurant_ID = v_rid;
        SELECT AVG(Rating) INTO v_avg FROM Review
         WHERE Restaurant_ID = v_rid AND Review_Status = 'Published';
        SET v_grade = CASE WHEN v_avg IS NULL THEN 'No Reviews'
                           WHEN v_avg >= 4.5  THEN 'Excellent'
                           WHEN v_avg >= 3.5  THEN 'Good'
                           ELSE 'Needs Improvement' END;
        INSERT INTO Restaurant_Summary
            (Restaurant_ID, Restaurant_Name, Total_Orders, Delivered_Orders, Total_Revenue, Avg_Rating, Performance_Grade)
        VALUES (v_rid, v_rname, v_total, v_deliv, v_rev, v_avg, v_grade);
    END LOOP;
    CLOSE cur_rest;
    COMMIT;
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- TRIGGER 1 : trg_review_before_insert
DROP TRIGGER IF EXISTS trg_review_before_insert$$
CREATE TRIGGER trg_review_before_insert
BEFORE INSERT ON Review
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_cust   INT UNSIGNED;
    DECLARE v_rest   INT UNSIGNED;
    SELECT Order_Status, Customer_ID, Restaurant_ID INTO v_status, v_cust, v_rest
      FROM Orders WHERE Order_ID = NEW.Order_ID;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review rejected: order does not exist';
    END IF;
    IF v_status <> 'Delivered' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review rejected: review allowed only for a Delivered order';
    END IF;
    IF v_cust <> NEW.Customer_ID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review rejected: customer did not place this order';
    END IF;
    IF v_rest <> NEW.Restaurant_ID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review rejected: restaurant does not match the order';
    END IF;
END$$
DELIMITER ;
USE food_delivery_management;
DELIMITER $$
-- TRIGGER 2 : trg_orders_before_update
DROP TRIGGER IF EXISTS trg_orders_before_update$$
CREATE TRIGGER trg_orders_before_update
BEFORE UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF OLD.Order_Status <> NEW.Order_Status THEN
        IF OLD.Order_Status IN ('Delivered','Cancelled') THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Status change rejected: Delivered/Cancelled orders are final';
        END IF;
        INSERT INTO Order_Status_Log (Order_ID, Old_Status, New_Status, Changed_By)
        VALUES (OLD.Order_ID, OLD.Order_Status, NEW.Order_Status, CURRENT_USER());
    END IF;
END$$
DELIMITER ;


-- OPTIONAL TRANSACTION DEMONSTRATION
-- This update is intentionally rolled back, so the sample data remains unchanged.
START TRANSACTION;
UPDATE Coupon
SET Coupon_Status = 'Disabled'
WHERE Coupon_ID = 1;
ROLLBACK;
-- After ROLLBACK, Coupon_ID 1 retains its previous Coupon_Status.

