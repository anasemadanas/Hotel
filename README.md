<div align="center">

# 🏨 Al-Rawabi Hotel Reservation System

### Integrated Relational Database Design & MySQL 8.0 Physical Implementation (Phase 1)

[![MySQL](https://img.shields.io/badge/MySQL-8.0%2B-00758F?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Engine](https://img.shields.io/badge/Storage_Engine-InnoDB-orange?style=for-the-badge)](https://dev.mysql.com/doc/refman/8.0/en/innodb-storage-engine.html)
[![Normalization](https://img.shields.io/badge/Normalization-3NF-2EA44F?style=for-the-badge)](#)
[![Modeling](https://img.shields.io/badge/EER_%26_ERD-Chen_%7C_Crow's_Foot-1F4E78?style=for-the-badge)](#)

_A complete database engineering lifecycle project covering requirements analysis, Extended Entity-Relationship (EER) modeling, 3NF logical mapping, system metadata cataloging, and production-ready MySQL 8.0 DDL/Triggers._

---

[System Overview](#-system-overview--design-assumptions) •
[Schema Architecture](#-relational-schema-architecture-3nf) •
[Diagrams & Catalog](#-visual-diagrams--system-catalog) •
[Quick Start (SQL)](#-quick-start--sql-deployment) •
[Project Team](#-project-team-members)

</div>

---

## 📋 System Overview & Design Assumptions

**Al-Rawabi Hotel** requires a normalized relational database system to manage staff hierarchies, guest identities, accompanying dependents, dynamic room inventory, reservations, and ancillary hotel services.

### Core Business & Structural Rules

- **Shared Supertype (`PERSON`) & Specialization (`ISA`):** Eliminates duplicate personal records and supports multi-role individuals (e.g., an employee booking a personal stay as a guest) via **Total, Overlapping (`o`)** specialization into `EMPLOYEE` and `GUEST`.
- **1NF Multi-Valued Phone Decomposition:** Contact phone numbers (`Phone_Numbers`) are normalized into a dedicated `PERSON_PHONE` table (`0..N` phones per person).
- **Recursive Staff Supervision (`EMPLOYEE`):** Modeled as a recursive `0..1` to `0..N` relationship via `Supervisor_ID`, strictly enforcing `Supervisor_ID <> Person_ID` to prevent self-supervision.
- **Existence-Dependent Companions (`DEPENDENT`):** Linked to a single owning `GUEST` (`ON DELETE CASCADE`) with an independent surrogate primary key (`Dependent_ID`). Dependents are descriptive records and do not participate in the `PERSON` (`ISA`) hierarchy.
- **Dynamic Derived Attributes:**
  - `GUEST.Age` $\rightarrow$ Computed dynamically from `Birth_Date` (`TIMESTAMPDIFF`).
  - `RESERVATION.Duration` $\rightarrow$ Computed dynamically as `DATEDIFF(Check_Out, Check_In)` (calendar nights, `Check_Out > Check_In`).
  - `ROOM.Availability_Status` $\rightarrow$ Derived dynamically for any interval `[Start, End)` by checking non-overlapping bookings rather than storing a static status flag.
- **Historical Pricing Snapshots:**
  - `RESERVATION_ROOM.Rate_Per_Night` locks the agreed nightly room rate at booking time.
  - `RESERVATION_SERVICE.Unit_Cost_At_Request` locks the service unit cost at request time, ensuring future catalog price updates never alter historical invoices.
- **Controlled Derived Subtotal (`Total_Amount`):** Atomically maintained via database triggers summarizing room rates $\times$ nights plus service quantities $\times$ historical unit costs.

> **Phase 1 Scope Exclusions:** Taxes, discounts, security deposits, room maintenance states, time-of-day check-in/out windows, and room occupancy capacities fall outside Phase 1 scope.

---

## 🗂️ Relational Schema Architecture (3NF)

The database comprises **10 normalized InnoDB tables** grouped by domain responsibility:

| Category            | Table Name            | Primary Key                 | Foreign Key(s) & Referential Actions                                                                    | Key Constraints & Rules                                         |
| :------------------ | :-------------------- | :-------------------------- | :------------------------------------------------------------------------------------------------------ | :-------------------------------------------------------------- |
| **Supertype**       | `PERSON`              | `Person_ID` _(AI)_          | —                                                                                                       | `First_Name`, `Last_Name` `NOT NULL`; `Middle_Name` `NULL`      |
| **Subtype**         | `EMPLOYEE`            | `Person_ID`                 | `Person_ID` $\rightarrow$ `PERSON` (`CASCADE`)<br>`Supervisor_ID` $\rightarrow$ `EMPLOYEE` (`SET NULL`) | `CHECK (Supervisor_ID IS NULL OR Supervisor_ID <> Person_ID)`   |
| **Subtype**         | `GUEST`               | `Person_ID`                 | `Person_ID` $\rightarrow$ `PERSON` (`CASCADE`)                                                          | `UNIQUE (National_ID_or_Passport_No)`, `Birth_Date` `NOT NULL`  |
| **1NF / Weak-Link** | `PERSON_PHONE`        | `(Person_ID, Phone_Number)` | `Person_ID` $\rightarrow$ `PERSON` (`CASCADE`)                                                          | Eliminates multi-valued repeating phone groups                  |
| **Dependent**       | `DEPENDENT`           | `Dependent_ID` _(AI)_       | `Guest_ID` $\rightarrow$ `GUEST` (`CASCADE`)                                                            | Mandatory owning guest (`1` to `0..N`)                          |
| **Inventory**       | `ROOM`                | `Room_No`                   | —                                                                                                       | `Type IN ('Single', 'Double', 'Suite')`, `Price_Per_Night >= 0` |
| **Booking**         | `RESERVATION`         | `Res_ID` _(AI)_             | `Guest_ID` $\rightarrow$ `GUEST` (`RESTRICT`)<br>`Employee_ID` $\rightarrow$ `EMPLOYEE` (`RESTRICT`)    | `CHECK (Check_Out > Check_In)`, `CHECK (Total_Amount >= 0)`     |
| **Associative**     | `RESERVATION_ROOM`    | `(Res_ID, Room_No)`         | `Res_ID` $\rightarrow$ `RESERVATION` (`CASCADE`)<br>`Room_No` $\rightarrow$ `ROOM` (`RESTRICT`)         | `Rate_Per_Night >= 0` + Trigger prevents date interval overlaps |
| **Catalog**         | `SERVICE`             | `Service_ID` _(AI)_         | —                                                                                                       | `UNIQUE (Service_Name)`, `CHECK (Cost >= 0)`                    |
| **Associative**     | `RESERVATION_SERVICE` | `(Res_ID, Service_ID)`      | `Res_ID` $\rightarrow$ `RESERVATION` (`CASCADE`)<br>`Service_ID` $\rightarrow$ `SERVICE` (`RESTRICT`)   | `CHECK (Quantity > 0)`, `CHECK (Unit_Cost_At_Request >= 0)`     |

---

## 📊 Visual Diagrams & System Catalog

> **Tip for GitHub:** Place your exported diagram PNGs inside a `docs/diagrams/` folder in your repository so they render automatically below.

### 1. Conceptual Chen EER Diagram

Models entities, composite/multi-valued/derived attributes, Total Overlapping `ISA` specialization (`o`), recursive supervision, and participation constraints (`Double Line` = Total, `Single Line` = Partial).

![Conceptual Chen EER Diagram](docs/diagrams/Al_Rawabi_Hotel_Conceptual_EER.png)

### 2. Logical Relational Schema (3NF Crow's Foot ERD)

Maps the EER model into 3NF relations with primary/foreign keys, associative bridge tables (`RESERVATION_ROOM`, `RESERVATION_SERVICE`), and Crow's Foot cardinalities.

![Logical 3NF Crow's Foot ERD](docs/diagrams/Al_Rawabi_Hotel_Logical_ERD.png)

### 3. Physical Database Schema (MySQL 8.0 / InnoDB)

Specifies exact MySQL data types (`INT UNSIGNED`, `VARCHAR`, `DECIMAL(10,2)`, `DATE`), indexes (`PK`, `FK`, `UQ`, `IDX`), `CHECK` constraints, and referential actions.

![Physical MySQL 8.0 Schema](docs/diagrams/Al_Rawabi_Hotel_Physical_MySQL8.png)

### 4. Database System Catalog (Metadata Dictionary)

Complete metadata dictionary documenting all 10 tables and 37 physical columns, nullability, and integrity constraints.

![Database System Catalog](docs/diagrams/Al_Rawabi_Hotel_Database_Catalog.png)

---

## 🚀 Quick Start & SQL Deployment

### Repository Structure

```text
al-rawabi-hotel-db/
├── README.md
├── sql/
│   └── al_rawabi_hotel_mysql8.sql          # Full DDL, Views & Integrity Triggers
├── docs/
│   ├── Hotel_Reservation_Phase1_Final.docx # Complete Phase 1 Analysis Report
│   ├── Al_Rawabi_Hotel_Catalog_ERD.xlsx    # System Catalog & Metadata Workbook
│   └── diagrams/
│       ├── Al_Rawabi_Hotel_Conceptual_EER.png
│       ├── Al_Rawabi_Hotel_Logical_ERD.png
│       ├── Al_Rawabi_Hotel_Physical_MySQL8.png
│       └── Al_Rawabi_Hotel_Database_Catalog.png
```

### Running the Database Script (MySQL 8.0+)

1. Clone the repository:
   ```bash
   git clone https://github.com/<your-username>/al-rawabi-hotel-db.git
   cd al-rawabi-hotel-db
   ```
2. Execute the SQL script in MySQL Workbench or via CLI:
   ```bash
   mysql -u root -p < sql/al_rawabi_hotel_mysql8.sql
   ```
3. **Included Database Objects:**
   - **10 InnoDB Tables** with `utf8mb4_unicode_ci` collation and full `CHECK` / `FK` constraints.
   - **Dynamic Views:** `vw_Guest_Details` (computes live `Age`) and `vw_Reservation_Summary` (computes `Duration`).
   - **Integrity Triggers:** `trg_res_room_before_insert` (blocks overlapping room reservations) and `trg_res_room_after_insert` / `trg_res_service_after_insert` (atomically recalculate `Reservation.Total_Amount`).

---

<div align="center">
  <sub>Database Systems Course — Phase 1 Deliverable • Al-Rawabi Hotel Reservation System</sub>
</div>
