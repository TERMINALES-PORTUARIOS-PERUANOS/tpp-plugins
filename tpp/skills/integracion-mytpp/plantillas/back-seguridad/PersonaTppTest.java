package pe.tpp.contratos.seguridad;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Nombre corto de cpcPersonaEmpresa (APELLIDOS NOMBRES): mismos casos que core/persona.spec.ts del front. */
class PersonaTppTest {

    @Test
    void tomaElPrimerNombreYElApellidoPaterno() {
        assertEquals("Carlos Zarate", PersonaTpp.nombreCorto("ZARATE LA CRUZ CARLOS MANUEL"));
        assertEquals("Carlos Zarate", PersonaTpp.nombreCorto("ZARATE LOPEZ CARLOS"));
        assertEquals("Carlos Zarate", PersonaTpp.nombreCorto(" zarate   carlos "));
    }

    @Test
    void respetaLosApellidosCompuestosYLasTildes() {
        assertEquals("Juan de la Cruz", PersonaTpp.nombreCorto("DE LA CRUZ PEREZ JUAN"));
        assertEquals("Juan de la Cruz", PersonaTpp.nombreCorto("DE LA CRUZ JUAN"));
        assertEquals("Ángel Ñaupari", PersonaTpp.nombreCorto("ÑAUPARI DEL CASTILLO ÁNGEL"));
    }

    @Test
    void sinNombreConLetrasDevuelveVacio() {
        assertEquals("Carlos", PersonaTpp.nombreCorto("CARLOS"));
        assertEquals("", PersonaTpp.nombreCorto("- -"));
        assertEquals("", PersonaTpp.nombreCorto(null));
        assertEquals(List.of("Carlos"), PersonaTpp.palabras("- Carlos --"));
        assertEquals(List.of(), PersonaTpp.palabras(null));
    }
}
