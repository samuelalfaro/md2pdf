// Respaldo SVG de las fórmulas MathML del EPUB. Lo ejecuta Chromium headless
// sobre el HTML que genera Pandoc; md2epub.sh lo carga con --dump-dom.
//   #pages  una fórmula por página, del tamaño de la fórmula (para imprimir a PDF).
//   #wrap   cada <math> pasa a <span class="md-mm">math</span> + <img class="md-fb">.
// Las medidas van en em: la imagen escala con el texto como lo haría el MathML.
(async () => {
  const mode = location.hash.slice(1);
  if (document.documentElement.dataset.mdMath) return;
  document.documentElement.dataset.mdMath = mode;
  await document.fonts.load('16px "MD Fira Math"');
  await document.fonts.ready;

  const maths = [...document.querySelectorAll('math')];
  const tex = m => (m.querySelector('annotation[encoding="application/x-tex"]') || {}).textContent || '';
  const info = maths.map(m => {
    const fs = parseFloat(getComputedStyle(m).fontSize);
    const block = m.getAttribute('display') === 'block';
    let depth = 0;
    if (!block) {
      // Una caja sin tamaño en la línea base da la distancia al fondo de la fórmula.
      const probe = document.createElement('span');
      probe.style.cssText = 'display:inline-block;width:0;height:0';
      m.before(probe);
      depth = m.getBoundingClientRect().bottom - probe.getBoundingClientRect().bottom;
      probe.remove();
    }
    return { fs, block, depth, node: m, tex: tex(m) };
  });

  const page = document.createElement('div');
  page.style.cssText = 'position:absolute;left:0;top:0;visibility:hidden;width:max-content;padding:1px;line-height:normal';
  document.body.appendChild(page);
  info.forEach(o => {
    const copy = o.node.cloneNode(true);
    copy.style.cssText = 'display:inline-block;margin:0';
    page.style.fontSize = o.fs + 'px';
    page.textContent = '';
    page.appendChild(copy);
    const r = page.getBoundingClientRect();
    o.w = r.width; o.h = r.height; o.copy = copy.cloneNode(true);
  });
  page.remove();

  if (mode === 'pages') {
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
  } else if (mode === 'wrap') {
    info.forEach((o, i) => {
      const wrap = document.createElement('span');
      wrap.className = 'md-mm';
      o.node.replaceWith(wrap);
      wrap.appendChild(o.node);
      const img = document.createElement('img');
      img.className = o.block ? 'md-fb md-fb-block' : 'md-fb';
      img.src = 'images/f' + i + '.svg';
      img.alt = o.tex;
      const h = (o.h / o.fs).toFixed(4) + 'em';
      img.setAttribute('style', 'height:' + h + (o.block ? '' : ';vertical-align:-' + ((o.depth + 1) / o.fs).toFixed(4) + 'em'));
      wrap.after(img);
    });
    document.querySelectorAll('script').forEach(s => s.remove());
    delete document.documentElement.dataset.mdMath;
  }
})();
