#!/usr/bin/env node
// Servidor LSP do OFS (Language Server Protocol) por stdio, sem dependencias.
// Lancado por `ofs lsp` (src/packaging/linux/ofs) ou pelo cliente da extensao (lsp/client.js).
//
// Compilador: OFS_LSP_COMPILER (ou initializationOptions.compiler): o launcher `ofs`
// ou um ofscc. Sem nenhum, usa o launcher do repositorio (src/packaging/linux/ofs).
//
// Capacidades: textDocument sync completo; diagnosticos (check em JSON); definicao,
// referencias, renomear (com prepareRename), completar e hover (doc dos `//` acima).
// Uma analise de cada vez (fila) e com debounce de 350 ms na digitacao.

'use strict';

const fs = require('fs');
const path = require('path');
const { fileURLToPath, pathToFileURL } = require('url');
const { FrameReader, frame } = require('../shared/jsonrpc');
const lang = require('../shared/lang');
const analysis = require('./analysis');

const DEBOUNCE_MS = 350;
const IDENT_RE = /^[A-Za-z_][A-Za-z0-9_]*$/;

let compiler = null;
let workspaceRoot = null;
let shuttingDown = false;
const docs = new Map(); // caminho -> documento
let tagSeq = 0;

function send(obj) {
  process.stdout.write(frame(obj));
}
function respond(id, result) {
  send({ jsonrpc: '2.0', id, result: result === undefined ? null : result });
}
function respondError(id, code, message) {
  send({ jsonrpc: '2.0', id, error: { code, message } });
}
function notify(method, params) {
  send({ jsonrpc: '2.0', method, params });
}
function log(message) {
  process.stderr.write(`[ofs-lsp] ${message}\n`);
}

function defaultCompiler() {
  const launcher = path.resolve(__dirname, '..', '..', '..', 'packaging', 'linux', 'ofs');
  return fs.existsSync(launcher) ? launcher : null;
}

// Fila: uma analise de cada vez (o compilador e pesado; nada em paralelo).
const queue = [];
let busy = false;
function enqueue(job) {
  queue.push(job);
  pump();
}
async function pump() {
  if (busy) return;
  busy = true;
  while (queue.length) {
    const job = queue.shift();
    try {
      await job();
    } catch (err) {
      log(`analise falhou: ${err && err.stack ? err.stack : err}`);
    }
  }
  busy = false;
}

function docFor(uri) {
  let file;
  try {
    file = fileURLToPath(uri);
  } catch (_err) {
    return null;
  }
  return docs.get(file) || null;
}

function isOfsUri(uri) {
  return typeof uri === 'string' && uri.startsWith('file:') && uri.endsWith('.ofs');
}

function scheduleAnalysis(doc, delay) {
  clearTimeout(doc.timer);
  doc.timer = setTimeout(() => {
    doc.timer = null;
    enqueue(() => analyzeDoc(doc));
  }, delay);
}

// Diagnosticos por arquivo: cada analise (uma por arquivo aberto) contribui com a sua lista,
// por arquivo afetado. Arquivo aberto: vale so a propria analise (o texto do editor e o mais
// novo; a analise de quem o anexa le o disco). Arquivo fechado: a uniao das contribuicoes.
const diagBySource = new Map(); // arquivo -> Map(arquivo da analise -> Diagnostic[])

function mergedDiagnostics(file) {
  const bySrc = diagBySource.get(file);
  if (!bySrc) return [];
  const lists = docs.has(file) ? [bySrc.get(file) || []] : [...bySrc.values()];
  const seen = new Set();
  const out = [];
  for (const d of lists.flat()) {
    const k = analysis.diagKey(d);
    if (seen.has(k)) continue;
    seen.add(k);
    out.push(d);
  }
  return out;
}

function publishFiles(files) {
  for (const f of files) {
    notify('textDocument/publishDiagnostics', { uri: pathToFileURL(f).href, diagnostics: mergedDiagnostics(f) });
  }
}

// Troca as contribuicoes de uma analise (`source`) e publica os arquivos que mudaram.
function setSourceDiagnostics(source, perFile) {
  const affected = new Set([source]);
  for (const [file, bySrc] of diagBySource) {
    if (bySrc.delete(source)) affected.add(file);
    if (bySrc.size === 0) diagBySource.delete(file);
  }
  for (const [file, list] of perFile) {
    if (!list.length) continue;
    if (!diagBySource.has(file)) diagBySource.set(file, new Map());
    diagBySource.get(file).set(source, list);
    affected.add(file);
  }
  publishFiles(affected);
}

async function analyzeDoc(doc) {
  if (shuttingDown || !compiler) return;
  const version = doc.version;
  const text = doc.text;
  const tag = ++tagSeq;
  const res = await analysis.analyze(compiler, doc.file, text, tag);
  if (docs.get(doc.file) !== doc || doc.version !== version) return; // ja mudou ou fechou
  if (!res) return;
  if (res.index) doc.index = res.index;
  setSourceDiagnostics(doc.file, res.diagnostics);
}

// Indice do projeto para o rename e as referencias: o do arquivo aberto mais o de cada
// arquivo do workspace que o anexa (direta ou indiretamente), lido do editor ou do disco.
async function projectIndex(doc) {
  const parts = [doc.index];
  if (compiler && workspaceRoot && inWorkspace(doc.file)) {
    const textOf = (f) => {
      const open = docs.get(f);
      return open ? open.text : analysis.readDisk(f);
    };
    for (const f of analysis.findAttachers(workspaceRoot, doc.file, textOf)) {
      const text = textOf(f);
      if (text === null) continue;
      const ix = await analysis.symbolsOf(compiler, f, text, ++tagSeq);
      if (ix) parts.push(ix);
    }
  }
  return analysis.mergeIndexes(parts);
}

// Linhas do texto atual de um arquivo (o do editor se estiver aberto, senao o do disco).
function linesText(file, cache) {
  if (!cache.has(file)) {
    const open = docs.get(file);
    const text = open ? open.text : analysis.readDisk(file);
    cache.set(file, text === null ? [] : text.split(/\r?\n/));
  }
  return cache.get(file);
}

function openDoc(item) {
  let file;
  try {
    file = fileURLToPath(item.uri);
  } catch (_err) {
    return;
  }
  const doc = { file, uri: item.uri, text: item.text, version: item.version || 0, timer: null, index: null };
  docs.set(file, doc);
  enqueue(() => analyzeDoc(doc));
}

function closeDoc(uri) {
  const doc = docFor(uri);
  if (!doc) return;
  clearTimeout(doc.timer);
  docs.delete(doc.file);
  setSourceDiagnostics(doc.file, new Map());
}

// Posicao LSP -> item do indice (ou null). Usa o indice do ultimo analise bom.
function itemFor(doc, position) {
  if (!doc || !doc.index) return null;
  return analysis.itemAt(doc.index, doc.file, position.line, position.character);
}

function locationOf(def) {
  return {
    uri: pathToFileURL(def.file).href,
    range: {
      start: { line: def.line0, character: def.ch0 },
      end: { line: def.line0, character: def.ch0 + def.len }
    }
  };
}

function inWorkspace(file) {
  if (!workspaceRoot) return true;
  const rel = path.relative(workspaceRoot, file);
  return !rel.startsWith('..') && !path.isAbsolute(rel);
}

function isStdlibFile(file) {
  return file.split(path.sep).includes('stdlib');
}

function handleRequest(msg) {
  const { id, method, params } = msg;
  switch (method) {
    case 'initialize': {
      const opts = (params && params.initializationOptions) || {};
      compiler = opts.compiler || process.env.OFS_LSP_COMPILER || process.env.OFS_BIN || defaultCompiler();
      if (params && params.rootUri) {
        try {
          workspaceRoot = fileURLToPath(params.rootUri);
        } catch (_err) {
          workspaceRoot = null;
        }
      }
      if (!compiler) log('nenhum compilador encontrado: defina OFS_LSP_COMPILER');
      respond(id, {
        capabilities: {
          textDocumentSync: { openClose: true, change: 1, save: { includeText: false } },
          definitionProvider: true,
          referencesProvider: true,
          renameProvider: { prepareProvider: true },
          completionProvider: { triggerCharacters: ['.', '{'] },
          hoverProvider: true
        },
        serverInfo: { name: 'ofs-lsp', version: '2.0.0' }
      });
      return;
    }
    case 'shutdown':
      shuttingDown = true;
      respond(id, null);
      return;
    case 'textDocument/definition': {
      const doc = docFor(params.textDocument.uri);
      const def = analysis.definitionOf(doc && doc.index, itemFor(doc, params.position));
      respond(id, def ? [locationOf(def)] : null);
      return;
    }
    case 'textDocument/references':
      // o projeto inteiro: arquivos do workspace que anexam este (ver projectIndex)
      enqueue(async () => {
        const doc = docFor(params.textDocument.uri);
        if (!doc) return respond(id, []);
        const item = itemFor(doc, params.position);
        const idx = await projectIndex(doc);
        const def = analysis.definitionOf(idx, item);
        if (!def) return respond(id, []);
        const out = [];
        if (!params.context || params.context.includeDeclaration !== false) out.push(locationOf(def));
        for (const r of idx.refs) {
          if (r.def === def.id) out.push(locationOf(r));
        }
        return respond(id, out);
      });
      return;
    case 'textDocument/prepareRename': {
      const doc = docFor(params.textDocument.uri);
      const item = itemFor(doc, params.position);
      const def = analysis.definitionOf(doc && doc.index, item);
      const refusal = renameRefusal(def, '');
      if (refusal) return respondError(id, -32803, refusal);
      const ref = item;
      return respond(id, {
        range: { start: { line: ref.line0, character: ref.ch0 }, end: { line: ref.line0, character: ref.ch0 + ref.len } },
        placeholder: def.name
      });
    }
    case 'textDocument/rename':
      enqueue(async () => {
        const doc = docFor(params.textDocument.uri);
        if (!doc) return respondError(id, -32803, 'o arquivo não está aberto');
        const item = itemFor(doc, params.position);
        const idx = await projectIndex(doc);
        const def = analysis.definitionOf(idx, item);
        const refusal = renameRefusal(def, params.newName);
        if (refusal) return respondError(id, -32803, refusal);
        // cada ocorrencia tem que estar onde o compilador disse, com o nome antigo; se nao
        // estiver (genero instanciado, arquivo mudou sem salvar), nao mexe em nada
        const occ = [def];
        for (const r of idx.refs) if (r.def === def.id) occ.push(r);
        const lines = new Map();
        const seen = new Set();
        const changes = {};
        for (const it of occ) {
          const at = `${it.file}:${it.line0}:${it.ch0}`;
          if (seen.has(at)) continue;
          seen.add(at);
          const text = (linesText(it.file, lines)[it.line0] || '').substr(it.ch0, it.len);
          if (text !== def.name) {
            return respondError(id, -32803, `não renomeio: em ${path.basename(it.file)}:${it.line0 + 1} o texto não é '${def.name}' (genérico instanciado, ou o arquivo mudou sem salvar)`);
          }
          const uri = pathToFileURL(it.file).href;
          (changes[uri] = changes[uri] || []).push({
            range: { start: { line: it.line0, character: it.ch0 }, end: { line: it.line0, character: it.ch0 + it.len } },
            newText: params.newName
          });
        }
        return respond(id, { changes });
      });
      return;
    case 'textDocument/completion': {
      const doc = docFor(params.textDocument.uri);
      if (!doc || !doc.index) return respond(id, []);
      const lines = doc.text.split(/\r?\n/);
      const linePrefix = (lines[params.position.line] || '').slice(0, params.position.character);
      const items = analysis.completionItems(doc.index, doc.file, lines, params.position, linePrefix);
      return respond(id, items.map((it) => ({ label: it.label, kind: it.kind, detail: it.detail })));
    }
    case 'textDocument/hover': {
      const doc = docFor(params.textDocument.uri);
      const lines = doc ? doc.text.split(/\r?\n/) : [];
      const item = itemFor(doc, params.position);
      const def = analysis.definitionOf(doc && doc.index, item);
      if (def) {
        const range = { start: { line: item.line0, character: item.ch0 }, end: { line: item.line0, character: item.ch0 + item.len } };
        return respond(id, { contents: { kind: 'markdown', value: analysis.hoverFor(doc.index, doc.file, lines, item, def) }, range });
      }
      const word = wordAt(lines, params.position);
      const hd = word && lang.HOVER_DOCS[word];
      if (!hd) return respond(id, null);
      const md = `**${word}**\n\n${hd.description}\n\n${hd.context ? `**Contexto:** ${hd.context}\n\n` : ''}Exemplo:\n\n\`\`\`ofs\n${hd.example}\n\`\`\``;
      return respond(id, { contents: { kind: 'markdown', value: md } });
    }
    default:
      if (id !== undefined) respondError(id, -32601, `metodo sem suporte: ${method}`);
  }
}

function wordAt(lines, pos) {
  const t = lines[pos.line] || '';
  let s = pos.character;
  let e = pos.character;
  while (s > 0 && /[A-Za-z0-9_]/.test(t[s - 1])) s--;
  while (e < t.length && /[A-Za-z0-9_]/.test(t[e])) e++;
  return e > s ? t.slice(s, e) : '';
}

function renameRefusal(def, newName) {
  if (!def) return 'este símbolo não tem definição conhecida (renomear só funciona em nomes definidos no código)';
  if (!inWorkspace(def.file) || isStdlibFile(def.file)) return 'a definição está fora do projeto (stdlib ou biblioteca): não renomeio';
  if (newName === '' || newName === undefined) return null; // prepareRename
  if (!IDENT_RE.test(newName)) return `'${newName}' não é um identificador válido`;
  if (lang.KEYWORDS.includes(newName) || lang.TYPES.includes(newName)) return `'${newName}' é palavra reservada`;
  return null;
}

function handleNotification(msg) {
  const { method, params } = msg;
  switch (method) {
    case 'initialized':
      return;
    case 'exit':
      process.exit(shuttingDown ? 0 : 1);
      return;
    case 'textDocument/didOpen': {
      const td = params.textDocument;
      if (isOfsUri(td.uri)) openDoc({ uri: td.uri, text: td.text, version: td.version });
      return;
    }
    case 'textDocument/didChange': {
      const doc = docFor(params.textDocument.uri);
      if (!doc) return;
      const last = params.contentChanges[params.contentChanges.length - 1];
      doc.text = last.text;
      doc.version = params.textDocument.version;
      scheduleAnalysis(doc, DEBOUNCE_MS);
      return;
    }
    case 'textDocument/didSave': {
      const doc = docFor(params.textDocument.uri);
      if (doc) scheduleAnalysis(doc, 0);
      return;
    }
    case 'textDocument/didClose':
      closeDoc(params.textDocument.uri);
      return;
    default:
      return; // $/cancelRequest e notificacoes desconhecidas: ignora
  }
}

function dispatch(msg) {
  if (msg.method !== undefined && msg.id !== undefined) {
    try {
      handleRequest(msg);
    } catch (err) {
      respondError(msg.id, -32603, String(err && err.message));
      log(err && err.stack);
    }
  } else if (msg.method !== undefined) {
    try {
      handleNotification(msg);
    } catch (err) {
      log(err && err.stack);
    }
  }
}

if (require.main === module) {
  const reader = new FrameReader(dispatch, (err) => log(`protocolo: ${err.message}`));
  process.stdin.on('data', (chunk) => reader.push(chunk));
  process.stdin.on('end', () => process.exit(shuttingDown ? 0 : 1));
}

module.exports = { handleRequest, dispatch, renameRefusal };
