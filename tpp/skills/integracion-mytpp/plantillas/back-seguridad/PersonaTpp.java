package pe.tpp.contratos.seguridad;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Nombre de la persona como lo muestra MyTPP. cpcPersonaEmpresa viene como «APELLIDO_PATERNO APELLIDO_MATERNO NOMBRES»
 * («ZARATE LA CRUZ CARLOS MANUEL») y el nombre corto es «Carlos Zarate». Misma regla que core/persona.ts del front.
 */
public final class PersonaTpp {

    private static final Locale ES = Locale.forLanguageTag("es");
    private static final Pattern CON_LETRAS = Pattern.compile("\\p{L}");
    /** Partículas de apellidos compuestos: «DE LA CRUZ», «DEL CASTILLO», «SAN MARTIN»… */
    private static final Set<String> PARTICULAS = Set.of("de", "del", "la", "las", "los", "y", "san", "santa", "da", "do", "dos", "van", "von");

    private PersonaTpp() { }

    /** Palabras que tienen letras (descarta «-», «--» y vacíos, como vienen name/family_name de Cognito). */
    public static List<String> palabras(String texto) {
        if (texto == null) return List.of();
        return Arrays.stream(texto.trim().split("\\s+")).filter(p -> CON_LETRAS.matcher(p).find()).toList();
    }

    /** «ZARATE LA CRUZ CARLOS MANUEL» → «Carlos Zarate»; «» si no hay un nombre con letras. */
    public static String nombreCorto(String texto) {
        List<String> palabras = palabras(texto);
        if (palabras.size() < 2) return titulo(palabras);
        int finPaterno = finApellido(palabras, 0);
        int finMaterno = finPaterno < palabras.size() - 1 ? finApellido(palabras, finPaterno) : finPaterno;
        List<String> corto = new ArrayList<>();
        corto.add(palabras.get(Math.min(finMaterno, palabras.size() - 1)));
        corto.addAll(palabras.subList(0, finPaterno));
        return titulo(corto);
    }

    /** Índice siguiente al apellido que empieza en i (con sus partículas), dejando al menos una palabra para los nombres. */
    private static int finApellido(List<String> palabras, int i) {
        int j = i;
        while (j < palabras.size() - 2 && PARTICULAS.contains(palabras.get(j).toLowerCase(ES))) j++;
        return j + 1;
    }

    /** Primera letra en mayúscula; las partículas en minúscula: «ZARATE LA CRUZ» → «Zarate la Cruz». */
    private static String titulo(List<String> palabras) {
        List<String> salida = new ArrayList<>();
        for (int i = 0; i < palabras.size(); i++) {
            String min = palabras.get(i).toLowerCase(ES);
            salida.add(i > 0 && PARTICULAS.contains(min) ? min : min.substring(0, 1).toUpperCase(ES) + min.substring(1));
        }
        return String.join(" ", salida);
    }
}
