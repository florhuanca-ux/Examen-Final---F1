-- ============================================================================
-- CAPA SILVER - Formula 1 (dw_formula_1)
-- Limpieza de Bronze -> Silver.
-- Este script SOLO crea las tablas destino (tipadas, snake_case).
-- La limpieza la hacen los Data Flows de Azure Data Factory (ver
-- docs/GUIA_PASO_2.md), que leen bronze.* y escriben aqui.
--   * silver.quarantine_results: filas de results rechazadas y su motivo.
--
-- Problemas de calidad encontrados en los CSV (perfilado previo):
--   drivers      : 13 filas duplicadas, '\N' en number/code, espacios extra,
--                  nombres/nacionalidades en MAYUSCULAS o minusculas,
--                  fechas de nacimiento en 5 formatos distintos.
--   races        : nombres con espacios y en minusculas, fechas en 5 formatos.
--   constructors : nacionalidad vacia, ' ' o el texto 'NULL'; espacios y mayusculas.
--   circuits     : espacios en location/country, altitud vacia.
--   results      : 803 resultId duplicados, 5 filas con raceId 99999 (huerfano),
--                  10 filas con puntos negativos, '\N' en 8 columnas.
--   pit_stops    : 171 filas duplicadas, duration con espacios y en formato
--                  'm:ss.fff' cuando hubo bandera roja.
--
-- Idempotente: se puede re-ejecutar sin errores.
-- ============================================================================

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'silver')
    EXEC(N'CREATE SCHEMA silver');
GO

-- ----------------------------------------------------------------------------
-- TABLAS SILVER (tipadas)
-- ----------------------------------------------------------------------------
IF OBJECT_ID(N'silver.circuits', N'U') IS NULL
CREATE TABLE silver.circuits (
    circuit_id    INT           NOT NULL PRIMARY KEY,
    circuit_ref   VARCHAR(60)   NOT NULL,
    circuit_name  NVARCHAR(120) NOT NULL,
    [location]    NVARCHAR(80)  NOT NULL,
    country       NVARCHAR(60)  NOT NULL,
    latitude      DECIMAL(9,6)  NULL,
    longitude     DECIMAL(9,6)  NULL,
    altitude_m    INT           NULL
);
GO

IF OBJECT_ID(N'silver.constructors', N'U') IS NULL
CREATE TABLE silver.constructors (
    constructor_id   INT           NOT NULL PRIMARY KEY,
    constructor_ref  VARCHAR(60)   NOT NULL,
    constructor_name NVARCHAR(100) NOT NULL,
    nationality      NVARCHAR(60)  NOT NULL
);
GO

IF OBJECT_ID(N'silver.drivers', N'U') IS NULL
CREATE TABLE silver.drivers (
    driver_id        INT           NOT NULL PRIMARY KEY,
    driver_ref       VARCHAR(60)   NOT NULL,
    permanent_number SMALLINT      NULL,
    driver_code      CHAR(3)       NULL,
    forename         NVARCHAR(60)  NOT NULL,
    surname          NVARCHAR(60)  NOT NULL,
    full_name        NVARCHAR(125) NOT NULL,
    dob              DATE          NULL,
    nationality      NVARCHAR(60)  NOT NULL
);
GO

IF OBJECT_ID(N'silver.races', N'U') IS NULL
CREATE TABLE silver.races (
    race_id       INT           NOT NULL PRIMARY KEY,
    season_year   SMALLINT      NOT NULL,
    round_number  TINYINT       NOT NULL,
    circuit_id    INT           NOT NULL,
    race_name     NVARCHAR(120) NOT NULL,
    race_date     DATE          NOT NULL,
    race_time_utc TIME(0)       NULL
);
GO

IF OBJECT_ID(N'silver.status', N'U') IS NULL
CREATE TABLE silver.status (
    status_id          INT          NOT NULL PRIMARY KEY,
    status_description VARCHAR(80)  NOT NULL,
    status_category    VARCHAR(30)  NOT NULL,  -- Finished / Mechanical / Accident / Other
    is_finished_flag   BIT          NOT NULL
);
GO

IF OBJECT_ID(N'silver.results', N'U') IS NULL
CREATE TABLE silver.results (
    result_id             INT          NOT NULL PRIMARY KEY,
    race_id               INT          NOT NULL,
    driver_id             INT          NOT NULL,
    constructor_id        INT          NOT NULL,
    car_number            SMALLINT     NULL,
    grid_position         SMALLINT     NOT NULL,  -- 0 = salio desde pit lane
    final_position        SMALLINT     NULL,      -- NULL = no clasifico
    position_text         VARCHAR(5)   NOT NULL,  -- R=retirado, D=descalificado, etc.
    position_order        SMALLINT     NOT NULL,
    points                DECIMAL(6,2) NOT NULL,
    laps_completed        SMALLINT     NOT NULL,
    race_time_ms          BIGINT       NULL,
    fastest_lap_number    SMALLINT     NULL,
    fastest_lap_rank      SMALLINT     NULL,
    fastest_lap_ms        INT          NULL,
    fastest_lap_speed_kph DECIMAL(6,3) NULL,
    status_id             INT          NOT NULL
);
GO

IF OBJECT_ID(N'silver.pit_stops', N'U') IS NULL
CREATE TABLE silver.pit_stops (
    race_id      INT          NOT NULL,
    driver_id    INT          NOT NULL,
    stop_number  TINYINT      NOT NULL,
    lap_number   SMALLINT     NOT NULL,
    local_time   TIME(0)      NULL,
    duration_ms  INT          NOT NULL,
    duration_sec DECIMAL(8,3) NOT NULL,
    CONSTRAINT pk_silver_pit_stops PRIMARY KEY (race_id, driver_id, stop_number)
);
GO

-- Misma definicion que trae capa_gold_parte1.sql (asi ambos scripts conviven).
IF OBJECT_ID(N'silver.quarantine_results', N'U') IS NULL
CREATE TABLE silver.quarantine_results (
    quarantine_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    raw_result_id      VARCHAR(50)   NULL,
    raw_race_id        VARCHAR(50)   NULL,
    raw_driver_id      VARCHAR(50)   NULL,
    raw_constructor_id VARCHAR(50)   NULL,
    raw_points         VARCHAR(50)   NULL,
    quarantine_reason  VARCHAR(120)  NOT NULL,
    _source_file       VARCHAR(255)  NOT NULL,
    _rejected_at       DATETIME2(0)  NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
