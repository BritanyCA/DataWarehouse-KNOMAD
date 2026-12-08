/*DDL PROYECTO DE INVESTIGACION SC602 DATA WAREHOUSE & BD MULTIDIMENSIONALES
TEMA MODELO DE NEGOCIO PARA LA EXPLORACION DE REMESAS Y
MIGRACION INTERNACIONAL CON DATOS KNOMAD DEL BANCO MUNDIAL
GRUPO 08: BRITANY MERCEDES CAMPOS AGUILAR */

--Script 02 STAGING--

--La tabla Staging_KNOMAD fue creada durante la importación del archivo plano.
--Este script normaliza los nombres de las columnas correspondientes a los años
--y valida la cantidad de columnas y registros importados.-

--Este script debe ejecutarse una sola vez después de importar el archivo CSV,
--ya que cambia los nombres originales de las columnas _2000 a _2023.

USE BD_KNOMAD_Remesas_Migracion;
GO

EXEC sp_rename 'dbo.Staging_KNOMAD._2000', '2000', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2001', '2001', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2002', '2002', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2003', '2003', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2004', '2004', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2005', '2005', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2006', '2006', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2007', '2007', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2008', '2008', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2009', '2009', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2010', '2010', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2011', '2011', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2012', '2012', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2013', '2013', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2014', '2014', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2015', '2015', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2016', '2016', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2017', '2017', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2018', '2018', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2019', '2019', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2020', '2020', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2021', '2021', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2022', '2022', 'COLUMN';
EXEC sp_rename 'dbo.Staging_KNOMAD._2023', '2023', 'COLUMN';
GO

--Validación de la cantidad de columnas--
SELECT COUNT(*) AS Cantidad_Columnas
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'Staging_KNOMAD';

--Validación de la cantidad de registros--
SELECT COUNT(*) AS Cantidad_Registros
FROM dbo.Staging_KNOMAD;