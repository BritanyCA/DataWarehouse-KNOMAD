/*DDL PROYECTO DE INVESTIGACIÓN SC602
DATA WAREHOUSE Y BASES DE DATOS MULTIDIMENSIONALES

TEMA: MODELO DE INTELIGENCIA DE NEGOCIO PARA LA EXPLORACIÓN
DE REMESAS Y MIGRACIÓN INTERNACIONAL CON DATOS KNOMAD

GRUPO 08: BRITANY MERCEDES CAMPOS AGUILAR

SCRIPT 04: CREACIÓN DEL MODELO MULTIDIMENSIONAL

Este script crea la base de datos del Data Warehouse,
las cuatro dimensiones y la tabla de hechos.

La carga de los datos se realizará posteriormente mediante
el proceso ETL.
*/

--1. CREACION DE LA BASE DE DATOS DEL DATA WAREHOUSE--

CREATE DATABASE DW_KNOMAD_Remesas_Migracion;
GO


--2. USO DE LA BASE DE DATOS DEL DATA WAREHOUSE--

USE DW_KNOMAD_Remesas_Migracion;
GO

/*3. CREACION DE LA DIMENSION PAIS

La dimensión almacena los países y territorios que participan
como origen o destino en las observaciones.

PaisKey es una clave sustituta generada dentro del Data Warehouse.
Country_Code conserva el código original de KNOMAD.
*/


CREATE TABLE dbo.DimPais
(
    --Clave primaria sustituta y autoincrementable
    PaisKey INT IDENTITY(1,1) NOT NULL,

    --Código original del país en KNOMAD
    Country_Code VARCHAR(3) NOT NULL,

    --Nombre descriptivo del país
    Country_Name VARCHAR(100) NOT NULL,

    --Definición de la clave primaria
    CONSTRAINT PK_DimPais
        PRIMARY KEY (PaisKey),

    --Evita registrar dos veces el mismo código de país
    CONSTRAINT UQ_DimPais_CountryCode
        UNIQUE (Country_Code)
);
GO

/*4. CREACION DE LA DIMENSION TIEMPO

Permite analizar las observaciones de acuerdo con el año,
la década y el periodo correspondiente.

La fuente KNOMAD contiene información anual del 2000 al 2023.
*/

CREATE TABLE dbo.DimTiempo
(
    --Clave primaria sustituta
    TiempoKey INT IDENTITY(1,1) NOT NULL,

    --Año de la observación
    [Year] SMALLINT NOT NULL,

    --Década a la que pertenece el año
    Decade SMALLINT NOT NULL,

    --Descripción del periodo, por ejemplo 2000-2009
    Period_Description VARCHAR(20) NOT NULL,

    --Clave primaria
    CONSTRAINT PK_DimTiempo
        PRIMARY KEY (TiempoKey),

    --Evita registrar el mismo año más de una vez
    CONSTRAINT UQ_DimTiempo_Year
        UNIQUE ([Year]),

    --Valida el rango de años disponible en el proyecto
    CONSTRAINT CK_DimTiempo_Year
        CHECK ([Year] BETWEEN 2000 AND 2023)
);
GO


/*5. CREACION DE LA DIMENSION INDICADOR

Almacena la descripción y clasificación de los indicadores
de remesas y migración disponibles en KNOMAD.
*/

CREATE TABLE dbo.DimIndicador
(
    --Clave primaria sustituta
    IndicadorKey INT IDENTITY(1,1) NOT NULL,

    --Código original del indicador
    Indicator_Code VARCHAR(30) NOT NULL,

    --Nombre descriptivo del indicador
    Indicator_Name VARCHAR(250) NOT NULL,

    --Clasificación utilizada para el análisis
    Indicator_Type VARCHAR(50) NOT NULL,

    --Clave primaria
    CONSTRAINT PK_DimIndicador
        PRIMARY KEY (IndicadorKey),

    --Evita registrar dos veces el mismo código
    CONSTRAINT UQ_DimIndicador_Code
        UNIQUE (Indicator_Code),

    --Permite solamente las clasificaciones definidas
    CONSTRAINT CK_DimIndicador_Type
        CHECK
        (
            Indicator_Type IN
            (
                'MIGRACION BILATERAL',
                'REMESAS BILATERALES',
                'REMESAS RECIBIDAS',
                'REMESAS ENVIADAS'
            )
        )
);
GO


/*6. CREACION DE LA DIMENSION UNIDAD DE MEDIDA

Permite identificar la unidad y escala utilizada para
interpretar los valores de remesas y migración.
*/

CREATE TABLE dbo.DimUnidadMedida
(
    --Clave primaria sustituta
    UnidadMedidaKey INT IDENTITY(1,1) NOT NULL,

    --Código estandarizado de la unidad
    Unit_Code VARCHAR(30) NOT NULL,

    --Nombre descriptivo de la unidad
    Unit_Name VARCHAR(100) NOT NULL,

    --Tipo de medición: cantidad o moneda
    Unit_Type VARCHAR(50) NOT NULL,

    --Escala utilizada: unidades o millones
    Unit_Scale VARCHAR(50) NOT NULL,

    --Clave primaria
    CONSTRAINT PK_DimUnidadMedida
        PRIMARY KEY (UnidadMedidaKey),

    --Evita registrar dos veces el mismo código
    CONSTRAINT UQ_DimUnidadMedida_Code
        UNIQUE (Unit_Code),

    --Valida los tipos de medición
    CONSTRAINT CK_DimUnidadMedida_Type
        CHECK
        (
            Unit_Type IN
            (
                'CANTIDAD',
                'MONEDA'
            )
        ),

    --Valida las escalas utilizadas
    CONSTRAINT CK_DimUnidadMedida_Scale
        CHECK
        (
            Unit_Scale IN
            (
                'UNIDADES',
                'MILLONES'
            )
        )
);
GO

/*7. CREACION DE LA TABLA DE HECHOS

Almacena las claves de las dimensiones y las medidas
correspondientes a las observaciones de remesas y migración.

Cada fila representa una observación relacionada con:
- País de origen.
- País de destino o No aplica.
- Año.
- Indicador.
- Unidad de medida.
*/

CREATE TABLE dbo.FactRemesasMigracion
(
    --Clave primaria de la tabla de hechos
    HechoKey BIGINT IDENTITY(1,1) NOT NULL,

    --País que participa como origen
    PaisOrigenKey INT NOT NULL,

    --País que participa como destino
    PaisDestinoKey INT NOT NULL,

    --Año de la observación
    TiempoKey INT NOT NULL,

    --Indicador analizado
    IndicadorKey INT NOT NULL,

    --Unidad utilizada para interpretar el valor
    UnidadMedidaKey INT NOT NULL,

    --Valor numérico reportado por KNOMAD
    ValorObservado DECIMAL(28,10) NOT NULL,

    --Valor constante 1 para contar observaciones
    CantidadObservaciones INT
        CONSTRAINT DF_FactRemesas_Cantidad
        DEFAULT (1)
        NOT NULL,

    --Clave primaria
    CONSTRAINT PK_FactRemesasMigracion
        PRIMARY KEY (HechoKey),

    --Relación con el país de origen
    CONSTRAINT FK_FactRemesas_PaisOrigen
        FOREIGN KEY (PaisOrigenKey)
        REFERENCES dbo.DimPais(PaisKey),

    --Relación con el país de destino
    CONSTRAINT FK_FactRemesas_PaisDestino
        FOREIGN KEY (PaisDestinoKey)
        REFERENCES dbo.DimPais(PaisKey),

    --Relación con el tiempo
    CONSTRAINT FK_FactRemesas_Tiempo
        FOREIGN KEY (TiempoKey)
        REFERENCES dbo.DimTiempo(TiempoKey),

    --Relación con el indicador
    CONSTRAINT FK_FactRemesas_Indicador
        FOREIGN KEY (IndicadorKey)
        REFERENCES dbo.DimIndicador(IndicadorKey),

    --Relación con la unidad de medida
    CONSTRAINT FK_FactRemesas_Unidad
        FOREIGN KEY (UnidadMedidaKey)
        REFERENCES dbo.DimUnidadMedida(UnidadMedidaKey),

    --CantidadObservaciones siempre debe ser igual a 1
    CONSTRAINT CK_FactRemesas_Cantidad
        CHECK (CantidadObservaciones = 1),

    --Evita duplicar la misma combinación dimensional
    CONSTRAINT UQ_FactRemesas_Observacion
        UNIQUE
        (
            PaisOrigenKey,
            PaisDestinoKey,
            TiempoKey,
            IndicadorKey,
            UnidadMedidaKey
        )
);
GO




--Mostrar las columnas creadas
SELECT
    COLUMN_NAME AS Columna,
    DATA_TYPE AS Tipo_Dato,
    CHARACTER_MAXIMUM_LENGTH AS Longitud,
    IS_NULLABLE AS Permite_Nulos
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'FactRemesasMigracion'
ORDER BY ORDINAL_POSITION;
GO

