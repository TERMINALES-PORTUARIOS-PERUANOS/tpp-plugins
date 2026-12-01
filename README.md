# tpp-plugins

Marketplace de plugins de Claude Code para el equipo de desarrollo de TPP. Contiene el plugin **`tpp`**, que unifica las skills de desarrollo front y back, los prompts y las plantillas de código ya probado.

## Instalación (una vez por persona)

```powershell
claude plugin marketplace add TERMINALES-PORTUARIOS-PERUANOS/tpp-plugins
```
```powershell
claude plugin install tpp@tpp-plugins
```

Comprobación: en Claude Code escribe `/tpp:` y deben aparecer los comandos.

**Actualizar** cuando haya cambios en el repo:

```powershell
claude plugin marketplace update tpp-plugins
```
```powershell
claude plugin update tpp@tpp-plugins
```

Luego reinicia Claude Code (o abre una sesión nueva) para que cargue los cambios.

**Sin acceso a GitHub**: descomprime `tpp-plugins.zip` en una carpeta y ejecuta `claude plugin marketplace add <carpeta>` y luego `claude plugin install tpp@tpp-plugins`.

### Estándar global (opcional, recomendado)

`claude-global/CLAUDE.md` contiene las reglas que Claude aplica en todo proyecto: idioma español, Quality Gate de Sonar, Dependency-Check, Trivy y MyTPP. No forma parte del plugin. Cópialo a `%USERPROFILE%\.claude\CLAUDE.md`, o agrega su contenido al tuyo si ya tienes uno.

### Activarlo por repo

En el `.claude/settings.json` de un repo TPP:

```json
{
  "extraKnownMarketplaces": {
    "tpp-plugins": { "source": { "source": "github", "repo": "TERMINALES-PORTUARIOS-PERUANOS/tpp-plugins" } }
  },
  "enabledPlugins": { "tpp@tpp-plugins": true }
}
```

Quien abra ese repo verá la oferta de instalar el plugin.

## Skills

### Flujos (se invocan con un comando)

| Comando | Qué hace | Prompt equivalente |
|---|---|---|
| `/tpp:front-nuevo <app> <prefijo-ruta> <puerto>` | Front Angular nuevo con el estándar vigente: Angular 21, PrimeNG 21, Tailwind 4 y Vitest | `prompts/front-nuevo.md` |
| `/tpp:front-nuevo-ux <ruta-módulo-ux> <ruta new-core> <puerto> [ruta-base]` | Microfrontend del portal a partir de un módulo de `tpp-web-base-ux`, con `tpp-web-persona` como base y estructura plana | `prompts/front-nuevo-ux.md` |
| `/tpp:menu-nuevo-front <ruta new-core> <idMenu> <puerto-local> [ruta-portal]` | Página iframe en `tpp-web-core`, con su ruta, `MenuGuard` y la URL `bts_*` en los 5 environments | `prompts/menu-nuevo-front.md` |
| `/tpp:back-nuevo <nombre-ms>` | Microservicio Java nuevo con el estándar | `prompts/back-nuevo.md` |
| `/tpp:back-nuevo-copia <ruta-ms-origen> <Controller> <método,...> <puerto>` | Microservicio nuevo copiando estructura y solo los endpoints indicados, con sus tests | `prompts/back-nuevo-copia.md` |
| `/tpp:migrar-app <ruta-app-usuario>` | Migración de una aplicación entregada por un área a MyTPP | `prompts/migrar-app.md` |
| `/tpp:pre-commit [archivos o carpeta]` | Revisión antes de commitear con `tpp:sonar`, `tpp:seguridad-dependencias` y `tpp:canalizacion-aws`, con la rama al día con el remoto antes de revisar, y veredicto «listo / no listo» | `prompts/pre-commit.md` |

Los prompts sirven para quien no tenga el plugin. La primera línea de cada uno indica a qué comando equivale.

### Conocimiento (Claude las carga solo cuando el tema aparece)

También se pueden invocar a mano con `/tpp:<nombre>`.

| Skill | Cubre |
|---|---|
| `tpp:front-dev` | Pantallas, servicios, componentes, features, tests y migración en fronts existentes |
| `tpp:back-dev` | Endpoints desde SP, módulos CRUD, tests y convenciones Spring Boot |
| `tpp:sonar` | Quality Gate, reglas que ya fallaron, cobertura y duplicación |
| `tpp:seguridad-dependencias` | Stack vigente, Dependency-Check, overrides, Trivy y secretos |
| `tpp:canalizacion-aws` | buildspec de fronts y backs, y por qué reprueban |
| `tpp:bd-sql` | BD_GEVERANDES, SPs, scripts idempotentes y tablas de seguridad |
| `tpp:integracion-mytpp` | Sesión del portal, menús, perfiles, UI y diagnóstico |
| `tpp:postman` | Colección Postman y ENDPOINTS.md de un microservicio |

## Estructura

```
tpp-plugins/
├── .claude-plugin/marketplace.json
├── claude-global/CLAUDE.md            Estándar global (fuera del plugin)
└── tpp/
    ├── .claude-plugin/plugin.json
    ├── prompts/<skill>.md             Un prompt por skill de flujo
    └── skills/<skill>/
        ├── SKILL.md
        ├── references/                Guías detalladas
        └── plantillas/                Código probado para copiar
```

## Mantenimiento

1. Edita la skill, plantilla o prompt. Si cambia el comportamiento de una skill de flujo, actualiza también su prompt.
2. Sube `version` en `tpp/.claude-plugin/plugin.json` y en `.claude-plugin/marketplace.json`.
3. Valida: `claude plugin validate .`
4. Haz el commit y el PR, y avisa al equipo para que ejecute `claude plugin marketplace update tpp-plugins` y `claude plugin update tpp@tpp-plugins`, y reinicie Claude Code.

Origen: `tpp-dev` (guías front/back) y `tpp-kit-ia` (skills, prompts y plantillas, versión 2026-11-19).
