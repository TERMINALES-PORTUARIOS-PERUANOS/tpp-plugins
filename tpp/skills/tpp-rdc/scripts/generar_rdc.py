"""Genera los Excel RDC (F-TIPDES-018) Cloud y/o On Premise de un pase a partir de un JSON.

Uso: python generar_rdc.py datos.json [--out-dir DIR]
Ver el formato del JSON en ../SKILL.md.
"""
import argparse
import datetime as dt
import json
import os
import re
import sys
from copy import copy
from pathlib import Path

import openpyxl

ASSETS = Path(__file__).resolve().parent.parent / "assets"
TFS_ROOT = Path(os.environ.get("TPP_TFS_ROOT", r"C:\tpcSistemas"))
TFS_DIRS = ["tpDesarrolloExterno", "tpDesarrollo"]  # no se busca en tpProduccion/tpPrueba
# carpeta de solución en el TFS -> nombre de repositorio que va en el RDC
REPO_POR_SOLUCION = {"solBD_BDGEverandesExterno": "BD_BDGEVERANDES", "B_solBD_Everandes": "B_solBD_Everandes"}
FILAS_VACIAS = 2  # filas vacías que se dejan visibles al final de cada bloque
FILA_INI = 7  # primera fila de datos en 'Pase de componentes'


def indexar_tfs():
    """nombre base (sin extensiones, minúsculas) -> lista de rutas .sql"""
    idx = {}
    for d in TFS_DIRS:
        for root, _, files in os.walk(TFS_ROOT / d):
            for f in files:
                if f.lower().endswith(".sql"):
                    idx.setdefault(f.split(".")[0].lower(), []).append(Path(root) / f)
    return idx


def resolver_onpremise(item, idx):
    if item.get("ruta"):
        return item["ruta"], item.get("repositorio", "BD_BDGEVERANDES")
    rutas = idx.get(item["componente"].split(".")[0].lower(), [])
    if len(rutas) != 1:
        raise ValueError(f"{item['componente']}: {len(rutas)} coincidencias en el TFS {[str(r) for r in rutas]}; indica 'ruta' y 'repositorio'.")
    ruta = rutas[0]
    sol = ruta.relative_to(TFS_ROOT).parts[1]
    return str(ruta.parent) + "\\", item.get("repositorio") or REPO_POR_SOLUCION.get(sol, sol)


def hoja(wb, prefijo):
    return next(ws for ws in wb.worksheets if ws.title.lower().startswith(prefijo.lower()))


def limpiar_desde(ws, fila):
    for row in ws.iter_rows(min_row=fila):
        for c in row:
            if type(c).__name__ != "MergedCell":
                c.value = None


def borrar_filas(ws, fila, n=1):
    """delete_rows de openpyxl no mueve combinadas ni altos de fila: se ajustan aquí."""
    rangos = [(m.min_row, m.max_row, m.min_col, m.max_col) for m in ws.merged_cells.ranges]
    for m in list(ws.merged_cells.ranges):
        ws.unmerge_cells(str(m))
    dims = {r: (d.height, d.hidden) for r, d in ws.row_dimensions.items() if d.height or d.hidden}
    ws.delete_rows(fila, n)
    mover = lambda r: r if r < fila else r - n
    for r in [r for r in dims if r >= fila]:
        ws.row_dimensions[r].height, ws.row_dimensions[r].hidden = None, False
    for r, (h, oculta) in dims.items():
        if not fila <= r < fila + n:
            ws.row_dimensions[mover(r)].height, ws.row_dimensions[mover(r)].hidden = h, oculta
    for r1, r2, c1, c2 in rangos:
        vivas = [mover(r) for r in range(r1, r2 + 1) if not fila <= r < fila + n]
        if vivas and (len(vivas) > 1 or c2 > c1):
            ws.merge_cells(start_row=vivas[0], end_row=vivas[-1], start_column=c1, end_column=c2)


def escribir_pase(ws, filas):
    plantilla = {c.column: c for c in ws[FILA_INI]}
    estilos = {col: (copy(c.font), copy(c.border), copy(c.fill), c.number_format, copy(c.alignment)) for col, c in plantilla.items()}
    limpiar_desde(ws, FILA_INI)
    for i, valores in enumerate(filas):
        r = FILA_INI + i
        for col, v in zip(range(2, 20), valores):  # B..S
            c = ws.cell(r, col, v)
            if col in estilos:
                c.font, c.border, c.fill, c.number_format, c.alignment = estilos[col]
    ultima = FILA_INI + len(filas) - 1 + FILAS_VACIAS
    if ws.max_row > ultima:
        ws.delete_rows(ultima + 1, ws.max_row - ultima)


def compactar_linea(ws):
    """Elimina filas ocultas, deja como máximo FILAS_VACIAS filas vacías por proceso y renumera la columna Item."""
    for r in sorted((r for r, d in ws.row_dimensions.items() if d.hidden), reverse=True):
        borrar_filas(ws, r)
    vacia =lambda r: all(ws.cell(r, c).value in (None, "") for c in range(7, 12))
    procesos = [r for r in range(3, ws.max_row + 1) if ws.cell(r, 6).value]
    for ini, fin in reversed(list(zip(procesos, procesos[1:]))):
        vacias = [r for r in range(ini + 1, fin) if vacia(r)]
        for r in reversed(vacias[FILAS_VACIAS:]):
            borrar_filas(ws, r)
    ult = max(r for r in range(3, ws.max_row + 1) if ws.cell(r, 6).value)
    for r in range(3, ult + 1):
        ws.cell(r, 1).value = r - 2
        if vacia(r):  # las filas vaciadas conservan el alto de la plantilla
            ws.row_dimensions[r].height = None
    if ws.max_row > ult + FILAS_VACIAS:
        borrar_filas(ws, ult + FILAS_VACIAS + 1, ws.max_row - ult - FILAS_VACIAS)


def lista_en_seccion(ws, proceso, texto, items):
    """Pone 'texto' + '* item' por línea en la actividad de la sección 'proceso' y limpia sus filas de detalle."""
    filas = [r for r in range(1, ws.max_row + 1) if str(ws.cell(r, 6).value or "").strip().lower() == proceso.lower()]
    if not filas:
        return
    r0 = filas[0]
    lineas = [texto] + [f"* {x}" for x in items]
    c = ws.cell(r0, 7, "\n".join(lineas))
    c.alignment = openpyxl.styles.Alignment(wrap_text=True, vertical="top", horizontal=c.alignment.horizontal)
    ws.row_dimensions[r0].height = max(15, 15 * len(lineas))
    r = r0 + 1
    while r <= ws.max_row and not ws.cell(r, 6).value:  # filas de detalle hasta el siguiente proceso
        if type(ws.cell(r, 7)).__name__ != "MergedCell" and str(ws.cell(r, 7).value or "").startswith("*"):
            ws.cell(r, 7).value = None
        r += 1


def portada_y_control(wb, d, fecha):
    hoja(wb, "car")["B4"] = d["titulo"]  # fecha y versión de la carátula no cambian
    cc = hoja(wb, "ctrl")
    wb.move_sheet(cc, 1 - wb.index(cc))  # Ctrl.Cambio va después de Carátula
    pase = hoja(wb, "pase")
    for ws in wb.worksheets:  # una sola pestaña seleccionada, si no Excel las agrupa
        ws.sheet_view.tabSelected = ws is pase
    wb.active = wb.index(pase)
    lider = d["lider"]
    cc["E2"], cc["E3"], cc["E4"], cc["E5"] = d["titulo"], f"Sprint {d.get('sprint', 1)}", d["hu"], lider
    limpiar_desde(cc, 12)
    cc["B11"], cc["C11"], cc["D11"] = "V1.0", fecha, lider
    cc["E11"], cc["F11"] = "Pestaña Pase de componentes", f"Pase de componentes {d['hu']}"


def dedup(items, clave):
    """Un componente repetido actualiza la fila anterior (gana la última aparición)."""
    out = {}
    for it in items:
        out[it[clave].lower()] = it
    return list(out.values())


def vista_inicial(wb):
    """Deja cada hoja arriba a la izquierda (la plantilla trae el scroll y la celda activa donde se guardó)."""
    from openpyxl.utils import get_column_letter
    from openpyxl.worksheet.views import Selection
    for ws in wb:
        sv, pn = ws.sheet_view, ws.sheet_view.pane
        sv.tabSelected = ws is wb.worksheets[0]
        if pn:
            ini = f"{get_column_letter(int(pn.xSplit or 0) + 1)}{int(pn.ySplit or 0) + 1}"
            pn.topLeftCell = ini
            sv.selection = [Selection(pane="topRight", activeCell=ini[0] + "1", sqref=ini[0] + "1"),
                            Selection(pane="bottomLeft", activeCell="A" + ini[1:], sqref="A" + ini[1:]),
                            Selection(pane="bottomRight", activeCell=ini, sqref=ini)]
        else:
            sv.topLeftCell = "A1"
            sv.selection = [Selection(activeCell="A1", sqref="A1")]
    wb.active = 0


def generar_cloud(d, fecha, destino):
    wb = openpyxl.load_workbook(ASSETS / "plantilla_cloud.xlsx")
    portada_y_control(wb, d, fecha)
    items = dedup(d["cloud"], "repo")
    filas = []
    for n, it in enumerate(items, 1):
        front = it["repo"].lower().startswith("tpp-web")
        filas.append([n, fecha, "-", d.get("sprint", 1), "Frontend" if front else "Backend", "-", it["repo"], None, None,
                      it["repo"], it.get("estado", "Modificado"), None, "angular" if front else "java", "Cloud",
                      d.get("criticidad", "Media"), d["hu"], "TPP", d["analista"]])
    escribir_pase(hoja(wb, "pase"), filas)
    lt = hoja(wb, "linea")
    lista_en_seccion(lt, "Implementación Backend", "Autorizar pase:", [i["repo"] for i in items if not i["repo"].lower().startswith("tpp-web")])
    lista_en_seccion(lt, "Implementación Frontend", "Autorizar pase:", [i["repo"] for i in items if i["repo"].lower().startswith("tpp-web")])
    compactar_linea(lt)
    vista_inicial(wb)
    wb.save(destino)


def generar_onpremise(d, fecha, destino):
    wb = openpyxl.load_workbook(ASSETS / "plantilla_onpremise.xlsx")
    portada_y_control(wb, d, fecha)
    idx = indexar_tfs()
    items = dedup(d["onpremise"], "componente")
    filas = []
    for n, it in enumerate(items, 1):
        ruta, repo = resolver_onpremise(it, idx)
        filas.append([n, fecha, "-", d.get("sprint", 1), None, "-", repo, None, None,
                      it["componente"].split(".")[0], it.get("estado", "Modificado"), ruta, "sql", "Onpremise",
                      d.get("criticidad", "Media"), d["hu"], "TPP", d["analista"]])
    escribir_pase(hoja(wb, "pase"), filas)
    lt = hoja(wb, "linea")
    lista_en_seccion(lt, "Implementación BD", "Canalizar SPs:", [f[9] for f in filas])
    r = next(r for r in range(1, lt.max_row + 1) if str(lt.cell(r, 7).value or "").lower().startswith("ejecutar quer"))
    if d.get("queries"):
        lt.cell(r, 7, "Ejecutar querys:\n\n" + "\n".join(f"* {q}" for q in d["queries"]))
        lt.row_dimensions[r].height = 15 * (len(d["queries"]) + 2)
    else:  # sin queries no va la actividad de la plantilla
        for c in range(7, 12):
            lt.cell(r, c).value = None
    compactar_linea(lt)
    rb = hoja(wb, "roll")  # pedido del DBA: en On Premise el rollback se recupera del TFS
    rb["A3"], rb["G3"] = 1, "Se recupera del TFS"
    vista_inicial(wb)
    wb.save(destino)


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("json")
    ap.add_argument("--out-dir", default=str(Path.home() / "Downloads"))
    a = ap.parse_args(argv)
    d = json.loads(Path(a.json).read_text(encoding="utf-8"))
    for k in ("titulo", "hu", "analista", "lider"):
        if not d.get(k):
            sys.exit(f"Falta '{k}' en el JSON")
    fecha = dt.datetime.fromisoformat(d["fecha"]) if d.get("fecha") else dt.datetime.combine(dt.date.today(), dt.time())
    nombre = re.sub(r'[\\/:*?"<>|]', "-", f"F-TIPDES-018_RDC_{d['titulo']} - {d.get('funcionalidad') or d['hu']}")
    base = Path(a.out_dir) / nombre
    hechos = []
    if d.get("cloud"):
        generar_cloud(d, fecha, f"{base} - Cloud.xlsx"); hechos.append(f"{base} - Cloud.xlsx")
    if d.get("onpremise"):
        generar_onpremise(d, fecha, f"{base} - On Premise.xlsx"); hechos.append(f"{base} - On Premise.xlsx")
    print("\n".join(hechos) or "Sin componentes: no se generó nada")
    return hechos


if __name__ == "__main__":
    main()
