USE [GD1C2026]
GO


-- ==========================================================================================
-- 1. CREACIÓN DE TABLAS DE DIMENSIONES
-- ==========================================================================================

CREATE TABLE SELECT_US.BI_Tiempo_Dim (
    id_tiempo       BIGINT IDENTITY(1,1) PRIMARY KEY,
    anio            INT NOT NULL,
    cuatrimestre    INT NOT NULL,
    mes             INT NOT NULL
);

CREATE TABLE SELECT_US.BI_Temporada_Dim (
    id_temporada    BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Cliente_Rango_Etario_Dim (
    id_rango_etario BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Agente_Rango_Etario_Dim (
    id_rango_etario BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Canal_Venta_Dim (
    id_canal_dim    BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Tipo_Servicio_Dim (
    id_tipo_servicio_dim    BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion             NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Estado_Dim (
    id_estado_dim   BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);

CREATE TABLE SELECT_US.BI_Aspecto_Dim (
    id_aspecto_dim  BIGINT IDENTITY(1,1) PRIMARY KEY,
    descripcion     NVARCHAR(255) NOT NULL
);
GO

-- ==========================================================================================
-- 2. CREACIÓN DE TABLAS DE HECHOS
-- ==========================================================================================

CREATE TABLE SELECT_US.BI_Fact_Venta (
    id_tiempo                   BIGINT NOT NULL,
    id_cliente_rango_etario_dim BIGINT NOT NULL,
    id_canal_dim                BIGINT NOT NULL,
    id_tipo_servicio_dim        BIGINT NOT NULL,
    importe_total_venta         DECIMAL(18,2),
    cantidad_venta              INT,
    PRIMARY KEY (id_tiempo, id_cliente_rango_etario_dim, id_canal_dim, id_tipo_servicio_dim),
    CONSTRAINT FK_BI_FV_Tiempo       FOREIGN KEY (id_tiempo) REFERENCES SELECT_US.BI_Tiempo_Dim(id_tiempo),
    CONSTRAINT FK_BI_FV_RangoCli     FOREIGN KEY (id_cliente_rango_etario_dim) REFERENCES SELECT_US.BI_Cliente_Rango_Etario_Dim(id_rango_etario),
    CONSTRAINT FK_BI_FV_Canal        FOREIGN KEY (id_canal_dim) REFERENCES SELECT_US.BI_Canal_Venta_Dim(id_canal_dim),
    CONSTRAINT FK_BI_FV_TipoServ     FOREIGN KEY (id_tipo_servicio_dim) REFERENCES SELECT_US.BI_Tipo_Servicio_Dim(id_tipo_servicio_dim)
);

CREATE TABLE SELECT_US.BI_Fact_Solicitud (
    id_tiempo_solicitud         BIGINT NOT NULL,
    id_cliente_rango_etario_dim BIGINT NOT NULL,
    id_temporada_dim            BIGINT NOT NULL,
    dias_anticipacion           DECIMAL(18,2),
    cant_solicitudes            INT,
    PRIMARY KEY (id_tiempo_solicitud, id_cliente_rango_etario_dim, id_temporada_dim),
    CONSTRAINT FK_BI_FS_TiempoSol    FOREIGN KEY (id_tiempo_solicitud) REFERENCES SELECT_US.BI_Tiempo_Dim(id_tiempo),
    CONSTRAINT FK_BI_FS_RangoCli     FOREIGN KEY (id_cliente_rango_etario_dim) REFERENCES SELECT_US.BI_Cliente_Rango_Etario_Dim(id_rango_etario),
    CONSTRAINT FK_BI_FS_Temporada    FOREIGN KEY (id_temporada_dim) REFERENCES SELECT_US.BI_Temporada_Dim(id_temporada)
);

CREATE TABLE SELECT_US.BI_Fact_Propuesta (
    id_tiempo_propuesta         BIGINT NOT NULL,
    id_tiempo_inicio_viaje      BIGINT NOT NULL,
    id_agente_rango_etario_dim  BIGINT NOT NULL,
    id_estado_dim               BIGINT NOT NULL,
    id_temporada_dim            BIGINT NOT NULL,
    importe_total_propuesta     DECIMAL(18,2),
    cant_propuestas             INT,
    desvio_presupuesto          DECIMAL(18,2),              
    dias_respuesta_agente       INT,                       
    PRIMARY KEY (id_tiempo_propuesta, id_tiempo_inicio_viaje, id_agente_rango_etario_dim, id_estado_dim, id_temporada_dim),
    CONSTRAINT FK_BI_FP_TiempoProp  FOREIGN KEY (id_tiempo_propuesta) REFERENCES SELECT_US.BI_Tiempo_Dim(id_tiempo),
    CONSTRAINT FK_BI_FP_TiempoViaje FOREIGN KEY (id_tiempo_inicio_viaje) REFERENCES SELECT_US.BI_Tiempo_Dim(id_tiempo),
    CONSTRAINT FK_BI_FP_RangoAgente FOREIGN KEY (id_agente_rango_etario_dim) REFERENCES SELECT_US.BI_Agente_Rango_Etario_Dim(id_rango_etario),
    CONSTRAINT FK_BI_FP_Estado      FOREIGN KEY (id_estado_dim) REFERENCES SELECT_US.BI_Estado_Dim(id_estado_dim),
    CONSTRAINT FK_BI_FP_Temporada   FOREIGN KEY (id_temporada_dim) REFERENCES SELECT_US.BI_Temporada_Dim(id_temporada)
);
GO

CREATE TABLE SELECT_US.BI_Fact_Encuesta (
    id_tiempo                   BIGINT NOT NULL,
    id_agente_rango_etario_dim  BIGINT NOT NULL,
    id_aspecto_dim              BIGINT NOT NULL,
    puntaje                     INT,
    cant_encuestas              INT,
    PRIMARY KEY (id_tiempo, id_agente_rango_etario_dim, id_aspecto_dim),
    CONSTRAINT FK_BI_FE_Tiempo       FOREIGN KEY (id_tiempo) REFERENCES SELECT_US.BI_Tiempo_Dim(id_tiempo),
    CONSTRAINT FK_BI_FE_RangoAgente  FOREIGN KEY (id_agente_rango_etario_dim) REFERENCES SELECT_US.BI_Agente_Rango_Etario_Dim(id_rango_etario),
    CONSTRAINT FK_BI_FE_Aspecto      FOREIGN KEY (id_aspecto_dim) REFERENCES SELECT_US.BI_Aspecto_Dim(id_aspecto_dim)
);
GO


-- ==========================================================================================
-- 3. PROCEDIMIENTOS DE MIGRACIÓN: DIMENSIONES
-- ==========================================================================================

CREATE PROCEDURE SELECT_US.BI_poblar_tiempo_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Tiempo_Dim (anio, cuatrimestre, mes)
    SELECT DISTINCT
        YEAR(fecha) AS anio,
        CEILING(CAST(MONTH(fecha) AS FLOAT) / 4.0) AS cuatrimestre,
        MONTH(fecha) AS mes
    FROM (
        SELECT fecha       FROM SELECT_US.Venta      WHERE fecha IS NOT NULL
        UNION
        SELECT fecha_sol   FROM SELECT_US.Solicitud  WHERE fecha_sol IS NOT NULL
        UNION
        SELECT fecha_emision  FROM SELECT_US.Propuesta WHERE fecha_emision IS NOT NULL
        UNION
        SELECT fecha_desde  FROM SELECT_US.Propuesta WHERE fecha_desde IS NOT NULL
        UNION
        SELECT fecha_realizacion FROM SELECT_US.Encuesta WHERE fecha_realizacion IS NOT NULL
    ) AS todas_las_fechas(fecha);
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_temporada_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Temporada_Dim (descripcion)
    VALUES ('Verano'), ('Otoño'), ('Invierno'), ('Primavera');
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_cliente_rango_etario_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Cliente_Rango_Etario_Dim (descripcion)
    VALUES 
        ('Menores de 25 años inclusive'), 
        ('Entre 25 y 35 años inclusive'), 
        ('Entre 35 y 50 años inclusive'), 
        ('Mayores de 50 años');
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_agente_rango_etario_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Agente_Rango_Etario_Dim (descripcion)
    VALUES 
        ('Entre 25 y 35 años'), 
        ('Entre 35 y 50 años'), 
        ('Mayores de 50 años');
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_canal_venta_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Canal_Venta_Dim (descripcion)
    SELECT DISTINCT nombre FROM SELECT_US.Canal_Venta;
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_tipo_servicio_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Tipo_Servicio_Dim (descripcion)
    VALUES ('Venta Directa'), ('Propuesta a Medida');
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_estado_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Estado_Dim (descripcion)
    SELECT DISTINCT nombre FROM SELECT_US.Estado_Propuesta;
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_aspecto_dim
AS
BEGIN
    INSERT INTO SELECT_US.BI_Aspecto_Dim (descripcion)
    SELECT DISTINCT nombre FROM SELECT_US.Aspecto;
END
GO


-- ==========================================================================================
-- 4. PROCEDIMIENTOS DE MIGRACIÓN: TABLAS DE HECHOS
-- ==========================================================================================

CREATE PROCEDURE SELECT_US.BI_poblar_fact_venta
AS
BEGIN
    INSERT INTO SELECT_US.BI_Fact_Venta (id_tiempo, id_cliente_rango_etario_dim, id_canal_dim, id_tipo_servicio_dim, importe_total_venta, cantidad_venta)
    SELECT
        t.id_tiempo,
        rc.id_rango_etario,
        cv.id_canal_dim,
        ts.id_tipo_servicio_dim,
        SUM(v.importe_total),
        COUNT(v.id_venta)
    FROM SELECT_US.Venta v
    JOIN SELECT_US.Cliente c ON v.id_cliente = c.id_cliente
    JOIN SELECT_US.Canal_Venta c_orig ON v.id_canal_venta = c_orig.id_canal_venta
    JOIN SELECT_US.BI_Tiempo_Dim t ON t.anio = YEAR(v.fecha) AND t.mes = MONTH(v.fecha)
    JOIN SELECT_US.BI_Canal_Venta_Dim cv ON cv.descripcion = c_orig.nombre
    CROSS APPLY (
        SELECT CASE
            WHEN (DATEDIFF(YEAR, c.fecha_nac, v.fecha) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, v.fecha), c.fecha_nac) > v.fecha THEN 1 ELSE 0 END) <= 25 THEN 'Menores de 25 años inclusive'
            WHEN (DATEDIFF(YEAR, c.fecha_nac, v.fecha) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, v.fecha), c.fecha_nac) > v.fecha THEN 1 ELSE 0 END) <= 35 THEN 'Entre 25 y 35 años inclusive'
            WHEN (DATEDIFF(YEAR, c.fecha_nac, v.fecha) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, v.fecha), c.fecha_nac) > v.fecha THEN 1 ELSE 0 END) <= 50 THEN 'Entre 35 y 50 años inclusive'
            ELSE 'Mayores de 50 años'
        END AS rango
    ) as EdadCalc
    JOIN SELECT_US.BI_Cliente_Rango_Etario_Dim rc ON rc.descripcion = EdadCalc.rango
    CROSS APPLY (
        SELECT CASE
            WHEN EXISTS (SELECT 1 FROM SELECT_US.Venta_Propuesta pxv WHERE pxv.id_venta = v.id_venta) THEN 'Propuesta a Medida'
            ELSE 'Venta Directa'
        END AS tipo
    ) as ServicioCalc
    JOIN SELECT_US.BI_Tipo_Servicio_Dim ts ON ts.descripcion = ServicioCalc.tipo
    WHERE c.fecha_nac IS NOT NULL
    GROUP BY t.id_tiempo, rc.id_rango_etario, cv.id_canal_dim, ts.id_tipo_servicio_dim;
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_fact_solicitud
AS
BEGIN
    INSERT INTO SELECT_US.BI_Fact_Solicitud (id_tiempo_solicitud, id_cliente_rango_etario_dim, id_temporada_dim, dias_anticipacion, cant_solicitudes)
    SELECT
        tsol.id_tiempo,
        rc.id_rango_etario,
        temp.id_temporada,
        SUM(DATEDIFF(DAY, s.fecha_sol, s.fecha_inicio_t)),
        COUNT(s.id_solicitud)
    FROM SELECT_US.Solicitud s
    JOIN SELECT_US.Cliente c ON s.id_cliente = c.id_cliente
    JOIN SELECT_US.BI_Tiempo_Dim tsol ON tsol.anio = YEAR(s.fecha_sol) AND tsol.mes = MONTH(s.fecha_sol)
    CROSS APPLY (
        SELECT CASE
            WHEN MONTH(s.fecha_inicio_t) BETWEEN 1 AND 3 THEN 'Verano'
            WHEN MONTH(s.fecha_inicio_t) BETWEEN 4 AND 6 THEN 'Otoño'
            WHEN MONTH(s.fecha_inicio_t) BETWEEN 7 AND 9 THEN 'Invierno'
            ELSE 'Primavera'
        END AS temp_desc
    ) as TemporadaCalc
    JOIN SELECT_US.BI_Temporada_Dim temp ON temp.descripcion = TemporadaCalc.temp_desc
    CROSS APPLY (
        SELECT CASE
            WHEN (DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol), c.fecha_nac) > s.fecha_sol THEN 1 ELSE 0 END) <= 25 THEN 'Menores de 25 años inclusive'
            WHEN (DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol), c.fecha_nac) > s.fecha_sol THEN 1 ELSE 0 END) <= 35 THEN 'Entre 25 y 35 años inclusive'
            WHEN (DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, c.fecha_nac, s.fecha_sol), c.fecha_nac) > s.fecha_sol THEN 1 ELSE 0 END) <= 50 THEN 'Entre 35 y 50 años inclusive'
            ELSE 'Mayores de 50 años'
        END AS rango
    ) as EdadCalc
    JOIN SELECT_US.BI_Cliente_Rango_Etario_Dim rc ON rc.descripcion = EdadCalc.rango
    WHERE s.fecha_inicio_t IS NOT NULL AND c.fecha_nac IS NOT NULL
    GROUP BY tsol.id_tiempo, rc.id_rango_etario, temp.id_temporada;
END
GO
 
CREATE PROCEDURE SELECT_US.BI_poblar_fact_propuesta
AS
BEGIN
    INSERT INTO SELECT_US.BI_Fact_Propuesta (id_tiempo_propuesta, id_tiempo_inicio_viaje, id_agente_rango_etario_dim, id_estado_dim, id_temporada_dim, importe_total_propuesta, cant_propuestas, desvio_presupuesto, dias_respuesta_agente)
    SELECT
        tprop.id_tiempo,
        tinicio.id_tiempo,
        ra.id_rango_etario,
        ed.id_estado_dim,
        temp.id_temporada,
        SUM(p.importe_total),
        COUNT(p.id_propuesta),
        SUM(CASE WHEN s.presupuesto_estimado IS NOT NULL THEN (p.importe_total - s.presupuesto_estimado) ELSE NULL END),
        SUM(CASE WHEN s.fecha_sol IS NOT NULL AND p.fecha_emision IS NOT NULL THEN DATEDIFF(DAY, s.fecha_sol, p.fecha_emision) ELSE 0 END)
    FROM SELECT_US.Propuesta p
    JOIN SELECT_US.Solicitud s ON p.id_solicitud = s.id_solicitud
    JOIN SELECT_US.Agente a ON p.id_agente = a.legajo
    JOIN SELECT_US.Estado_Propuesta e_orig ON p.id_estado = e_orig.id_estado
    JOIN SELECT_US.BI_Tiempo_Dim tprop ON tprop.anio = YEAR(p.fecha_emision) AND tprop.mes = MONTH(p.fecha_emision)
    JOIN SELECT_US.BI_Tiempo_Dim tinicio ON tinicio.anio = YEAR(p.fecha_desde) AND tinicio.mes = MONTH(p.fecha_desde)
    JOIN SELECT_US.BI_Estado_Dim ed ON ed.descripcion = e_orig.nombre
    CROSS APPLY (
        SELECT CASE
            WHEN MONTH(p.fecha_desde) BETWEEN 1 AND 3 THEN 'Verano'
            WHEN MONTH(p.fecha_desde) BETWEEN 4 AND 6 THEN 'Otoño'
            WHEN MONTH(p.fecha_desde) BETWEEN 7 AND 9 THEN 'Invierno'
            ELSE 'Primavera'
        END AS temp_desc
    ) as TemporadaCalc
    JOIN SELECT_US.BI_Temporada_Dim temp ON temp.descripcion = TemporadaCalc.temp_desc
    CROSS APPLY (
        SELECT CASE
            WHEN (DATEDIFF(YEAR, a.fecha_nac, p.fecha_emision) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, a.fecha_nac, p.fecha_emision), a.fecha_nac) > p.fecha_emision THEN 1 ELSE 0 END) <= 35 THEN 'Entre 25 y 35 años'
            WHEN (DATEDIFF(YEAR, a.fecha_nac, p.fecha_emision) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, a.fecha_nac, p.fecha_emision), a.fecha_nac) > p.fecha_emision THEN 1 ELSE 0 END) <= 50 THEN 'Entre 35 y 50 años'
            ELSE 'Mayores de 50 años'
        END AS rango
    ) as EdadAgtCalc
    JOIN SELECT_US.BI_Agente_Rango_Etario_Dim ra ON ra.descripcion = EdadAgtCalc.rango
    WHERE p.fecha_desde IS NOT NULL AND a.fecha_nac IS NOT NULL
    GROUP BY tprop.id_tiempo, tinicio.id_tiempo, ra.id_rango_etario, ed.id_estado_dim, temp.id_temporada;
END
GO

CREATE PROCEDURE SELECT_US.BI_poblar_fact_encuesta
AS
BEGIN
    INSERT INTO SELECT_US.BI_Fact_Encuesta (id_tiempo, id_agente_rango_etario_dim, id_aspecto_dim, puntaje, cant_encuestas)
    SELECT
        t.id_tiempo,
        ra.id_rango_etario,
        asd.id_aspecto_dim,
        SUM(va.puntaje),
        COUNT(e.id_encuesta)
    FROM SELECT_US.Encuesta e
    JOIN SELECT_US.Valoracion_Aspecto va ON va.id_encuesta = e.id_encuesta
    JOIN SELECT_US.Aspecto a_orig ON va.id_aspecto = a_orig.id_aspecto
    JOIN SELECT_US.Agente a ON e.id_agente = a.legajo
    JOIN SELECT_US.BI_Tiempo_Dim t ON t.anio = YEAR(e.fecha_realizacion) AND t.mes = MONTH(e.fecha_realizacion)
    JOIN SELECT_US.BI_Aspecto_Dim asd ON asd.descripcion = a_orig.nombre
    CROSS APPLY (
        SELECT CASE
            WHEN (DATEDIFF(YEAR, a.fecha_nac, e.fecha_realizacion) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, a.fecha_nac, e.fecha_realizacion), a.fecha_nac) > e.fecha_realizacion THEN 1 ELSE 0 END) <= 35 THEN 'Entre 25 y 35 años'
            WHEN (DATEDIFF(YEAR, a.fecha_nac, e.fecha_realizacion) - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, a.fecha_nac, e.fecha_realizacion), a.fecha_nac) > e.fecha_realizacion THEN 1 ELSE 0 END) <= 50 THEN 'Entre 35 y 50 años'
            ELSE 'Mayores de 50 años'
        END AS rango
    ) as EdadAgtCalc
    JOIN SELECT_US.BI_Agente_Rango_Etario_Dim ra ON ra.descripcion = EdadAgtCalc.rango
    WHERE a.fecha_nac IS NOT NULL
    GROUP BY t.id_tiempo, ra.id_rango_etario, asd.id_aspecto_dim;
END
GO
 
-- ==========================================================================================
-- 5. EJECUCIÓN DE PROCEDIMIENTOS DE MIGRACIÓN
-- ==========================================================================================

EXEC SELECT_US.BI_poblar_tiempo_dim;
EXEC SELECT_US.BI_poblar_temporada_dim;
EXEC SELECT_US.BI_poblar_cliente_rango_etario_dim;
EXEC SELECT_US.BI_poblar_agente_rango_etario_dim;
EXEC SELECT_US.BI_poblar_canal_venta_dim;
EXEC SELECT_US.BI_poblar_tipo_servicio_dim;
EXEC SELECT_US.BI_poblar_estado_dim;
EXEC SELECT_US.BI_poblar_aspecto_dim;

EXEC SELECT_US.BI_poblar_fact_venta;
EXEC SELECT_US.BI_poblar_fact_solicitud;
EXEC SELECT_US.BI_poblar_fact_propuesta;
EXEC SELECT_US.BI_poblar_fact_encuesta;
GO

-- ==========================================================================================
-- 6. CREACIÓN DE VISTAS PARA EL TABLERO DE CONTROL (BI)
-- ==========================================================================================

-- 1. Ticket promedio. Valor promedio de venta mensual según rango etario de cliente y canal de venta.
CREATE VIEW SELECT_US.VW_BI_Ticket_Promedio_Mensual AS
SELECT 
    t.anio,
    t.mes,
    c.descripcion AS rango_etario,
    cv.descripcion AS canal_venta,
    CAST(SUM(fv.importe_total_venta) / NULLIF(SUM(fv.cantidad_venta), 0) AS DECIMAL(18,2)) AS ticket_promedio 
FROM SELECT_US.BI_Fact_Venta fv
JOIN SELECT_US.BI_Tiempo_Dim t ON fv.id_tiempo = t.id_tiempo
JOIN SELECT_US.BI_Cliente_Rango_Etario_Dim c ON fv.id_cliente_rango_etario_dim = c.id_rango_etario
JOIN SELECT_US.BI_Canal_Venta_Dim cv ON fv.id_canal_dim = cv.id_canal_dim
GROUP BY t.anio, t.mes, c.descripcion, cv.descripcion;
GO

-- 2. Distribución de Facturación: Porcentaje correspondiente a cada tipo de servicio, por cuatrimestre/año.
CREATE VIEW SELECT_US.VW_BI_Distribucion_Facturacion_Servicio AS
SELECT 
    t.anio,
    t.cuatrimestre,
    ts.descripcion AS tipo_servicio,
    SUM(fv.importe_total_venta) AS facturacion_total,
    CAST((SUM(fv.importe_total_venta) * 100.0) / NULLIF(SUM(SUM(fv.importe_total_venta)) OVER (PARTITION BY t.anio, t.cuatrimestre), 0) AS DECIMAL(5,2)) AS porcentaje_facturacion
FROM SELECT_US.BI_Fact_Venta fv
JOIN SELECT_US.BI_Tiempo_Dim t ON fv.id_tiempo = t.id_tiempo
JOIN SELECT_US.BI_Tipo_Servicio_Dim ts ON fv.id_tipo_servicio_dim = ts.id_tipo_servicio_dim
GROUP BY t.anio, t.cuatrimestre, ts.descripcion;
GO

-- 3. Ranking de solicitudes por temporadas: Cantidad agrupada por temporada/año y rango etario del cliente.
CREATE VIEW SELECT_US.VW_BI_Ranking_Solicitudes_Temporada AS
SELECT 
    t.anio,
    temp.descripcion AS temporada,
    c.descripcion AS rango_etario,
    SUM(fs.cant_solicitudes) AS cantidad_solicitudes
FROM SELECT_US.BI_Fact_Solicitud fs
JOIN SELECT_US.BI_Tiempo_Dim t ON fs.id_tiempo_solicitud = t.id_tiempo
JOIN SELECT_US.BI_Temporada_Dim temp ON fs.id_temporada_dim = temp.id_temporada
JOIN SELECT_US.BI_Cliente_Rango_Etario_Dim c ON fs.id_cliente_rango_etario_dim = c.id_rango_etario
GROUP BY t.anio, temp.descripcion, c.descripcion;
GO

-- 4. Anticipación promedio de solicitudes: Segmentado por rango etario del cliente y cuatrimestre.
CREATE VIEW SELECT_US.VW_BI_Anticipacion_Promedio_Solicitudes AS
SELECT 
    t.anio,
    t.cuatrimestre,
    c.descripcion AS rango_etario,
    CAST(SUM(fs.dias_anticipacion) / NULLIF(SUM(fs.cant_solicitudes), 0) AS DECIMAL(10,2)) AS promedio_dias_anticipacion
FROM SELECT_US.BI_Fact_Solicitud fs
JOIN SELECT_US.BI_Tiempo_Dim t ON fs.id_tiempo_solicitud = t.id_tiempo
JOIN SELECT_US.BI_Cliente_Rango_Etario_Dim c ON fs.id_cliente_rango_etario_dim = c.id_rango_etario
GROUP BY t.anio, t.cuatrimestre, c.descripcion;
GO

-- 5. Tasa de aceptación de propuestas: Porcentaje de propuestas aceptadas sobre el total, por cuatrimestre.
CREATE VIEW SELECT_US.VW_BI_Tasa_Aceptacion_Propuestas AS
SELECT 
    t.anio,
    t.cuatrimestre,
    SUM(fp.cant_propuestas) AS total_propuestas_emitidas,
    SUM(CASE WHEN ed.descripcion LIKE '%Aceptad%' THEN fp.cant_propuestas ELSE 0 END) AS total_propuestas_aceptadas,
    CAST((SUM(CASE WHEN ed.descripcion LIKE '%Aceptad%' THEN fp.cant_propuestas ELSE 0 END) * 100.0) / NULLIF(SUM(fp.cant_propuestas), 0) AS DECIMAL(5,2)) AS porcentaje_aceptacion
FROM SELECT_US.BI_Fact_Propuesta fp
JOIN SELECT_US.BI_Tiempo_Dim t ON fp.id_tiempo_propuesta = t.id_tiempo
JOIN SELECT_US.BI_Estado_Dim ed ON fp.id_estado_dim = ed.id_estado_dim
GROUP BY t.anio, t.cuatrimestre;
GO

-- 6. Cotización promedio por temporada: Importe promedio, agrupado por temporada/año. Referencia: fecha inicio viaje.
CREATE VIEW SELECT_US.VW_BI_Cotizacion_Promedio_Temporada AS
SELECT 
    t.anio,
    temp.descripcion AS temporada,
    CAST(SUM(fp.importe_total_propuesta) / NULLIF(SUM(fp.cant_propuestas), 0) AS DECIMAL(18,2)) AS cotizacion_promedio
FROM SELECT_US.BI_Fact_Propuesta fp
JOIN SELECT_US.BI_Tiempo_Dim t ON fp.id_tiempo_inicio_viaje = t.id_tiempo
JOIN SELECT_US.BI_Temporada_Dim temp ON fp.id_temporada_dim = temp.id_temporada
GROUP BY t.anio, temp.descripcion;
GO

-- 7. Tiempo promedio de respuesta: Segmentado por rango etario del agente y mes. Referencia: fecha de solicitud.
CREATE VIEW SELECT_US.VW_BI_Tiempo_Promedio_Respuesta AS
SELECT 
    t.anio,
    t.mes,
    a.descripcion AS rango_etario_agente,
    CAST(SUM(fp.dias_respuesta_agente) / NULLIF(SUM(fp.cant_propuestas), 0) AS DECIMAL(10,2)) AS promedio_dias_respuesta
FROM SELECT_US.BI_Fact_Propuesta fp
JOIN SELECT_US.BI_Tiempo_Dim t ON fp.id_tiempo_propuesta = t.id_tiempo 
JOIN SELECT_US.BI_Agente_Rango_Etario_Dim a ON fp.id_agente_rango_etario_dim = a.id_rango_etario
GROUP BY t.anio, t.mes, a.descripcion;
GO

-- 8. Desvío de presupuesto: Desvío promedio entre presupuesto estimado y propuesta generada.
CREATE VIEW SELECT_US.VW_BI_Desvio_Promedio_Presupuesto AS
SELECT 
    CAST(SUM(fp.desvio_presupuesto) / NULLIF(SUM(fp.cant_propuestas), 0) AS DECIMAL(18,2)) AS desvio_promedio
FROM SELECT_US.BI_Fact_Propuesta fp
WHERE fp.desvio_presupuesto IS NOT NULL
GO

-- 9. Ranking de aspectos mejor y peor valorados: Promedio de puntaje por aspecto en cada cuatrimestre
CREATE VIEW SELECT_US.VW_BI_Ranking_Aspectos_Valorados AS
SELECT 
    t.anio,
    t.cuatrimestre,
    a.descripcion AS aspecto,
    CAST(SUM(fe.puntaje) / CAST(NULLIF(SUM(fe.cant_encuestas), 0) AS DECIMAL) AS DECIMAL(10,2)) AS puntaje_promedio
FROM SELECT_US.BI_Fact_Encuesta fe
JOIN SELECT_US.BI_Tiempo_Dim t ON fe.id_tiempo = t.id_tiempo
JOIN SELECT_US.BI_Aspecto_Dim a ON fe.id_aspecto_dim = a.id_aspecto_dim
GROUP BY t.anio, t.cuatrimestre, a.descripcion;
GO

-- 10. Satisfacción promedio por agente: Puntaje obtenido, segmentado por rango etario del agente y mes
CREATE VIEW SELECT_US.VW_BI_Satisfaccion_Promedio_Agente AS
SELECT 
    t.anio,
    t.mes,
    a.descripcion AS rango_etario_agente,
    CAST(SUM(fe.puntaje) / CAST(NULLIF(SUM(fe.cant_encuestas), 0) AS DECIMAL) AS DECIMAL(10,2)) AS puntaje_promedio_satisfaccion
FROM SELECT_US.BI_Fact_Encuesta fe
JOIN SELECT_US.BI_Tiempo_Dim t ON fe.id_tiempo = t.id_tiempo
JOIN SELECT_US.BI_Agente_Rango_Etario_Dim a ON fe.id_agente_rango_etario_dim = a.id_rango_etario
GROUP BY t.anio, t.mes, a.descripcion;
GO