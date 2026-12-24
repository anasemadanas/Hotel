-- Al-Rawabi Hotel Reservation System
-- Full Physical Database Schema + Triggers (MySQL 8.0 / InnoDB)
-- Aligned with Hotel_Reservation_3.docx, Logical 3NF ERD, Physical Schema, and System Catalog

CREATE DATABASE IF NOT EXISTS al_rawabi_hotel
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE al_rawabi_hotel;

SET FOREIGN_KEY_CHECKS = 0;

DROP TRIGGER IF EXISTS trg_res_room_no_overlap_ins;
DROP TRIGGER IF EXISTS trg_reservation_no_overlap_upd;
DROP TRIGGER IF EXISTS trg_res_room_min_one_del;
DROP TRIGGER IF EXISTS trg_res_staff_min_one_del;
DROP TRIGGER IF EXISTS trg_res_service_min_one_del;

DROP TABLE IF EXISTS Reservation_Service;
DROP TABLE IF EXISTS Reservation_Room;
DROP TABLE IF EXISTS Reservation_Staff;
DROP TABLE IF EXISTS Dependent;
DROP TABLE IF EXISTS Reservation;
DROP TABLE IF EXISTS Service;
DROP TABLE IF EXISTS Room;
DROP TABLE IF EXISTS Guest;
DROP TABLE IF EXISTS Employee;
DROP TABLE IF EXISTS Person_Phone;
DROP TABLE IF EXISTS Person;

SET FOREIGN_KEY_CHECKS = 1;


-- 1. PERSON
CREATE TABLE Person (
    Person_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    First_Name VARCHAR(100) NOT NULL,
    Middle_Name VARCHAR(100) NULL,
    Last_Name VARCHAR(100) NOT NULL,

    PRIMARY KEY (Person_ID)
) ENGINE=InnoDB;


-- 2. PERSON_PHONE
CREATE TABLE Person_Phone (
    Person_ID INT UNSIGNED NOT NULL,
    Phone_Number VARCHAR(32) NOT NULL,

    PRIMARY KEY (Person_ID, Phone_Number),

    CONSTRAINT fk_person_phone_person
        FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 3. EMPLOYEE
CREATE TABLE Employee (
    Employee_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Person_ID INT UNSIGNED NOT NULL,
    Hire_Date DATE NULL,
    Supervisor_ID INT UNSIGNED NULL,

    PRIMARY KEY (Employee_ID),

    UNIQUE KEY uq_employee_person (Person_ID),
    KEY ix_employee_supervisor (Supervisor_ID),

    CONSTRAINT fk_employee_person
        FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_employee_supervisor
        FOREIGN KEY (Supervisor_ID) REFERENCES Employee (Employee_ID)
        ON DELETE SET NULL
        ON UPDATE CASCADE,

    CONSTRAINT chk_employee_no_self_supervision
        CHECK (Supervisor_ID IS NULL OR Supervisor_ID <> Employee_ID)
) ENGINE=InnoDB;


-- 4. GUEST
CREATE TABLE Guest (
    Guest_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Person_ID INT UNSIGNED NOT NULL,
    National_ID VARCHAR(100) NULL,
    Passport_No VARCHAR(100) NULL,
    Birth_Date DATE NOT NULL,

    PRIMARY KEY (Guest_ID),

    UNIQUE KEY uq_guest_person (Person_ID),
    UNIQUE KEY uq_guest_national_id (National_ID),
    UNIQUE KEY uq_guest_passport_no (Passport_No),

    CONSTRAINT fk_guest_person
        FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_guest_id_required
        CHECK (National_ID IS NOT NULL OR Passport_No IS NOT NULL)
) ENGINE=InnoDB;


-- 5. DEPENDENT
CREATE TABLE Dependent (
    Guest_ID INT UNSIGNED NOT NULL,
    Dependent_ID INT UNSIGNED NOT NULL,
    Dependent_Name VARCHAR(200) NOT NULL,
    Relationship VARCHAR(60) NOT NULL,
    Gender VARCHAR(30) NOT NULL,
    Birth_Date DATE NOT NULL,

    PRIMARY KEY (Guest_ID, Dependent_ID),

    CONSTRAINT fk_dependent_guest
        FOREIGN KEY (Guest_ID) REFERENCES Guest (Guest_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 6. ROOM
CREATE TABLE Room (
    Room_No VARCHAR(20) NOT NULL,
    Type VARCHAR(30) NOT NULL,
    Price_Per_Night DECIMAL(10, 2) NOT NULL,

    PRIMARY KEY (Room_No),

    CONSTRAINT chk_room_type
        CHECK (Type IN ('Single', 'Double', 'Suite')),

    CONSTRAINT chk_room_price_non_negative
        CHECK (Price_Per_Night >= 0)
) ENGINE=InnoDB;


-- 7. RESERVATION
CREATE TABLE Reservation (
    Res_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Guest_ID INT UNSIGNED NOT NULL,
    Res_Date DATE NOT NULL,
    Check_In DATE NOT NULL,
    Check_Out DATE NOT NULL,
    Reservation_Status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    Total_Amount DECIMAL(10, 2) NOT NULL DEFAULT 0.00,

    PRIMARY KEY (Res_ID),

    KEY ix_reservation_guest (Guest_ID),
    KEY ix_reservation_check_in (Check_In),
    KEY ix_reservation_check_out (Check_Out),

    CONSTRAINT fk_reservation_guest
        FOREIGN KEY (Guest_ID) REFERENCES Guest (Guest_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_res_date_order
        CHECK (Res_Date <= Check_In),

    CONSTRAINT chk_res_stay_order
        CHECK (Check_Out > Check_In),

    CONSTRAINT chk_res_status
        CHECK (Reservation_Status IN ('Pending', 'Confirmed', 'Cancelled', 'Completed')),

    CONSTRAINT chk_res_total_non_negative
        CHECK (Total_Amount >= 0)
) ENGINE=InnoDB;


-- 8. RESERVATION_STAFF
CREATE TABLE Reservation_Staff (
    Action_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Res_ID INT UNSIGNED NOT NULL,
    Employee_ID INT UNSIGNED NOT NULL,
    Action_Type VARCHAR(40) NOT NULL,
    Action_Timestamp DATETIME NOT NULL,

    PRIMARY KEY (Action_ID),

    KEY ix_staff_res (Res_ID),
    KEY ix_staff_emp (Employee_ID),

    CONSTRAINT fk_staff_reservation
        FOREIGN KEY (Res_ID) REFERENCES Reservation (Res_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_staff_employee
        FOREIGN KEY (Employee_ID) REFERENCES Employee (Employee_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 9. RESERVATION_ROOM
CREATE TABLE Reservation_Room (
    Res_ID INT UNSIGNED NOT NULL,
    Room_No VARCHAR(20) NOT NULL,
    Rate_Per_Night DECIMAL(10, 2) NOT NULL,

    PRIMARY KEY (Res_ID, Room_No),

    KEY ix_res_room_room_no (Room_No),

    CONSTRAINT fk_res_room_reservation
        FOREIGN KEY (Res_ID) REFERENCES Reservation (Res_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_res_room_room
        FOREIGN KEY (Room_No) REFERENCES Room (Room_No)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_res_room_rate_non_negative
        CHECK (Rate_Per_Night >= 0)
) ENGINE=InnoDB;


-- 10. SERVICE
CREATE TABLE Service (
    Service_ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Service_Name VARCHAR(120) NOT NULL,
    Cost DECIMAL(10, 2) NOT NULL,

    PRIMARY KEY (Service_ID),

    UNIQUE KEY uq_service_name (Service_Name),

    CONSTRAINT chk_service_cost_non_negative
        CHECK (Cost >= 0)
) ENGINE=InnoDB;


-- 11. RESERVATION_SERVICE
CREATE TABLE Reservation_Service (
    Res_ID INT UNSIGNED NOT NULL,
    Service_ID INT UNSIGNED NOT NULL,
    Quantity INT UNSIGNED NOT NULL,
    Unit_Cost_At_Request DECIMAL(10, 2) NOT NULL,

    PRIMARY KEY (Res_ID, Service_ID),

    KEY ix_res_service_service_id (Service_ID),

    CONSTRAINT fk_res_service_reservation
        FOREIGN KEY (Res_ID) REFERENCES Reservation (Res_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_res_service_service
        FOREIGN KEY (Service_ID) REFERENCES Service (Service_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_res_service_qty_positive
        CHECK (Quantity > 0),

    CONSTRAINT chk_res_service_unit_cost_non_negative
        CHECK (Unit_Cost_At_Request >= 0)
) ENGINE=InnoDB;


-- ============================================================
-- TRIGGERS (BR-05, BR-07, BR-10, BR-11)
-- ============================================================

DELIMITER $$

-- BR-07: Prevent overlapping non-cancelled date ranges when assigning a room
CREATE TRIGGER trg_res_room_no_overlap_ins
BEFORE INSERT ON Reservation_Room
FOR EACH ROW
BEGIN
    DECLARE v_res_status VARCHAR(20);
    DECLARE v_check_in DATE;
    DECLARE v_check_out DATE;
    DECLARE v_conflict_count INT DEFAULT 0;

    SELECT Reservation_Status, Check_In, Check_Out
      INTO v_res_status, v_check_in, v_check_out
      FROM Reservation
     WHERE Res_ID = NEW.Res_ID;

    IF v_res_status IS NOT NULL AND v_res_status <> 'Cancelled' THEN
        SELECT COUNT(*)
          INTO v_conflict_count
          FROM Reservation_Room rr
          JOIN Reservation r ON r.Res_ID = rr.Res_ID
         WHERE rr.Room_No = NEW.Room_No
           AND rr.Res_ID <> NEW.Res_ID
           AND r.Reservation_Status <> 'Cancelled'
           AND v_check_in < r.Check_Out
           AND v_check_out > r.Check_In;

        IF v_conflict_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Room is already booked for an overlapping non-cancelled date range';
        END IF;
    END IF;
END$$

-- BR-07: Prevent overlapping non-cancelled date ranges when updating reservation dates/status
CREATE TRIGGER trg_reservation_no_overlap_upd
BEFORE UPDATE ON Reservation
FOR EACH ROW
BEGIN
    DECLARE v_conflict_count INT DEFAULT 0;

    IF NEW.Reservation_Status <> 'Cancelled' THEN
        SELECT COUNT(*)
          INTO v_conflict_count
          FROM Reservation_Room rr_new
          JOIN Reservation_Room rr_old ON rr_new.Room_No = rr_old.Room_No
          JOIN Reservation r_other ON r_other.Res_ID = rr_old.Res_ID
         WHERE rr_new.Res_ID = NEW.Res_ID
           AND r_other.Res_ID <> NEW.Res_ID
           AND r_other.Reservation_Status <> 'Cancelled'
           AND NEW.Check_In < r_other.Check_Out
           AND NEW.Check_Out > r_other.Check_In;

        IF v_conflict_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Updated dates conflict with another non-cancelled reservation for the same room';
        END IF;
    END IF;
END$$

-- BR-10: Prevent deleting the last room from a reservation
CREATE TRIGGER trg_res_room_min_one_del
BEFORE DELETE ON Reservation_Room
FOR EACH ROW
BEGIN
    DECLARE v_room_count INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_room_count
      FROM Reservation_Room
     WHERE Res_ID = OLD.Res_ID;

    IF v_room_count <= 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot remove the last room from a reservation; at least one room is required';
    END IF;
END$$

-- BR-05: Prevent deleting the last staff action from a reservation
CREATE TRIGGER trg_res_staff_min_one_del
BEFORE DELETE ON Reservation_Staff
FOR EACH ROW
BEGIN
    DECLARE v_staff_count INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_staff_count
      FROM Reservation_Staff
     WHERE Res_ID = OLD.Res_ID;

    IF v_staff_count <= 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot remove the last staff action from a reservation; at least one action is required';
    END IF;
END$$

-- BR-11: Prevent deleting the last reservation link for a catalog service (Total 1..N on Service)
CREATE TRIGGER trg_res_service_min_one_del
BEFORE DELETE ON Reservation_Service
FOR EACH ROW
BEGIN
    DECLARE v_srv_count INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_srv_count
      FROM Reservation_Service
     WHERE Service_ID = OLD.Service_ID;

    IF v_srv_count <= 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot remove the last reservation link for a catalog service (Total 1..N on Service)';
    END IF;
END$$

DELIMITER ;
