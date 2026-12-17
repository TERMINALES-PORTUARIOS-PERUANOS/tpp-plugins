USE BD_GEVERANDES
GO

-- ********************************************
-- Descripcion : Nueva columna cpcUrlSolucion en TBL_SEG_Solucion (URL de la aplicacion en MyTPP).
--               Migracion incremental: un solo objeto (la tabla). Cada SP afectado va en su propio archivo.
--
--               ORDEN DE DESPLIEGUE (importante):
--                 1) Este script.
--                 2) Los SPs: palTBL_SEG_SolucionGrd.sql (completo) y Obt / Agr / Mod / Cbo (pasos abajo).
--                 3) Recien despues, el microservicio tpp-ms-sop-gestion_seguridad.
--               El microservicio ya envia @cpcUrlSolucion a palTBL_SEG_SolucionAgr y palTBL_SEG_SolucionMod:
--               si se despliega antes que los SPs, agregar/modificar solucion fallan con
--               "Procedure or function ... has too many arguments specified".
--               No cambia: palTBL_SEG_SolucionEli (solo recibe el id).
-- Rollback    : ALTER TABLE TBL_SEG_Solucion DROP CONSTRAINT DF_TBL_SEG_Solucion_UrlSolucion;
--               ALTER TABLE TBL_SEG_Solucion DROP COLUMN cpcUrlSolucion;
-- ********************************************

-- String opcional: NOT NULL con default '' (estandar), tipo nativo.
ALTER TABLE TBL_SEG_Solucion
    ADD cpcUrlSolucion VARCHAR(200) NOT NULL CONSTRAINT DF_TBL_SEG_Solucion_UrlSolucion DEFAULT '';
GO

/* SPs sin el texto actual a mano ---------------------------------------------------------
   No reescribirlos de memoria: leer su definicion con
       SELECT OBJECT_DEFINITION(OBJECT_ID('dbo.palTBL_SEG_SolucionAgr'))
   (no sp_helptext: duplica saltos de linea), aplicar estos cambios sobre ella y guardar cada SP en su
   archivo palTBL_SEG_Solucion<Op>.sql con USE + GO, cabecera con Modificacion y Rollback (DROP) y
   CREATE PROCEDURE. Al tocarlos, reemplazar alias por el nombre completo y quitar [dbo]./corchetes.

   palTBL_SEG_SolucionObt
     - En el SELECT agregar:      TBL_SEG_Solucion.cpcUrlSolucion,

   palTBL_SEG_SolucionAgr
     - Parametro (con default, para no romper otros llamadores):
           @cpcUrlSolucion VARCHAR(200) = '',
     - En el INSERT INTO TBL_SEG_Solucion ( ..., cpcUrlSolucion )
       y en VALUES ( ..., @cpcUrlSolucion )

   palTBL_SEG_SolucionCbo
     - En el SELECT agregar:      TBL_SEG_Solucion.cpcUrlSolucion

   palTBL_SEG_SolucionMod
     - Parametro:
           @cpcUrlSolucion VARCHAR(200) = '',
     - En el UPDATE TBL_SEG_Solucion SET ..., cpcUrlSolucion = @cpcUrlSolucion
       (con cpcUsuarioCambio = @cpcUsuarioCambio y cpdCambio = GETDATE()).
     - cpcVersion es NOT NULL: el microservicio envia @cpcVersion (la del body o, si no llega, la
       version actual del registro). Si el SP no tiene el parametro, agregarlo:
           @cpcVersion VARCHAR(15) = NULL,
       y en el SET (no en el WHERE):  cpcVersion = ISNULL(@cpcVersion, cpcVersion)
   ----------------------------------------------------------------------------------------- */

/* Verificacion ------------------------------------------------------------------------------ */
SELECT
    sys.columns.name,
    sys.columns.max_length,
    sys.columns.is_nullable
FROM sys.columns
WHERE sys.columns.object_id = OBJECT_ID('TBL_SEG_Solucion')
  AND sys.columns.name = 'cpcUrlSolucion';

SELECT
    sys.procedures.name AS cpcProcedimiento,
    sys.parameters.name AS cpcParametro
FROM sys.procedures
    INNER JOIN sys.parameters ON sys.parameters.object_id = sys.procedures.object_id
WHERE sys.procedures.name IN ('palTBL_SEG_SolucionAgr', 'palTBL_SEG_SolucionMod')
  AND sys.parameters.name = '@cpcUrlSolucion';
-- Debe devolver 2 filas (Agr y Mod).
GO
