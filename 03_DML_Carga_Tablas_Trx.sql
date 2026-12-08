/*DML PROYECTO DE INVESTIGACION SC602 DATA WAREHOUSE & BD MULTIDIMENSIONALES
TEMA MODELO DE NEGOCIO PARA LA EXPLORACION DE REMESAS Y
MIGRACION INTERNACIONAL CON DATOS KNOMAD DEL BANCO MUNDIAL
GRUPO 08: BRITANY MERCEDES CAMPOS AGUILAR */

--SCRIPT 03: Carga de las tablas transaccionales--

--Vamos a transformar y distribuir los datos almacenados 
--en staging hacia las el modelo relacional--

--USO DE LA BD--
USE BD_KNOMAD_Remesas_Migracion;
GO

/*1. Carga de la tabla ANIO tomar en cuenta que en Staging esta como string*/

--se va a convrtir para evitar problemas
-- Además condicionamos para evitar duplicados.

INSERT INTO Anio ([Year]) --Inserción de información
SELECT A.[Year]
FROM
(
	VALUES ---Generamos los 24 años del archivo KNOMAD
	    (2000), (2001), (2002), (2003),
        (2004), (2005), (2006), (2007),
        (2008), (2009), (2010), (2011),
        (2012), (2013), (2014), (2015),
        (2016), (2017), (2018), (2019),
        (2020), (2021), (2022), (2023)
) AS A([Year])
WHERE NOT EXISTS --Revisa si cada año ya esta en la tabla así no intentara duplicar informacion
(
    SELECT 1
    FROM Anio AS AN
    WHERE AN.[Year] = A.[Year]
);
GO

--1.1 VALIDACION DE LOS DATOS

--Validación de la carga--
SELECT *
FROM dbo.Anio
ORDER BY [Year];

--Validación de la cantidad de años que es 24--
SELECT COUNT(*) AS Cantidad_Anios
FROM dbo.Anio;
GO

/*2. Carga de la tabla INDICADOR tse obtiene mediante la clasificacion de los cuatro codigos del archivo KNOMAD
 Además condicionamos para evitar duplicados.*/

INSERT INTO Indicador( --Columnas de la tabla indicador
    Indicator_code,
    Indicator_name,
    Indicator_type,
    Unit_Measure
)
SELECT DISTINCT -- Elimina las repeticiones ya que en el stagin puede aparecer muchas veces con diferentes paises
    S.INDICATOR,
    S.INDICATOR_LABEL,

    CASE S.INDICATOR --De esta manera agregamos solo 1 por cada código
        WHEN 'WB_KNOMAD_MIG' THEN 'MIGRACION BILATERAL'
        WHEN 'WB_KNOMAD_BRE' THEN 'REMESAS BILATERALES'
        WHEN 'WB_KNOMAD_MRI' THEN 'REMESAS RECIBIDAS'
        WHEN 'WB_KNOMAD_MRO' THEN 'REMESAS ENVIADAS'
        ELSE 'SIN CLASIFICACION'
    END AS Indicator_type,

    S.UNIT_MEASURE
FROM Staging_KNOMAD AS S

WHERE NULLIF(LTRIM(RTRIM(S.INDICATOR)), '') IS NOT NULL --Evita insertan códigos vacios LTRIM Y RTRIM eliminan espacios adicionales

AND NOT EXISTS --evita insertar nuevamente un indicador que ya este registrado
(
    SELECT 1
    FROM Indicador AS I
    WHERE I.Indicator_code = S.INDICATOR
);
GO

--2.1 VALIDACION DE LOS DATOS

--Indicadores--
SELECT
    Indicator_code,
    Indicator_name,
    Indicator_type,
    Unit_Measure
FROM dbo.Indicador
ORDER BY Indicator_code;

--Cantidad de indicadores
SELECT COUNT(*) AS Cantidad_Indicadores
FROM dbo.Indicador;
GO

/*3. Carga de la tabla PAIS se obtiene de 2 columnas del archivo KNOMAD en el csv viene definido de la siguiente manera

REF_AREA
    Contiene el código del país principal u origen.
    Ejemplo: CRI

REF_AREA_LABEL
    Contiene el nombre del país principal u origen.
    Ejemplo: Costa Rica

COMP_BREAKDOWN_1
    Contiene el código del país de destino.
    Ejemplo: WB_KNOMAD_USA

COMP_BREAKDOWN_1_LABEL
    Contiene el nombre del país de destino.
    Ejemplo: Destination: United States */

;WITH PaisesCandidatos AS --Obtiene los países ppales o de origen
(
     SELECT DISTINCT 
        LTRIM(RTRIM(S.REF_AREA)) AS Country_code, --Elimina los espacios al inicio y final del código
        LTRIM(RTRIM(S.REF_AREA_LABEL)) AS Country_name, --Elimina los espacios en el nombre
        1 AS Prioridad --Se le asigna prioridad porque si un país aparece con nombres diferentes, se queda el que tenga REF_aREA
    FROM dbo.Staging_KNOMAD AS S
    WHERE NULLIF(LTRIM(RTRIM(S.REF_AREA)), '') IS NOT NULL --Se excluyen los datos que esten vacíos

    UNION ALL --une las listas de paises ppales con los de destino

        SELECT DISTINCT --Obtener Países de destino 
                         /* Ejemplo:
                            Valor original: WB_KNOMAD_USA
                            Resultado:      USA*/
        SUBSTRING(LTRIM(RTRIM(S.COMP_BREAKDOWN_1)), 11, 3) --Tenemos que extraer los datos despues de "WB_KNOMAD_" 11 registros
            AS Country_code,                               -- y usar los ultimos 3 para ubicarlos con el codigo pais

        CASE
            WHEN S.COMP_BREAKDOWN_1_LABEL LIKE 'Destination:%'
                                                     /*
                                                Se revisa si el nombre comienza con Destination:.

                                                Si lo contiene:
                                                    Se extrae solamente el texto ubicado después de los dos puntos.

                                                Ejemplo:
                                                    Valor original: Destination: United States
                                                    Resultado:      United States

                                                Si no contiene Destination:, el nombre se conserva y únicamente
                                                se eliminan espacios adicionales.
                                                */
            THEN LTRIM
            (
                SUBSTRING
                (
                    S.COMP_BREAKDOWN_1_LABEL,
                    CHARINDEX(':', S.COMP_BREAKDOWN_1_LABEL) + 1, --Comienza despues de los :
                    200                                           --Longitud máxima que puede extraerse
                )
            )
            ELSE LTRIM(RTRIM(S.COMP_BREAKDOWN_1_LABEL))
        END AS Country_name,

        2 AS Prioridad --Los destinos reciben prioridad 2 para que si aparece dif al ref_Area se mantenga la prioridad 1

    FROM dbo.Staging_KNOMAD AS S
    WHERE LEFT(LTRIM(RTRIM(S.COMP_BREAKDOWN_1)), 10) = 'WB_KNOMAD_' --Solo selecciona valores que contengan la info.
),
PaisesClasificados AS --Agrupa los registros por country_code y les asigna 1 numero de fila
(
    SELECT
        Country_code,
        Country_name,

        ROW_NUMBER() OVER
        (
            PARTITION BY Country_code
            ORDER BY Prioridad, Country_name --Permite mantener un orden estable cuando existen varios nombres con la misma prioridad
        ) AS Numero_Fila

    FROM PaisesCandidatos
)

INSERT INTO dbo.Pais --Insertar los países en la tabla 
(
    Country_code,
    Country_name
)
SELECT
    P.Country_code,
    P.Country_name
FROM PaisesClasificados AS P
WHERE P.Numero_Fila = 1  --Solo seleccionara un registro por cada código país

AND NOT EXISTS --Revisa que el codigo todavia no exista en la tabla pais
(
    SELECT 1
    FROM dbo.Pais AS PA
    WHERE PA.Country_code = P.Country_code
);
GO

--3.1 VALIDACION DE LA CARGA--

SELECT -- Consulta de los países cargados 
    Country_code,
    Country_name
FROM dbo.Pais
ORDER BY Country_name;


SELECT COUNT(*) AS Cantidad_Paises -- Cantidad total de países 
FROM dbo.Pais;
GO

/*4. Carga de la tabla OBSERVACION transforma todos los datos de las columnas 2000 hasta 2023 en registros individuales*/

;WITH ObservacionesTransformadas AS
(
    SELECT --Agregar, pais origen con el codigo de REF_AREA
        LTRIM(RTRIM(S.REF_AREA)) AS Origin_Country_code, 
        CASE
            WHEN LEFT
            (
                LTRIM(RTRIM(S.COMP_BREAKDOWN_1)),
                10
            ) = 'WB_KNOMAD_'

            THEN SUBSTRING
            (
                LTRIM(RTRIM(S.COMP_BREAKDOWN_1)),--Extraemos del string en la posicion 11 para brindar codigo.
                11,
                3
            )

            ELSE NULL

        END AS Destination_Country_code,
        A.[Year], -- Año que va a generar CROSS APPLY
        LTRIM(RTRIM(S.INDICATOR)) AS Indicator_code,

        
        COALESCE-- Utiliza el primer resultado que no SEA null sino funciona lo converte a Float y luego a Decimal
        --TRY TO CONVERT PARA CONVERTIR EL TEXTO A DECIMAL y sino se puede convertir lo devuelve a NULL en lugar de generar error
(
    TRY_CONVERT
    (
        DECIMAL(28,10),
        NULLIF(LTRIM(RTRIM(A.Value_Text)), '')
    ),

    TRY_CONVERT
    (
        DECIMAL(28,10),
        TRY_CONVERT
        (
            FLOAT,
            NULLIF(LTRIM(RTRIM(A.Value_Text)), '')
        )
    )
) AS Observation_Value


    FROM dbo.Staging_KNOMAD AS S

    /*CROSS APPLY convertimos las 24 columnas a los años en filas individuales
    cada pareja del archivo contiene Año, valor almacenado de la columna de ese año
    Ejemplo:
        (2000, S.[2000])
        (2001, S.[2001])*/
    CROSS APPLY
    (
        VALUES
            (CAST(2000 AS SMALLINT), S.[2000]),
            (CAST(2001 AS SMALLINT), S.[2001]),
            (CAST(2002 AS SMALLINT), S.[2002]),
            (CAST(2003 AS SMALLINT), S.[2003]),
            (CAST(2004 AS SMALLINT), S.[2004]),
            (CAST(2005 AS SMALLINT), S.[2005]),
            (CAST(2006 AS SMALLINT), S.[2006]),
            (CAST(2007 AS SMALLINT), S.[2007]),
            (CAST(2008 AS SMALLINT), S.[2008]),
            (CAST(2009 AS SMALLINT), S.[2009]),
            (CAST(2010 AS SMALLINT), S.[2010]),
            (CAST(2011 AS SMALLINT), S.[2011]),
            (CAST(2012 AS SMALLINT), S.[2012]),
            (CAST(2013 AS SMALLINT), S.[2013]),
            (CAST(2014 AS SMALLINT), S.[2014]),
            (CAST(2015 AS SMALLINT), S.[2015]),
            (CAST(2016 AS SMALLINT), S.[2016]),
            (CAST(2017 AS SMALLINT), S.[2017]),
            (CAST(2018 AS SMALLINT), S.[2018]),
            (CAST(2019 AS SMALLINT), S.[2019]),
            (CAST(2020 AS SMALLINT), S.[2020]),
            (CAST(2021 AS SMALLINT), S.[2021]),
            (CAST(2022 AS SMALLINT), S.[2022]),
            (CAST(2023 AS SMALLINT), S.[2023])

    ) AS A([Year], Value_Text) --A es el nombre temporal asignado 
)

--INSERTAR Registros transformados en la tabla OBSERVACION
--Se excluyen los años que no contienen un valor.
INSERT INTO dbo.Observacion
(
    Origin_Country_code,
    Destination_Country_code,
    [Year],
    Indicator_code,
    [Value]
)

SELECT
    OT.Origin_Country_code,
    OT.Destination_Country_code,
    OT.[Year],
    OT.Indicator_code,
    OT.Observation_Value

FROM ObservacionesTransformadas AS OT 

WHERE OT.Observation_Value IS NOT NULL
AND NOT EXISTS --NOT EXISTS evita insertar dos veces la misma observación si el script
(
    SELECT 1

    FROM dbo.Observacion AS O

    WHERE O.Origin_Country_code = OT.Origin_Country_code

      AND
      (
          O.Destination_Country_code = OT.Destination_Country_code

          OR
          (
              O.Destination_Country_code IS NULL
              AND OT.Destination_Country_code IS NULL
          )
      )

      AND O.[Year] = OT.[Year]
      AND O.Indicator_code = OT.Indicator_code
);
GO

/* 4.1 VALIDACIÓN DE LOS VALORES DE LOS AÑOS EN STAGING 
Así podremos validar si se pasaron todos los datos y sino revisar que pudo pasar

;WITH ValoresStaging AS
(
    SELECT
        S.REF_AREA,
        S.INDICATOR,
        A.[Year],
        A.Value_Text,

        TRY_CONVERT
        (
            DECIMAL(28,10),
            NULLIF(LTRIM(RTRIM(A.Value_Text)), '')
        ) AS Converted_Value

    FROM dbo.Staging_KNOMAD AS S

    CROSS APPLY
    (
        VALUES
            (2000, S.[2000]), (2001, S.[2001]),
            (2002, S.[2002]), (2003, S.[2003]),
            (2004, S.[2004]), (2005, S.[2005]),
            (2006, S.[2006]), (2007, S.[2007]),
            (2008, S.[2008]), (2009, S.[2009]),
            (2010, S.[2010]), (2011, S.[2011]),
            (2012, S.[2012]), (2013, S.[2013]),
            (2014, S.[2014]), (2015, S.[2015]),
            (2016, S.[2016]), (2017, S.[2017]),
            (2018, S.[2018]), (2019, S.[2019]),
            (2020, S.[2020]), (2021, S.[2021]),
            (2022, S.[2022]), (2023, S.[2023])
    ) AS A([Year], Value_Text)
)

SELECT
   --  Valores que no están vacíos 
    SUM
    (
        CASE
            WHEN NULLIF(LTRIM(RTRIM(Value_Text)), '') IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS Valores_Con_Contenido,

    --Valores que SQL Server sí puede convertir
    SUM
    (
        CASE
            WHEN Converted_Value IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS Valores_Convertibles,

   -- Valores con contenido que no pudieron convertirse
    SUM
    (
        CASE
            WHEN NULLIF(LTRIM(RTRIM(Value_Text)), '') IS NOT NULL
                 AND Converted_Value IS NULL
            THEN 1
            ELSE 0
        END
    ) AS Valores_No_Convertibles

FROM ValoresStaging;
GO 

Durante la validación se identificaron 175 valores en notación científica
que no podían convertirse directamente de NVARCHAR a DECIMAL(28,10).

COALESCE intenta primero la conversión directa. Si esta devuelve NULL,
realiza una conversión intermedia a FLOAT y posteriormente a DECIMAL.
Con este ajuste se completó la carga de 33.299 observaciones.*/



--4.2 VALIDACION DE CARGA--

--Cantidad por indicador
--Total de observaciones cargadas
SELECT COUNT(*) AS Total_Observaciones
FROM dbo.Observacion;

--Cantidad por indicador 
SELECT
    Indicator_code,
    COUNT(*) AS Cantidad_Observaciones
FROM dbo.Observacion
GROUP BY Indicator_code
ORDER BY Indicator_code;
GO

--Fin del Script 03.
