-- HDB Carpark Management System
-- Business Intelligence Queries
-- SC2207 - Introduction to Databases - Group 5

-- =============================================
-- Query 1: MSCP Vehicle Count by Type (Weekdays < 1 Hour)
-- =============================================
PRINT 'Executing Query 1: MSCP Vehicle Count by Type (Weekdays < 1 Hour)...';

WITH MatchedSessions AS (
    SELECT 
        e.carpark_ID, 
        e.VRN, 
        v.vehicle_type, 
        e.entry_date, 
        e.entry_time, 
        x.exit_time, 
        DATEDIFF(MINUTE, e.entry_time, x.exit_time) as duration_minutes,
        DATEPART(WEEKDAY, e.entry_date) as weekday_number
    FROM Entry e 
    JOIN Vehicle v ON e.VRN = v.VRN 
    JOIN Carpark c ON e.carpark_ID = c.carpark_ID 
    CROSS APPLY (
        SELECT TOP 1 exit_time 
        FROM [Exit] x 
        WHERE x.ref_no = e.ref_no 
        AND x.exit_date = e.entry_date 
        AND x.exit_time > e.entry_time 
        ORDER BY x.exit_time 
    ) x 
    WHERE c.carpark_type = 'MSCP'
)
SELECT 
    carpark_ID AS MSCP_ID, 
    vehicle_type AS VehicleType, 
    COUNT(*) AS NumberOfWeekdayParkingLessThan1Hour 
FROM MatchedSessions 
WHERE duration_minutes < 60 
    AND weekday_number BETWEEN 2 AND 6  -- Monday to Friday (2=Mon, 6=Fri)
GROUP BY carpark_ID, vehicle_type 
ORDER BY carpark_ID, vehicle_type;

PRINT 'Query 1 completed successfully!';
PRINT '';

-- =============================================
-- Query 2: Carpark Revenue Analysis
-- =============================================
PRINT 'Executing Query 2: Carpark Revenue Analysis...';

SELECT
    c.carpark_ID,
    c.carpark_type,
    c.totalRevenueShortTerm AS short_term_parking_revenue,
    c.totalRevenueSeasonParking AS season_parking_revenue,
    (c.totalRevenueShortTerm + c.totalRevenueSeasonParking) AS total_revenue
FROM
    Carpark c
ORDER BY
    c.carpark_ID;

PRINT 'Query 2 completed successfully!';
PRINT '';

-- =============================================
-- Query 3: Non-Resident Season Parking Holders
-- =============================================
PRINT 'Executing Query 3: Non-Resident Season Parking Holders...';

WITH SPP AS (
    SELECT    
        spp.purchaser_NRIC,    
        spp.carpark_ID,    
        DATEFROMPARTS(    
            TRY_CONVERT(int, spp.purchaseYear),    
            CASE spp.purchaseMonth    
                WHEN 'January' THEN 1 WHEN 'February' THEN 2    
                WHEN 'March' THEN 3 WHEN 'April' THEN 4    
                WHEN 'May' THEN 5 WHEN 'June' THEN 6    
                WHEN 'July' THEN 7 WHEN 'August' THEN 8    
                WHEN 'September' THEN 9 WHEN 'October' THEN 10    
                WHEN 'November' THEN 11 WHEN 'December' THEN 12    
            END,    
            1    
        ) AS month_key    
    FROM SeasonParkingPass AS spp    
)
SELECT    
    p.NRIC AS holder_NRIC,    
    p.name AS holder_name,    
    s.carpark_ID,    
    COUNT(DISTINCT s.month_key) AS months_subscribed    
FROM SPP AS s 
JOIN Person AS p ON p.NRIC = s.purchaser_NRIC 
LEFT JOIN HDBAddress AS ha ON ha.unit_no = p.unit_no AND ha.postal_code = p.postal_code 
WHERE (ha.carpark_ID IS NULL OR ha.carpark_ID <> s.carpark_ID)
GROUP BY p.NRIC, p.name, s.carpark_ID    
HAVING COUNT(DISTINCT s.month_key) > 0 
ORDER BY p.name, s.carpark_ID;

PRINT 'Query 3 completed successfully!';
PRINT '';

-- =============================================
-- Query 4: Non-Resident Parking Offenses
-- =============================================
PRINT 'Executing Query 4: Non-Resident Parking Offenses...';

SELECT
    p.name AS VehicleOwner,
    po.VRN,
    e.carpark_ID AS OffenseCarpark,
    COUNT(*) AS NumberOfOffenses,
    SUM(po.total_fine) AS TotalFines,
    h.street_name AS ResidentStreet,
    h.carpark_ID AS ResidentCarpark,
    CASE
        WHEN h.carpark_ID IS NULL THEN 'No Linked Address'
        WHEN h.carpark_ID = e.carpark_ID THEN 'Resident'
        ELSE 'Non-Resident'
    END AS ResidentStatus
FROM ParkingOffense po
JOIN Vehicle v ON po.VRN = v.VRN
JOIN Person p ON v.owner_NRIC = p.NRIC
JOIN Entry e ON po.VRN = e.VRN AND po.date = e.entry_date
LEFT JOIN HDBAddress h ON p.unit_no = h.unit_no AND p.postal_code = h.postal_code
WHERE h.carpark_ID IS NULL OR h.carpark_ID != e.carpark_ID
GROUP BY p.name, po.VRN, e.carpark_ID, h.street_name, h.carpark_ID
ORDER BY TotalFines DESC, NumberOfOffenses DESC;

PRINT 'Query 4 completed successfully!';
PRINT '';

-- =============================================
-- Query 5: Season Parking Capacity Management
-- =============================================
PRINT 'Executing Query 5: Season Parking Capacity Management...';

-- Create temporary views for the query
CREATE VIEW #PassesSoldCount AS
SELECT
    C.carpark_ID AS CarparkID,
    (SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = C.carpark_ID) AS NumberOfLots,
    DATEFROMPARTS(YEAR(SPP.validityTo), MONTH(SPP.validityTo), 1) AS PassMonthYear,
    COUNT(SPP.UTR) AS PassesSold
FROM
    Carpark AS C
JOIN
    SeasonParkingPass AS SPP ON C.carpark_ID = SPP.carpark_ID
GROUP BY
    C.carpark_ID,
    DATEFROMPARTS(YEAR(SPP.validityTo), MONTH(SPP.validityTo), 1);

CREATE VIEW #QuotaStatus_AllMonths AS
SELECT
    CarparkID,
    PassMonthYear,
    PassesSold,
    NumberOfLots,
    CASE
        WHEN PassesSold = NumberOfLots THEN 'FULL'
        WHEN PassesSold >= NumberOfLots * 0.9 THEN 'RESTRICTED'
        ELSE 'OPEN'
    END AS SaleStatus
FROM
    #PassesSoldCount;

-- Main query
SELECT
    p.NRIC,
    p.name,
    QS.CarparkID,
    QS.PassMonthYear,
    QS.PassesSold,
    QS.NumberOfLots,
    CAST(QS.PassesSold * 100.0 / QS.NumberOfLots AS DECIMAL(5,2)) AS CapacityPercent,
    QS.SaleStatus,
    CASE
        WHEN QS.SaleStatus = 'RESTRICTED' OR QS.SaleStatus = 'FULL'
        THEN 'FAILURE: Season pass at or above 90% capacity - restricted to residents only'
        WHEN EXISTS (
            SELECT 1
            FROM SeasonParkingPass AS SPP
            WHERE SPP.purchaser_NRIC = p.NRIC
            AND SPP.carpark_ID = QS.CarparkID
            AND SPP.validityTo >= QS.PassMonthYear
            AND SPP.validityTo < DATEADD(MONTH, 1, QS.PassMonthYear)
        )
        THEN 'FAILURE: Already has season pass for this period'
        ELSE 'SUCCESS: Season pass below 90% capacity - purchase allowed'
    END AS [PurchaseStatus]
FROM
    Person AS p
CROSS JOIN
    #QuotaStatus_AllMonths AS QS
WHERE
    p.NRIC IN ('S1234569U', 'S0123456J')
    AND QS.PassMonthYear = '2025-02-01'
    AND QS.CarparkID IN ('CP001', 'CP005')
ORDER BY
    QS.CarparkID, p.NRIC;

-- Clean up temporary views
DROP VIEW #QuotaStatus_AllMonths;
DROP VIEW #PassesSoldCount;

PRINT 'Query 5 completed successfully!';
PRINT '';

-- =============================================
-- Query 6: Households with Multiple Season Passes
-- =============================================
PRINT 'Executing Query 6: Households with Multiple Season Passes...';

SELECT DISTINCT
    h.street_name AS StreetName,
    h.unit_no AS UnitNumber,
    h.postal_code AS PostalCode,
    p.name AS Name,
    v.VRN,
    spp.purchaseMonth + ' ' + spp.purchaseYear AS SeasonPeriod
FROM SeasonParkingPass spp
JOIN Person p ON spp.purchaser_NRIC = p.NRIC
JOIN HDBAddress h ON p.unit_no = h.unit_no AND p.postal_code = h.postal_code
JOIN Vehicle v ON v.owner_NRIC = p.NRIC
WHERE EXISTS (
    SELECT 1
    FROM SeasonParkingPass spp2
    JOIN Person p2 ON spp2.purchaser_NRIC = p2.NRIC
    JOIN HDBAddress h2 ON p2.unit_no = h2.unit_no AND p2.postal_code = h2.postal_code
    WHERE h2.street_name = h.street_name
    AND h2.unit_no = h.unit_no
    AND h2.postal_code = h.postal_code
    AND spp2.purchaseMonth = spp.purchaseMonth
    AND spp2.purchaseYear = spp.purchaseYear
    GROUP BY h2.street_name, h2.unit_no, h2.postal_code, spp2.purchaseMonth, spp2.purchaseYear
    HAVING COUNT(*) > 3
)
ORDER BY StreetName, UnitNumber, Name, VRN;

PRINT 'Query 6 completed successfully!';
PRINT '';

-- =============================================
-- Final Summary
-- =============================================
PRINT '=============================================';
PRINT 'ALL BUSINESS QUERIES EXECUTED SUCCESSFULLY!';
PRINT '6 comprehensive business intelligence queries completed.';
PRINT '=============================================';