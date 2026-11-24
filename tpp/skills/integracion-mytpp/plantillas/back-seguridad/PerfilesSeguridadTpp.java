package pe.tpp.contratos.seguridad;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import pe.tpp.contratos.config.TppProperties;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;

/**
 * Perfiles del usuario en Seguridad TPP (BD_GEVERANDES). Los grupos que se asignan en el módulo de seguridad no pasan a
 * Cognito (el idToken solo trae el grupo de Cognito, p. ej. tpp_qa_dev): los entrega tpp_credenciales en
 * GET /v1/acceso/user-config?username= (cpcPerfiles, separados por coma), protegido con el mismo idToken. Se consulta
 * desde el servidor con el usuario del token ya validado, nunca con lo que envía el navegador (cpcPerfiles de la
 * dirección se puede alterar). URL en TPP_PORTAL_URL_PERFILES; vacía = se usan los cognito:groups del idToken.
 */
@Component
public class PerfilesSeguridadTpp {

    private static final Logger LOG = LoggerFactory.getLogger(PerfilesSeguridadTpp.class);

    /** Perfiles y nombre de la persona («APELLIDOS NOMBRES», cpcPersonaEmpresa) según la BD de seguridad. */
    public record Datos(List<String> perfiles, String persona) { }

    /** GET con el idToken en Authorization; devuelve el cuerpo si respondió 200, o null. Reemplazable en pruebas. */
    @FunctionalInterface
    public interface Cliente {
        String get(URI uri, String idToken) throws IOException, InterruptedException;
    }

    private final String url;
    private final ObjectMapper json;
    private final Cliente cliente;

    @Autowired
    public PerfilesSeguridadTpp(TppProperties props, ObjectMapper json) {
        this(props, json, (uri, idToken) -> porHttp(Duration.ofSeconds(10)).get(uri, idToken));
    }

    public PerfilesSeguridadTpp(TppProperties props, ObjectMapper json, Cliente cliente) {
        this.url = props.portal() == null ? null : props.portal().urlPerfiles();
        this.json = json;
        this.cliente = cliente;
    }

    public boolean habilitado() {
        return url != null && !url.isBlank();
    }

    /** Perfiles y nombre del usuario; vacío si no se pudo consultar (los roles no se cambian en ese caso). */
    public Optional<Datos> consultar(String usuario, String idToken) {
        URI uri = URI.create(url.trim() + (url.contains("?") ? "&" : "?") + "username=" + URLEncoder.encode(usuario, StandardCharsets.UTF_8));
        try {
            String cuerpo = cliente.get(uri, idToken);
            if (cuerpo == null) {
                LOG.warn("Seguridad TPP ({}) no devolvió los perfiles del usuario.", uri.getHost());
                return Optional.empty();
            }
            JsonNode datos = json.readTree(cuerpo);
            return Optional.of(new Datos(separar(datos.path("cpcPerfiles").asText("")), datos.path("cpcPersonaEmpresa").asText("")));
        } catch (IOException e) {
            LOG.warn("No se pudieron consultar los perfiles en Seguridad TPP ({}): {}", uri.getHost(), e.getClass().getSimpleName());
            return Optional.empty();
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            LOG.warn("Consulta de perfiles en Seguridad TPP interrumpida.");
            return Optional.empty();
        }
    }

    /** cpcPerfiles de tpp_credenciales: "GRP_A, GRP_B" (sin espacios extremos ni vacíos). */
    static List<String> separar(String texto) {
        return Arrays.stream(texto.split(",")).map(String::trim).filter(p -> !p.isEmpty()).toList();
    }

    static Cliente porHttp(Duration espera) {
        HttpClient http = HttpClient.newBuilder().connectTimeout(espera).build();
        return (uri, idToken) -> {
            HttpRequest pedido = HttpRequest.newBuilder(uri).timeout(espera)
                    .header("Authorization", "Bearer " + idToken).header("Accept", "application/json").GET().build();
            HttpResponse<String> respuesta = http.send(pedido, HttpResponse.BodyHandlers.ofString());
            return respuesta.statusCode() == 200 ? respuesta.body() : null;
        };
    }
}
