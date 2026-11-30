// Cliente LSP minimo da extensao (sem vscode-languageclient): sobe lsp/server.js num
// processo filho, fala JSON-RPC por stdio e liga os providers do VS Code ao servidor.
// Ligado por `ofs.lsp.enabled`. Com ele ligado, os providers por regex (hover,
// completar e diagnostico por `check`) ficam calados; se o servidor cai, eles voltam.
'use strict';

const cp = require('child_process');
const path = require('path');
const vscode = require('vscode');
const { FrameReader, frame } = require('../shared/jsonrpc');

const SERVER = path.join(__dirname, 'server.js');
const SEVERITY = [null, vscode.DiagnosticSeverity.Error, vscode.DiagnosticSeverity.Warning, vscode.DiagnosticSeverity.Information];

let client = null; // { proc, pending, nextId, ready }
let diagnostics = null;
let output = null;
let onStopped = null; // chamado quando o servidor cai (a extensao volta a checar por regex)

// Ativo = processo subiu e ainda nao caiu (desliga os providers por regex). Pedidos so
// saem depois do initialize (client.ready).
function isReady() {
  return !!(client && client.ready);
}

function isLspActive() {
  return !!client;
}

function toRange(r) {
  return new vscode.Range(r.start.line, r.start.character, r.end.line, r.end.character);
}

function toLocation(loc) {
  return new vscode.Location(vscode.Uri.parse(loc.uri), toRange(loc.range));
}

// Envia um pedido sem checar o estado (so o initialize usa; os demais passam por request).
function sendRequest(method, params) {
  const id = client.nextId++;
  client.proc.stdin.write(frame({ jsonrpc: '2.0', id, method, params }));
  return new Promise((resolve, reject) => {
    client.pending.set(id, { resolve, reject });
  });
}

function request(method, params) {
  if (!client || !client.ready) return Promise.resolve(undefined);
  return sendRequest(method, params);
}

function notify(method, params) {
  if (!client || !client.ready) return;
  client.proc.stdin.write(frame({ jsonrpc: '2.0', method, params }));
}

function onMessage(msg) {
  if (msg.id !== undefined && msg.method === undefined) {
    const p = client && client.pending.get(msg.id);
    if (!p) return;
    client.pending.delete(msg.id);
    if (msg.error) p.reject(new Error(msg.error.message));
    else p.resolve(msg.result);
    return;
  }
  if (msg.method === 'textDocument/publishDiagnostics') {
    const uri = vscode.Uri.parse(msg.params.uri);
    const list = (msg.params.diagnostics || []).map((d) => {
      const diag = new vscode.Diagnostic(toRange(d.range), d.message, SEVERITY[d.severity] || vscode.DiagnosticSeverity.Error);
      diag.source = 'ofs';
      if (d.code) diag.code = d.code;
      return diag;
    });
    diagnostics.set(uri, list);
  } else if (msg.method === 'window/logMessage' && output) {
    output.appendLine(msg.params.message);
  }
}

function fallback(reason) {
  if (!client) return;
  const was = client.ready;
  for (const p of client.pending.values()) p.reject(new Error('servidor LSP parou'));
  client = null;
  if (output) output.appendLine(`servidor LSP parou: ${reason}`);
  if (was) vscode.window.showWarningMessage('OFS: o servidor de linguagem parou; usando os recursos por regex. Veja o canal "OFS LSP".');
  if (onStopped) onStopped();
}

// Sobe o servidor. compilerPath: launcher `ofs` (ou ofscc) usado pelo servidor.
function start(compilerPath, diagnosticCollection, stoppedCallback) {
  if (client) return;
  diagnostics = diagnosticCollection;
  onStopped = stoppedCallback || null;
  output = output || vscode.window.createOutputChannel('OFS LSP');
  const env = { ...process.env, ELECTRON_RUN_AS_NODE: '1', OFS_SEMI: 'off', OFS_LSP_COMPILER: compilerPath };
  const proc = cp.spawn(process.execPath, [SERVER], { env, stdio: ['pipe', 'pipe', 'pipe'] });
  client = { proc, pending: new Map(), nextId: 1, ready: false };
  const current = client;
  proc.stderr.on('data', (d) => output.append(d.toString('utf8')));
  proc.on('error', (err) => fallback(err.message));
  proc.on('exit', (code) => {
    if (client === current) fallback(`codigo ${code}`);
  });
  const reader = new FrameReader(onMessage, (err) => output.appendLine(`protocolo: ${err.message}`));
  proc.stdout.on('data', (d) => reader.push(d));

  const folders = vscode.workspace.workspaceFolders;
  const rootUri = folders && folders[0] ? folders[0].uri.toString() : null;
  sendRequest('initialize', {
    processId: process.pid,
    rootUri,
    capabilities: {},
    initializationOptions: { compiler: compilerPath }
  }).then(() => {
    if (client !== current) return;
    current.ready = true;
    notify('initialized', {});
    for (const doc of vscode.workspace.textDocuments) openDocument(doc);
  }).catch((err) => {
    output.appendLine(`initialize falhou: ${err.message}`);
    fallback('initialize falhou');
  });
}

function stop() {
  if (!client) return;
  const c = client;
  client = null;
  c.ready = false;
  try {
    c.proc.stdin.write(frame({ jsonrpc: '2.0', id: 999999, method: 'shutdown', params: null }));
    c.proc.stdin.write(frame({ jsonrpc: '2.0', method: 'exit', params: null }));
  } catch (_err) {
    // o processo ja caiu
  }
  setTimeout(() => c.proc.kill(), 1000);
}

function isOfs(doc) {
  return doc && doc.languageId === 'ofs' && doc.uri.scheme === 'file';
}

function openDocument(doc) {
  if (!isOfs(doc)) return;
  notify('textDocument/didOpen', { textDocument: { uri: doc.uri.toString(), languageId: 'ofs', version: doc.version, text: doc.getText() } });
}

function changeDocument(doc) {
  if (!isOfs(doc)) return;
  notify('textDocument/didChange', { textDocument: { uri: doc.uri.toString(), version: doc.version }, contentChanges: [{ text: doc.getText() }] });
}

function saveDocument(doc) {
  if (!isOfs(doc)) return;
  notify('textDocument/didSave', { textDocument: { uri: doc.uri.toString() } });
}

function closeDocument(doc) {
  if (!isOfs(doc)) return;
  notify('textDocument/didClose', { textDocument: { uri: doc.uri.toString() } });
}

const posParams = (doc, pos) => ({ textDocument: { uri: doc.uri.toString() }, position: { line: pos.line, character: pos.character } });

// Providers: so respondem com o servidor pronto; senao devolvem vazio (regex assume).
function registerProviders(context) {
  const sel = 'ofs';
  context.subscriptions.push(
    vscode.languages.registerDefinitionProvider(sel, {
      async provideDefinition(doc, pos) {
        const res = await request('textDocument/definition', posParams(doc, pos));
        return res ? res.map(toLocation) : undefined;
      }
    }),
    vscode.languages.registerReferenceProvider(sel, {
      async provideReferences(doc, pos, ctx) {
        const params = { ...posParams(doc, pos), context: { includeDeclaration: ctx.includeDeclaration } };
        const res = await request('textDocument/references', params);
        return res ? res.map(toLocation) : undefined;
      }
    }),
    vscode.languages.registerRenameProvider(sel, {
      async prepareRename(doc, pos) {
        const res = await request('textDocument/prepareRename', posParams(doc, pos));
        if (!res) return undefined;
        return { range: toRange(res.range), placeholder: res.placeholder };
      },
      async provideRenameEdits(doc, pos, newName) {
        const res = await request('textDocument/rename', { ...posParams(doc, pos), newName });
        if (!res) return undefined;
        const edit = new vscode.WorkspaceEdit();
        for (const [uri, edits] of Object.entries(res.changes || {})) {
          for (const e of edits) edit.replace(vscode.Uri.parse(uri), toRange(e.range), e.newText);
        }
        return edit;
      }
    }),
    vscode.languages.registerHoverProvider(sel, {
      async provideHover(doc, pos) {
        const res = await request('textDocument/hover', posParams(doc, pos));
        if (!res) return undefined;
        const md = new vscode.MarkdownString(res.contents.value);
        return new vscode.Hover(md, res.range ? toRange(res.range) : undefined);
      }
    }),
    vscode.languages.registerCompletionItemProvider(sel, {
      async provideCompletionItems(doc, pos) {
        const res = await request('textDocument/completion', posParams(doc, pos));
        if (!res) return undefined;
        return res.map((it) => {
          const item = new vscode.CompletionItem(it.label, Math.max(0, (it.kind || 1) - 1));
          item.detail = it.detail;
          return item;
        });
      }
    }, '.', '{')
  );
}

module.exports = { start, stop, isLspActive, isReady, registerProviders, openDocument, changeDocument, saveDocument, closeDocument };
