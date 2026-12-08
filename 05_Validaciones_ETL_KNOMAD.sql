/* PROYECTO DE INVESTIGACIÓN SC602
   DATA WAREHOUSE Y BASES DE DATOS MULTIDIMENSIONALES

   TEMA: MODELO DE INTELIGENCIA DE NEGOCIO PARA LA EXPLORACIÓN
   DE REMESAS Y MIGRACIÓN INTERNACIONAL CON DATOS KNOMAD DEL BANCO MUNDIAL.
   GRUPO 08: BRITANY MERCEDES CAMPOS AGUILAR

   SCRIPT 05: VALIDACIONES DEL PROCESO ETL

   Objetivo: comprobar los datos del modelo relacional antes de cargarlos
   al Data Warehouse y verificar los resultados de la carga en Pentaho.

   Requisitos: los scripts 01 al 04 deben haberse ejecutado, incluida la
   importación del archivo CSV a staging antes del script 02.
   Ejecutar primero el script 03.1 de validaciones transaccionales.

   Este script contiene únicamente consultas de comprobación. No crea,
   elimina ni modifica registros. 

*/

-- ================================================================
-- A. VALIDACIONES PREVIAS A LA CARGA DEL DATA WAREHOUSE
-- ================================================================

USE BD_KNOMAD_Remesas_Migracion;
GO

/* A.1. VALIDACIÓN DE LA GRANULARIDAD

   Cada observación debe ser única por país de origen, país de destino
   (incluso cuando sea NULL), año e indicador.
   La tabla de hechos tiene una restricción UNIQUE que además incluye
   la unidad de medida, cuya asignación depende del indicador.

  */
SELECT
    Origin_Country_code,
    Destination_Country_code,
    [Year],
    Indicator_code,
    COUNT(*) AS Cantidad_Registros
FROM dbo.Observacion
GROUP BY
    Origin_Country_code,
    Destination_Country_code,
    [Year],
    Indicator_code
HAVING COUNT(*) > 1;
GO

/* A.2. VALIDACIÓN DEL CÓDIGO RESERVADO PARA NO APLICA

   En el Data Warehouse se propone utilizar el código N/A como miembro
   especial de DimPais para los indicadores que no tienen un segundo país.
   El código tiene tres caracteres, de acuerdo con Country_Code VARCHAR(3).
   Debemos verificar que no exista como un código de país en la fuente.

   Resultado esperado: ninguna fila. */
SELECT Country_code, Country_name
FROM dbo.Pais
WHERE Country_code = 'N/A';
GO

/* A.3. VALIDACIÓN POR INDICADOR

   Se revisan los cuatro indicadores, la unidad registrada en la fuente,
   los años con datos y la cantidad de observaciones sin país de destino.
   Los años de inicio y fin muestran la cobertura de cada indicador;
   no significan que todos los años intermedios tengan información.
*/
SELECT
    I.Indicator_code,
    I.Indicator_name,
    I.Indicator_type,
    I.Unit_Measure,
    COUNT(O.Observation_ID) AS Cantidad_Observaciones,
    MIN(O.[Year]) AS Primer_Anio,
    MAX(O.[Year]) AS Ultimo_Anio,
    COUNT(CASE WHEN O.Observation_ID IS NOT NULL
                    AND O.Destination_Country_code IS NULL THEN 1 END)
        AS Observaciones_Sin_Destino
FROM dbo.Indicador AS I
LEFT JOIN dbo.Observacion AS O
    ON I.Indicator_code = O.Indicator_code
GROUP BY
    I.Indicator_code, I.Indicator_name, I.Indicator_type, I.Unit_Measure
ORDER BY I.Indicator_code;
GO

/* A.4. COHERENCIA DE LOS PAÍSES DE DESTINO

   Los indicadores bilaterales deben identificar un segundo país y los
   indicadores generales de remesas recibidas o enviadas no requieren uno.
   Si se detectan registros fuera de esta regla, se revisan antes de
   asignar N/A. Un destino desconocido no equivale necesariamente a No aplica.

   Resultado esperado: 0. */
SELECT COUNT(*) AS Destinos_Inconsistentes
FROM dbo.Observacion
WHERE
    (Indicator_code IN ('WB_KNOMAD_BRE', 'WB_KNOMAD_MIG')
     AND Destination_Country_code IS NULL)
    OR
    (Indicator_code IN ('WB_KNOMAD_MRI', 'WB_KNOMAD_MRO')
     AND Destination_Country_code IS NOT NULL);
GO

/* A.5. REVISIÓN DE LAS UNIDADES Y ESCALAS DE LA FUENTE

   Antes de cargar DimUnidadMedida debemos conocer la unidad y la escala
   originales. La primera consulta identifica las columnas disponibles
   en staging relacionadas con estas características. La segunda muestra
   los valores de UNIT_MEASURE por indicador.
*/
SELECT COLUMN_NAME AS Columna, DATA_TYPE AS Tipo_Dato
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'Staging_KNOMAD'
  AND (UPPER(COLUMN_NAME) LIKE '%UNIT%'
       OR UPPER(COLUMN_NAME) LIKE '%SCALE%')
ORDER BY ORDINAL_POSITION;

SELECT DISTINCT
    INDICATOR,
    INDICATOR_LABEL,
    UNIT_MEASURE
FROM dbo.Staging_KNOMAD
ORDER BY INDICATOR, UNIT_MEASURE;
GO

/* A.6. ESTADO INICIAL DEL DATA WAREHOUSE

   Antes de la primera carga, las cinco tablas deben existir. 
   Si ya tienen datos, no se deben eliminar de forma automática.
*/
USE DW_KNOMAD_Remesas_Migracion;
GO

SELECT 'DimPais' AS Tabla, COUNT(*) AS Cantidad_Registros FROM dbo.DimPais
UNION ALL
SELECT 'DimTiempo', COUNT(*) FROM dbo.DimTiempo
UNION ALL
SELECT 'DimIndicador', COUNT(*) FROM dbo.DimIndicador
UNION ALL
SELECT 'DimUnidadMedida', COUNT(*) FROM dbo.DimUnidadMedida
UNION ALL
SELECT 'FactRemesasMigracion', COUNT(*) FROM dbo.FactRemesasMigracion;
GO

-- ================================================================
-- B. VALIDACIONES POSTERIORES A LA CARGA DEL DATA WAREHOUSE
-- ================================================================

USE DW_KNOMAD_Remesas_Migracion;
GO

-- Cambiar a 1 únicamente después de ejecutar todas las transformaciones
-- de Pentaho. Así evitamos interpretar una carga aún no realizada como error.
DECLARE @ETL_Completado BIT = 0;

IF @ETL_Completado = 1
BEGIN
    /* B.1. CANTIDAD DE REGISTROS CARGADOS

       Resultados de referencia si las validaciones previas coinciden:
       DimPais: 219 (218 países y territorios + No aplica).
       DimTiempo: 24.
       DimIndicador: 4.
       DimUnidadMedida: según las unidades y escalas confirmadas.
       FactRemesasMigracion: 33,299 (si no se identifican exclusiones).
    */
    SELECT 'DimPais' AS Tabla, COUNT(*) AS Cantidad_Registros FROM dbo.DimPais
    UNION ALL
    SELECT 'DimTiempo', COUNT(*) FROM dbo.DimTiempo
    UNION ALL
    SELECT 'DimIndicador', COUNT(*) FROM dbo.DimIndicador
    UNION ALL
    SELECT 'DimUnidadMedida', COUNT(*) FROM dbo.DimUnidadMedida
    UNION ALL
    SELECT 'FactRemesasMigracion', COUNT(*) FROM dbo.FactRemesasMigracion;

    /* B.2. COMPARACIÓN DE OBSERVACIONES POR INDICADOR
       Se comparan los registros de cada indicador entre las dos bases.
       Resultado esperado: Diferencia = 0 para todos los indicadores. */
    ;WITH ConteoTrx AS
    (
        SELECT Indicator_code, COUNT(*) AS Cantidad
        FROM BD_KNOMAD_Remesas_Migracion.dbo.Observacion
        GROUP BY Indicator_code
    ),
    ConteoDW AS
    (
        SELECT I.Indicator_Code, COUNT(*) AS Cantidad
        FROM dbo.FactRemesasMigracion AS F
        INNER JOIN dbo.DimIndicador AS I
            ON F.IndicadorKey = I.IndicadorKey
        GROUP BY I.Indicator_Code
    )
    SELECT
        COALESCE(T.Indicator_code, D.Indicator_Code) AS Indicador,
        ISNULL(T.Cantidad, 0) AS Registros_TRX,
        ISNULL(D.Cantidad, 0) AS Registros_DW,
        ISNULL(D.Cantidad, 0) - ISNULL(T.Cantidad, 0) AS Diferencia
    FROM ConteoTrx AS T
    FULL OUTER JOIN ConteoDW AS D
        ON T.Indicator_code = D.Indicator_Code
    ORDER BY Indicador;

    /* B.3. INTEGRIDAD DE LAS CLAVES DIMENSIONALES
       Comprueba los cinco enlaces de la tabla de hechos.
       Resultado esperado: 0 observaciones sin correspondencia. */
    SELECT COUNT(*) AS Observaciones_Sin_Dimension
    FROM dbo.FactRemesasMigracion AS F
    LEFT JOIN dbo.DimPais AS PO ON F.PaisOrigenKey = PO.PaisKey
    LEFT JOIN dbo.DimPais AS PD ON F.PaisDestinoKey = PD.PaisKey
    LEFT JOIN dbo.DimTiempo AS T ON F.TiempoKey = T.TiempoKey
    LEFT JOIN dbo.DimIndicador AS I ON F.IndicadorKey = I.IndicadorKey
    LEFT JOIN dbo.DimUnidadMedida AS U
        ON F.UnidadMedidaKey = U.UnidadMedidaKey
    WHERE PO.PaisKey IS NULL OR PD.PaisKey IS NULL
       OR T.TiempoKey IS NULL OR I.IndicadorKey IS NULL
       OR U.UnidadMedidaKey IS NULL;

    /* B.4. REVISIÓN DEL MIEMBRO NO APLICA Y CONTEO DE OBSERVACIONES
       El miembro N/A debe existir una sola vez en DimPais. La cantidad de
       hechos que lo utilizan como destino debe coincidir con los registros
       sin destino de la base transaccional. */
    SELECT PaisKey, Country_Code, Country_Name
    FROM dbo.DimPais
    WHERE Country_Code = 'N/A';

    SELECT
        (SELECT COUNT(*)
         FROM BD_KNOMAD_Remesas_Migracion.dbo.Observacion
         WHERE Destination_Country_code IS NULL) AS Sin_Destino_TRX,
        (SELECT COUNT(*)
         FROM dbo.FactRemesasMigracion AS F
         INNER JOIN dbo.DimPais AS P ON F.PaisDestinoKey = P.PaisKey
         WHERE P.Country_Code = 'N/A') AS No_Aplica_DW;

    /* B.5. REVISIÓN DE LAS UNIDADES ASIGNADAS A LOS INDICADORES
       Permite comprobar la interpretación de las cantidades y de los
       montos monetarios sin sumar valores con unidades incompatibles. */
    SELECT
        I.Indicator_Code, I.Indicator_Type,
        U.Unit_Code, U.Unit_Name, U.Unit_Type, U.Unit_Scale,
        COUNT(*) AS Cantidad_Observaciones
    FROM dbo.FactRemesasMigracion AS F
    INNER JOIN dbo.DimIndicador AS I ON F.IndicadorKey = I.IndicadorKey
    INNER JOIN dbo.DimUnidadMedida AS U
        ON F.UnidadMedidaKey = U.UnidadMedidaKey
    GROUP BY I.Indicator_Code, I.Indicator_Type,
             U.Unit_Code, U.Unit_Name, U.Unit_Type, U.Unit_Scale
    ORDER BY I.Indicator_Code, U.Unit_Code;

    /* B.6. VALIDACIÓN DE FILAS REPETIDAS Y DE LA MEDIDA DE CONTEO
       No debe haber más de un hecho para la misma observación anual.
       La unidad se determina según el indicador, no debe duplicar el hecho.
       Resultado esperado: ninguna fila en la primera consulta y que en la
       segunda el total de filas coincida con la suma de CantidadObservaciones. */
    SELECT
        PaisOrigenKey, PaisDestinoKey, TiempoKey, IndicadorKey,
        COUNT(*) AS Cantidad_Registros
    FROM dbo.FactRemesasMigracion
    GROUP BY PaisOrigenKey, PaisDestinoKey, TiempoKey, IndicadorKey
    HAVING COUNT(*) > 1;

    SELECT
        COUNT(*) AS Total_Filas,
        ISNULL(SUM(CAST(CantidadObservaciones AS BIGINT)), 0)
            AS Total_Observaciones
    FROM dbo.FactRemesasMigracion;

    /* B.7. CONCILIACIÓN DE LOS VALORES DEL ORIGEN Y DEL DESTINO

       Se recuperan los códigos originales a partir de las dimensiones en
       lugar de comparar las claves sustitutas. EXCEPT identifica diferencias
       entre las observaciones de ambas bases, incluyendo su valor numérico.

       Esta validación supone que el ETL conserva el valor DECIMAL(28,10)
       de la base transaccional y solamente identifica su unidad y escala.
       Si posteriormente se decide convertir escalas, debe ajustarse esta
       comparación según la regla de conversión que se documente.

       Resultado esperado: 0 diferencias en ambas direcciones. */
    ;WITH Fuente AS
    (
        SELECT
            O.Origin_Country_code AS PaisOrigen,
            COALESCE(O.Destination_Country_code, 'N/A') AS PaisDestino,
            O.[Year] AS Anio,
            O.Indicator_code AS Indicador,
            O.[Value] AS Valor
        FROM BD_KNOMAD_Remesas_Migracion.dbo.Observacion AS O
    ),
    Almacen AS
    (
        SELECT
            PO.Country_Code AS PaisOrigen,
            PD.Country_Code AS PaisDestino,
            T.[Year] AS Anio,
            I.Indicator_Code AS Indicador,
            F.ValorObservado AS Valor
        FROM dbo.FactRemesasMigracion AS F
        INNER JOIN dbo.DimPais AS PO ON F.PaisOrigenKey = PO.PaisKey
        INNER JOIN dbo.DimPais AS PD ON F.PaisDestinoKey = PD.PaisKey
        INNER JOIN dbo.DimTiempo AS T ON F.TiempoKey = T.TiempoKey
        INNER JOIN dbo.DimIndicador AS I ON F.IndicadorKey = I.IndicadorKey
    ),
    Faltantes AS
    (
        SELECT PaisOrigen, PaisDestino, Anio, Indicador, Valor FROM Fuente
        EXCEPT
        SELECT PaisOrigen, PaisDestino, Anio, Indicador, Valor FROM Almacen
    ),
    Adicionales AS
    (
        SELECT PaisOrigen, PaisDestino, Anio, Indicador, Valor FROM Almacen
        EXCEPT
        SELECT PaisOrigen, PaisDestino, Anio, Indicador, Valor FROM Fuente
    )
    SELECT
        (SELECT COUNT(*) FROM Faltantes) AS Faltantes_O_Diferentes,
        (SELECT COUNT(*) FROM Adicionales) AS Adicionales_O_Diferentes;
END
ELSE
BEGIN
    PRINT 'Validaciones posteriores pendientes: ejecutar primero el ETL en Pentaho.';
END;
GO

-- FIN DEL SCRIPT 05.
