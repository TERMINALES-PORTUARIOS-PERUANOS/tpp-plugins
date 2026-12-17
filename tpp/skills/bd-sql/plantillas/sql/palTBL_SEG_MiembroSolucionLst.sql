USE BD_GEVERANDES
GO

-- ********************************************
-- Descripcion : En UNA sola llamada, las soluciones (de un tipo, p. ej. 7 = aplicaciones IA) a las que un
--               miembro tiene acceso. Los menus de cada solucion los carga despues la propia aplicacion al
--               abrirla (tpp-app-core inicio/listarmenu con su cpnID_Solucion).
--
--               Regla (la misma que da palTBL_SEG_MiembroMenuLst, verificada con datos el 16/11/2026):
--                 - El miembro cuenta junto con sus grupos activos (TBL_SEG_GrupoMiembro; un grupo es tambien
--                   un TBL_SEG_Miembro: cpnID_Grupo = cpnID_Miembro del grupo).
--                 - Si el miembro o alguno de sus grupos tiene cpnAdministracion = 1 (p. ej. GRP_TPP_Administradores):
--                   TODAS las soluciones del tipo.
--                 - Si no: las soluciones con al menos un menu asignado al miembro o a sus grupos
--                   (TBL_SEG_MiembroSolucionMenu -> TBL_SEG_SolucionMenuFormulario activo), sin vencer.
--                 - Miembro inhabilitado (cpnInhabilitado = 1): ninguna.
--               Mismas columnas que palTBL_SEG_SolucionGrd (el microservicio usa el mismo mapeo).
--
--               Lo usa: tpp-ms-sop-gestion_seguridad GET solucion/v1/listar/miembro/{cpcMiembro}/tipo/{cpnID_SolucionTipo}
--               (tpp-web-aplicaciones, pantalla "Mis aplicaciones").
--               Orden de despliegue: 1) este script, 2) el microservicio (si va antes, el endpoint responde 500
--               "Could not find stored procedure"). Permiso de ejecucion: lo da el DBA.
-- Modificacion: Ejemplo del estandar DBA (25/11 y 01/12/2026): Lst dinamico con sp_executesql; tabla temporal
--               #TBL_ (una variable tabla no es visible dentro de sp_executesql) con alias TBL_; sin ISNULL en
--               WHERE; ON en la misma linea del JOIN; alias TBL_ en la tabla unida dos veces; tipos nativos.
-- Rollback    : DROP PROCEDURE palTBL_SEG_MiembroSolucionLst;
-- ********************************************

CREATE PROCEDURE palTBL_SEG_MiembroSolucionLst
(
    @cpcMiembro         VARCHAR(150),
    @cpnID_SolucionTipo INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    DECLARE @SQL             NVARCHAR(MAX);
    DECLARE @WHERE           NVARCHAR(1000) = '';
    DECLARE @EsAdministrador BIT;

    /* El miembro y sus grupos activos */
    CREATE TABLE #TBL_SEG_MiembroAcceso
    (
        cpnID_Miembro     BIGINT PRIMARY KEY,
        cpnAdministracion BIT    NOT NULL
    );

    INSERT INTO #TBL_SEG_MiembroAcceso (cpnID_Miembro, cpnAdministracion)
    SELECT
        TBL_SEG_Miembro.cpnID_Miembro,
        TBL_SEG_Miembro.cpnAdministracion
    FROM TBL_SEG_Miembro
    WHERE TBL_SEG_Miembro.cpcMiembro = @cpcMiembro
      AND TBL_SEG_Miembro.cpnInhabilitado = 0;

    INSERT INTO #TBL_SEG_MiembroAcceso (cpnID_Miembro, cpnAdministracion)
    SELECT DISTINCT
        TBL_SEG_MiembroGrupo.cpnID_Miembro,
        TBL_SEG_MiembroGrupo.cpnAdministracion
    FROM #TBL_SEG_MiembroAcceso TBL_SEG_MiembroAcceso
        INNER JOIN TBL_SEG_GrupoMiembro ON TBL_SEG_GrupoMiembro.cpnID_Miembro = TBL_SEG_MiembroAcceso.cpnID_Miembro AND TBL_SEG_GrupoMiembro.cpnID_EstadoRegistro = 1
        INNER JOIN TBL_SEG_Miembro TBL_SEG_MiembroGrupo ON TBL_SEG_MiembroGrupo.cpnID_Miembro = TBL_SEG_GrupoMiembro.cpnID_Grupo
    WHERE NOT EXISTS (
            SELECT 1
            FROM #TBL_SEG_MiembroAcceso TBL_SEG_MiembroAccesoExistente
            WHERE TBL_SEG_MiembroAccesoExistente.cpnID_Miembro = TBL_SEG_MiembroGrupo.cpnID_Miembro
        );

    -- Miembro inexistente o inhabilitado: ninguna solucion (mismas columnas, cero filas).
    IF NOT EXISTS (SELECT 1 FROM #TBL_SEG_MiembroAcceso)
        SET @WHERE = N' AND 1 = 0';

    SET @EsAdministrador =
        CASE WHEN EXISTS (SELECT 1 FROM #TBL_SEG_MiembroAcceso TBL_SEG_MiembroAcceso WHERE TBL_SEG_MiembroAcceso.cpnAdministracion = 1)
             THEN 1 ELSE 0 END;

    SET @SQL = N'
    SELECT
        TBL_SEG_Solucion.cpnID_Solucion,
        TBL_SEG_Solucion.cpnID_SolucionTipo,
        TBL_SEG_SolucionTipo.cpcSolucionTipo,
        TBL_SEG_Solucion.cpcSolucion,
        TBL_SEG_Solucion.cpcDescripcionSolucion,
        TBL_SEG_Solucion.cpcVersion,
        TBL_SEG_Solucion.cpnID_EstadoRegistro,
        TBL_SEG_Solucion.cpcUrlSolucion
    FROM TBL_SEG_Solucion
        INNER JOIN TBL_SEG_SolucionTipo ON TBL_SEG_SolucionTipo.cpnID_SolucionTipo = TBL_SEG_Solucion.cpnID_SolucionTipo
    WHERE 1 = 1';

    IF @cpnID_SolucionTipo IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpnID_SolucionTipo = @cpnID_SolucionTipo';

    -- Administrador: todas las del tipo. Si no, solo las que tienen algun menu asignado y vigente.
    IF @EsAdministrador = 0
        SET @WHERE = @WHERE + N'
        AND EXISTS (
                SELECT 1
                FROM TBL_SEG_MiembroSolucionMenu
                    INNER JOIN #TBL_SEG_MiembroAcceso TBL_SEG_MiembroAcceso ON TBL_SEG_MiembroAcceso.cpnID_Miembro = TBL_SEG_MiembroSolucionMenu.cpnID_Miembro
                    INNER JOIN TBL_SEG_SolucionMenuFormulario ON TBL_SEG_SolucionMenuFormulario.cpnID_SolucionMenuFormulario = TBL_SEG_MiembroSolucionMenu.cpnID_SolucionMenu AND TBL_SEG_SolucionMenuFormulario.cpnID_EstadoRegistro = 1
                WHERE TBL_SEG_SolucionMenuFormulario.cpnID_Solucion = TBL_SEG_Solucion.cpnID_Solucion
                  AND (TBL_SEG_MiembroSolucionMenu.cpdFechaVencimiento IS NULL
                       OR TBL_SEG_MiembroSolucionMenu.cpdFechaVencimiento >= GETDATE())
            )';

    SET @SQL = @SQL + @WHERE + N'
    ORDER BY TBL_SEG_Solucion.cpcSolucion;';

    EXEC sp_executesql
        @SQL,
        N'@cpnID_SolucionTipo INT',
        @cpnID_SolucionTipo = @cpnID_SolucionTipo;

    DROP TABLE #TBL_SEG_MiembroAcceso;
END
GO

/* Verificacion ------------------------------------------------------------------------------ */
-- Usuario administrador (por GRP_TPP_Administradores): todas las de tipo 7, p. ej. 18 Contrato IA.
-- EXEC palTBL_SEG_MiembroSolucionLst @cpcMiembro = '<usuario administrador>', @cpnID_SolucionTipo = 7;
-- Usuario sin administracion, con menus solo en la solucion 11: ninguna de tipo 7.
-- EXEC palTBL_SEG_MiembroSolucionLst @cpcMiembro = '<usuario normal>', @cpnID_SolucionTipo = 7;
