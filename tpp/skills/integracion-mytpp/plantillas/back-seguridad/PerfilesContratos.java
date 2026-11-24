package pe.tpp.contratos.seguridad;

import pe.tpp.contratos.dominio.Catalogos.Rol;

import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Perfiles de Seguridad TPP (BD_GEVERANDES) que dan los roles de Contratos. Se crean en el módulo de seguridad y se
 * asignan a cada usuario; llegan en el idToken de MyTPP (cognito:groups). Es la única fuente en el back: el mapeo por
 * defecto, los mensajes de "sin permiso" y la tabla que se entrega para registrar en seguridad salen de aquí.
 * TPP_PORTAL_PERFILES_ROLES solo se usa para reemplazar este mapeo en un servidor en particular.
 */
public final class PerfilesContratos {

    public static final String PREFIJO = "GRP_TPP_CONTRATOS_";
    public static final String ADMINISTRADOR = PREFIJO + "ADMINISTRADOR";

    /** Perfil → roles. Cada rol tiene su perfil y el Administrador reúne Administrador, Jefe Legal, Auditor y Solicitante. */
    private static final Map<String, List<Rol>> ROLES = crear();

    private PerfilesContratos() { }

    private static Map<String, List<Rol>> crear() {
        Map<String, List<Rol>> m = new LinkedHashMap<>();
        m.put(ADMINISTRADOR, List.of(Rol.ADMIN, Rol.JEFE_LEGAL, Rol.AUDITOR, Rol.SOLICITANTE));
        Arrays.stream(Rol.values()).filter(r -> r != Rol.ADMIN).forEach(r -> m.put(perfilDe(r), List.of(r)));
        return m;
    }

    /** Perfil de Seguridad TPP que da un rol: GRP_TPP_CONTRATOS_ABOGADO, …_RESPONSABLE, …_CONTRAPARTE, …_ADMINISTRADOR. */
    public static String perfilDe(Rol rol) {
        return switch (rol) {
            case ADMIN -> ADMINISTRADOR;
            case RESPONSABLE_CONTRACTUAL -> PREFIJO + "RESPONSABLE";
            case CONTRAPARTE_EXTERNA -> PREFIJO + "CONTRAPARTE";
            default -> PREFIJO + rol.name();
        };
    }

    /** Perfiles con sus roles, en el orden en que se registran en seguridad. */
    public static Map<String, List<Rol>> roles() {
        return ROLES;
    }

    /** Mapeo en el formato de TPP_PORTAL_PERFILES_ROLES: "perfil=ROL1,ROL2;perfil2=ROL3". */
    public static String mapeo() {
        return ROLES.entrySet().stream()
                .map(e -> e.getKey() + "=" + e.getValue().stream().map(Enum::name).collect(Collectors.joining(",")))
                .collect(Collectors.joining(";"));
    }

    /** Indicación para el mensaje de "sin permiso": qué perfil pedir a Seguridad TI. */
    public static String solicitar(Rol... roles) {
        String perfiles = Arrays.stream(roles).map(PerfilesContratos::perfilDe).distinct().collect(Collectors.joining(" o "));
        return "Solicite a Seguridad TI el perfil " + perfiles + " en MyTPP.";
    }
}
