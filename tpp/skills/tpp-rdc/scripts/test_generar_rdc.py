"""Prueba rápida: python test_generar_rdc.py  (usa el TFS real en C:\\tpcSistemas)."""
import json
import tempfile
from pathlib import Path

import openpyxl

import generar_rdc

with tempfile.TemporaryDirectory() as tmp:
    datos = {
        "titulo": "Prueba RDC", "hu": "HU 99 - Prueba", "analista": "Analista Prueba", "lider": "Lider Prueba", "queries": ["Query X.sql"],
        "cloud": [{"repo": "tpp-web-x", "estado": "Nuevo"}, {"repo": "tpp-ms-neg-x-v.1.0.0"},
                  {"repo": "tpp-web-x", "estado": "Modificado"}],  # duplicado: actualiza la fila
        "onpremise": [{"componente": "palTBL_MGE_LineaNavieraGrd"}],
    }
    js = Path(tmp) / "d.json"
    js.write_text(json.dumps(datos), encoding="utf-8")
    cloud, onp = generar_rdc.main([str(js), "--out-dir", tmp])

    ws = generar_rdc.hoja(openpyxl.load_workbook(cloud), "pase")
    assert [ws.cell(r, 8).value for r in (7, 8, 9)] == ["tpp-web-x", "tpp-ms-neg-x-v.1.0.0", None]
    assert ws["L7"].value == "Modificado" and ws["F7"].value == "Frontend" and ws["D7"].value == "-" and ws["Q7"].value == "HU 99 - Prueba"
    lt = generar_rdc.hoja(openpyxl.load_workbook(cloud), "linea")
    textos = [str(c.value) for c in lt["G"] if c.value]
    assert "Autorizar pase:\n* tpp-ms-neg-x-v.1.0.0" in textos and "Autorizar pase:\n* tpp-web-x" in textos, textos
    assert not any(t.startswith("* tpp-") for t in textos), "quedaron repos del ejemplo"
    assert ws.max_row == 8 + generar_rdc.FILAS_VACIAS, ws.max_row  # 2 filas de datos + 2 vacías
    vacias, max_vacias = 0, 0
    for r in range(3, lt.max_row + 1):
        vacias = vacias + 1 if all(lt.cell(r, c).value is None for c in range(6, 12)) else 0
        max_vacias = max(max_vacias, vacias)
    assert max_vacias <= generar_rdc.FILAS_VACIAS, max_vacias
    assert [lt.cell(r, 1).value for r in (3, 4, 5)] == [1, 2, 3]
    assert not any(d.hidden for d in lt.row_dimensions.values()), "quedaron filas ocultas"
    altas = [r for r in range(3, lt.max_row + 1) if lt.cell(r, 7).value is None and (lt.row_dimensions[r].height or 0) > 20]
    assert not altas, f"filas vacías con alto grande: {altas}"

    wb = openpyxl.load_workbook(onp)
    ws = generar_rdc.hoja(wb, "pase")
    assert ws["H7"].value == "BD_BDGEVERANDES" and ws["M7"].value.endswith("Stored Procedures\\") and ws["K8"].value is None
    car = generar_rdc.hoja(wb, "car")
    assert car["B4"].value == "Prueba RDC" and car["C8"].value == generar_rdc.hoja(openpyxl.load_workbook(generar_rdc.ASSETS / "plantilla_onpremise.xlsx"), "car")["C8"].value
    assert wb.sheetnames[1].startswith("Ctrl") and generar_rdc.hoja(wb, "ctrl")["E5"].value == "Lider Prueba"
    assert generar_rdc.hoja(wb, "ctrl")["B12"].value is None
    rb = generar_rdc.hoja(wb, "roll")
    assert rb["A3"].value == 1 and rb["G3"].value == "Se recupera del TFS"
    assert generar_rdc.hoja(openpyxl.load_workbook(cloud), "roll")["G3"].value is None  # Cloud no cambia

    datos.pop("queries"); datos.pop("cloud")
    js.write_text(json.dumps(datos), encoding="utf-8")
    (onp,) = generar_rdc.main([str(js), "--out-dir", tmp])
    lt = generar_rdc.hoja(openpyxl.load_workbook(onp), "linea")
    assert not any("ejecutar quer" in str(c.value).lower() for c in lt["G"]), "quedó 'Ejecutar querys' sin queries"
    print("OK")
