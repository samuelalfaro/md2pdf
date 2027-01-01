#!/usr/bin/env python3
"""Subconjunta las fuentes de un EPUB de Pandoc sin cambiar su contenido."""
import copy
import hashlib
import io
import os
from pathlib import Path
import re
import sys
import stat
import struct
import tempfile
import unicodedata
import xml.etree.ElementTree as ET
import zipfile

from fontTools import subset
from fontTools.ttLib import TTFont

# Glifos que el lector puede generar aunque no aparezcan literalmente en XHTML:
# numeración, marcadores de listas, guiones de división, puntuación y espacios.
EXTRA = " ­‐‑‒–—―‘’‚“”„…•◦▪▫‣⁃↳− " + "".join(map(chr, range(32, 127)))
CSS_ESCAPE = re.compile(r"\\([0-9a-fA-F]{1,6})(?:\r\n|[ \t\r\n\f])?|\\([^\r\n\f])")


def css_unescape(text):
    def replace(m):
        if m[1]:
            n = int(m[1], 16)
            return chr(n) if 0 < n <= 0x10FFFF and not 0xD800 <= n <= 0xDFFF else "\ufffd"
        return m[2]
    return CSS_ESCAPE.sub(replace, text)


def repertoire(z):
    """Un único repertorio conservador para todas las caras y fallbacks."""
    texts = [EXTRA]
    for name in z.namelist():
        ext = Path(name).suffix.lower()
        if ext == ".css":
            texts.append(css_unescape(z.read(name).decode("utf-8-sig")))
        elif ext in {".xhtml", ".html", ".svg", ".opf", ".ncx", ".xml"}:
            root = ET.fromstring(z.read(name))
            texts.append("".join(root.itertext()))
            for node in root.iter():
                texts.extend(css_unescape(v) if k == "style" else v for k, v in node.attrib.items())
                if node.tag.rsplit("}", 1)[-1] == "style":
                    texts.append(css_unescape("".join(node.itertext())))
    chars = set()
    for part in texts:
        # Preserva mayúsculas/minúsculas CSS, caracteres compuestos y marcas.
        for form in (part, part.upper(), part.lower(), part.title(), part.casefold()):
            chars.update(map(ord, form))
            chars.update(map(ord, unicodedata.normalize("NFC", form)))
            chars.update(map(ord, unicodedata.normalize("NFD", form)))
    return chars


def distinguish_names(font, chars):
    """Nombres internos específicos del subconjunto; CSS mantiene sus alias."""
    names = font["name"]
    family = names.getDebugName(16) or names.getDebugName(1) or "Font"
    style = names.getDebugName(17) or names.getDebugName(2) or "Regular"
    tag = hashlib.sha256((family + ",".join(map(str, sorted(chars)))).encode()).hexdigest()[:12]
    # En Ubuntu la licencia pide distinguir versiones no sustancialmente
    # cambiadas conservando el nombre original. Para las demás, no reutilizar
    # nombres reservados de familias como Abyssinica SIL o UnifontExMono.
    label = f"{family} derivative MD EPUB {tag}" if family.startswith("Ubuntu") else f"MD EPUB {tag}"
    ps = re.sub(r"[^a-zA-Z0-9-]", "", label + "-" + style)[:63]
    values = {1: label, 3: ps, 4: f"{label} {style}", 6: ps,
              16: label, 18: f"{label} {style}", 20: ps, 21: label, 25: ps}
    for record in names.names:
        if record.nameID in values:
            record.string = values[record.nameID]
    # Los nombres originales y los avisos siguen identificando la procedencia.
    description = f"Document-specific subset of {family} {style}, created by md2epub."
    previous = names.getDebugName(10)
    if previous:
        description += "\n" + previous
    names.setName(description, 10, 3, 1, 0x409)


def subset_font(data, chars):
    font = TTFont(io.BytesIO(data), recalcTimestamp=False)
    if "OS/2" in font and font["OS/2"].fsType & 0x0102:
        return data, "restricción de incrustación/subconjuntado"
    # No quitar tablas de motores de composición que fontTools no subconjunta.
    if any(t in font for t in ("Silf", "Glat", "Gloc", "morx", "mort", "kerx", "ankr")):
        return data, "composición alternativa; fuente íntegra"
    # UnifontExMono publicado contiene una tabla BASE que no se puede
    # decodificar. Comprobarla antes de que el visitante de nombres de
    # fontTools la lea; el resto de métricas y contornos siguen intactos.
    if "BASE" in font:
        try:
            font["BASE"]
        except (struct.error, IndexError, AssertionError, ValueError):
            if (font["name"].getDebugName(1) or "") != "UnifontExMono":
                return data, "BASE no legible; fuente íntegra"
            del font["BASE"]
            print("  UnifontExMono: se omite BASE inválida en el subconjunto")
    cmap = font.getBestCmap() or {}
    wanted = {c: g for c, g in cmap.items() if c in chars}
    opts = subset.Options()
    opts.layout_features = ["*"]  # GSUB/GPOS, ligaduras, secuencias emoji...
    opts.name_IDs = ["*"]
    opts.name_languages = ["*"]
    opts.name_legacy = True
    opts.glyph_names = True
    opts.notdef_outline = True
    opts.recalc_bounds = True
    opts.recalc_timestamp = False
    original_count = len(font.getGlyphOrder())
    sub = subset.Subsetter(options=opts)
    sub.populate(unicodes=chars)
    sub.subset(font)
    distinguish_names(font, chars)
    out = io.BytesIO()
    font.save(out)
    result = out.getvalue()
    # La cobertura existente no puede perderse. No sustituir si no ahorra.
    check = TTFont(io.BytesIO(result))
    missing = wanted.keys() - (check.getBestCmap() or {}).keys()
    if missing:
        raise ValueError(f"se perdieron {len(missing)} caracteres de la fuente")
    if len(result) >= len(data):
        return data, "sin ahorro; fuente íntegra"
    return result, f"{original_count} → {len(check.getGlyphOrder())} glifos"


def optimize(path):
    before = path.stat().st_size
    # Se trabaja sobre el EPUB final (incluidos navegación, CSS y SVG), no
    # sobre el Markdown. Solo se modifican las entradas de fuente de Pandoc.
    fd, temp = tempfile.mkstemp(prefix=".subset-", suffix=".epub", dir=path.parent)
    os.close(fd)
    try:
        with zipfile.ZipFile(path) as src:
            if "META-INF/encryption.xml" in src.namelist():
                raise ValueError("EPUB con recursos cifrados u ofuscados no soportado")
            chars = repertoire(src)
            print(f"Repertorio de seguridad: {len(chars)} puntos de código")
            with zipfile.ZipFile(temp, "w") as dst:
                dst.comment = src.comment
                for entry in src.infolist():
                    data = src.read(entry)
                    if entry.filename.startswith("EPUB/fonts/") and Path(entry.filename).suffix.lower() in {".ttf", ".otf"}:
                        new, note = subset_font(data, chars)
                        print(f"{Path(entry.filename).name}: {len(data)} → {len(new)} bytes ({note})")
                        data = new
                    dst.writestr(copy.copy(entry), data)
        with zipfile.ZipFile(temp) as dst:
            if dst.testzip() is not None:
                raise ValueError("CRC incorrecto en el EPUB subconjuntado")
        after = os.path.getsize(temp)
        print(f"EPUB: {before} → {after} bytes ({100*(1-after/before):.1f}% menos)")
        if after < before:
            os.chmod(temp, stat.S_IMODE(path.stat().st_mode))
            os.replace(temp, path)
        else:
            print("No hay ahorro global; se conserva el EPUB original.")
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Uso: md2epub-subset.py libro.epub")
    optimize(Path(sys.argv[1]))
