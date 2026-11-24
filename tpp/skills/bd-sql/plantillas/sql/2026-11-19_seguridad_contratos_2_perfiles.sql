/* =====================================================================================================================
   SEGURIDAD TPP · SCRIPT 2 DE 2 · PERFILES (GRUPOS) DE UNA APLICACIÓN DE MyTPP
   Aplicación  : Contrato IA
   Qué hace    : por cada PERFIL hace los dos INSERT del formato de Seguridad TI: TBL_SEG_Miembro y, con el mismo id,
                 TBL_SEG_Grupo. Los menús de cada perfil se asignan después en el módulo de seguridad.
   Descripción : cpcDescripcionGrupo = el mismo código del perfil. El login de MyTPP envía a las aplicaciones la
                 DESCRIPCIÓN del grupo (cpcPerfiles), y la aplicación reconoce el perfil por su código. Si un perfil ya
                 existe con otra descripción, se corrige.
   Nombres     : GRP_TPP_<APP>_<ROL> en mayúsculas y sin tildes (los mismos que lee el back de la aplicación).
                 cpnAdministracion siempre 0: con 1 el grupo vería TODAS las soluciones.
   Idempotente : si el perfil ya existe no se vuelve a crear (solo se corrige su descripción si no es el código).
   Simulación  : @cpnSimular = 1 (por defecto) hace todo, muestra el resultado y lo DESHACE. Para guardar: @cpnSimular = 0.
   Orden       : 1) script 1 (menús)  2) este script  3) en el módulo de seguridad: menús de cada perfil y perfiles de cada
                 usuario.
   Archivo     : UTF-8 sin BOM. Ábralo en SSMS o copie y pegue el texto; si las tildes se ven mal, Archivo > Abrir con
                 "Editor de SQL con codificación" > Unicode (UTF-8).
   ===================================================================================================================== */
USE BD_GEVERANDES
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE
	 @cpnSimular			BIT				=	1		-- 1 = solo mostrar (deshace todo) · 0 = guardar
	,@cpcUsuarioCreador		VARCHAR(50)		=	LEFT(SUSER_SNAME(), 50);

/* ===== DATOS: PERFILES (uno por rol de la aplicación + el administrador) ============================================ */
DECLARE @Perfiles TABLE (
	 cpnFila				INT				IDENTITY(1, 1)	PRIMARY KEY
	,cpcGrupo				VARCHAR(100)	NOT NULL	UNIQUE		-- código = descripción del grupo
);
INSERT INTO @Perfiles (cpcGrupo) VALUES
	 ('GRP_TPP_CONTRATOS_ADMINISTRADOR')
	,('GRP_TPP_CONTRATOS_JEFE_LEGAL')
	,('GRP_TPP_CONTRATOS_ABOGADO')
	,('GRP_TPP_CONTRATOS_SOLICITANTE')
	,('GRP_TPP_CONTRATOS_VALIDADOR')
	,('GRP_TPP_CONTRATOS_APROBADOR')
	,('GRP_TPP_CONTRATOS_FIRMANTE')
	,('GRP_TPP_CONTRATOS_RESPONSABLE')
	,('GRP_TPP_CONTRATOS_AUDITOR');
/* ===== FIN DE DATOS ================================================================================================= */

/* ---- Validaciones (antes de escribir nada) ---- */
IF EXISTS (SELECT 1 FROM @Perfiles WHERE cpcGrupo NOT LIKE 'GRP[_]TPP[_]%' OR cpcGrupo LIKE '% %'
		OR cpcGrupo COLLATE Latin1_General_CS_AS <> UPPER(cpcGrupo) COLLATE Latin1_General_CS_AS)
	THROW 50011, 'Los perfiles deben llamarse GRP_TPP_<APP>_<ROL>, en mayúsculas y sin espacios.', 1;

DECLARE @Resultado TABLE (cpnOrden INT IDENTITY(1, 1), cpcGrupo VARCHAR(100), cpnID_Grupo INT, cpcEstado VARCHAR(30));
DECLARE
	 @n INT = 0, @total INT = (SELECT COUNT(*) FROM @Perfiles)
	,@cpcGrupo VARCHAR(100), @cpnID_Miembro INT, @cpcError VARCHAR(400);

BEGIN TRY
	BEGIN TRANSACTION;

	WHILE @n < @total
	BEGIN
		SET @n += 1;
		SELECT @cpcGrupo = cpcGrupo FROM @Perfiles WHERE cpnFila = @n;
		SET @cpnID_Miembro = NULL;
		SELECT @cpnID_Miembro = TBL_SEG_Miembro.cpnID_Miembro FROM dbo.TBL_SEG_Miembro WHERE TBL_SEG_Miembro.cpcMiembro = @cpcGrupo;

		IF @cpnID_Miembro IS NOT NULL
		BEGIN
			IF NOT EXISTS (SELECT 1 FROM dbo.TBL_SEG_Grupo WHERE TBL_SEG_Grupo.cpnID_Grupo = @cpnID_Miembro)
			BEGIN
				SET @cpcError = CONCAT('"', @cpcGrupo, '" ya existe como miembro pero no es un grupo. Revíselo en el módulo de seguridad.');
				THROW 50015, @cpcError, 1;
			END
			IF EXISTS (SELECT 1 FROM dbo.TBL_SEG_Grupo WHERE TBL_SEG_Grupo.cpnID_Grupo = @cpnID_Miembro
					AND TBL_SEG_Grupo.cpcDescripcionGrupo COLLATE Latin1_General_CS_AS <> @cpcGrupo COLLATE Latin1_General_CS_AS)
			BEGIN
				UPDATE dbo.TBL_SEG_Grupo SET cpcDescripcionGrupo = @cpcGrupo WHERE TBL_SEG_Grupo.cpnID_Grupo = @cpnID_Miembro;
				INSERT INTO @Resultado (cpcGrupo, cpnID_Grupo, cpcEstado) VALUES (@cpcGrupo, @cpnID_Miembro, 'descripción corregida');
			END
			ELSE
				INSERT INTO @Resultado (cpcGrupo, cpnID_Grupo, cpcEstado) VALUES (@cpcGrupo, @cpnID_Miembro, 'ya existía');
			CONTINUE;
		END

		/* 1) TBL_SEG_Miembro */
		INSERT INTO dbo.TBL_SEG_Miembro (cpcMiembro, cpnNoEliminar, cpnNoModificable, cpnAdministracion, cpnInhabilitado, cpcUsuarioCreador)
		VALUES (
			 @cpcGrupo
			,0
			,0
			,0				-- cpnAdministracion: nunca 1 (daría acceso a todas las soluciones)
			,0
			,@cpcUsuarioCreador);
		SET @cpnID_Miembro = SCOPE_IDENTITY();

		/* 2) TBL_SEG_Grupo: mismo id que el miembro (TBL_SEG_Grupo no genera id propio) y descripción = código */
		INSERT INTO dbo.TBL_SEG_Grupo (cpnID_Grupo, cpcDescripcionGrupo)
		VALUES (@cpnID_Miembro, @cpcGrupo);

		INSERT INTO @Resultado (cpcGrupo, cpnID_Grupo, cpcEstado) VALUES (@cpcGrupo, @cpnID_Miembro, 'creado');
	END

	SELECT cpcGrupo, cpnID_Grupo, cpcEstado FROM @Resultado ORDER BY cpnOrden;

	IF @cpnSimular = 1
	BEGIN
		ROLLBACK TRANSACTION;
		PRINT 'SIMULACIÓN: no se guardó nada. Revise el resultado y ejecute de nuevo con @cpnSimular = 0.';
	END
	ELSE
	BEGIN
		COMMIT TRANSACTION;
		PRINT 'Perfiles guardados. En el módulo de seguridad asigne a cada perfil sus menús y los perfiles a los usuarios.';
	END
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
	PRINT CONCAT('ERROR en el perfil "', @cpcGrupo, '". No se guardó nada.');
	THROW;
END CATCH
GO

/* ---- Verificación (solo lectura) ----
SELECT TBL_SEG_Miembro.cpnID_Miembro, TBL_SEG_Miembro.cpcMiembro, TBL_SEG_Miembro.cpnAdministracion, TBL_SEG_Grupo.cpcDescripcionGrupo
FROM dbo.TBL_SEG_Miembro
	INNER JOIN dbo.TBL_SEG_Grupo ON TBL_SEG_Grupo.cpnID_Grupo = TBL_SEG_Miembro.cpnID_Miembro
WHERE TBL_SEG_Miembro.cpcMiembro LIKE 'GRP[_]TPP[_]CONTRATOS[_]%'
ORDER BY TBL_SEG_Miembro.cpnID_Miembro;
*/
