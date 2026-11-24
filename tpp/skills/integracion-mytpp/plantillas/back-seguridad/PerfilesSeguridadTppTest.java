package pe.tpp.contratos.seguridad;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.Test;
import pe.tpp.contratos.config.TppProperties;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;

/** Consulta de perfiles a Seguridad TPP (tpp_credenciales GET /v1/acceso/user-config). */
class PerfilesSeguridadTppTest {

    private static final ObjectMapper JSON = new ObjectMapper();

    private static TppProperties props(TppProperties.Portal portal) {
        return new TppProperties(false, "https://localhost:8443", "c@tpp.com.pe",
                new TppProperties.Jwt("x".repeat(40), 10), new TppProperties.Seguridad("PORTAL", "OPCIONAL", 5, 15),
                new TppProperties.Ldap(null, null, null, null, null, true), new TppProperties.Oidc(null, null, null, null, true, null, true),
                new TppProperties.Firma(null), portal);
    }

    private static TppProperties conUrl(String url) {
        return props(new TppProperties.Portal("https://cognito-idp.us-east-1.amazonaws.com/x", null, null, null, true, url));
    }

    @Test
    void soloSeHabilitaConUrl() {
        assertFalse(new PerfilesSeguridadTpp(props(null), JSON).habilitado());
        assertFalse(new PerfilesSeguridadTpp(conUrl(null), JSON).habilitado());
        assertFalse(new PerfilesSeguridadTpp(conUrl("  "), JSON).habilitado());
        assertTrue(new PerfilesSeguridadTpp(conUrl("https://credenciales/user-config"), JSON).habilitado());
    }

    @Test
    void separaLosPerfilesDeCpcPerfiles() {
        assertEquals(List.of("GRP_A", "GRP_B WEB"), PerfilesSeguridadTpp.separar(" GRP_A ,, GRP_B WEB ,"));
        assertEquals(List.of(), PerfilesSeguridadTpp.separar(""));
    }

    @Test
    void consultaConElUsuarioCodificadoYDevuelveSusPerfiles() {
        AtomicReference<String> pedido = new AtomicReference<>();
        PerfilesSeguridadTpp p = new PerfilesSeguridadTpp(conUrl("https://credenciales/user-config?origen=contratos"), JSON,
                (uri, token) -> {
                    pedido.set(uri + " " + token);
                    return "{\"cpcPerfiles\":\"GRP_TPP_CONTRATOS_ABOGADO\",\"cpcPersonaEmpresa\":\"ZARATE LA CRUZ CARLOS\"}";
                });
        assertEquals(Optional.of(new PerfilesSeguridadTpp.Datos(List.of("GRP_TPP_CONTRATOS_ABOGADO"), "ZARATE LA CRUZ CARLOS")),
                p.consultar("c zarate", "tok"));
        assertEquals("https://credenciales/user-config?origen=contratos&username=c+zarate tok", pedido.get());
        PerfilesSeguridadTpp sinPerfiles = new PerfilesSeguridadTpp(conUrl("https://credenciales/user-config"), JSON, (uri, token) -> "{}");
        assertEquals(Optional.of(new PerfilesSeguridadTpp.Datos(List.of(), "")), sinPerfiles.consultar("czarate", "tok"));
    }

    @Test
    void sinRespuestaOConErrorDevuelveVacio() {
        assertTrue(new PerfilesSeguridadTpp(conUrl("https://c/u"), JSON, (uri, token) -> null).consultar("a", "t").isEmpty());
        assertTrue(new PerfilesSeguridadTpp(conUrl("https://c/u"), JSON, (uri, token) -> "no es json").consultar("a", "t").isEmpty());
        assertTrue(new PerfilesSeguridadTpp(conUrl("https://c/u"), JSON, (uri, token) -> { throw new IOException("caído"); })
                .consultar("a", "t").isEmpty());
        assertTrue(new PerfilesSeguridadTpp(conUrl("https://c/u"), JSON, (uri, token) -> { throw new InterruptedException(); })
                .consultar("a", "t").isEmpty());
        assertTrue(Thread.interrupted(), "Se conserva la marca de interrupción");
    }

    @Test
    void llamaPorHttpConElIdTokenYSoloAceptaRespuesta200() throws IOException, InterruptedException {
        AtomicReference<String> autorizacion = new AtomicReference<>();
        HttpServer servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        servidor.createContext("/user-config", intercambio -> {
            autorizacion.set(intercambio.getRequestHeaders().getFirst("Authorization"));
            boolean valido = "Bearer bueno".equals(autorizacion.get());
            byte[] cuerpo = (valido ? "{\"cpcPerfiles\":\"GRP_X\"}" : "{\"message\":\"Unauthorized\"}").getBytes(StandardCharsets.UTF_8);
            intercambio.sendResponseHeaders(valido ? 200 : 401, cuerpo.length);
            try (OutputStream salida = intercambio.getResponseBody()) {
                salida.write(cuerpo);
            }
        });
        servidor.start();
        try {
            PerfilesSeguridadTpp.Cliente cliente = PerfilesSeguridadTpp.porHttp(Duration.ofSeconds(5));
            java.net.URI uri = java.net.URI.create("http://127.0.0.1:" + servidor.getAddress().getPort() + "/user-config?username=a");
            assertEquals("{\"cpcPerfiles\":\"GRP_X\"}", cliente.get(uri, "bueno"));
            assertEquals("Bearer bueno", autorizacion.get());
            assertNull(cliente.get(uri, "malo"), "Con 401 no hay perfiles");
            PerfilesSeguridadTpp real = new PerfilesSeguridadTpp(conUrl("http://127.0.0.1:" + servidor.getAddress().getPort() + "/user-config"), JSON);
            assertEquals(Optional.of(List.of("GRP_X")), real.consultar("a", "bueno").map(PerfilesSeguridadTpp.Datos::perfiles));
        } finally {
            servidor.stop(0);
        }
    }
}
