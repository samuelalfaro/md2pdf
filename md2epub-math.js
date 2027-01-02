// Respaldo SVG de las fórmulas MathML del EPUB. Lo ejecuta Chromium headless
// sobre el HTML que genera Pandoc; md2epub.sh lo carga con --dump-dom.
// Deja el documento con una fórmula por página, del tamaño de la fórmula (para
// imprimir a PDF), y en <pre id="md-math-meta"> una línea por fórmula con
// "alto profundidad bloque": en em del texto que la rodea, y 1 si es display.
// Con medidas en em la imagen escala con el texto, como lo haría el MathML.
(async () => {
  await document.fonts.load('16px "MD Fira Math"');
  await document.fonts.ready;

  const info = [...document.querySelectorAll('math')].map(node => {
    const fs = parseFloat(getComputedStyle(node).fontSize);
    const block = node.getAttribute('display') === 'block';
    let depth = 0;
    if (!block) {
      // Una caja sin tamaño en la línea base da la distancia al fondo de la fórmula.
      const probe = document.createElement('span');
      probe.style.cssText = 'display:inline-block;width:0;height:0';
      node.before(probe);
      depth = node.getBoundingClientRect().bottom - probe.getBoundingClientRect().bottom;
      probe.remove();
    }
    return { fs, block, depth, node };
  });

  // Tamaño real de cada fórmula sola, con el mismo cuerpo de letra que tenía.
  const box = document.createElement('div');
  box.style.cssText = 'position:absolute;left:0;top:0;visibility:hidden;width:max-content;padding:1px;line-height:normal';
  document.body.appendChild(box);
  info.forEach(o => {
    const copy = o.node.cloneNode(true);
    copy.style.cssText = 'display:inline-block;margin:0';
    box.style.fontSize = o.fs + 'px';
    box.textContent = '';
    box.appendChild(copy);
    const r = box.getBoundingClientRect();
    o.w = r.width; o.h = r.height; o.copy = copy.cloneNode(true);
  });
  box.remove();

  document.body.textContent = '';
  const css = ['html,body{margin:0;padding:0}',
    '.f{width:max-content;padding:1px;break-after:page;line-height:normal}',
    '.f math{display:inline-block;margin:0}'];
  info.forEach((o, i) => {
    const d = document.createElement('div');
    d.className = 'f';
    d.style.fontSize = o.fs + 'px';
    d.style.page = 'p' + i;
    d.appendChild(o.copy);
    document.body.appendChild(d);
    css.push('@page p' + i + '{size:' + Math.ceil(o.w) + 'px ' + Math.ceil(o.h) + 'px;margin:0}');
  });
  const st = document.createElement('style');
  st.textContent = css.join('\n');
  document.head.appendChild(st);

  const meta = document.createElement('pre');
  meta.id = 'md-math-meta';
  meta.hidden = true;
  meta.textContent = info.map(o => [(o.h / o.fs).toFixed(4), ((o.depth + 1) / o.fs).toFixed(4), o.block ? 1 : 0].join(' ')).join('\n');
  document.body.appendChild(meta);
})();
