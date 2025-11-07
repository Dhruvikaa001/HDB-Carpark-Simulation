-- HDB Carpark Management System
-- Table Creation Script
-- SC2207 - Introduction to Databases - Group 5

-- =============================================
-- 1. Rules Table
-- =============================================
CREATE TABLE Rules (
    rule_no VARCHAR(20) NOT NULL,
    vehicle_type VARCHAR(20) NOT NULL,
    description VARCHAR(500) NOT NULL,
    fine_amount DECIMAL(10, 2) NOT NULL,
    CONSTRAINT PK_Rules PRIMARY KEY (rule_no),
    CONSTRAINT CK_Rules_VehicleType CHECK (vehicle_type IN ('car', 'motorcycle', 'commercial')),
    CONSTRAINT CK_Rules_FineAmount CHECK (fine_amount >= 0)
);

-- =============================================
-- 2. ParkingPass Table
-- =============================================
CREATE TABLE ParkingPass (
    pass_UID VARCHAR(20) NOT NULL,
    vehicle_type VARCHAR(20) NOT NULL,
    CONSTRAINT PK_ParkingPass PRIMARY KEY (pass_UID),
    CONSTRAINT CK_ParkingPass_VehicleType CHECK (vehicle_type IN ('car', 'motorcycle', 'commercial'))
);

-- =============================================
-- 3. Carpark Table
-- =============================================
CREATE TABLE Carpark (
    carpark_ID VARCHAR(20) NOT NULL,
    carpark_type VARCHAR(20) NOT NULL,
    free_parking_day VARCHAR(20),
    free_parking_time_range VARCHAR(50),
    night_parking_allowed CHAR(3) NOT NULL,
    totalRevenueSeasonParking DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    totalRevenueShortTerm DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    CONSTRAINT PK_Carpark PRIMARY KEY (carpark_ID),
    CONSTRAINT CK_Carpark_Type CHECK (carpark_type IN ('MSCP', 'Surface')),
    CONSTRAINT CK_Carpark_NightParking CHECK (night_parking_allowed IN ('Yes', 'No'))
);

-- =============================================
-- 4. HDBAddress Table
-- =============================================
CREATE TABLE HDBAddress (
    unit_no VARCHAR(20) NOT NULL,
    postal_code VARCHAR(10) NOT NULL,
    street_name VARCHAR(100) NOT NULL,
    block_no VARCHAR(10) NOT NULL,
    carpark_ID VARCHAR(20),
    CONSTRAINT PK_HDBAddress PRIMARY KEY (unit_no, postal_code),
    CONSTRAINT FK_HDBAddress_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE NO ACTION
    ON UPDATE CASCADE
);

-- =============================================
-- 5. Person Table
-- =============================================
CREATE TABLE Person (
    NRIC VARCHAR(20) NOT NULL,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    contact_no VARCHAR(20) NOT NULL,
    unit_no VARCHAR(20) NOT NULL,
    postal_code VARCHAR(10) NOT NULL,
    CONSTRAINT PK_Person PRIMARY KEY (NRIC),
    CONSTRAINT UQ_Person_Email UNIQUE (email),
    CONSTRAINT FK_Person_HDBAddress FOREIGN KEY (unit_no, postal_code)
    REFERENCES HDBAddress(unit_no, postal_code)
    ON DELETE NO ACTION
    ON UPDATE CASCADE,
    CONSTRAINT CK_Person_Email CHECK (email LIKE '%@%')
);

-- =============================================
-- 6. MSCP Table
-- =============================================
CREATE TABLE MSCP (
    carpark_ID VARCHAR(20) NOT NULL,
    clearance_height DECIMAL(4,2) NOT NULL,
    number_of_decks INT NOT NULL,
    CONSTRAINT PK_MSCP PRIMARY KEY (carpark_ID),
    CONSTRAINT FK_MSCP_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
    CONSTRAINT CK_MSCP_Height CHECK (clearance_height > 0),
    CONSTRAINT CK_MSCP_Decks CHECK (number_of_decks > 0)
);

-- =============================================
-- 7. Includes Table
-- =============================================
CREATE TABLE Includes (
    carpark_ID VARCHAR(20) NOT NULL,
    lot_colour VARCHAR(20) NOT NULL,
    lot_count INT NOT NULL,
    CONSTRAINT PK_Includes PRIMARY KEY (carpark_ID, lot_colour),
    CONSTRAINT FK_Includes_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
    CONSTRAINT CK_Includes_Colour CHECK (lot_colour IN ('Red-White', 'White', 'Yellow', 'Red')),
    CONSTRAINT CK_Includes_Count CHECK (lot_count >= 0)
);

-- =============================================
-- 8. Vehicle Table
-- =============================================
CREATE TABLE Vehicle (
    VRN VARCHAR(20) NOT NULL,
    priority INT,
    brand VARCHAR(50),
    model VARCHAR(50),
    year_manufactured INT,
    colour VARCHAR(20),
    vehicle_type VARCHAR(20) NOT NULL,
    owner_NRIC VARCHAR(20) NOT NULL,
    CONSTRAINT PK_Vehicle PRIMARY KEY (VRN),
    CONSTRAINT FK_Vehicle_Person FOREIGN KEY (owner_NRIC)
    REFERENCES Person(NRIC)
    ON DELETE NO ACTION
    ON UPDATE CASCADE,
    CONSTRAINT CK_Vehicle_Type CHECK (vehicle_type IN ('car', 'motorcycle', 'commercial')),
    CONSTRAINT CK_Vehicle_Year CHECK (year_manufactured >= 1900 AND year_manufactured <= YEAR(GETDATE())),
    CONSTRAINT CK_Vehicle_Priority CHECK (priority >= 1)
);

-- =============================================
-- 9. OBU Table
-- =============================================
CREATE TABLE OBU (
    OBU_ID VARCHAR(20) NOT NULL,
    VRN VARCHAR(20) NOT NULL,
    CONSTRAINT PK_OBU PRIMARY KEY (OBU_ID),
    CONSTRAINT UQ_OBU_VRN UNIQUE (VRN),
    CONSTRAINT FK_OBU_Vehicle FOREIGN KEY (VRN)
    REFERENCES Vehicle(VRN)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- =============================================
-- 10. ShortTermParking Table
-- =============================================
CREATE TABLE ShortTermParking (
    pass_UID VARCHAR(20) NOT NULL,
    hourly_charges DECIMAL(10, 2) NOT NULL,
    CONSTRAINT PK_ShortTermParking PRIMARY KEY(pass_UID),
    CONSTRAINT FK_ShortTermParking_Pass FOREIGN KEY (pass_UID)
    REFERENCES ParkingPass(pass_UID)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
    CONSTRAINT CK_ShortTermParking_Charges CHECK (hourly_charges >= 0)
);

-- =============================================
-- 11. SeasonParkingPass Table
-- =============================================
CREATE TABLE SeasonParkingPass (
    pass_UID VARCHAR(20) NOT NULL,
    carpark_ID VARCHAR(20) NOT NULL,
    subscription_charges DECIMAL(10, 2) NOT NULL,
    purchaser_NRIC VARCHAR(20) NOT NULL,
    UTR VARCHAR(30) NOT NULL,
    purchaseMonth VARCHAR(20) NOT NULL,
    purchaseYear VARCHAR(4) NOT NULL,
    purchaseTime TIME NOT NULL,
    validityTo DATE NOT NULL,
    amountPaid DECIMAL(10, 2) NOT NULL,
    seasonPassType VARCHAR(20) NOT NULL,
    CONSTRAINT PK_SeasonParkingPass PRIMARY KEY (pass_UID),
    CONSTRAINT UQ_SeasonParkingPass_UTR UNIQUE (UTR),
    CONSTRAINT FK_SeasonParkingPass_Pass FOREIGN KEY (pass_UID)
    REFERENCES ParkingPass(pass_UID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_SeasonParkingPass_Person FOREIGN KEY (purchaser_NRIC)
    REFERENCES Person(NRIC)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_SeasonParkingPass_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT CK_SeasonParkingPass_SubCharges CHECK (subscription_charges >= 0),
    CONSTRAINT CK_SeasonParkingPass_Amount CHECK (amountPaid >= 0),
    CONSTRAINT CK_SeasonParkingPass_Month CHECK (purchaseMonth IN ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'))
);

-- =============================================
-- 12. ParkingOffense Table
-- =============================================
CREATE TABLE ParkingOffense (
    NRIC VARCHAR(20) NOT NULL,
    date DATE NOT NULL,
    time TIME NOT NULL,
    VRN VARCHAR(20) NOT NULL,
    rule_no VARCHAR(20) NOT NULL,
    total_fine DECIMAL(10,2) NOT NULL,
    number_of_offenses INT DEFAULT 1,
    CONSTRAINT PK_ParkingOffense PRIMARY KEY (NRIC, date, time, VRN),
    CONSTRAINT FK_ParkingOffense_Rules FOREIGN KEY (rule_no)
    REFERENCES Rules(rule_no)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_ParkingOffense_Vehicle FOREIGN KEY (VRN)
    REFERENCES Vehicle(VRN)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_ParkingOffense_Person FOREIGN KEY (NRIC)
    REFERENCES Person(NRIC)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT CK_ParkingOffense_Fine CHECK (total_fine >= 0),
    CONSTRAINT CK_ParkingOffense_Count CHECK (number_of_offenses >= 1)
);

-- =============================================
-- 13. Entry Table
-- =============================================
CREATE TABLE Entry (
    ref_no INT IDENTITY(1,1),
    carpark_ID VARCHAR(20) NOT NULL,
    VRN VARCHAR(20) NOT NULL,
    pass_UID VARCHAR(20) NOT NULL,
    entry_date DATE NOT NULL,
    entry_time TIME NOT NULL,
    CONSTRAINT PK_Entry PRIMARY KEY(ref_no),
    CONSTRAINT FK_Entry_Vehicle FOREIGN KEY (VRN)
    REFERENCES Vehicle(VRN)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_Entry_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_Entry_Pass FOREIGN KEY (pass_UID)
    REFERENCES ParkingPass(pass_UID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION
);

-- =============================================
-- 14. Exit Table
-- =============================================
CREATE TABLE [Exit] (
    ref_no INT NOT NULL,
    carpark_ID VARCHAR(20) NOT NULL,
    pass_UID VARCHAR(20) NOT NULL,
    exit_date DATE NOT NULL,
    exit_time TIME NOT NULL,
    amount_paid DECIMAL(10,2) DEFAULT 0.00,
    CONSTRAINT PK_Exit PRIMARY KEY (ref_no, exit_date, exit_time),
    CONSTRAINT FK_Exit_Carpark FOREIGN KEY (carpark_ID)
    REFERENCES Carpark(carpark_ID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_Exit_Entry FOREIGN KEY (ref_no)
    REFERENCES Entry(ref_no)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT FK_Exit_Pass FOREIGN KEY (pass_UID)
    REFERENCES ParkingPass(pass_UID)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
    CONSTRAINT CK_Exit_Amount CHECK (amount_paid >= 0)
);

-- =============================================
-- Print Success Message
-- =============================================
PRINT 'All tables created successfully!';
PRINT 'Total tables created: 14';