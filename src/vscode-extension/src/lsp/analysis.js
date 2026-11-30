// Analise de um arquivo .ofs pelo compilador, para o servidor LSP.
//
// Dois comandos do compilador, sempre com OFS_SEMI=off (nunca reescreve o fonte):
//   check   (OFS_PROGRESS=json): diagnosticos de sintaxe, semantica e tipo, uma linha JSON cada;
//   symbols: indice de definicoes e referencias (ver docs/TOOLS.md, "ofs symbols").
// Texto nao salvo: grava um temporario ao lado do original (mesmo diretorio, para os
// attach relativos resolverem), analisa e apaga no fim.
//
// Colunas do compilador: 1-based, em CARACTERES (code points, UTF-8 decodificado) e
// no INICIO do token. Aqui tudo vira indices UTF-16 de linha (o que o LSP usa).
//
// Ids: o compilador monta `arquivo:linha:coluna:nome` com o arquivo relativo a pasta de
// compilacao. Aqui viram caminho absoluto, para que o mesmo simbolo tenha o mesmo id em
// qualquer arquivo do projeto (ver mergeIndexes e findAttachers).

'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const cp = require('child_process');
const lang = require('../shared/lang');

const TIMEOUT_MS = 60000;
const MAX_BUFFER = 16 * 1024 * 1024;
const SKIP_DIRS = new Set(['node_modules', 'dist', 'bootstrap', 'stdlib', 'build', 'out', 'target']);

function readDisk(file) {
  try {
    return fs.readFileSync(file, 'utf8');
  } catch (_err) {
    return null;
  }
}

// Roda um comando do compilador e devolve { code, stdout, stderr }.
function runProcess(command, args, env, cwd) {
  return new Promise((resolve) => {
    const child = cp.spawn(command, args, { cwd, env, stdio: ['ignore', 'pipe', 'pipe'] });
    let stdout = '';
    let stderr = '';
    let size = 0;
    const timer = setTimeout(() => child.kill('SIGKILL'), TIMEOUT_MS);
    child.stdout.on('data', (d) => {
      size += d.length;
      if (size <= MAX_BUFFER) stdout += d.toString('utf8');
    });
    child.stderr.on('data', (d) => {
      if (stderr.length < MAX_BUFFER) stderr += d.toString('utf8');
    });
    child.on('error', (err) => {
      clearTimeout(timer);
      resolve({ code: -1, stdout, stderr: stderr + String(err && err.message) });
    });
    child.on('close', (code) => {
      clearTimeout(timer);
      resolve({ code, stdout, stderr });
    });
  });
}

// `compiler` e o launcher `ofs` (roda com bash) ou um binario ofscc (chamado direto).
function compilerRun(compiler, mode, file, extraEnv) {
  const env = { ...process.env, OFS_SEMI: 'off', NO_COLOR: '1', OFS_ANIM: '0', ...extraEnv };
  const base = path.basename(compiler).toLowerCase();
  if (base.startsWith('ofscc')) {
    if (!env.OFS_STDLIB_PATH) {
      const dir = path.dirname(compiler);
      for (const c of [path.join(dir, 'stdlib'), path.join(dir, '..', 'stdlib')]) {
        if (fs.existsSync(c)) {
          env.OFS_STDLIB_PATH = c;
          break;
        }
      }
    }
    return runProcess(compiler, [], { ...env, OFSCC_MODE: mode, OFSCC_INPUT: file }, path.dirname(file));
  }
  return runProcess('bash', [compiler, mode, file], env, path.dirname(file));
}

// Converte uma coluna em caracteres (0-based, code points) de uma linha para indice UTF-16.
function charToUnit(lineText, charIndex) {
  if (charIndex <= 0) return 0;
  let units = 0;
  let n = 0;
  for (const ch of lineText) {
    if (n === charIndex) break;
    units += ch.length;
    n++;
  }
  return units;
}

const WORD = /[A-Za-z0-9_]/;

// Intervalo de um diagnostico: col aponta para o inicio do token (em caracteres).
function diagnosticRange(lines, line, col, context) {
  const line0 = Math.max(0, (line || 1) - 1);
  const text = lines[line0];
  if (text === undefined || !col) {
    return { start: { line: line0, character: 0 }, end: { line: line0, character: 1 } };
  }
  const startCh = charToUnit(text, col - 1);
  let endCh;
  const tokenMatch = /token encontrado: '(.*)'/.exec(context || '');
  const token = tokenMatch ? tokenMatch[1] : '';
  if (token && text.startsWith(token, startCh)) {
    endCh = startCh + token.length;
  } else if (WORD.test(text[startCh] || '')) {
    endCh = startCh;
    while (endCh < text.length && WORD.test(text[endCh])) endCh++;
  } else {
    endCh = startCh + 1;
  }
  return { start: { line: line0, character: startCh }, end: { line: line0, character: endCh } };
}

// Troca os caminhos do temporario pelos do arquivo original (em qualquer string).
function remapper(orig, tmp) {
  const tmpBase = path.basename(tmp);
  const origBase = path.basename(orig);
  const fix = (s) => {
    if (typeof s !== 'string') return s;
    return s.split(tmp).join(orig).split(tmpBase).join(origBase);
  };
  return fix;
}

// Le o JSON de check (uma linha por evento) e devolve so os diagnosticos.
function parseCheckDiagnostics(stdout) {
  const out = [];
  for (const raw of stdout.split('\n')) {
    const line = raw.trim();
    if (!line.startsWith('{')) continue;
    let obj;
    try {
      obj = JSON.parse(line);
    } catch (_err) {
      continue;
    }
    if (obj.kind === 'diagnostic') out.push(obj);
  }
  return out;
}

function parseSymbolsJson(stdout) {
  const start = stdout.indexOf('{');
  if (start < 0) return null;
  try {
    return JSON.parse(stdout.slice(start));
  } catch (_err) {
    return null;
  }
}

// Linhas de um arquivo: o texto dado para `file` e o do disco para os outros.
function linesFor(file, text) {
  const cache = new Map();
  return (f) => {
    if (!cache.has(f)) {
      if (f === file) {
        cache.set(f, text.split(/\r?\n/));
      } else {
        const t = readDisk(f);
        cache.set(f, t === null ? [] : t.split(/\r?\n/));
      }
    }
    return cache.get(f);
  };
}

// Roda `fn(alvo, fix)` com o texto no lugar do arquivo: se o texto difere do disco, grava um
// temporario ao lado (para os attach relativos) e apaga no fim.
async function withTemp(file, text, tag, fn) {
  const disk = readDisk(file);
  let target = file;
  let tmp = null;
  if (disk !== text) {
    const dir = path.dirname(file);
    const dirOk = fs.existsSync(dir) && (() => { try { fs.accessSync(dir, fs.constants.W_OK); return true; } catch (_e) { return false; } })();
    const folder = dirOk ? dir : os.tmpdir();
    tmp = path.join(folder, `.${path.basename(file, '.ofs')}.lsp-${process.pid}-${tag}.ofs`);
    fs.writeFileSync(tmp, text, 'utf8');
    target = tmp;
  }
  const fix = tmp ? remapper(file, tmp) : (s) => s;
  try {
    return await fn(target, fix);
  } finally {
    if (tmp) {
      try {
        fs.rmSync(tmp, { force: true });
      } catch (_err) {
        // o temporario sai do disco no proximo sucesso; nada mais a fazer
      }
    }
  }
}

// Analisa um texto (o do editor) como se fosse o arquivo `file`.
// Devolve { diagnostics: Map<arquivo, Diagnostic[]>, index } ou null se o compilador nao rodou.
async function analyze(compiler, file, text, tag) {
  return withTemp(file, text, tag, async (target, fix) => {
    const chk = await compilerRun(compiler, 'check', target, { OFS_PROGRESS: 'json' });
    const sym = await compilerRun(compiler, 'symbols', target, {});
    const linesOf = linesFor(file, text);

    const diagnostics = new Map();
    const add = (f, d) => {
      if (!diagnostics.has(f)) diagnostics.set(f, []);
      diagnostics.get(f).push(d);
    };
    for (const raw of parseCheckDiagnostics(chk.stdout)) {
      const f = fix(raw.file) || file;
      const abs = path.isAbsolute(f) ? f : path.resolve(path.dirname(file), f);
      const lines = linesOf(abs);
      const range = diagnosticRange(lines, raw.line, raw.col, fix(raw.context));
      const severity = raw.level === 'fault' ? 1 : raw.level === 'warn' ? 2 : 3;
      let message = fix(raw.msg) || 'erro';
      if (raw.hint) message += `\n${fix(raw.hint)}`;
      add(abs, { range, severity, source: 'ofs', code: raw.category, message: message.trim() });
    }

    let index = null;
    const sj = parseSymbolsJson(sym.stdout);
    if (sj) index = buildIndex(sj, { file, dir: path.dirname(file), fix, linesOf });
    if (!index && chk.code === -1) return null;
    return { diagnostics, index };
  });
}

// Indice de simbolos de um texto (sem diagnosticos): usado para os arquivos do projeto que
// anexam o arquivo aberto. Devolve null se o `symbols` nao der JSON.
async function symbolsOf(compiler, file, text, tag) {
  return withTemp(file, text, tag, async (target, fix) => {
    const sym = await compilerRun(compiler, 'symbols', target, {});
    const sj = parseSymbolsJson(sym.stdout);
    if (!sj) return null;
    return buildIndex(sj, { file, dir: path.dirname(file), fix, linesOf: linesFor(file, text) });
  });
}

// `arquivo:linha:coluna:nome` com o arquivo em caminho absoluto (o do compilador e relativo).
function canonId(raw, dir) {
  const m = /^(.*):(\d+):(\d+):([^:]*)$/.exec(raw);
  if (!m) return raw;
  const f = path.isAbsolute(m[1]) ? m[1] : path.resolve(dir, m[1]);
  return `${f}:${m[2]}:${m[3]}:${m[4]}`;
}

// Indice: definicoes e referencias com posicao em indices UTF-16 e ids canonicos.
function buildIndex(sj, { file, dir, fix, linesOf }) {
  const absOf = (f) => {
    const g = fix(f) || file;
    return path.isAbsolute(g) ? g : path.resolve(dir, g);
  };
  const canon = (raw) => canonId(fix(raw), dir);
  const posOf = (f, line, col, length, name) => {
    const lines = linesOf(f);
    const text = lines[line - 1] || '';
    const ch = charToUnit(text, col - 1);
    const len = name ? name.length : (length || 1);
    return { file: f, line0: line - 1, ch0: ch, len };
  };
  const defs = [];
  const byId = new Map();
  for (const d of sj.definitions || []) {
    const def = {
      id: canon(d.id),
      name: d.name,
      kind: d.kind,
      signature: d.signature || '',
      container: d.container || '',
      local: !!d.local,
      ...posOf(absOf(d.file), d.line, d.col, d.length, d.name)
    };
    defs.push(def);
    byId.set(def.id, def);
  }
  const refs = [];
  for (const r of sj.references || []) {
    refs.push({
      name: r.name,
      role: r.role,
      def: r.def ? canon(r.def) : null,
      ...posOf(absOf(r.file), r.line, r.col, r.length, r.name)
    });
  }
  return { file, defs, refs, byId, linesOf };
}

// Une indices (o primeiro tem a precedencia): cada definicao aparece uma vez (pelo id), cada
// referencia uma vez (pela posicao).
function mergeIndexes(list) {
  const items = list.filter(Boolean);
  if (!items.length) return null;
  const defs = [];
  const byId = new Map();
  const refs = [];
  const seenRef = new Set();
  for (const ix of items) {
    for (const d of ix.defs) {
      if (byId.has(d.id)) continue;
      byId.set(d.id, d);
      defs.push(d);
    }
    for (const r of ix.refs) {
      const k = `${r.file}:${r.line0}:${r.ch0}`;
      if (seenRef.has(k)) continue;
      seenRef.add(k);
      refs.push(r);
    }
  }
  return { file: items[0].file, defs, refs, byId, linesOf: items[0].linesOf };
}

// Todos os .ofs da pasta do projeto (sem ocultos, dependencias nem a stdlib), com teto.
function listOfs(root, maxFiles) {
  const out = [];
  const stack = [{ dir: root, depth: 0 }];
  while (stack.length && out.length < maxFiles) {
    const { dir, depth } = stack.pop();
    let entries;
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch (_err) {
      continue;
    }
    for (const e of entries) {
      if (e.name.startsWith('.')) continue;
      const p = path.join(dir, e.name);
      if (e.isDirectory()) {
        if (depth < 8 && !SKIP_DIRS.has(e.name)) stack.push({ dir: p, depth: depth + 1 });
      } else if (e.isFile() && e.name.endsWith('.ofs')) {
        out.push(p);
      }
    }
  }
  return out;
}

// Os caminhos que um texto anexa por arquivo: attach {F:caminho} (ou #attach / $attach).
const ATTACH_RE = /^[ \t]*(?:#|\$)?attach[ \t]*\{[ \t]*F:[ \t]*([^}]+?)[ \t]*\}/gm;
function attachTargets(text, dir) {
  const out = [];
  ATTACH_RE.lastIndex = 0;
  let m;
  while ((m = ATTACH_RE.exec(text)) !== null) out.push(path.resolve(dir, m[1]));
  return out;
}

// Arquivos do projeto que anexam `target`, direta ou indiretamente (ate 4 niveis).
// `textOf(f)` devolve o texto (o do editor, se estiver aberto; senao o do disco) ou null.
function findAttachers(root, target, textOf, maxFiles = 3000) {
  const files = listOfs(root, maxFiles).filter((f) => f !== target);
  const needed = new Set([target]);
  const found = [];
  let changed = true;
  for (let round = 0; changed && round < 4; round++) {
    changed = false;
    for (const f of files) {
      if (needed.has(f)) continue;
      const text = textOf(f);
      if (!text) continue;
      if (attachTargets(text, path.dirname(f)).some((t) => needed.has(t))) {
        needed.add(f);
        found.push(f);
        changed = true;
      }
    }
  }
  return found;
}

// Diagnosticos de um arquivo: a chave e para deduplicar a mesma mensagem vinda de duas analises.
function diagKey(d) {
  const r = d.range;
  return `${r.start.line}:${r.start.character}:${r.end.character}:${d.severity}:${d.message}`;
}

// Documentacao: o bloco `//` contiguo logo acima da declaracao (ou um /** */).
function docAbove(lines, defLine0) {
  let i = defLine0 - 1;
  if (i >= 0 && /\*\/\s*$/.test(lines[i])) {
    let j = i;
    while (j >= 0 && !/\/\*\*/.test(lines[j])) j--;
    if (j >= 0) {
      const body = lines.slice(j, i + 1).join('\n')
        .replace(/^\s*\/\*\*?/, '')
        .replace(/\*\/\s*$/, '')
        .split('\n').map((l) => l.replace(/^\s*\* ?/, '')).join('\n');
      return body.trim();
    }
  }
  const out = [];
  while (i >= 0) {
    const t = lines[i].trim();
    if (!t.startsWith('//')) break;
    if (/^\/\/\s*(-{3,}|─)/.test(t)) {
      i--;
      continue;
    }
    out.unshift(t.replace(/^\/\/ ?/, ''));
    i--;
  }
  return out.join('\n').trim();
}

// Texto da doc em markdown: resumo, @param, @returns e @example.
function docToMarkdown(raw) {
  if (!raw) return '';
  const parts = [];
  const params = [];
  let returns = '';
  let example = null;
  const summary = [];
  for (const line of raw.split('\n')) {
    if (example !== null) {
      example.push(line.replace(/^ {2}/, ''));
      continue;
    }
    const p = /^@param\s+(\S+)\s*(.*)$/.exec(line);
    if (p) { params.push([p[1], p[2]]); continue; }
    const r = /^@returns?\s*(.*)$/.exec(line);
    if (r) { returns = r[1]; continue; }
    if (/^@example\b/.test(line)) { example = []; continue; }
    if (params.length || returns) {
      if (line.trim() === '') continue;
    }
    summary.push(line);
  }
  const s = summary.join('\n').trim();
  if (s) parts.push(s);
  if (params.length) parts.push(params.map(([n, t]) => `- \`${n}\` ${t}`).join('\n'));
  if (returns) parts.push(`**Retorna:** ${returns}`);
  if (example !== null) {
    const code = example.join('\n').replace(/\s+$/, '');
    if (code.trim()) parts.push('```ofs\n' + code + '\n```');
  }
  return parts.join('\n\n');
}

const KIND_NAMES = {
  vein: 'função', core: 'entrada', forge: 'variável', const: 'constante', monolith: 'estrutura',
  field: 'campo', strata: 'enum', variant: 'variante', method: 'método', namespace: 'namespace',
  extern: 'externa', rift: 'externa', attach: 'módulo', param: 'parâmetro'
};

// O item do indice sob (linha, caractere) do arquivo, se houver.
function itemAt(index, file, line0, ch) {
  const hit = (it) => it.file === file && it.line0 === line0 && ch >= it.ch0 && ch <= it.ch0 + it.len;
  return index.refs.find(hit) || index.defs.find(hit) || null;
}

// Definicao resolvida do item (ou null).
function definitionOf(index, item) {
  if (!index || !item) return null;
  if (item.def !== undefined && item.def !== null && item.def !== '') {
    return index.byId.get(item.def) || null;
  }
  if (item.id !== undefined) return item;
  return null;
}

function hoverFor(index, file, lines, item, def) {
  const kind = KIND_NAMES[def.kind] || def.kind;
  const head = `**${def.name}** *(${kind})*`;
  const callable = def.kind === 'vein' || def.kind === 'core' || def.kind === 'method';
  const shown = def.signature ? (callable ? `${def.name}${def.signature}` : `${def.name}: ${def.signature}`) : '';
  const sig = shown ? `\n\n\`\`\`ofs\n${shown}\n\`\`\`` : '';
  const defLines = def.file === file ? lines : index.linesOf(def.file);
  const doc = docToMarkdown(docAbove(defLines, def.line0));
  return `${head}${sig}${doc ? `\n\n${doc}` : ''}`;
}

// Tipo de uma variavel (`owner`) para o autocompletar de membros: a assinatura do indice
// quando ela existe; senao a anotacao `owner: Tipo` mais proxima, acima da linha do cursor.
function tipoDe(index, lines, owner, line0) {
  const def = index.defs.find((d) => d.name === owner && d.signature && !d.container && d.kind !== 'vein');
  if (def && /^[A-Za-z_][A-Za-z0-9_]*$/.test(def.signature)) return def.signature;
  const re = new RegExp(`\\b${owner}\\s*:\\s*([A-Za-z_][A-Za-z0-9_]*)`);
  for (let i = Math.min(line0, lines.length - 1); i >= 0; i--) {
    const m = re.exec(lines[i] || '');
    if (m) return m[1];
  }
  return null;
}

// Itens do autocompletar para uma posicao.
function completionItems(index, file, lines, pos, linePrefix) {
  const KIND = { vein: 3, core: 3, forge: 6, const: 21, monolith: 7, field: 5, strata: 13, variant: 20, method: 2, namespace: 9, extern: 3, rift: 3, attach: 9, param: 6 };
  const items = [];
  const seen = new Set();
  const push = (label, kind, detail) => {
    const key = `${label}|${kind}`;
    if (seen.has(key)) return;
    seen.add(key);
    items.push({ label, kind, detail });
  };

  const member = /([A-Za-z_][A-Za-z0-9_]*)\.[A-Za-z0-9_]*$/.exec(linePrefix);
  if (member) {
    const owner = member[1];
    // Campos e metodos do tipo de `owner`: `forge p: Ponto` (sem inicializador o indice
    // nao guarda o tipo, so o texto) e metodos com container `impl Ponto`.
    const tipo = tipoDe(index, lines, owner, pos.line);
    const donos = new Set([owner]);
    if (tipo) {
      donos.add(tipo);
      donos.add(`impl ${tipo}`);
    }
    for (const d of index.defs) {
      if (donos.has(d.container)) push(d.name, KIND[d.kind] || 6, d.signature || d.kind);
    }
    for (const d of index.defs) {
      if (d.name === owner && d.signature && d.kind !== 'vein') {
        for (const f of index.defs) {
          if (f.container === d.signature || f.container === `impl ${d.signature}`) push(f.name, KIND[f.kind] || 5, f.signature || f.kind);
        }
      }
    }
    return items;
  }

  if (/\b(?:attach|import)\s*\{\s*[\w.-]*$/.test(linePrefix)) {
    for (const m of lang.MODULES) push(m, 9, lang.MODULE_DOCS[m] || 'módulo OFS');
    return items;
  }

  for (const d of index.defs) {
    if (d.container) continue;
    if (d.local) {
      if (d.file === file && d.line0 <= pos.line) push(d.name, KIND[d.kind] || 6, d.kind);
    } else {
      push(d.name, KIND[d.kind] || 6, d.signature || d.kind);
    }
  }
  for (const k of lang.KEYWORDS) push(k, 14, 'palavra-chave');
  for (const t of lang.TYPES) push(t, 25, 'tipo');
  for (const b of [...lang.BUILTINS, ...lang.LOW_LEVEL_INTRINSICS]) push(b, 3, 'função embutida');
  for (const s of lang.STDLIB_COMPLETIONS) push(s, 3, 'função da stdlib');
  return items;
}

// Confere se o compilador serve ao LSP: `symbols` tem que devolver o indice em JSON.
// Usado antes de subir o servidor na extensao (um compilador antigo deixaria tudo vazio).
async function probe(compiler) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ofs-lsp-probe-'));
  try {
    const file = path.join(dir, 'probe.ofs');
    fs.writeFileSync(file, 'core main() {\n    echo(1)\n}\n', 'utf8');
    const r = await compilerRun(compiler, 'symbols', file, {});
    return r.stdout.includes('"kind":"symbols"');
  } catch (_err) {
    return false;
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

module.exports = {
  probe,
  analyze,
  symbolsOf,
  mergeIndexes,
  findAttachers,
  attachTargets,
  canonId,
  itemAt,
  definitionOf,
  hoverFor,
  completionItems,
  docAbove,
  docToMarkdown,
  charToUnit,
  diagnosticRange,
  diagKey,
  readDisk,
  compilerRun,
  KIND_NAMES
};
