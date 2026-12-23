USE BD_GEVERANDES
GO

-- ********************************************
-- Autor / Creacion    : Generador - 11/09/2014
-- Descripcion         : Obtiene uno o mas registros de TBL_SEG_Solucion para ser mostrados en un control grilla.
--                       Lo usa tpp-ms-sop-gestion_seguridad: solucion/v1/listar y listar/tipo/{id}.
--                       (Grd es nomenclatura antigua: un listado nuevo se llama Lst. Se mantiene el nombre
--                       porque el microservicio ya lo llama.)
-- Modificacion        : 15/11/2026 - Nueva columna cpcUrlSolucion en el SELECT.
--                       Ejemplo del estandar DBA (25/11 y 01/12/2026): SQL dinamico con sp_executesql e
--                       IF @p IS NOT NULL (antes (@p IS NULL OR col = @p)), tipos nativos (antes TDDU_*),
--                       ON en la misma linea del JOIN con la tabla unida primero.
--                       23/12/2026 - Revision DBA: LIKE sin concatenar % en el SP (el backend envia '%valor%'
--                       o NULL); parametros LIKE con 2 caracteres mas que la columna.
-- Orden despliegue    : 1) 20261115_001_alter_TBL_SEG_Solucion_add_cpcUrlSolucion.sql, 2) este SP,
--                       3) el microservicio.
-- Rollback            : DROP PROCEDURE palTBL_SEG_SolucionGrd;
-- ********************************************

CREATE PROCEDURE palTBL_SEG_SolucionGrd
(
    @cpnID_Solucion         INT          = NULL,
    @cpnID_SolucionTipo     INT          = NULL,
    @cpcSolucion            VARCHAR(122) = NULL,  -- LIKE: columna + 2 para los %
    @cpcDescripcionSolucion VARCHAR(302) = NULL,
    @cpcVersion             VARCHAR(17)  = NULL,
    @cpnID_EstadoRegistro   SMALLINT     = NULL,
    @cpcSolucionTipo        VARCHAR(37)  = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    DECLARE @SQL   NVARCHAR(MAX);
    DECLARE @WHERE NVARCHAR(1000) = '';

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
        /*Agregar aqui los JOINS ADICIONALES*/
    WHERE 1 = 1';

    IF @cpnID_Solucion IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpnID_Solucion = @cpnID_Solucion';

    IF @cpnID_SolucionTipo IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpnID_SolucionTipo = @cpnID_SolucionTipo';

    IF @cpcSolucion IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpcSolucion LIKE @cpcSolucion';

    IF @cpcDescripcionSolucion IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpcDescripcionSolucion LIKE @cpcDescripcionSolucion';

    IF @cpcVersion IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpcVersion LIKE @cpcVersion';

    /*Agregar aqui mas criterios de busqueda*/
    IF @cpcSolucionTipo IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_SolucionTipo.cpcSolucionTipo LIKE @cpcSolucionTipo';

    IF @cpnID_EstadoRegistro IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_SEG_Solucion.cpnID_EstadoRegistro = @cpnID_EstadoRegistro';

    SET @SQL = @SQL + @WHERE + N';';

    EXEC sp_executesql
        @SQL,
        N'@cpnID_Solucion INT, @cpnID_SolucionTipo INT, @cpcSolucion VARCHAR(122), @cpcDescripcionSolucion VARCHAR(302),
          @cpcVersion VARCHAR(17), @cpnID_EstadoRegistro SMALLINT, @cpcSolucionTipo VARCHAR(37)',
        @cpnID_Solucion         = @cpnID_Solucion,
        @cpnID_SolucionTipo     = @cpnID_SolucionTipo,
        @cpcSolucion            = @cpcSolucion,
        @cpcDescripcionSolucion = @cpcDescripcionSolucion,
        @cpcVersion             = @cpcVersion,
        @cpnID_EstadoRegistro   = @cpnID_EstadoRegistro,
        @cpcSolucionTipo        = @cpcSolucionTipo;
END
GO

/* Verificacion ------------------------------------------------------------------------------ */
-- EXEC palTBL_SEG_SolucionGrd @cpnID_SolucionTipo = 7;
