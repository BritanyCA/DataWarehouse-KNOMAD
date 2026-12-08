/*=========================================================================
DDL PROYECTO DE INVESTIGACION SC602 DATA WAREHOUSE & BD MULTIDIMENSIONALES
TEMA MODELO DE NEGOCIO PARA LA EXPLORACION DE REMESAS Y
MIGRACION INTERNACIONAL CON DATOS KNOMAD DEL BANCO MUNDIAL
GRUPO 08: BRITANY MERCEDES CAMPOS AGUILAR 

SCRIPT 01: CREACIÓN DE LA BASE DE DATOS TRANSACCIONAL

   Este script crea la base de datos relacional y las tablas necesarias
   para almacenar los datos de KNOMAD.

   Se ejecuta una sola vez al construir el modelo desde cero.
   Si la base de datos ya existe, no se debe ejecutar nuevamente.
=========================================================================*/

CREATE DATABASE BD_KNOMAD_Remesas_Migracion
GO

--Uso de la BD
USE BD_KNOMAD_Remesas_Migracion
GO

--CREACION DE LAS TABLAS
/*PAIS: Almacena los paises que aparecen como origen o destino, dentro 
de los datos de remesas y migracion del dataset*/

CREATE TABLE Pais(
		--3 Caractereres para identificar los paises
		Country_code VARCHAR(3) NOT NULL,

		--Nombre completo del pais.
		Country_name VARCHAR(100) NOT NULL,

		--DEFINICION DE LA PK
		CONSTRAINT PK_Pais
			PRIMARY KEY (Country_code)
);
GO


/*Año: Almacena los historicos del dataset el conjunto tiene información del 2000 al 2023*/
CREATE TABLE Anio(

		--Año al que corresponde la observacion
		[Year] SMALLINT NOT NULL,
		
		--DEFINICION DE LA PK
		CONSTRAINT PK_Anio
		PRIMARY KEY ([Year])
);
GO

/*Indicador: Almacena la descripcion de los indicadores disponibles del dataset*/
CREATE TABLE Indicador(

		--Codigo unico del indicador
		Indicator_code VARCHAR(30)NOT NULL,
		
		--Nombre descriptivo del indicador
		Indicator_name VARCHAR(250) NOT NULL,
		
		--Clasificacion del indicadord ej Remesas, Migracion enviados o bilaterales)
		Indicator_type VARCHAR(50) NOT NULL,

		--Medida reportada por el dataset
		Unit_Measure VARCHAR(30) NULL, 

		--Definicion de PK
		CONSTRAINT PK_Indicator
			PRIMARY KEY (Indicator_code)
);
GO

/*Observacion: Almacena los valores de remesas y migracion asociados a un país, año e indicador*/
CREATE TABLE Observacion(

		--Indentificadro autoincrementado para que sea´único
		Observation_ID BIGINT IDENTITY (1,1) NOT NULL,
		
		--Código pais ppal o pais de origen
		Origin_Country_code VARCHAR(3) NOT NULL,
		
		--Código del país de destino, permite valores nulos porque no todos
		--los indicadores son bilaterales
		Destination_Country_code VARCHAR(3) NULL,
		
		--Año correspondiente al valor observado
		[Year] SMALLINT NOT NULL,
		
		--Código del indicador medido.
		Indicator_code VARCHAR(30) NOT NULL,
		
		--Monto de la observacion 
		Value DECIMAL(28,10) NOT NULL,
		
		--Definición de la clave primaria
		CONSTRAINT PK_Observacion
			PRIMARY KEY (Observation_ID),

	   --Definicion de llaves foraneas y relaciones
	   --Relacion con pais de origen
	   CONSTRAINT FK_Observacion_PaisOrigen
			FOREIGN KEY (Origin_Country_code)
			REFERENCES Pais(Country_code),

	   --Relacion con pais de destino
	   CONSTRAINT FK_Observacion_PaisDestino
			FOREIGN KEY (Destination_Country_code)
			REFERENCES Pais(Country_code),

	   --Relacion con año
	   CONSTRAINT FK_Observacion_Anio
			FOREIGN KEY ([Year])
			REFERENCES Anio ([Year]),

	   --Relacion con indicadores
	   CONSTRAINT FK_Observacion_Indicador
			FOREIGN KEY (Indicator_code)
			REFERENCES Indicador (Indicator_code)

);
GO
-- FIN DEL SCRIPT 01.