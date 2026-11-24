/* =====================================================================================================================
   SEGURIDAD TPP · SCRIPT 1 DE 2 · MENÚS DE UNA APLICACIÓN DE MyTPP
   Aplicación  : Contrato IA (cpnID_Solucion = 18, tipo 7)
   Qué hace    : (opcional) crea la solución. Por cada MENÚ PADRE crea el padre y en seguida sus MENÚS HIJOS, cada uno con
                 su Interface (ruta), Formulario, MenuFormulario y SolucionMenuFormulario, tomando los ids que se generan.
   Ruta        : cpcProgramaFuente de la Interface = ruta del router de Angular, sin barra inicial ("contrato/bandeja").
                 La aplicación reconoce el menú solo por la ruta. Padre cpnNivelMenu = 1, hijo = 2.
   Idempotente : si la ruta ya está en la solución no se vuelve a crear; si el padre ya existe en la solución, se reutiliza.
   Simulación  : @cpnSimular = 1 (por defecto) hace todo, muestra el resultado y lo DESHACE. Para guardar: @cpnSimular = 0.
   Orden       : 1) este script  2) script 2 (perfiles y sus menús)  3) asignar los perfiles a los usuarios.
   Archivo     : UTF-8 sin BOM. Ábralo en SSMS o copie y pegue el texto; si las tildes se ven mal, Archivo > Abrir con
                 "Editor de SQL con codificación" > Unicode (UTF-8).
   Si falla con "Invalid column name": revisar las columnas con SELECT TOP 0 * FROM dbo.<tabla> (no se guarda nada).
   ===================================================================================================================== */
USE BD_GEVERANDES
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE
	 @cpnSimular				BIT				=	1		-- 1 = solo mostrar (deshace todo) · 0 = guardar
	,@cpnID_Solucion			INT				=	18		-- id de la solución; NULL = crearla con los datos de abajo
	,@cpnID_SolucionTipo		INT				=	7		-- aplicaciones de IA: siempre 7
	,@cpcSolucion				VARCHAR(100)	=	'Contrato IA'
	,@cpcDescripcionSolucion	VARCHAR(500)	=	'Gestión del ciclo de vida de contratos: solicitud, elaboración, negociación, validación, aprobación, firma, ejecución y cierre.'
	,@cpcVersion				VARCHAR(20)		=	'1.0'
	,@cpcUrlSolucion			VARCHAR(200)	=	'https://gestioncontratos.tpp.com.pe/'	-- formato https://<aplicacion>.tpp.com.pe/
	,@cpnTipoFormulario			INT				=	7;		-- tipo del formulario: el de la solución (TPP Identity envía 7)

/* ===== DATOS: un renglón por MENÚ HIJO, agrupados por su MENÚ PADRE ==================================================
   cpnOrdenPadre / cpcMenuPadre / cpcIconoPadre se repiten en los hijos del mismo padre (deben coincidir).
   cpnOrdenMenu es correlativo dentro de cada padre. cpcRuta = ruta de Angular, en minúsculas y sin barra inicial. */
DECLARE @Menus TABLE (
	 cpnFila			INT				IDENTITY(1, 1)	PRIMARY KEY
	,cpnOrdenPadre		INT				NOT NULL
	,cpcMenuPadre		VARCHAR(100)	NOT NULL
	,cpcIconoPadre		VARCHAR(100)	NOT NULL
	,cpnOrdenMenu		INT				NOT NULL
	,cpcMenu			VARCHAR(100)	NOT NULL
	,cpcMenuIcono		VARCHAR(100)	NOT NULL
	,cpcRuta			VARCHAR(100)	NOT NULL
);
INSERT INTO @Menus (cpnOrdenPadre, cpcMenuPadre, cpcIconoPadre, cpnOrdenMenu, cpcMenu, cpcMenuIcono, cpcRuta) VALUES
	 (1, 'Gestión de Contratos',	'contratos',		1, 'Mi bandeja',			'bandeja',		'contrato/bandeja')
	,(1, 'Gestión de Contratos',	'contratos',		2, 'Contratos',				'contratos',	'contrato/contratos')
	,(1, 'Gestión de Contratos',	'contratos',		3, 'Nueva solicitud',		'nuevo',		'contrato/contratos/nuevo')
	,(1, 'Gestión de Contratos',	'contratos',		4, 'Flujo contractual',		'operaciones',	'contrato/flujo')
	,(2, 'Seguimiento',				'seguimiento',		1, 'Obligaciones',			'obligaciones',	'contrato/obligaciones')
	,(2, 'Seguimiento',				'seguimiento',		2, 'Vencimientos',			'calendario',	'contrato/vencimientos')
	,(2, 'Seguimiento',				'seguimiento',		3, 'Terceros',				'terceros',		'contrato/terceros')
	,(2, 'Seguimiento',				'seguimiento',		4, 'Riesgos',				'riesgos',		'contrato/riesgos')
	,(2, 'Seguimiento',				'seguimiento',		5, 'Reportes',				'reportes',		'contrato/reportes')
	,(3, 'Administración',			'administracion',	1, 'Auditoría',				'auditoria',	'contrato/auditoria')
	,(3, 'Administración',			'administracion',	2, 'Configuración',			'configuracion','contrato/configuracion');
/* ===== FIN DE DATOS ================================================================================================= */

/* ---- Validaciones (antes de escribir nada) ---- */
IF EXISTS (SELECT 1 FROM @Menus WHERE cpcRuta LIKE '/%' OR cpcRuta LIKE '%/' OR cpcRuta LIKE '% %'
		OR cpcRuta COLLATE Latin1_General_CS_AS <> LOWER(cpcRuta) COLLATE Latin1_General_CS_AS)
	THROW 50001, 'Hay rutas con barra al inicio o al final, espacios o mayúsculas. Use la ruta de Angular, p. ej. contrato/bandeja.', 1;
IF EXISTS (SELECT cpcRuta FROM @Menus GROUP BY cpcRuta HAVING COUNT(*) > 1)
	THROW 50002, 'Hay rutas repetidas en los datos.', 1;
IF EXISTS (SELECT cpcMenuPadre FROM @Menus GROUP BY cpcMenuPadre HAVING COUNT(DISTINCT cpnOrdenPadre) > 1 OR COUNT(DISTINCT cpcIconoPadre) > 1)
	THROW 50003, 'Un mismo menú padre tiene distinto orden o icono en sus hijos.', 1;
IF @cpnID_Solucion IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TBL_SEG_Solucion WHERE TBL_SEG_Solucion.cpnID_Solucion = @cpnID_Solucion)
	THROW 50004, 'No existe la solución indicada en @cpnID_Solucion. Déjela en NULL para crearla.', 1;

DECLARE @Padres TABLE (cpcMenuPadre VARCHAR(100) PRIMARY KEY, cpnID_Menu INT NOT NULL);
DECLARE @Resultado TABLE (
	 cpnOrden INT IDENTITY(1, 1), cpcMenuPadre VARCHAR(100), cpnID_MenuPadre INT, cpcMenu VARCHAR(100), cpcRuta VARCHAR(100)
	,cpnID_Menu INT, cpnID_Interface INT, cpnID_MenuFormulario INT, cpnID_SolucionMenuFormulario INT, cpcEstado VARCHAR(30));
DECLARE
	 @n INT = 0, @total INT = (SELECT COUNT(*) FROM @Menus)
	,@cpnOrdenPadre INT, @cpcMenuPadre VARCHAR(100), @cpcIconoPadre VARCHAR(100)
	,@cpnOrdenMenu INT, @cpcMenu VARCHAR(100), @cpcMenuIcono VARCHAR(100), @cpcRuta VARCHAR(100)
	,@cpnID_MenuPadre INT, @cpnID_Menu INT, @cpnID_Interface INT, @cpnID_MenuFormulario INT, @cpnID_SolucionMenuFormulario INT
	,@cpcEstadoPadre VARCHAR(30);

BEGIN TRY
	BEGIN TRANSACTION;

	/* PASO 0 · Solución (solo si no existe) */
	IF @cpnID_Solucion IS NULL
	BEGIN
		INSERT INTO dbo.TBL_SEG_Solucion VALUES (
			 @cpnID_SolucionTipo
			,@cpcSolucion
			,@cpcDescripcionSolucion
			,@cpcVersion
			,1				-- activo
			,GETDATE()
			,@cpcUrlSolucion);
		SET @cpnID_Solucion = SCOPE_IDENTITY();
		PRINT CONCAT('Solución creada: cpnID_Solucion = ', @cpnID_Solucion, ' (', @cpcSolucion, ')');
	END

	/* PASO 1 y 2 · Cada menú padre y en seguida sus hijos (orden del padre, orden del hijo) */
	WHILE @n < @total
	BEGIN
		SET @n += 1;
		SELECT
			 @cpnOrdenPadre = Ordenados.cpnOrdenPadre, @cpcMenuPadre = Ordenados.cpcMenuPadre, @cpcIconoPadre = Ordenados.cpcIconoPadre
			,@cpnOrdenMenu = Ordenados.cpnOrdenMenu, @cpcMenu = Ordenados.cpcMenu, @cpcMenuIcono = Ordenados.cpcMenuIcono, @cpcRuta = Ordenados.cpcRuta
		FROM (
			SELECT ROW_NUMBER() OVER (ORDER BY cpnOrdenPadre, cpnOrdenMenu, cpnFila) AS cpnNumero, cpnOrdenPadre, cpcMenuPadre,
				cpcIconoPadre, cpnOrdenMenu, cpcMenu, cpcMenuIcono, cpcRuta
			FROM @Menus
		) AS Ordenados
		WHERE Ordenados.cpnNumero = @n;

		/* Menú padre: el creado en esta corrida, el que ya tiene la solución con ese nombre, o uno nuevo */
		SELECT @cpnID_MenuPadre = NULL, @cpcEstadoPadre = 'reutilizado';
		SELECT @cpnID_MenuPadre = cpnID_Menu FROM @Padres WHERE cpcMenuPadre = @cpcMenuPadre;
		IF @cpnID_MenuPadre IS NULL
			SELECT TOP (1) @cpnID_MenuPadre = Padre.cpnID_Menu
			FROM dbo.TBL_SEG_SolucionMenuFormulario
				INNER JOIN dbo.TBL_SEG_MenuFormulario
					ON TBL_SEG_MenuFormulario.cpnID_MenuFormulario = TBL_SEG_SolucionMenuFormulario.cpnID_MenuFormulario
				INNER JOIN dbo.TBL_SEG_Menu AS Hijo
					ON Hijo.cpnID_Menu = TBL_SEG_MenuFormulario.cpnID_Menu
				INNER JOIN dbo.TBL_SEG_Menu AS Padre
					ON Padre.cpnID_Menu = Hijo.cpnID_MenuPadre
			WHERE TBL_SEG_SolucionMenuFormulario.cpnID_Solucion = @cpnID_Solucion
				AND Padre.cpcMenu = @cpcMenuPadre
				AND Padre.cpnNivelMenu = 1;
		IF @cpnID_MenuPadre IS NULL
		BEGIN
			INSERT INTO dbo.TBL_SEG_Menu VALUES (
				 NULL				-- padre: siempre NULL
				,@cpnOrdenPadre		-- 1 el primer padre, 2 el segundo…
				,@cpcMenuPadre
				,@cpcMenuPadre
				,@cpcMenuPadre		-- descripción
				,0					-- separador
				,0					-- mostrar siempre: 0 (1 lo vería todo usuario)
				,1					-- activo
				,GETDATE()
				,1					-- nivel 1: menú padre
				,@cpcIconoPadre);
			SET @cpnID_MenuPadre = SCOPE_IDENTITY();
			SET @cpcEstadoPadre = 'creado';
		END
		IF NOT EXISTS (SELECT 1 FROM @Padres WHERE cpcMenuPadre = @cpcMenuPadre)
		BEGIN
			INSERT INTO @Padres (cpcMenuPadre, cpnID_Menu) VALUES (@cpcMenuPadre, @cpnID_MenuPadre);
			INSERT INTO @Resultado (cpcMenuPadre, cpnID_MenuPadre, cpcEstado) VALUES (@cpcMenuPadre, @cpnID_MenuPadre, 'padre ' + @cpcEstadoPadre);
		END

		/* Menú hijo: si la ruta ya está en la solución, no se repite */
		SET @cpnID_SolucionMenuFormulario = NULL;
		SELECT TOP (1) @cpnID_SolucionMenuFormulario = TBL_SEG_SolucionMenuFormulario.cpnID_SolucionMenuFormulario
		FROM dbo.TBL_SEG_SolucionMenuFormulario
			INNER JOIN dbo.TBL_SEG_MenuFormulario
				ON TBL_SEG_MenuFormulario.cpnID_MenuFormulario = TBL_SEG_SolucionMenuFormulario.cpnID_MenuFormulario
			INNER JOIN dbo.TBL_SEG_Interface
				ON TBL_SEG_Interface.cpnID_Interface = TBL_SEG_MenuFormulario.cpnID_Formulario
		WHERE TBL_SEG_SolucionMenuFormulario.cpnID_Solucion = @cpnID_Solucion
			AND TBL_SEG_SolucionMenuFormulario.cpnID_EstadoRegistro = 1
			AND TBL_SEG_Interface.cpcProgramaFuente = @cpcRuta;
		IF @cpnID_SolucionMenuFormulario IS NOT NULL
		BEGIN
			INSERT INTO @Resultado (cpcMenuPadre, cpnID_MenuPadre, cpcMenu, cpcRuta, cpnID_SolucionMenuFormulario, cpcEstado)
			VALUES (@cpcMenuPadre, @cpnID_MenuPadre, @cpcMenu, @cpcRuta, @cpnID_SolucionMenuFormulario, 'ya existía');
			CONTINUE;
		END

		INSERT INTO dbo.TBL_SEG_Menu VALUES (
			 @cpnID_MenuPadre
			,@cpnOrdenMenu
			,@cpcMenu
			,@cpcMenu
			,@cpcMenu			-- descripción
			,0
			,0
			,1
			,GETDATE()
			,2					-- nivel 2: hijo del padre (3 si cuelga de un hijo, y así)
			,@cpcMenuIcono);
		SET @cpnID_Menu = SCOPE_IDENTITY();

		INSERT INTO dbo.TBL_SEG_Interface VALUES (
			 @cpcMenu
			,@cpcMenu
			,@cpcRuta			-- cpcProgramaFuente: ruta de Angular
			,1
			,GETDATE());
		SET @cpnID_Interface = SCOPE_IDENTITY();

		INSERT INTO dbo.TBL_SEG_Formulario VALUES (
			 @cpnID_Interface	-- el formulario usa el mismo id de su Interface
			,NULL
			,@cpnTipoFormulario
			,@cpcMenu
			,NULL
			,0
			,GETDATE());

		INSERT INTO dbo.TBL_SEG_MenuFormulario VALUES (
			 @cpnID_Menu
			,@cpnID_Interface
			,1
			,GETDATE());
		SET @cpnID_MenuFormulario = SCOPE_IDENTITY();

		INSERT INTO dbo.TBL_SEG_SolucionMenuFormulario VALUES (
			 @cpnID_Solucion
			,@cpnID_MenuFormulario
			,1
			,GETDATE());
		SET @cpnID_SolucionMenuFormulario = SCOPE_IDENTITY();

		INSERT INTO @Resultado (cpcMenuPadre, cpnID_MenuPadre, cpcMenu, cpcRuta, cpnID_Menu, cpnID_Interface, cpnID_MenuFormulario,
			cpnID_SolucionMenuFormulario, cpcEstado)
		VALUES (@cpcMenuPadre, @cpnID_MenuPadre, @cpcMenu, @cpcRuta, @cpnID_Menu, @cpnID_Interface, @cpnID_MenuFormulario,
			@cpnID_SolucionMenuFormulario, 'creado');
	END

	SELECT @cpnID_Solucion AS cpnID_Solucion, cpcMenuPadre, cpnID_MenuPadre, cpcMenu, cpcRuta, cpnID_Menu, cpnID_Interface,
		cpnID_MenuFormulario, cpnID_SolucionMenuFormulario, cpcEstado
	FROM @Resultado
	ORDER BY cpnOrden;

	IF @cpnSimular = 1
	BEGIN
		ROLLBACK TRANSACTION;
		PRINT 'SIMULACIÓN: no se guardó nada. Revise el resultado y ejecute de nuevo con @cpnSimular = 0.';
	END
	ELSE
	BEGIN
		COMMIT TRANSACTION;
		PRINT CONCAT('Menús guardados en la solución ', @cpnID_Solucion, '. Siga con el script 2 (perfiles).');
	END
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
	PRINT CONCAT('ERROR en el menú "', @cpcMenu, '" (', @cpcRuta, '). No se guardó nada.');
	THROW;
END CATCH
GO

/* ---- Verificación (solo lectura) ----
SELECT Padre.cpcMenu AS cpcMenuPadre, Hijo.cpcMenu, Hijo.cpnNivelMenu, TBL_SEG_Interface.cpcProgramaFuente
FROM dbo.TBL_SEG_SolucionMenuFormulario
	INNER JOIN dbo.TBL_SEG_MenuFormulario ON TBL_SEG_MenuFormulario.cpnID_MenuFormulario = TBL_SEG_SolucionMenuFormulario.cpnID_MenuFormulario
	INNER JOIN dbo.TBL_SEG_Menu AS Hijo ON Hijo.cpnID_Menu = TBL_SEG_MenuFormulario.cpnID_Menu
	INNER JOIN dbo.TBL_SEG_Menu AS Padre ON Padre.cpnID_Menu = Hijo.cpnID_MenuPadre
	INNER JOIN dbo.TBL_SEG_Interface ON TBL_SEG_Interface.cpnID_Interface = TBL_SEG_MenuFormulario.cpnID_Formulario
WHERE TBL_SEG_SolucionMenuFormulario.cpnID_Solucion = 18 AND TBL_SEG_SolucionMenuFormulario.cpnID_EstadoRegistro = 1
ORDER BY Padre.cpnOrdenMenu, Hijo.cpnOrdenMenu;
*/
