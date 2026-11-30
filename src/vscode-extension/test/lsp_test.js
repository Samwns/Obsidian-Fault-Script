// Teste do servidor LSP (src/lsp/server.js) sem VS Code: sobe o processo, fala
// JSON-RPC por stdio e confere as respostas. Usa uma copia das fixtures em pasta temporaria.
//   node src/vscode-extension/test/lsp_test.js     (ou: bash ofs/tests/lsp/run.sh)
'use strict';

const assert = require('assert');
const cp = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { pathToFileURL } = require('url');
const { FrameReader, frame } = require('../src/shared/jsonrpc');

const ROOT = path.resolve(__dirname, '..', '..', '..');
const SERVER = path.join(ROOT, 'src', 'vscode-extension', 'src', 'lsp', 'server.js');
const LAUNCHER = path.join(ROOT, 'src', 'packaging', 'linux', 'ofs');
const FIXTURE = path.join(ROOT, 'ofs', 'tests', 'symbols', 'indice.ofs');

let passed = 0;
const tmp = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ofs-lsp-test-'));

const env = { ...process.env, OFS_SEMI: 'off', OFS_LSP_COMPILER: LAUNCHER };
const child = cp.spawn(process.execPath, [SERVER], { env, stdio: ['pipe', 'pipe', 'pipe'] });
child.stderr.on('data', (d) => process.stderr.write(`[servidor] ${d}`));

let nextId = 1;
const pending = new Map();
const notes = [];
const waiters = [];
const reader = new FrameReader((msg) => {
  if (msg.id !== undefined && (msg.result !== undefined || msg.error !== undefined)) {
    const p = pending.get(msg.id);
    if (p) {
      pending.delete(msg.id);
      p.resolve(msg);
    }
    return;
  }
  notes.push(msg);
  for (let i = 0; i < waiters.length; i++) {
    if (waiters[i].match(msg)) {
      waiters[i].resolve(msg);
      waiters.splice(i, 1);
      break;
    }
  }
});
child.stdout.on('data', (d) => reader.push(d));

function request(method, params, timeoutMs = 120000) {
  const id = nextId++;
  child.stdin.write(frame({ jsonrpc: '2.0', id, method, params }));
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`sem resposta a ${method}`)), timeoutMs);
    pending.set(id, { resolve: (m) => { clearTimeout(timer); resolve(m); } });
  });
}
function notify(method, params) {
  child.stdin.write(frame({ jsonrpc: '2.0', method, params }));
}
// Espera uma notificacao que satisfaca `match`; ignora as que ja chegaram antes de chamar.
function waitNote(match, timeoutMs = 120000) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('notificacao nao chegou')), timeoutMs);
    waiters.push({ match, resolve: (m) => { clearTimeout(timer); resolve(m); } });
  });
}
const diagFor = (uri) => (m) => m.method === 'textDocument/publishDiagnostics' && m.params.uri === uri;

// Posicao (0-based) do n-esimo `token` na primeira linha que contem `lineHint`.
function posOf(text, lineHint, token, nth = 0) {
  const lines = text.split('\n');
  const line = lines.findIndex((l) => l.includes(lineHint));
  assert.ok(line >= 0, `linha nao achada: ${lineHint}`);
  let col = -1;
  for (let k = 0; k <= nth; k++) col = lines[line].indexOf(token, col + 1);
  assert.ok(col >= 0, `token nao achado: ${token}`);
  return { line, character: col };
}

function check(name, fn) {
  return Promise.resolve().then(fn).then(() => {
    passed++;
    console.log(`ok: ${name}`);
  });
}

async function main() {
  const file = path.join(tmp, 'indice.ofs');
  const original = fs.readFileSync(FIXTURE, 'utf8');
  fs.writeFileSync(file, original);
  const uri = pathToFileURL(file).href;

  const init = await request('initialize', { processId: process.pid, rootUri: pathToFileURL(tmp).href, capabilities: {} });
  await check('initialize anuncia definicao, referencias, rename, completar e hover', () => {
    const c = init.result.capabilities;
    assert.ok(c.definitionProvider && c.referencesProvider && c.renameProvider && c.completionProvider && c.hoverProvider);
    assert.strictEqual(c.textDocumentSync.change, 1);
  });
  notify('initialized', {});

  notify('textDocument/didOpen', { textDocument: { uri, languageId: 'ofs', version: 1, text: original } });
  const first = await waitNote(diagFor(uri));
  await check('didOpen publica diagnosticos (vazios no fonte valido)', () => {
    assert.deepStrictEqual(first.params.diagnostics, []);
  });

  // definicao: uso de `limite` na linha `total = total + limite`
  const useLimite = posOf(original, 'total = total + limite', 'limite');
  const defRes = await request('textDocument/definition', { textDocument: { uri }, position: useLimite });
  await check('definicao leva da referencia de `limite` a sua declaracao', () => {
    const loc = defRes.result[0];
    assert.strictEqual(loc.uri, uri);
    assert.strictEqual(loc.range.start.line, posOf(original, 'forge limite', 'limite').line);
    assert.strictEqual(loc.range.start.character, posOf(original, 'forge limite', 'limite').character);
  });

  // referencias de `soma` (declaracao + chamada)
  const defSoma = posOf(original, 'vein soma', 'soma');
  const refsRes = await request('textDocument/references', { textDocument: { uri }, position: defSoma, context: { includeDeclaration: true } });
  await check('referencias de `soma` incluem a declaracao e a chamada', () => {
    const lines = refsRes.result.map((l) => l.range.start.line);
    assert.ok(lines.includes(defSoma.line), 'declaracao');
    assert.ok(lines.includes(posOf(original, 'forge r = soma', 'soma').line), 'chamada');
  });

  // hover na chamada de soma: assinatura e doc
  const hov = await request('textDocument/hover', { textDocument: { uri }, position: posOf(original, 'forge r = soma', 'soma') });
  await check('hover mostra a assinatura de `soma`', () => {
    assert.ok(hov.result && /soma\(a: stone, b: stone\) -> stone/.test(hov.result.contents.value), hov.result && hov.result.contents.value);
  });

  // completar dentro de main: definicoes visiveis e palavras-chave
  const mainLine = posOf(original, 'echo(r)', 'echo');
  const comp = await request('textDocument/completion', { textDocument: { uri }, position: { line: mainLine.line, character: mainLine.character } });
  await check('completar traz definicoes visiveis e palavras-chave', () => {
    const labels = comp.result.map((i) => i.label);
    for (const want of ['soma', 'limite', 'forge', 'monolith', 'stone']) assert.ok(labels.includes(want), want);
  });

  // completar depois de `p.`: `forge p: Ponto` sem valor nao tem assinatura no indice, so a anotacao
  const dotPos = posOf(original, 'p.x = 1', 'p.');
  const compMembro = await request('textDocument/completion', { textDocument: { uri }, position: { line: dotPos.line, character: dotPos.character + 2 } });
  await check('completar depois de `p.` traz os campos do tipo anotado (x, y)', () => {
    const labels = compMembro.result.map((i) => i.label);
    assert.ok(labels.includes('x') && labels.includes('y'), JSON.stringify(labels));
  });

  // renomear `total`: todas as referencias mudam
  const totalDef = posOf(original, 'forge total', 'total');
  const ren = await request('textDocument/rename', { textDocument: { uri }, position: totalDef, newName: 'acumulado' });
  await check('renomear `total` altera a declaracao e todas as referencias', () => {
    const edits = ren.result.changes[uri];
    assert.ok(edits && edits.length >= 3, `edicoes: ${edits && edits.length}`);
    assert.ok(edits.every((e) => e.newText === 'acumulado'));
  });

  const prep = await request('textDocument/rename', { textDocument: { uri }, position: posOf(original, 'echo(r)', 'echo'), newName: 'eco' });
  await check('renomear `echo` (sem definicao no codigo) e recusado', () => {
    assert.ok(prep.error, 'deveria recusar');
  });

  const bad = await request('textDocument/rename', { textDocument: { uri }, position: totalDef, newName: 'vein' });
  await check('renomear para palavra reservada e recusado', () => {
    assert.ok(bad.error, 'deveria recusar');
  });

  // texto nao salvo com erro de sintaxe: diagnostico, arquivo intacto, sem temporario sobrando
  const broken = original.replace('forge total: stone = a + b;', 'forge total: stone = a + ;');
  notify('textDocument/didChange', { textDocument: { uri, version: 2 }, contentChanges: [{ text: broken }] });
  const errNote = await waitNote(diagFor(uri));
  await check('erro no texto nao salvo gera diagnostico na linha certa', () => {
    const d = errNote.params.diagnostics;
    assert.ok(d.length >= 1, 'sem diagnostico');
    assert.strictEqual(d[0].severity, 1);
    assert.strictEqual(d[0].range.start.line, posOf(broken, 'a + ;', ';').line);
  });
  await check('o arquivo original nao foi alterado e nao sobrou temporario', () => {
    assert.strictEqual(fs.readFileSync(file, 'utf8'), original);
    const sobra = fs.readdirSync(tmp).filter((f) => f.includes('.lsp-'));
    assert.deepStrictEqual(sobra, []);
  });

  // texto corrigido: diagnosticos voltam a vazio
  notify('textDocument/didChange', { textDocument: { uri, version: 3 }, contentChanges: [{ text: original }] });
  const okNote = await waitNote(diagFor(uri));
  await check('corrigir o texto limpa os diagnosticos', () => {
    assert.deepStrictEqual(okNote.params.diagnostics, []);
  });

  // UTF-8: a coluna do compilador e em bytes; o intervalo tem que cair no caractere certo
  const utfFile = path.join(tmp, 'utf.ofs');
  const utfText = 'core main() {\n    forge s: stone = "éé" + zz\n    echo(s)\n}\n';
  fs.writeFileSync(utfFile, utfText);
  const utfUri = pathToFileURL(utfFile).href;
  notify('textDocument/didOpen', { textDocument: { uri: utfUri, languageId: 'ofs', version: 1, text: utfText } });
  const utfNote = await waitNote(diagFor(utfUri));
  await check('intervalo de diagnostico com acentos (coluna em bytes convertida)', () => {
    const d = utfNote.params.diagnostics.find((x) => /zz/.test(x.message) || x.code === 'ERRO SEMANTICO');
    assert.ok(d, 'sem diagnostico de zz');
    assert.strictEqual(d.range.start.character, utfText.split('\n')[1].indexOf('zz'));
    assert.strictEqual(d.range.end.character, utfText.split('\n')[1].indexOf('zz') + 2);
  });

  // sondagem do compilador: o servidor so sobe com um `symbols` em JSON
  const probeOk = await require(path.join(ROOT, 'src', 'vscode-extension', 'src', 'lsp', 'analysis.js')).probe(LAUNCHER);
  await check('sondagem: o launcher atual passa e um comando inexistente nao', async () => {
    assert.strictEqual(probeOk, true);
    const bad = await require(path.join(ROOT, 'src', 'vscode-extension', 'src', 'lsp', 'analysis.js')).probe('/nao/existe/ofs');
    assert.strictEqual(bad, false);
  });

  await projectTest();

  const sd = await request('shutdown', null);
  await check('shutdown responde null', () => assert.strictEqual(sd.result, null));
  const exited = new Promise((resolve) => child.on('exit', (code) => resolve(code)));
  notify('exit', null);
  const code = await exited;
  await check('exit depois de shutdown encerra com codigo 0', () => assert.strictEqual(code, 0));

  await clientTest(original);

  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(`lsp: ${passed} verificacoes ok`);
}


// Projeto com varios arquivos: metodo (`x.m()`), rename e referencias pelos arquivos que
// anexam, diagnosticos de arquivo anexado sem sobrescrever o aberto, e tipo (aviso semantico).
async function projectTest() {
  const dir = path.join(tmp, 'proj');
  fs.mkdirSync(dir, { recursive: true });
  const libText = 'vein soma(a: stone, b: stone) -> stone {\n    return a + b;\n}\n';
  const appText = 'attach {F:lib.ofs}\ncore main() {\n    forge r: stone = soma(1, 2);\n    echo(r);\n}\n';
  fs.writeFileSync(path.join(dir, 'lib.ofs'), libText);
  fs.writeFileSync(path.join(dir, 'app.ofs'), appText);
  const libUri = pathToFileURL(path.join(dir, 'lib.ofs')).href;
  const appUri = pathToFileURL(path.join(dir, 'app.ofs')).href;

  // x.m(): a chamada de metodo leva a definicao do metodo (o symbols da def ao r.area())
  const metodoText = fs.readFileSync(path.join(ROOT, 'ofs', 'tests', 'symbols', 'metodo_generico.ofs'), 'utf8');
  const metodoFile = path.join(dir, 'metodo.ofs');
  fs.writeFileSync(metodoFile, metodoText);
  const metodoUri = pathToFileURL(metodoFile).href;
  notify('textDocument/didOpen', { textDocument: { uri: metodoUri, languageId: 'ofs', version: 1, text: metodoText } });
  await waitNote(diagFor(metodoUri));
  const callArea = posOf(metodoText, 'echo(r.area())', 'area');
  const defArea = await request('textDocument/definition', { textDocument: { uri: metodoUri }, position: callArea });
  await check('x.m(): a chamada de metodo leva a definicao (vein area do impl)', () => {
    assert.ok(defArea.result && defArea.result.length === 1, 'sem definicao: ' + JSON.stringify(defArea));
    assert.strictEqual(defArea.result[0].range.start.line, posOf(metodoText, 'vein area(self)', 'area').line);
  });

  // rename a partir da declaracao de lib.ofs: a chamada em app.ofs (que anexa lib) entra
  notify('textDocument/didOpen', { textDocument: { uri: libUri, languageId: 'ofs', version: 1, text: libText } });
  await waitNote(diagFor(libUri));
  const declSoma = posOf(libText, 'vein soma', 'soma');
  const ren = await request('textDocument/rename', { textDocument: { uri: libUri }, position: declSoma, newName: 'somar' });
  await check('renomear a partir do arquivo anexado alcanca quem o anexa', () => {
    assert.ok(ren.result && ren.result.changes, JSON.stringify(ren));
    const libEdits = ren.result.changes[libUri] || [];
    const appEdits = ren.result.changes[appUri] || [];
    assert.strictEqual(libEdits.length, 1, `edicoes em lib: ${libEdits.length}`);
    assert.strictEqual(appEdits.length, 1, `edicoes em app: ${appEdits.length}`);
    assert.strictEqual(appEdits[0].range.start.line, posOf(appText, 'soma(1, 2)', 'soma').line);
    assert.strictEqual(appEdits[0].newText, 'somar');
  });

  const refs = await request('textDocument/references', { textDocument: { uri: libUri }, position: declSoma, context: { includeDeclaration: true } });
  await check('referencias a partir de lib.ofs incluem a chamada em app.ofs', () => {
    assert.ok(refs.result.some((l) => l.uri === appUri), 'sem a chamada em app.ofs');
  });

  // diagnosticos de arquivo anexado: o aberto nao e sobrescrito pela analise de quem o anexa
  const mixLib = path.join(dir, 'mix_lib.ofs');
  const mixApp = path.join(dir, 'mix_app.ofs');
  const mixLibUri = pathToFileURL(mixLib).href;
  const mixAppUri = pathToFileURL(mixApp).href;
  fs.writeFileSync(mixLib, 'vein f() -> stone {\n    return 1 + ;\n}\n');
  fs.writeFileSync(mixApp, 'attach {F:mix_lib.ofs}\ncore main() {\n    echo(1);\n}\n');
  notify('textDocument/didOpen', { textDocument: { uri: mixAppUri, languageId: 'ofs', version: 1, text: fs.readFileSync(mixApp, 'utf8') } });
  const shownBelow = await waitNote(diagFor(mixLibUri));
  await check('arquivo anexado com erro aparece mesmo fechado (contribuicao de quem o anexa)', () => {
    assert.ok(shownBelow.params.diagnostics.length >= 1, 'sem diagnostico do anexado');
  });
  const fixedLib = 'vein f() -> stone {\n    return 1;\n}\n';
  notify('textDocument/didOpen', { textDocument: { uri: mixLibUri, languageId: 'ofs', version: 1, text: fixedLib } });
  const own = await waitNote(diagFor(mixLibUri));
  await check('arquivo aberto e corrigido: a propria analise limpa os diagnosticos', () => {
    assert.deepStrictEqual(own.params.diagnostics, []);
  });
  const appText2 = fs.readFileSync(mixApp, 'utf8') + '\n';
  notify('textDocument/didChange', { textDocument: { uri: mixAppUri, version: 2 }, contentChanges: [{ text: appText2 }] });
  const after = await waitNote(diagFor(mixLibUri));
  await check('analise de quem anexa (le o disco, com erro) nao sobrescreve o aberto corrigido', () => {
    assert.deepStrictEqual(after.params.diagnostics, [], `veio: ${JSON.stringify(after.params.diagnostics).slice(0, 200)}`);
  });

  // aviso de tipo do compilador (semantico) chega como warning
  const semUri = pathToFileURL(path.join(dir, 'sem.ofs')).href;
  const semText = 'core main() {\n    forge bad: stone = "texto";\n    echo(bad);\n}\n';
  notify('textDocument/didOpen', { textDocument: { uri: semUri, languageId: 'ofs', version: 1, text: semText } });
  const semNote = await waitNote(diagFor(semUri));
  await check('aviso semantico de tipo chega como warning na linha certa', () => {
    const d = semNote.params.diagnostics.find((x) => x.code === 'AVISO DE TIPO');
    assert.ok(d, `sem aviso de tipo: ${JSON.stringify(semNote.params.diagnostics).slice(0, 200)}`);
    assert.strictEqual(d.severity, 2);
    assert.strictEqual(d.range.start.line, 1);
  });

  // fechar o arquivo que anexa: ele limpa o proprio arquivo na lista (o aberto nao muda)
  notify('textDocument/didClose', { textDocument: { uri: mixAppUri } });
  const closed = await waitNote(diagFor(mixAppUri));
  await check('fechar quem anexa publica a lista vazia dele', () => {
    assert.deepStrictEqual(closed.params.diagnostics, []);
  });
}

// Cliente da extensao (src/lsp/client.js) sobre o servidor de verdade, com o modulo
// vscode trocado pelo stub de test/vscode_stub.js.
async function clientTest(original) {
  const Module = require('module');
  const stubPath = path.join(__dirname, 'vscode_stub.js');
  const resolveOrig = Module._resolveFilename;
  Module._resolveFilename = function (request, ...rest) {
    return request === 'vscode' ? stubPath : resolveOrig.call(this, request, ...rest);
  };
  let vs;
  let client;
  try {
    vs = require(stubPath);
    client = require(path.join(ROOT, 'src', 'vscode-extension', 'src', 'lsp', 'client.js'));
  } finally {
    Module._resolveFilename = resolveOrig;
  }
  const dir = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ofs-lsp-cli-'));
  const file = path.join(dir, 'cliente.ofs');
  fs.writeFileSync(file, original);
  const uri = pathToFileURL(file).href;
  const doc = { uri: vs.Uri.parse(uri), languageId: 'ofs', version: 1, getText: () => original };
  const dcol = { set: (u, l) => vs.__diags.set(u.toString(), l), delete() {} };
  const waitFor = async (fn, what) => {
    for (let i = 0; i < 1200; i++) {
      const v = await fn();
      if (v) return v;
      await new Promise((r) => setTimeout(r, 100));
    }
    throw new Error(`tempo esgotado: ${what}`);
  };

  // pasta aberta no VS Code (o caminho que quebrava: rootUri do workspace)
  vs.workspace.workspaceFolders = [{ uri: vs.Uri.parse(pathToFileURL(dir).href) }];
  client.registerProviders({ subscriptions: [] });
  client.start(LAUNCHER, dcol, () => {});
  await waitFor(() => client.isReady(), 'initialize do cliente');
  client.openDocument(doc);

  const lines = original.split('\n');
  const li = lines.findIndex((l) => l.includes('total = total + limite'));
  const pos = { line: li, character: lines[li].indexOf('limite') + 1 };
  const defs = await waitFor(async () => {
    const r = await vs.__providers.def.provideDefinition(doc, pos);
    return r && r.length ? r : null;
  }, 'definicao pelo cliente');
  const defLine = lines.findIndex((l) => l.includes('forge limite'));
  await check('cliente: definicao chega ao VS Code com o intervalo certo', () => {
    assert.strictEqual(defs[0].range.start.line, defLine);
  });
  const hov = await vs.__providers.hover.provideHover(doc, pos);
  await check('cliente: hover traz o nome e o tipo', () => {
    assert.ok(hov && /limite/.test(hov.contents.value) && /stone/.test(hov.contents.value), hov && hov.contents.value);
  });
  const ren = await vs.__providers.rename.provideRenameEdits(doc, pos, 'limite2');
  await check('cliente: renomear vira WorkspaceEdit com a declaracao e o uso', () => {
    assert.ok(ren && ren.edits.length >= 2, `edicoes: ${ren && ren.edits.length}`);
  });

  const bad = original.replace('forge total: stone = a + b;', 'forge total: stone = a + ;');
  doc.getText = () => bad;
  doc.version = 2;
  client.changeDocument(doc);
  const got = await waitFor(() => {
    const d = vs.__diags.get(uri);
    return d && d.length ? d : null;
  }, 'diagnostico do cliente');
  await check('cliente: erro no texto nao salvo chega como diagnostico', () => {
    assert.ok(got[0].range && got[0].message);
  });

  client.stop();
  await check('cliente: stop desliga os providers por regex (isLspActive falso)', () => {
    assert.strictEqual(client.isLspActive(), false);
  });
  fs.rmSync(dir, { recursive: true, force: true });
}

main().catch((err) => {
  console.error('FAIL:', err && err.stack ? err.stack : err);
  child.kill('SIGKILL');
  fs.rmSync(tmp, { recursive: true, force: true });
  process.exit(1);
});
