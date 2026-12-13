-- ============================================================================
-- CAPA BRONZE - Formula 1 (dw_formula_1)
-- Copia fiel de los CSV de RAW (storage account). Todo como NVARCHAR: aqui NO
-- se limpia nada, los '\N' y formatos raros se quedan tal cual para Silver.
-- Idempotente: crea solo si no existe (la carga la hace el pipeline de ADF,
-- que vacia cada tabla con TRUNCATE antes de copiar).
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'bronze')
    EXEC(N'CREATE SCHEMA bronze');
GO

IF OBJECT_ID(N'bronze.races', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.races (
        [raceId]       NVARCHAR(255) NULL,
        [year]         NVARCHAR(255) NULL,
        [round]        NVARCHAR(255) NULL,
        [circuitId]    NVARCHAR(255) NULL,
        [name]         NVARCHAR(500) NULL,
        [date]         NVARCHAR(255) NULL,
        [time]         NVARCHAR(255) NULL,
        [url]          NVARCHAR(500) NULL,
        [fp1_date]     NVARCHAR(255) NULL,
        [fp1_time]     NVARCHAR(255) NULL,
        [fp2_date]     NVARCHAR(255) NULL,
        [fp2_time]     NVARCHAR(255) NULL,
        [fp3_date]     NVARCHAR(255) NULL,
        [fp3_time]     NVARCHAR(255) NULL,
        [quali_date]   NVARCHAR(255) NULL,
        [quali_time]   NVARCHAR(255) NULL,
        [sprint_date]  NVARCHAR(255) NULL,
        [sprint_time]  NVARCHAR(255) NULL,
        [_loaded_at]   DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.drivers', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.drivers (
        [driverId]     NVARCHAR(255) NULL,
        [driverRef]    NVARCHAR(255) NULL,
        [number]       NVARCHAR(255) NULL,
        [code]         NVARCHAR(255) NULL,
        [forename]     NVARCHAR(255) NULL,
        [surname]      NVARCHAR(255) NULL,
        [dob]          NVARCHAR(255) NULL,
        [nationality]  NVARCHAR(255) NULL,
        [url]          NVARCHAR(500) NULL,
        [_loaded_at]   DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.constructors', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.constructors (
        [constructorId]   NVARCHAR(255) NULL,
        [constructorRef]  NVARCHAR(255) NULL,
        [name]            NVARCHAR(500) NULL,
        [nationality]     NVARCHAR(255) NULL,
        [url]             NVARCHAR(500) NULL,
        [_loaded_at]      DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.circuits', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.circuits (
        [circuitId]   NVARCHAR(255) NULL,
        [circuitRef]  NVARCHAR(255) NULL,
        [name]        NVARCHAR(500) NULL,
        [location]    NVARCHAR(255) NULL,
        [country]     NVARCHAR(255) NULL,
        [lat]         NVARCHAR(255) NULL,
        [lng]         NVARCHAR(255) NULL,
        [alt]         NVARCHAR(255) NULL,
        [url]         NVARCHAR(500) NULL,
        [_loaded_at]  DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.status', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.status (
        [statusId]  NVARCHAR(255) NULL,
        [status]    NVARCHAR(255) NULL,
        [_loaded_at]DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.results', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.results (
        [resultId]         NVARCHAR(255) NULL,
        [raceId]           NVARCHAR(255) NULL,
        [driverId]         NVARCHAR(255) NULL,
        [constructorId]    NVARCHAR(255) NULL,
        [number]           NVARCHAR(255) NULL,
        [grid]             NVARCHAR(255) NULL,
        [position]         NVARCHAR(255) NULL,
        [positionText]     NVARCHAR(255) NULL,
        [positionOrder]    NVARCHAR(255) NULL,
        [points]           NVARCHAR(255) NULL,
        [laps]             NVARCHAR(255) NULL,
        [time]             NVARCHAR(255) NULL,
        [milliseconds]     NVARCHAR(255) NULL,
        [fastestLap]       NVARCHAR(255) NULL,
        [rank]             NVARCHAR(255) NULL,
        [fastestLapTime]   NVARCHAR(255) NULL,
        [fastestLapSpeed]  NVARCHAR(255) NULL,
        [statusId]         NVARCHAR(255) NULL,
        [_loaded_at]       DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'bronze.pit_stops', N'U') IS NULL
BEGIN
    CREATE TABLE bronze.pit_stops (
        [raceId]        NVARCHAR(255) NULL,
        [driverId]      NVARCHAR(255) NULL,
        [stop]          NVARCHAR(255) NULL,
        [lap]           NVARCHAR(255) NULL,
        [time]          NVARCHAR(255) NULL,
        [duration]      NVARCHAR(255) NULL,
        [milliseconds]  NVARCHAR(255) NULL,
        [_loaded_at]    DATETIME2(0)   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO
