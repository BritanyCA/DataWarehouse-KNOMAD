# KNOMAD: Data Warehouse de remesas y migración internacional

Proyecto académico de **Data Warehouse e Inteligencia de Negocios (SC602)**. Integra datos históricos de KNOMAD para comparar remesas, balances y corredores migratorios por país y periodo.

**Tecnologías:** SQL Server, SQL Server Management Studio (SSMS), Pentaho Data Integration y Power BI Desktop.

## ¿Qué preguntas responde?

- ¿Qué países reciben y envían más remesas? ¿Cómo evolucionaron esos montos?
- ¿Cuál es el balance entre remesas recibidas y enviadas por país y año?
- ¿Cuáles son los principales corredores migratorios y de remesas? ¿Coinciden sus direcciones?

## Datos y alcance

La fuente es el archivo `WB_KNOMAD_WIDEF.csv`, de la iniciativa **Global Knowledge Partnership on Migration and Development (KNOMAD)** del Banco Mundial. La cobertura corresponde a la versión utilizada en el proyecto.

| Indicador | Periodo | Unidad |
| --- | --- | --- |
| Remesas internacionales recibidas y enviadas por país | 2000–2023 | Millones de USD |
| Remesas bilaterales estimadas | 2021 | Millones de USD |
| Stock migratorio bilateral | 2021 | Personas |

El stock migratorio indica cuántas personas de un país residían en otro en el periodo de referencia. No representa cuántas se mudaron durante ese año.

## Arquitectura y modelo dimensional

```text
CSV KNOMAD
    → SQL Server: staging y base relacional
    → Pentaho: carga de dimensiones y hechos
    → SQL Server: Data Warehouse
    → Power BI: modelo semántico y tableros
```

El esquema estrella tiene una tabla de hechos, `FactRemesasMigracion`, y cuatro dimensiones físicas: `DimPais`, `DimTiempo`, `DimIndicador` y `DimUnidadMedida`. Hay cinco relaciones porque `DimPais` cumple dos roles: **país de origen** y **país de destino**.

Cada fila representa una observación por **origen, destino, año, indicador y unidad de medida**. Una restricción `UNIQUE` evita repetir esa combinación. Se usa `N/A` cuando el destino no aplica y se conserva `WLD` como referencia del agregado mundial, sin incluirlo en las sumas y rankings de países.

La columna `ValorObservado` puede representar personas o millones de dólares. Por eso se definieron medidas DAX separadas por indicador, en lugar de sumar esa columna sin filtros.

## ETL y validaciones

1. **Preparación en SQL Server.** El CSV se importó a `dbo.Staging_KNOMAD`. Con `CROSS APPLY` se pasaron los años de columnas a filas y se recuperaron 175 valores en notación científica que no se convertían directamente a decimal.
2. **Carga en Pentaho.** Primero se cargaron las dimensiones. Luego se buscaron sus claves para cargar los hechos. `Insert/Update` permitió repetir la carga con los mismos datos sin duplicar observaciones.
3. **Validación.** Se revisaron las claves, las unidades y la granularidad. Se aplicó `EXCEPT` en ambos sentidos para comparar la base relacional con el Data Warehouse.

| Control | Resultado |
| --- | ---: |
| Filas originales en staging | 24.053 |
| Observaciones en el Data Warehouse | 33.299 |
| Grupos duplicados después de repetir la carga | 0 |
| Diferencias en los campos comparados | 0 |

## Tableros y hallazgos

- **Remesas internacionales:** series históricas, rankings y balance por país y año. Entre 2000 y 2023, India, China y México lideraron entre los receptores; Estados Unidos, Emiratos Árabes Unidos y Arabia Saudita, entre los emisores.
- **Migración y remesas bilaterales:** rankings y un gráfico Sankey para visualizar las conexiones entre países. En 2021, el mayor corredor migratorio fue **México → Estados Unidos**, con **10.924.662 personas**. El mayor corredor de remesas estimadas fue en sentido contrario: **Estados Unidos → México**, con **52.595,34 millones de USD**.

El análisis OLAP se implementó en el **modelo semántico tabular de Power BI**, con filtros y navegación de década a año. No se desplegó un cubo multidimensional en SSAS.

## Cómo reproducir el proyecto

**Requisitos:** SQL Server, SSMS, Pentaho Data Integration, Power BI Desktop y el CSV de KNOMAD. Usa una instancia de pruebas para la primera carga.

1. Ejecuta el **script 01** para crear `BD_KNOMAD_Remesas_Migracion`. Importa el CSV a `dbo.Staging_KNOMAD` y conserva las columnas de años como texto durante la importación.
2. Si el asistente creó las columnas como `_2000` a `_2023`, ejecuta el **script 02** una sola vez para normalizar los nombres. Ejecuta el **script 03** para preparar las observaciones en la base transaccional.
3. Ejecuta el **script 04** para crear `DW_KNOMAD_Remesas_Migracion` y revisa los controles previos del **script 05**.
4. Configura en Spoon las conexiones locales `CONN_TRX_KNOMAD` y `CONN_DW_KNOMAD`. Ejecuta, en orden, `TR_01_Carga_Dimensiones.ktr` y `TR_02_Carga_Hechos.ktr`.
5. Ejecuta los controles posteriores del **script 05**. En `Consultas_Demostracion_SC602_Revisadas.sql`, los bloques **4D** y **4E** verifican los duplicados y las diferencias.
6. Si tienes el archivo `.pbix`, ábrelo en Power BI Desktop, ajusta la conexión al Data Warehouse y actualiza los datos.

## Estado y mejoras futuras

El prototipo funciona localmente y realiza cargas por lotes. Al repetir la carga, Pentaho lee todas las observaciones de la base relacional: evitar duplicados no equivale a procesar solo los cambios. Como mejoras futuras se propone detectar registros nuevos o corregidos, automatizar la ejecución y publicar los reportes mediante Power BI Service con un Gateway.

**Fuente:** [Metadatos de KNOMAD en World Bank Data360](https://data360files.worldbank.org/data360-data/datasetmetadata/WB_KNOMAD.pdf).
