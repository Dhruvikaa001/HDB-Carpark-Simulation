-- HDB Carpark Management System
-- Additional Analytical Queries
-- SC2207 - Introduction to Databases - Group 5

-- =============================================
-- Additional Query 1: Carpark Utilization Analysis
-- =============================================
PRINT 'Executing Additional Query 1: Carpark Utilization Analysis...';

SELECT  
    c.carpark_ID AS CarparkID,  
    (SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID) AS NumberOfLots,  
    COUNT(e.VRN) AS TotalSessions,  

    CAST(  
        (COUNT(e.VRN) * 100.0) / NULLIF((SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID), 0)  
    AS DECIMAL(6,2)) AS SessionsPer100Lots,  

    CAST(  
        AVG(CAST(ex.amount_paid AS DECIMAL(10,2)))  
    AS DECIMAL(10,2)) AS AvgAmountPaid,  

    CAST(  
        AVG(DATEDIFF(MINUTE,  
        CAST(e.entry_date AS DATETIME) + CAST(e.entry_time AS DATETIME),  
        CAST(ex.exit_date AS DATETIME) + CAST(ex.exit_time AS DATETIME))) / 60.0  
    AS DECIMAL(10,2)) AS AvgDurationHours,  

    CASE  
        WHEN (COUNT(e.VRN) * 1.0 / NULLIF((SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID) / 20.0, 0)) < 0.4 THEN 'Underutilized'
        WHEN (COUNT(e.VRN) * 1.0 / NULLIF((SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID) / 20.0, 0)) < 0.7 THEN 'Moderate Usage'
        ELSE 'Efficiently Utilized'
    END AS UsageStatus

FROM
    Carpark AS c
LEFT JOIN
    Entry AS e ON c.carpark_ID = e.carpark_ID
LEFT JOIN
    [Exit] AS ex ON e.ref_no = ex.ref_no
GROUP BY
    c.carpark_ID
ORDER BY
    SessionsPer100Lots DESC;

PRINT 'Additional Query 1 completed successfully!';
PRINT '';

-- =============================================
-- Additional Query 2: Resident Classification & Eligibility
-- =============================================
PRINT 'Executing Additional Query 2: Resident Classification & Eligibility...';

SELECT
    spp.pass_UID,
    spp.carpark_ID AS PassCarpark,
    spp.purchaser_NRIC,
    p.name,
    spp.purchaseMonth,
    spp.purchaseYear,
    CASE
        WHEN h.carpark_ID = spp.carpark_ID THEN 'Resident'
        ELSE 'Non-Resident'
    END AS ResidentType,
    h.street_name AS ResidentStreet,
    h.carpark_ID AS ResidentCarpark,
    CASE
        WHEN h.carpark_ID = spp.carpark_ID THEN 'Eligible for resident benefits'
        WHEN h.carpark_ID IS NULL THEN 'No linked address - Non-Resident'
        ELSE 'Lives in different carpark area - Non-Resident'
    END AS EligibilityStatus
FROM SeasonParkingPass spp
JOIN Person p ON spp.purchaser_NRIC = p.NRIC
LEFT JOIN HDBAddress h ON p.unit_no = h.unit_no AND p.postal_code = h.postal_code
ORDER BY ResidentType, spp.carpark_ID, p.name;

PRINT 'Additional Query 2 completed successfully!';
PRINT '';

-- =============================================
-- Additional Query 3: Top Revenue Generating Carparks
-- =============================================
PRINT 'Executing Additional Query 3: Top Revenue Generating Carparks...';

SELECT TOP 10
    c.carpark_ID,
    c.carpark_type,
    c.totalRevenueSeasonParking AS SeasonRevenue,
    c.totalRevenueShortTerm AS ShortTermRevenue,
    (c.totalRevenueSeasonParking + c.totalRevenueShortTerm) AS TotalRevenue,
    CAST((c.totalRevenueSeasonParking + c.totalRevenueShortTerm) / 
         NULLIF((SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID), 0) AS DECIMAL(10,2)) AS RevenuePerLot,
    (SELECT SUM(lot_count) FROM Includes WHERE Includes.carpark_ID = c.carpark_ID) AS TotalLots
FROM Carpark c
ORDER BY TotalRevenue DESC;

PRINT 'Additional Query 3 completed successfully!';
PRINT '';

-- =============================================
-- Additional Query 4: Frequent Offenders Analysis
-- =============================================
PRINT 'Executing Additional Query 4: Frequent Offenders Analysis...';

SELECT TOP 15
    p.name AS OffenderName,
    po.VRN,
    COUNT(*) AS TotalOffenses,
    SUM(po.total_fine) AS TotalFines,
    MAX(po.total_fine) AS HighestFine,
    MIN(po.date) AS FirstOffense,
    MAX(po.date) AS LatestOffense
FROM ParkingOffense po
JOIN Person p ON po.NRIC = p.NRIC
GROUP BY p.name, po.VRN
HAVING COUNT(*) > 1
ORDER BY TotalOffenses DESC, TotalFines DESC;

PRINT 'Additional Query 4 completed successfully!';
PRINT '';

-- =============================================
-- Additional Query 5: Peak Parking Hours Analysis
-- =============================================
PRINT 'Executing Additional Query 5: Peak Parking Hours Analysis...';

WITH HourlyData AS (
    SELECT
        carpark_ID,
        DATEPART(HOUR, entry_time) AS HourOfDay,
        COUNT(*) AS EntryCount,
        AVG(DATEDIFF(MINUTE, entry_time, exit_time)) AS AvgDurationMinutes
    FROM Entry e
    JOIN [Exit] x ON e.ref_no = x.ref_no
    GROUP BY carpark_ID, DATEPART(HOUR, entry_time)
)
SELECT
    hd.carpark_ID,
    c.carpark_type,
    hd.HourOfDay,
    hd.EntryCount,
    CAST(hd.AvgDurationMinutes / 60.0 AS DECIMAL(4,2)) AS AvgDurationHours,
    CASE
        WHEN hd.EntryCount > (SELECT AVG(EntryCount) FROM HourlyData WHERE carpark_ID = hd.carpark_ID) * 1.5 THEN 'PEAK'
        WHEN hd.EntryCount < (SELECT AVG(EntryCount) FROM HourlyData WHERE carpark_ID = hd.carpark_ID) * 0.7 THEN 'OFF-PEAK'
        ELSE 'MODERATE'
    END AS TrafficLevel
FROM HourlyData hd
JOIN Carpark c ON hd.carpark_ID = c.carpark_ID
ORDER BY hd.carpark_ID, hd.HourOfDay;

PRINT 'Additional Query 5 completed successfully!';
PRINT '';

-- =============================================
-- Final Summary
-- =============================================
PRINT '=============================================';
PRINT 'ALL ADDITIONAL QUERIES EXECUTED SUCCESSFULLY!';
PRINT '5 additional analytical queries completed.';
PRINT 'Total: 11 comprehensive business intelligence queries available.';
PRINT '=============================================';