/* =====================================================================================
   BD_GEVERANDES - Nueva columna cpcUrlSolucion en TBL_SEG_Solucion
   Fecha: 2026-11-15

   ORDEN DE DESPLIEGUE (importante):
     1) Este script (columna + SPs).
     2) Recien despues, el microservicio tpp-ms-sop-gestion_seguridad.
   El microservicio ya envia @cpcUrlSolucion a palTBL_SEG_SolucionAgr y palTBL_SEG_SolucionMod:
   si se despliega antes que los SPs, agregar/modificar solucion fallan con
   "Procedure or function ... has too many arguments specified".

   SPs afectados:
     - palTBL_SEG_SolucionGrd : devolver la columna (listar y listar/tipo/{id}).   -> COMPLETO abajo
     - palTBL_SEG_SolucionObt : devolver la columna (obtener/{id}).                -> PASOS abajo
     - palTBL_SEG_SolucionAgr : nuevo parametro @cpcUrlSolucion e INSERT.          -> PASOS abajo
     - palTBL_SEG_SolucionMod : nuevo parametro @cpcUrlSolucion y UPDATE.          -> PASOS abajo
     - palTBL_SEG_SolucionCbo : devolver la columna (combo).                       -> PASOS abajo
   No cambia: palTBL_SEG_SolucionEli (solo recibe el id).
   ===================================================================================== */

USE BD_GEVERANDES;
GO

/* 1) Columna (idempotente) ---------------------------------------------------------- */
IF COL_LENGTH('dbo.TBL_SEG_Solucion', 'cpcUrlSolucion') IS NULL
BEGIN
    ALTER TABLE dbo.TBL_SEG_Solucion ADD cpcUrlSolucion varchar(500) NULL;
END
GO

/* 2) palTBL_SEG_SolucionGrd: igual al actual + columna cpcUrlSolucion en el SELECT ---- */
ALTER PROCEDURE [dbo].[palTBL_SEG_SolucionGrd]
(
    @cpnID_Solucion          TDDU_ID = NULL,
    @cpnID_SolucionTipo      TDDU_ID = NULL,
    @cpcSolucion             varchar(120) = NULL,
    @cpcDescripcionSolucion  varchar(300) = NULL,
    @cpcVersion              varchar(15) = NULL,
    @cpnID_EstadoRegistro    TDDU_EstadoRegistro = NULL,
    @cpcSolucionTipo         varchar(35) = NULL
)
AS
BEGIN
    SET NOCOUNT ON
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

    SELECT
        TBL_SEG_Solucion.cpnID_Solucion,
        TBL_SEG_Solucion.cpnID_SolucionTipo,
        TBL_SEG_SolucionTipo.cpcSolucionTipo,
        TBL_SEG_Solucion.cpcSolucion,
        TBL_SEG_Solucion.cpcDescripcionSolucion,
        TBL_SEG_Solucion.cpcUrlSolucion,
        TBL_SEG_Solucion.cpcVersion,
        TBL_SEG_Solucion.cpnID_EstadoRegistro
    FROM
        TBL_SEG_Solucion
        INNER JOIN TBL_SEG_SolucionTipo ON TBL_SEG_Solucion.cpnID_SolucionTipo = TBL_SEG_SolucionTipo.cpnID_SolucionTipo
        /*Agregar aqui los JOINS ADICIONALES*/
    WHERE
            (@cpnID_Solucion IS NULL OR TBL_SEG_Solucion.cpnID_Solucion = @cpnID_Solucion)
        AND (@cpnID_SolucionTipo IS NULL OR TBL_SEG_Solucion.cpnID_SolucionTipo = @cpnID_SolucionTipo)
        AND (@cpcSolucion IS NULL OR TBL_SEG_Solucion.cpcSolucion LIKE @cpcSolucion)
        AND (@cpcDescripcionSolucion IS NULL OR TBL_SEG_Solucion.cpcDescripcionSolucion LIKE @cpcDescripcionSolucion)
        AND (@cpcVersion IS NULL OR TBL_SEG_Solucion.cpcVersion LIKE @cpcVersion)
        /*Agregar aqui mas criterios de busqueda*/
        AND (@cpcSolucionTipo IS NULL OR TBL_SEG_SolucionTipo.cpcSolucionTipo LIKE @cpcSolucionTipo)
        AND (@cpnID_EstadoRegistro IS NULL OR TBL_SEG_Solucion.cpnID_EstadoRegistro = @cpnID_EstadoRegistro)
END
GO

/* 3) palTBL_SEG_SolucionObt / Agr / Mod ------------------------------------------------
   No tengo el texto actual de estos SPs (pueden tener auditoria, SCOPE_IDENTITY, etc.),
   asi que no los reescribo completos: aplicar estos cambios sobre su ALTER PROCEDURE actual
   (sp_helptext 'palTBL_SEG_SolucionAgr' o "Modify" en SSMS).

   palTBL_SEG_SolucionObt
     - En el SELECT agregar:      TBL_SEG_Solucion.cpcUrlSolucion,

   palTBL_SEG_SolucionAgr
     - Parametro (con default, para no romper otros llamadores):
           @cpcUrlSolucion varchar(500) = NULL,
     - En el INSERT INTO TBL_SEG_Solucion ( ..., cpcUrlSolucion )
       y en VALUES ( ..., @cpcUrlSolucion )

   palTBL_SEG_SolucionCbo
     - En el SELECT agregar:      TBL_SEG_Solucion.cpcUrlSolucion

   palTBL_SEG_SolucionMod
     - Parametro:
           @cpcUrlSolucion varchar(500) = NULL,
     - En el UPDATE TBL_SEG_Solucion SET ..., cpcUrlSolucion = @cpcUrlSolucion
     - cpcVersion es NOT NULL: el microservicio ahora envia @cpcVersion (la del body o, si no
       llega, la version actual del registro). Si el SP no tiene el parametro, agregarlo:
           @cpcVersion varchar(15) = NULL,
       y en el UPDATE:  cpcVersion = ISNULL(@cpcVersion, cpcVersion)
   ------------------------------------------------------------------------------------- */

/* 4) Verificacion ----------------------------------------------------------------------- */
SELECT name, max_length, is_nullable
FROM sys.columns
WHERE object_id = OBJECT_ID('dbo.TBL_SEG_Solucion') AND name = 'cpcUrlSolucion';

SELECT p.name AS sp, pr.name AS parametro
FROM sys.procedures p
JOIN sys.parameters pr ON pr.object_id = p.object_id
WHERE p.name IN ('palTBL_SEG_SolucionAgr', 'palTBL_SEG_SolucionMod') AND pr.name = '@cpcUrlSolucion';
-- Debe devolver 2 filas (Agr y Mod).

EXEC palTBL_SEG_SolucionGrd @cpnID_SolucionTipo = 742;
GO
