package pe.tpp.contratos.seguridad;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import pe.tpp.contratos.config.TppProperties;
import pe.tpp.contratos.dominio.Catalogos.Rol;
import pe.tpp.contratos.dominio.Usuario;
import pe.tpp.contratos.servicio.Auditor;
import pe.tpp.contratos.servicio.Datos;
import pe.tpp.contratos.servicio.NegocioException;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.EnumSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

/**
 * Usuarios que llegan desde MyTPP con su idToken: se crean en Contratos la primera vez y sus perfiles de Seguridad TPP
 * (consultados a tpp_credenciales con PerfilesSeguridadTpp o, si no está configurado, los cognito:groups del idToken)
 * se traducen a roles del flujo con PerfilesContratos (o TPP_PORTAL_PERFILES_ROLES si se reemplaza).
 * El Auditor se obtiene de forma diferida porque depende de la Sesion, que a su vez usa este componente.
 */
@Component
@Transactional
public class UsuariosPortal {

    private final Datos datos;
    private final TppProperties props;
    private final ObjectProvider<Auditor> auditor;
    private final PerfilesSeguridadTpp perfilesSeguridad;

    public UsuariosPortal(Datos datos, TppProperties props, ObjectProvider<Auditor> auditor, PerfilesSeguridadTpp perfilesSeguridad) {
        this.datos = datos;
        this.props = props;
        this.auditor = auditor;
        this.perfilesSeguridad = perfilesSeguridad;
    }

    /** Usuario del idToken: el registrado o, si no existe, uno nuevo con los datos del portal. */
    public Usuario obtener(Jwt jwt) {
        Usuario u = datos.primero(Usuario.class, null, "username", PortalTpp.usuarioDe(jwt)).orElse(null);
        return u != null ? activo(u) : sincronizar(jwt);
    }

    /** Crea o actualiza el usuario con el nombre, correo y perfiles del idToken (al abrir Contratos desde MyTPP). */
    public Usuario sincronizar(Jwt jwt) {
        PortalTpp.Identidad id = PortalTpp.identidadDe(jwt);
        Usuario u = datos.primero(Usuario.class, null, "username", id.usuario()).orElse(null);
        if (u == null) {
            if (!props.portal().crearUsuarios()) {
                throw new NegocioException(HttpStatus.FORBIDDEN, "Su usuario no está registrado en Contratos. Solicite acceso al administrador.");
            }
            u = new Usuario();
            u.username = id.usuario();
        }
        if (!"LOCAL".equals(u.origen) || u.passwordHash == null) u.origen = "PORTAL";
        if (id.email() != null) u.email = id.email();
        // Perfiles y nombre desde la BD de seguridad; si no responde, los roles no cambian (los del último ingreso)
        Optional<PerfilesSeguridadTpp.Datos> seguridad = perfilesSeguridad.habilitado()
                ? perfilesSeguridad.consultar(id.usuario(), jwt.getTokenValue())
                : Optional.empty();
        String persona = seguridad.map(d -> PersonaTpp.nombreCorto(d.persona())).orElse("");
        u.nombre = persona.isEmpty() ? id.nombre() : persona;
        List<String> perfiles = perfilesSeguridad.habilitado() ? seguridad.map(PerfilesSeguridadTpp.Datos::perfiles).orElse(null) : id.perfiles();
        boolean cambiaronRoles = perfiles != null && aplicarPerfiles(u, perfiles, mapa());
        u.ultimoAcceso = LocalDateTime.now();
        u = datos.guardar(u);
        auditor.getObject().registrar(u.username, "LOGIN_OK", "Usuario", u.id, "MyTPP");
        if (cambiaronRoles) {
            auditor.getObject().registrar(u.username, "ROLES_MYTPP", "Usuario", u.id, "Roles según perfiles de MyTPP: " + u.rolesOrdenados());
        }
        return activo(u);
    }

    /** Mapeo perfil → roles: el de PerfilesContratos, salvo que TPP_PORTAL_PERFILES_ROLES lo reemplace. */
    private Map<String, List<String>> mapa() {
        String propio = props.portal().perfilesRoles();
        return TppProperties.mapaRoles(propio == null || propio.isBlank() ? PerfilesContratos.mapeo() : propio);
    }

    /**
     * Roles de Contratos según los perfiles de MyTPP. Manda Seguridad TPP: el usuario queda con exactamente los roles de
     * sus perfiles (ninguno si no tiene perfiles de Contratos), así quitar un perfil en MyTPP quita el rol en el siguiente
     * ingreso. Con un mapeo vacío o inválido no se cambia nada. La cuenta local de emergencia (clave propia) no cambia.
     * Devuelve true si cambiaron los roles.
     */
    static boolean aplicarPerfiles(Usuario u, List<String> perfiles, Map<String, List<String>> mapa) {
        if (mapa.isEmpty() || "LOCAL".equals(u.origen)) return false;
        Set<Rol> roles = EnumSet.noneOf(Rol.class);
        for (String perfil : perfiles) {
            for (String nombre : mapa.getOrDefault(perfil.trim().toLowerCase(Locale.ROOT), List.of())) {
                Arrays.stream(Rol.values()).filter(r -> r.name().equals(nombre)).findFirst().ifPresent(roles::add);
            }
        }
        if (roles.equals(u.roles)) return false;
        u.roles.clear();
        u.roles.addAll(roles);
        return true;
    }

    private static Usuario activo(Usuario u) {
        if (!u.activo) throw new NegocioException(HttpStatus.UNAUTHORIZED, "Su usuario no está activo en Contratos. Contacte al administrador del sistema.");
        return u;
    }
}
