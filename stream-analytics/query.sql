-- Aggregate event-time readings in non-overlapping five-minute windows.
WITH AggregatedData AS
(
    SELECT location, System.Timestamp() AS windowEnd,
        AVG(iceThickness) AS avgIceThickness,
        MIN(iceThickness) AS minIceThickness,
        MAX(iceThickness) AS maxIceThickness,
        AVG(surfaceTemperature) AS avgSurfaceTemperature,
        MIN(surfaceTemperature) AS minSurfaceTemperature,
        MAX(surfaceTemperature) AS maxSurfaceTemperature,
        MAX(snowAccumulation) AS maxSnowAccumulation,
        AVG(externalTemperature) AS avgExternalTemperature,
        COUNT(*) AS readingCount
    FROM [sensor-input]
    TIMESTAMP BY [timestamp]
    GROUP BY location, TumblingWindow(minute, 5)
),
SafetyResults AS
(
    SELECT CONCAT(location, '-', CAST(windowEnd AS nvarchar(max))) AS id,
        *, CASE
            WHEN avgIceThickness >= 30 AND avgSurfaceTemperature <= -2 THEN 'Safe'
            WHEN avgIceThickness >= 25 AND avgSurfaceTemperature <= 0 THEN 'Caution'
            ELSE 'Unsafe'
        END AS safetyStatus
    FROM AggregatedData
)
-- Publish the same records to the serving database and historical archive.
SELECT * INTO [cosmos-output] FROM SafetyResults
SELECT * INTO [blob-output] FROM SafetyResults
