#!/usr/bin/env node
'use strict';

const { spawnSync } = require('node:child_process');
const { pathToFileURL } = require('node:url');
const path = require('node:path');

const [html, pdf, chromium = 'chromium'] = process.argv.slice(2);

if (!html || !pdf) {
  console.error('Uso: node md2pdf-chromium.js entrada.html salida.pdf [chromium]');
  process.exit(2);
}

const result = spawnSync(chromium, [
  '--headless',
  '--no-sandbox',
  '--disable-gpu',
  '--disable-dev-shm-usage',
  '--disable-background-networking',
  '--disable-extensions',
  '--no-first-run',
  '--no-pdf-header-footer',
  `--print-to-pdf=${path.resolve(pdf)}`,
  pathToFileURL(path.resolve(html)).href
], { stdio: 'inherit' });

if (result.error) {
  console.error(`Error al ejecutar Chromium: ${result.error.message}`);
  process.exit(1);
}

if (result.status !== 0) {
  process.exit(result.status ?? 1);
}

