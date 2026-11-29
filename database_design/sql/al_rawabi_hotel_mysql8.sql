-- ============================================================================
-- Al-Rawabi Hotel Reservation System — Physical Database Schema (MySQL 8.0+)
-- Storage Engine: InnoDB | Character Set: utf8mb4 | Collation: utf8mb4_unicode_ci
-- Normalization: Third Normal Form (3NF)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS al_rawabi_hotel
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE al_rawabi_hotel;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Reservation_Service;
DROP TABLE IF EXISTS Reservation_Room;
DROP TABLE IF EXISTS Reservation;
DROP TABLE IF EXISTS Dependent;
DROP TABLE IF EXISTS Person_Phone;
DROP TABLE IF EXISTS Guest;
DROP TABLE IF EXISTS Employee;
DROP TABLE IF EXISTS Service;
DROP TABLE IF EXISTS Room;
DROP TABLE IF EXISTS Person;
SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================================
-- 1. PERSON (Supertype Base Table)
-- ============================================================================
CREATE TABLE Person (
  Person_ID   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  First_Name  VARCHAR(100) NOT NULL,
  Middle_Name VARCHAR(100) NULL,
  Last_Name   VARCHAR(100) NOT NULL,
  PRIMARY KEY (Person_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 2. EMPLOYEE (Subtype of PERSON — Total, Overlapping Specialization)
-- ============================================================================
CREATE TABLE Employee (
  Person_ID     INT UNSIGNED NOT NULL,
  Hire_Date     DATE         NULL,
  Supervisor_ID INT UNSIGNED NULL,
  PRIMARY KEY (Person_ID),
  KEY ix_employee_supervisor (Supervisor_ID),
  CONSTRAINT fk_employee_person
    FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_employee_supervisor
    FOREIGN KEY (Supervisor_ID) REFERENCES Employee (Person_ID)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT chk_employee_no_self_supervision
    CHECK (Supervisor_ID IS NULL OR Supervisor_ID <> Person_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 3. GUEST (Subtype of PERSON — Total, Overlapping Specialization)
--    Note: Age is derived dynamically from Birth_Date (not physically stored)
-- ============================================================================
CREATE TABLE Guest (
  Person_ID                  INT UNSIGNED NOT NULL,
  National_ID_or_Passport_No VARCHAR(100) NOT NULL,
  Birth_Date                 DATE         NOT NULL,
  PRIMARY KEY (Person_ID),
  UNIQUE KEY uq_guest_identity (National_ID_or_Passport_No),
  CONSTRAINT fk_guest_person
    FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 4. PERSON_PHONE (1NF Multi-Valued Attribute Decomposition)
-- ============================================================================
CREATE TABLE Person_Phone (
  Person_ID    INT UNSIGNED NOT NULL,
  Phone_Number VARCHAR(32)  NOT NULL,
  PRIMARY KEY (Person_ID, Phone_Number),
  CONSTRAINT fk_person_phone_person
    FOREIGN KEY (Person_ID) REFERENCES Person (Person_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 5. DEPENDENT (Existence-Dependent Entity with Independent Surrogate PK)
-- ============================================================================
CREATE TABLE Dependent (
  Dependent_ID   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Guest_ID       INT UNSIGNED NOT NULL,
  Dependent_Name VARCHAR(200) NOT NULL,
  Relationship   VARCHAR(60)  NOT NULL,
  Gender         VARCHAR(30)  NOT NULL,
  PRIMARY KEY (Dependent_ID),
  KEY ix_dependent_guest (Guest_ID),
  CONSTRAINT fk_dependent_guest
    FOREIGN KEY (Guest_ID) REFERENCES Guest (Person_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 6. ROOM (Hotel Room Inventory)
--    Note: Availability_Status is derived dynamically for [Start, End)
-- ============================================================================
CREATE TABLE Room (
  Room_No         VARCHAR(20)   NOT NULL,
  Type            VARCHAR(30)   NOT NULL,
  Price_Per_Night DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (Room_No),
  CONSTRAINT chk_room_type
    CHECK (Type IN ('Single', 'Double', 'Suite')),
  CONSTRAINT chk_room_price_non_negative
    CHECK (Price_Per_Night >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 7. RESERVATION (Booking Header)
--    Note: Duration is derived dynamically as DATEDIFF(Check_Out, Check_In)
-- ============================================================================
CREATE TABLE Reservation (
  Res_ID       INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  Guest_ID     INT UNSIGNED  NOT NULL,
  Employee_ID  INT UNSIGNED  NOT NULL,
  Res_Date     DATE          NOT NULL,
  Check_In     DATE          NOT NULL,
  Check_Out    DATE          NOT NULL,
  Total_Amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  PRIMARY KEY (Res_ID),
  KEY ix_reservation_guest (Guest_ID),
  KEY ix_reservation_employee (Employee_ID),
  KEY ix_reservation_dates (Check_In, Check_Out),
  CONSTRAINT fk_reservation_guest
    FOREIGN KEY (Guest_ID) REFERENCES Guest (Person_ID)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_reservation_employee
    FOREIGN KEY (Employee_ID) REFERENCES Employee (Person_ID)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT chk_reservation_dates
    CHECK (Check_Out > Check_In),
  CONSTRAINT chk_reservation_total_non_negative
    CHECK (Total_Amount >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 8. RESERVATION_ROOM (M:N Associative Table + Historical Rate Snapshot)
-- ============================================================================
CREATE TABLE Reservation_Room (
  Res_ID         INT UNSIGNED  NOT NULL,
  Room_No        VARCHAR(20)   NOT NULL,
  Rate_Per_Night DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (Res_ID, Room_No),
  KEY ix_reservation_room_room (Room_No),
  CONSTRAINT fk_res_room_reservation
    FOREIGN KEY (Res_ID) REFERENCES Reservation (Res_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_res_room_room
    FOREIGN KEY (Room_No) REFERENCES Room (Room_No)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT chk_res_room_rate_non_negative
    CHECK (Rate_Per_Night >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 9. SERVICE (Ancillary Hotel Services Catalog)
-- ============================================================================
CREATE TABLE Service (
  Service_ID   INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  Service_Name VARCHAR(120)  NOT NULL,
  Cost         DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (Service_ID),
  UNIQUE KEY uq_service_name (Service_Name),
  CONSTRAINT chk_service_cost_non_negative
    CHECK (Cost >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 10. RESERVATION_SERVICE (M:N Associative Table + Historical Cost Snapshot)
-- ============================================================================
CREATE TABLE Reservation_Service (
  Res_ID               INT UNSIGNED  NOT NULL,
  Service_ID           INT UNSIGNED  NOT NULL,
  Quantity             INT UNSIGNED  NOT NULL,
  Unit_Cost_At_Request DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (Res_ID, Service_ID),
  KEY ix_reservation_service_service (Service_ID),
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
  CONSTRAINT chk_res_service_cost_non_negative
    CHECK (Unit_Cost_At_Request >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 11. DYNAMIC DERIVED VIEWS (Age, Duration, Room Availability Status)
-- ============================================================================
CREATE OR REPLACE VIEW vw_Guest_Details AS
SELECT
  g.Person_ID,
  p.First_Name,
  p.Middle_Name,
  p.Last_Name,
  g.National_ID_or_Passport_No,
  g.Birth_Date,
  TIMESTAMPDIFF(YEAR, g.Birth_Date, CURDATE()) AS Age
FROM Guest g
JOIN Person p ON p.Person_ID = g.Person_ID;

CREATE OR REPLACE VIEW vw_Reservation_Summary AS
SELECT
  r.Res_ID,
  r.Guest_ID,
  r.Employee_ID,
  r.Res_Date,
  r.Check_In,
  r.Check_Out,
  DATEDIFF(r.Check_Out, r.Check_In) AS Duration,
  r.Total_Amount
FROM Reservation r;

-- ============================================================================
-- 12. TRIGGERS FOR ATOMIC SUBTOTAL RECOMPUTATION & OVERLAP PREVENTION
-- ============================================================================
DELIMITER $$

CREATE TRIGGER trg_res_room_before_insert
BEFORE INSERT ON Reservation_Room
FOR EACH ROW
BEGIN
  DECLARE v_check_in DATE;
  DECLARE v_check_out DATE;
  DECLARE v_conflict_count INT DEFAULT 0;

  SELECT Check_In, Check_Out INTO v_check_in, v_check_out
  FROM Reservation
  WHERE Res_ID = NEW.Res_ID;

  SELECT COUNT(*) INTO v_conflict_count
  FROM Reservation_Room rr
  JOIN Reservation r ON r.Res_ID = rr.Res_ID
  WHERE rr.Room_No = NEW.Room_No
    AND r.Res_ID <> NEW.Res_ID
    AND r.Check_In < v_check_out
    AND r.Check_Out > v_check_in;

  IF v_conflict_count > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Room is already reserved during the requested date interval.';
  END IF;
END$$

CREATE TRIGGER trg_res_room_after_insert
AFTER INSERT ON Reservation_Room
FOR EACH ROW
BEGIN
  UPDATE Reservation r
  SET r.Total_Amount = (
    COALESCE((
      SELECT SUM(rr.Rate_Per_Night * DATEDIFF(r.Check_Out, r.Check_In))
      FROM Reservation_Room rr
      WHERE rr.Res_ID = r.Res_ID
    ), 0.00)
    +
    COALESCE((
      SELECT SUM(rs.Quantity * rs.Unit_Cost_At_Request)
      FROM Reservation_Service rs
      WHERE rs.Res_ID = r.Res_ID
    ), 0.00)
  )
  WHERE r.Res_ID = NEW.Res_ID;
END$$

CREATE TRIGGER trg_res_service_after_insert
AFTER INSERT ON Reservation_Service
FOR EACH ROW
BEGIN
  UPDATE Reservation r
  SET r.Total_Amount = (
    COALESCE((
      SELECT SUM(rr.Rate_Per_Night * DATEDIFF(r.Check_Out, r.Check_In))
      FROM Reservation_Room rr
      WHERE rr.Res_ID = r.Res_ID
    ), 0.00)
    +
    COALESCE((
      SELECT SUM(rs.Quantity * rs.Unit_Cost_At_Request)
      FROM Reservation_Service rs
      WHERE rs.Res_ID = r.Res_ID
    ), 0.00)
  )
  WHERE r.Res_ID = NEW.Res_ID;
END$$

DELIMITER ;
