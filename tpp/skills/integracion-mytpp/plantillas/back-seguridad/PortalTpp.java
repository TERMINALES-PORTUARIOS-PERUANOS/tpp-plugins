package pe.tpp.contratos.seguridad;

import com.nimbusds.jwt.JWTParser;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;
import pe.tpp.contratos.config.TppProperties;

import java.text.ParseException;
import java.util.*;

/**
 * Sesión de MyTPP en Contratos. El ingreso y el menú los arma el front con el idToken de Cognito que envía el portal
 * (tpp-web-aplicaciones, botón «Abrir») y el menú de tpp-app-core; el backend solo atiende las opciones de cada pantalla
 * y recibe ese mismo idToken en Authorization. Aquí se valida: firma con las llaves del User Pool, emisor, audiencia,
 * uso («id») y vigencia.
 */
@Component
public class PortalTpp {

    /** Datos del usuario de MyTPP tomados del idToken ya validado. */
    public record Identidad(String usuario, String nombre, String email, List<String> perfiles) { }

    private static final String GRUPOS = "cognito:groups";
    private static final String USUARIO = "cognito:username";

    private final TppProperties props;
    private volatile JwtDecoder decoder;

    public PortalTpp(TppProperties props) {
        this.props = props;
    }

    public boolean habilitado() {
        return props.modo("PORTAL") && props.portal() != null && props.portal().configurado();
    }

    /** true si el token lo emitió el User Pool de MyTPP (se lee el emisor sin validar; la firma la valida decodificar). */
    public boolean esDelPortal(String token) {
        if (!habilitado()) return false;
        try {
            String iss = JWTParser.parse(token).getJWTClaimsSet().getIssuer();
            return iss != null && sinBarra(iss).equals(sinBarra(props.portal().issuer()));
        } catch (ParseException e) {
            return false;
        }
    }

    /** Valida el idToken de MyTPP y lo devuelve como Jwt (lanza JwtException si no es válido o venció). */
    public Jwt decodificar(String token) {
        JwtDecoder d = decoder;
        if (d == null) {
            String issuer = sinBarra(props.portal().issuer());
            NimbusJwtDecoder n = NimbusJwtDecoder.withJwkSetUri(issuer + "/.well-known/jwks.json").build();
            n.setJwtValidator(validador(issuer, props.portal().clientId()));
            decoder = n;
            d = n;
        }
        return d.decode(token);
    }

    /** true si el Jwt (ya validado) es un idToken de MyTPP. */
    public static boolean esIdTokenPortal(Jwt jwt) {
        return jwt.hasClaim(USUARIO);
    }

    /** Usuario de Contratos del token: cognito:username en minúsculas (MyTPP) o el subject (token propio de Contratos). */
    public static String usuarioDe(Jwt jwt) {
        String u = jwt.getClaimAsString(USUARIO);
        return u == null || u.isBlank() ? jwt.getSubject() : u.toLowerCase(Locale.ROOT);
    }

    /** Nombre, correo y perfiles (cognito:groups) del idToken de MyTPP. */
    public static Identidad identidadDe(Jwt jwt) {
        String usuario = usuarioDe(jwt);
        // Cognito trae «-» en name/family_name cuando no hay datos: solo cuentan las palabras con letras
        String nombre = String.join(" ", PersonaTpp.palabras(String.join(" ",
                Objects.requireNonNullElse(jwt.getClaimAsString("name"), ""),
                Objects.requireNonNullElse(jwt.getClaimAsString("family_name"), ""))));
        List<String> perfiles = new ArrayList<>();
        if (jwt.getClaims().get(GRUPOS) instanceof Collection<?> g) g.forEach(x -> perfiles.add(String.valueOf(x)));
        return new Identidad(usuario, nombre.isEmpty() ? usuario : nombre, jwt.getClaimAsString("email"), perfiles);
    }

    /** Emisor y vigencia (por defecto), uso «id» y, si se configuró, la audiencia (client id de la app del portal). */
    public static OAuth2TokenValidator<Jwt> validador(String issuer, String clientId) {
        OAuth2TokenValidator<Jwt> uso = jwt -> "id".equals(jwt.getClaimAsString("token_use"))
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "El token no es un idToken", null));
        OAuth2TokenValidator<Jwt> audiencia = jwt -> clientId == null || clientId.isBlank()
                || (jwt.getAudience() != null && jwt.getAudience().contains(clientId))
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "Audiencia no permitida", null));
        return new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(issuer), uso, audiencia);
    }

    private static String sinBarra(String s) {
        String r = s == null ? "" : s.trim();
        while (r.endsWith("/")) r = r.substring(0, r.length() - 1);
        return r;
    }
}
