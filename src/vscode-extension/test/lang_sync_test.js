// Teste de sincronia: as listas de palavras do editor OLL (ofs/stdlib/oll_x11.ofs, destaque)
// e do formatador (ofs/tools/ofsfmt.ofs, classes de palavra) saem de src/vscode-extension/src/
// shared/lang.js. Se uma lista mudar la, este teste pega a divergencia.
//   node src/vscode-extension/test/lang_sync_test.js
'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const lang = require('../src/shared/lang');

const ROOT = path.resolve(__dirname, '..', '..', '..');
const OLL = path.join(ROOT, 'ofs', 'stdlib', 'oll_x11.ofs');
const FMT = path.join(ROOT, 'ofs', 'tools', 'ofsfmt.ofs');
// tipos primitivos: viram tipo (no OLL), nao palavra-chave; true/false/null sao valores
const PRIMITIVOS = ['u8', 'u16', 'u32', 'u64', 'i8', 'i16', 'i32', 'i64', 'f32', 'f64'];
const VALORES = ['true', 'false', 'null'];

// Palavras entre aspas de `ofs_str_eq(w, "x")` dentro de uma vein do arquivo.
function palavrasDaVein(src, nome) {
  const ini = src.indexOf(`vein ${nome}(`);
  assert.ok(ini >= 0, `vein ${nome} nao achada`);
  const fim = src.indexOf('\n    }\n', ini);
  const corpo = src.slice(ini, fim);
  return new Set([...corpo.matchAll(/ofs_str_eq\(w, "([A-Za-z_][A-Za-z0-9_]*)"\)/g)].map((m) => m[1]));
}

let passed = 0;
function check(name, fn) {
  fn();
  passed++;
  console.log(`ok: ${name}`);
}

const oll = fs.readFileSync(OLL, 'utf8');
const fmt = fs.readFileSync(FMT, 'utf8');

check('OLL: palavras-chave destacadas = KEYWORDS do lang.js (sem os primitivos)', () => {
  const got = palavrasDaVein(oll, 'is_keyword');
  const want = new Set(lang.KEYWORDS.filter((k) => !PRIMITIVOS.includes(k)));
  const falta = [...want].filter((k) => !got.has(k));
  const sobra = [...got].filter((k) => !want.has(k));
  assert.deepStrictEqual({ falta, sobra }, { falta: [], sobra: [] }, 'regenere is_keyword a partir do lang.js');
});

check('OLL: tipos destacados = TYPES do lang.js, mais conduit e o tema do editor', () => {
  const got = palavrasDaVein(oll, 'is_type_ident');
  const want = new Set([...lang.TYPES, 'conduit', 'OllX11Theme']);
  const falta = [...want].filter((k) => !got.has(k));
  const sobra = [...got].filter((k) => !want.has(k));
  assert.deepStrictEqual({ falta, sobra }, { falta: [], sobra: [] }, 'regenere is_type_ident a partir do lang.js');
});

check('OLL: as palavras novas pedidas estao destacadas', () => {
  const kw = palavrasDaVein(oll, 'is_keyword');
  for (const w of ['habit', 'impl', 'plume', 'assay', 'seismic', 'layout', 'match']) assert.ok(kw.has(w), w);
  const ty = palavrasDaVein(oll, 'is_type_ident');
  for (const w of ['Map', 'Conduit', 'Clasp', 'conduit', 'ingot', 'rune']) assert.ok(ty.has(w), w);
});

check('formatador: toda palavra-chave do lang.js tem classe (fm_kwclass), exceto tipos e valores', () => {
  const ini = fmt.indexOf('vein fm_kwclass(');
  const fim = fmt.indexOf('\n}\n', ini);
  const corpo = fmt.slice(ini, fim);
  const got = new Set([...corpo.matchAll(/ofs_str_eq\(w, "([A-Za-z_][A-Za-z0-9_]*)"\)/g)].map((m) => m[1]));
  const falta = lang.KEYWORDS.filter((k) => !PRIMITIVOS.includes(k) && !VALORES.includes(k) && !got.has(k));
  assert.deepStrictEqual(falta, [], 'acrescente em fm_kwclass do ofsfmt.ofs');
});

check('formatador: habit entra como bloco (junto de impl) e conduit nao vira palavra-chave', () => {
  assert.ok(/ofs_str_eq\(w, "monolith"\) \|\| ofs_str_eq\(w, "impl"\) \|\| ofs_str_eq\(w, "habit"\)/.test(fmt), 'habit fora do bloco');
  assert.ok(!lang.KEYWORDS.includes('conduit'));
});

console.log(`lang_sync: ${passed} verificacoes ok`);
