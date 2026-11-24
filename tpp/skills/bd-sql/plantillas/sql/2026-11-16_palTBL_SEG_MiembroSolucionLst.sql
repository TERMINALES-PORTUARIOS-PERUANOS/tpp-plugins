/* =====================================================================================
   BD_GEVERANDES - Nuevo SP palTBL_SEG_MiembroSolucionLst
   Fecha: 2026-11-16

   Para que sirve:
     En UNA sola llamada, las soluciones (de un tipo, p. ej. 7 = aplicaciones IA) a las que un
     miembro tiene acceso. Los menus de cada solucion los carga despues la propia aplicacion al
     abrirla (tpp-app-core inicio/listarmenu con su cpnID_Solucion).

   Regla (la misma que da palTBL_SEG_MiembroMenuLst, verificada con datos el 2026-11-16):
     - El miembro cuenta junto con sus grupos activos (TBL_SEG_GrupoMiembro; un grupo es tambien
       un TBL_SEG_Miembro: cpnID_Grupo = cpnID_Miembro del grupo).
     - Si el miembro o alguno de sus grupos tiene cpnAdministracion = 1 (p. ej. GRP_TPP_Administradores):
       TODAS las soluciones del tipo.
     - Si no: las soluciones con al menos un menu asignado al miembro o a sus grupos
       (TBL_SEG_MiembroSolucionMenu -> TBL_SEG_SolucionMenuFormulario activo), sin vencer.
     - Miembro inhabilitado (cpnInhabilitado = 1): ninguna.

   Lo usa:
     tpp-ms-sop-gestion_seguridad  GET solucion/v1/listar/miembro/{cpcMiembro}/tipo/{cpnID_SolucionTipo}
     (tpp-web-aplicaciones, pantalla "Mis aplicaciones").

   ORDEN DE DESPLIEGUE:
     1) Este script.
     2) Recien despues, el microservicio (si va antes, el endpoint responde 500
        "Could not find stored procedure").
   ===================================================================================== */

USE BD_GEVERANDES;
GO

CREATE OR ALTER PROCEDURE [dbo].[palTBL_SEG_MiembroSolucionLst]
(
    @cpcMiembro          varchar(50),
    @cpnID_SolucionTipo  TDDU_ID = NULL
)
AS
BEGIN
    SET NOCOUNT ON
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

    /* El miembro y sus grupos activos */
    DECLARE @Miembros TABLE (cpnID_Miembro int PRIMARY KEY, cpnAdministracion int NULL)

    INSERT INTO @Miembros (cpnID_Miembro, cpnAdministracion)
    SELECT TBL_SEG_Miembro.cpnID_Miembro, TBL_SEG_Miembro.cpnAdministracion
    FROM TBL_SEG_Miembro
    WHERE TBL_SEG_Miembro.cpcMiembro = @cpcMiembro
      AND ISNULL(TBL_SEG_Miembro.cpnInhabilitado, 0) = 0

    INSERT INTO @Miembros (cpnID_Miembro, cpnAdministracion)
    SELECT DISTINCT Grupo.cpnID_Miembro, Grupo.cpnAdministracion
    FROM @Miembros AS Usuario
        INNER JOIN TBL_SEG_GrupoMiembro ON TBL_SEG_GrupoMiembro.cpnID_Miembro = Usuario.cpnID_Miembro
                                       AND TBL_SEG_GrupoMiembro.cpnID_EstadoRegistro = 1
        INNER JOIN TBL_SEG_Miembro AS Grupo ON Grupo.cpnID_Miembro = TBL_SEG_GrupoMiembro.cpnID_Grupo
    WHERE NOT EXISTS (SELECT 1 FROM @Miembros AS Ya WHERE Ya.cpnID_Miembro = Grupo.cpnID_Miembro)

    DECLARE @EsAdministrador bit =
        CASE WHEN EXISTS (SELECT 1 FROM @Miembros WHERE cpnAdministracion = 1) THEN 1 ELSE 0 END

    /* Mismas columnas que palTBL_SEG_SolucionGrd (el microservicio usa el mismo mapeo). */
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
    WHERE
            (@cpnID_SolucionTipo IS NULL OR TBL_SEG_Solucion.cpnID_SolucionTipo = @cpnID_SolucionTipo)
        AND EXISTS (SELECT 1 FROM @Miembros)
        AND (
                @EsAdministrador = 1
             OR EXISTS (
                    SELECT 1
                    FROM TBL_SEG_MiembroSolucionMenu
                        INNER JOIN @Miembros AS Miembro ON Miembro.cpnID_Miembro = TBL_SEG_MiembroSolucionMenu.cpnID_Miembro
                        INNER JOIN TBL_SEG_SolucionMenuFormulario
                                ON TBL_SEG_SolucionMenuFormulario.cpnID_SolucionMenuFormulario = TBL_SEG_MiembroSolucionMenu.cpnID_SolucionMenu
                               AND TBL_SEG_SolucionMenuFormulario.cpnID_EstadoRegistro = 1
                    WHERE TBL_SEG_SolucionMenuFormulario.cpnID_Solucion = TBL_SEG_Solucion.cpnID_Solucion
                      AND (TBL_SEG_MiembroSolucionMenu.cpdFechaVencimiento IS NULL
                           OR TBL_SEG_MiembroSolucionMenu.cpdFechaVencimiento >= GETDATE())
                )
            )
    ORDER BY
        TBL_SEG_Solucion.cpcSolucion
END
GO

/* Verificacion ------------------------------------------------------------------------- */
-- czarate (administrador por GRP_TPP_Administradores): todas las de tipo 7, p. ej. 18 Contrato IA.
EXEC palTBL_SEG_MiembroSolucionLst @cpcMiembro = 'czarate', @cpnID_SolucionTipo = 7;
-- rgarcia (sin administracion, menus solo en la 11): ninguna de tipo 7.
EXEC palTBL_SEG_MiembroSolucionLst @cpcMiembro = 'rgarcia', @cpnID_SolucionTipo = 7;
GO
