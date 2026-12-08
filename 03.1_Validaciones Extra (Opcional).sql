USE BD_KNOMAD_Remesas_Migracion;

/*-----------------------------------------------------------------------------
5.1. CANTIDAD DE REGISTROS POR TABLA

Resultados esperados:

Anio        = 24
Indicador   = 4
Pais        = 218
Observacion = 33,299
-----------------------------------------------------------------------------*/

SELECT 'Anio' AS Tabla, COUNT(*) AS Cantidad_Registros
FROM dbo.Anio

UNION ALL

SELECT 'Indicador', COUNT(*)
FROM dbo.Indicador

UNION ALL

SELECT 'Pais', COUNT(*)
FROM dbo.Pais

UNION ALL

SELECT 'Observacion', COUNT(*)
FROM dbo.Observacion;
GO


/*-----------------------------------------------------------------------------
5.2. CANTIDAD DE OBSERVACIONES POR INDICADOR

Resultados esperados:

WB_KNOMAD_BRE = 10,619
WB_KNOMAD_MIG = 13,032
WB_KNOMAD_MRI = 4,824
WB_KNOMAD_MRO = 4,824
-----------------------------------------------------------------------------*/

SELECT
    I.Indicator_code,
    I.Indicator_name,
    COUNT(O.Observation_ID) AS Cantidad_Observaciones

FROM dbo.Indicador AS I

LEFT JOIN dbo.Observacion AS O
    ON I.Indicator_code = O.Indicator_code

GROUP BY
    I.Indicator_code,
    I.Indicator_name

ORDER BY
    I.Indicator_code;
GO


/*-----------------------------------------------------------------------------
5.3. VALIDACIÓN DE PAÍSES DE ORIGEN

Comprueba que todos los países de origen utilizados en Observacion
existan en la tabla Pais.

Resultado esperado: 0
-----------------------------------------------------------------------------*/

SELECT COUNT(*) AS Origenes_Inexistentes

FROM dbo.Observacion AS O

LEFT JOIN dbo.Pais AS P
    ON O.Origin_Country_code = P.Country_code

WHERE P.Country_code IS NULL;
GO


/*-----------------------------------------------------------------------------
5.4. VALIDACIÓN DE PAÍSES DE DESTINO

Comprueba que todos los destinos no nulos utilizados en Observacion
existan en la tabla Pais.

Los valores NULL no se consideran errores porque algunos indicadores
no tienen un país de destino específico.

Resultado esperado: 0
-----------------------------------------------------------------------------*/

SELECT COUNT(*) AS Destinos_Inexistentes

FROM dbo.Observacion AS O

LEFT JOIN dbo.Pais AS P
    ON O.Destination_Country_code = P.Country_code

WHERE O.Destination_Country_code IS NOT NULL
  AND P.Country_code IS NULL;
GO


/*-----------------------------------------------------------------------------
5.5. VALIDACIÓN DE AÑOS

Comprueba que todos los años utilizados en Observacion existan
en la tabla Anio.

Resultado esperado: 0
-----------------------------------------------------------------------------*/

SELECT COUNT(*) AS Anios_Inexistentes

FROM dbo.Observacion AS O

LEFT JOIN dbo.Anio AS A
    ON O.[Year] = A.[Year]

WHERE A.[Year] IS NULL;
GO


/*-----------------------------------------------------------------------------
5.6. VALIDACIÓN DE INDICADORES

Comprueba que todos los indicadores utilizados en Observacion existan
en la tabla Indicador.

Resultado esperado: 0
-----------------------------------------------------------------------------*/

SELECT COUNT(*) AS Indicadores_Inexistentes

FROM dbo.Observacion AS O

LEFT JOIN dbo.Indicador AS I
    ON O.Indicator_code = I.Indicator_code

WHERE I.Indicator_code IS NULL;
GO