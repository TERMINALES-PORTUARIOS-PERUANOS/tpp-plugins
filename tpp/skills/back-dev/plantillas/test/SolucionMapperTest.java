package com.tpp.ms.mapper;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.apache.ibatis.mapping.MappedStatement;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.Test;

import com.tpp.ms.model.response.SolucionResponse;

/** Valida que MyBatis registre los SQL del mapper (sin BD): un error aqui impide que el microservicio arranque. */
class SolucionMapperTest {

    @Test
    void listarPorMiembro_deberiaUsarElMismoMapeoQueListarPorTipo() {
        Configuration configuration = new Configuration();
        configuration.addMapper(SolucionMapper.class);

        MappedStatement porMiembro = configuration.getMappedStatement(SolucionMapper.class.getName() + ".listarPorMiembro");
        MappedStatement porTipo = configuration.getMappedStatement(SolucionMapper.class.getName() + ".listarPorTipo");

        assertEquals(SolucionResponse.class, porMiembro.getResultMaps().get(0).getType());
        assertEquals(porTipo.getResultMaps().get(0).getResultMappings().size(), porMiembro.getResultMaps().get(0).getResultMappings().size());
    }
}
