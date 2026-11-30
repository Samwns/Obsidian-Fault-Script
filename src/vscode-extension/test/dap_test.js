// Teste do adaptador de depuracao (src/dap/adapter.js) sem VS Code: sobe o processo,
// fala DAP por stdio e confere paradas, variaveis, passos, pilha, breakpoints e args.
//   node src/vscode-extension/test/dap_test.js     (ou: bash ofs/tests/lsp/run.sh)
// Cada cenario sobe o seu adaptador (um launch por processo).
'use strict';

const assert = require('assert');
const cp = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { FrameReader, frame } = require('../src/shared/jsonrpc');

const ROOT = path.resolve(__dirname, '..', '..', '..');
const ADAPTER = path.join(ROOT, 'src', 'vscode-extension', 'src', 'dap', 'adapter.js');
const LAUNCHER = path.join(ROOT, 'src', 'packaging', 'linux', 'ofs');
const PROGRAM = path.join(ROOT, 'ofs', 'tests', 'lsp', 'passos.ofs');
// linhas (1-based) achadas no texto do programa, para nao depender de comentarios
const SRC_LINES = fs.readFileSync(PROGRAM, 'utf8').split('\n');
const lineOf = (text) => SRC_LINES.findIndex((l) => l.includes(text)) + 1;
const LINE_ACC = lineOf('acumulado = acumulado + peso');
const LINE_RET = lineOf('return acumulado');
const LINE_TOTAL = lineOf('forge total');
const LINE_ECHO = lineOf('echo(total)');
const LINE_CALL = lineOf('total = total + pesar(i)');
const LINE_CYCLE = lineOf('cycle (forge i');
const LINE_PESAR_FIRST = lineOf('forge acumulado');

let passed = 0;
const tmpBefore = new Set(fs.readdirSync(os.tmpdir()).filter((n) => n.startsWith('ofs-dap-')));
const work = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ofs-dap-test-'));

// Sobe um adaptador e devolve os auxiliares de uma sessao DAP.
function openAdapter() {
  const child = cp.spawn(process.execPath, [ADAPTER], {
    env: { ...process.env, OFS_SEMI: 'off' },
    stdio: ['pipe', 'pipe', 'pipe']
  });
  child.stderr.on('data', (d) => process.stderr.write(`[adaptador] ${d}`));
  let exitCode = null;
  const exited = new Promise((resolve) => child.on('exit', (code) => { exitCode = code; resolve(code); }));
  let seq = 1;
  const responses = new Map();
  const events = [];
  const waiters = [];
  const reader = new FrameReader((msg) => {
    if (msg.type === 'response') {
      const w = responses.get(msg.request_seq);
      if (w) {
        responses.delete(msg.request_seq);
        w.resolve(msg);
      }
      return;
    }
    if (msg.type === 'event') {
      events.push(msg);
      for (let i = 0; i < waiters.length; i++) {
        if (waiters[i].name === msg.event) {
          waiters[i].resolve(msg);
          waiters.splice(i, 1);
          return;
        }
      }
    }
  });
  child.stdout.on('data', (d) => reader.push(d));

  const request = (command, args, timeoutMs = 300000) => {
    const s = seq++;
    child.stdin.write(frame({ seq: s, type: 'request', command, arguments: args || {} }));
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error(`sem resposta a ${command}`)), timeoutMs);
      responses.set(s, { resolve: (m) => { clearTimeout(timer); resolve(m); } });
    });
  };
  // Espera o proximo evento `name` (o ja recebido e consumido por esta espera conta).
  const waitEvent = (name, timeoutMs = 300000) => {
    const idx = events.findIndex((e) => e.event === name && !e.consumed);
    if (idx >= 0) {
      events[idx].consumed = true;
      return Promise.resolve(events[idx]);
    }
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error(`evento nao chegou: ${name}`)), timeoutMs);
      waiters.push({ name, resolve: (m) => { clearTimeout(timer); m.consumed = true; resolve(m); } });
    });
  };
  const stackOf = async () => (await request('stackTrace', { threadId: 1 })).body.stackFrames;
  const stopAt = async () => {
    const st = await waitEvent('stopped');
    const frames = await stackOf();
    const frame0 = frames[0];
    return { reason: st.body.reason, description: st.body.description, frames, frame: frame0, name: frame0 && frame0.name, line: frame0 && frame0.line };
  };
  const localVar = async (name) => {
    const scopes = await request('scopes', { frameId: 1 });
    const locals = scopes.body.scopes.find((s) => s.name === 'Locais');
    const vars = await request('variables', { variablesReference: locals.variablesReference });
    const v = vars.body.variables.find((x) => x.name === name);
    return v ? v.value : undefined;
  };
  const close = async () => {
    const dc = await request('disconnect', { restart: false });
    await exited;
    return { success: dc.success, code: exitCode };
  };
  return { child, events, request, waitEvent, stopAt, stackOf, localVar, close };
}

function check(name, fn) {
  return Promise.resolve().then(fn).then(() => {
    passed++;
    console.log(`ok: ${name}`);
  });
}

async function sessionMain() {
  const s = openAdapter();
  const init = await s.request('initialize', { adapterID: 'ofs', linesStartAt1: true, columnsStartAt1: true });
  await check('initialize anuncia stepBack e configurationDone', () => {
    assert.strictEqual(init.body.supportsStepBack, true);
    assert.strictEqual(init.body.supportsConfigurationDone || init.body.supportsConfigurationDoneRequest, true);
  });
  await s.waitEvent('initialized');

  const launch = await s.request('launch', { program: PROGRAM, stopOnEntry: true, ofsPath: LAUNCHER });
  await check('launch grava a execucao e sobe o replay', () => assert.strictEqual(launch.success, true, launch.message));

  const bp = await s.request('setBreakpoints', { source: { path: PROGRAM }, breakpoints: [{ line: LINE_ACC }] });
  await check('setBreakpoints verifica a linha', () => {
    assert.strictEqual(bp.body.breakpoints[0].verified, true);
    assert.strictEqual(bp.body.breakpoints[0].line, LINE_ACC);
  });

  await s.request('configurationDone', {});
  const entry = await s.stopAt();
  await check('parada de entrada no primeiro passo', () => {
    assert.strictEqual(entry.reason, 'entry');
    assert.strictEqual(entry.line, LINE_TOTAL);
    assert.strictEqual(entry.name, 'main');
  });

  await s.request('continue', { threadId: 1 });
  const hit1 = await s.stopAt();
  await check('continue para no breakpoint dentro de `pesar`', () => {
    assert.strictEqual(hit1.reason, 'breakpoint');
    assert.strictEqual(hit1.line, LINE_ACC);
    assert.strictEqual(hit1.name, 'pesar');
  });
  await check('variavel local `peso` mostra o valor da primeira chamada', async () => {
    assert.strictEqual(await s.localVar('peso'), '0');
  });

  await s.request('continue', { threadId: 1 });
  const hit2 = await s.stopAt();
  await check('segundo continue para na segunda chamada (peso = 1)', async () => {
    assert.strictEqual(hit2.line, LINE_ACC);
    assert.strictEqual(await s.localVar('peso'), '1');
  });

  await s.request('reverseContinue', { threadId: 1 });
  const back = await s.stopAt();
  await check('reverseContinue volta ao breakpoint anterior (peso = 0)', async () => {
    assert.strictEqual(back.reason, 'breakpoint');
    assert.strictEqual(back.line, LINE_ACC);
    assert.strictEqual(await s.localVar('peso'), '0');
  });

  await s.request('next', { threadId: 1 });
  const nx = await s.stopAt();
  await check('next avanca um passo (linha do return)', () => {
    assert.strictEqual(nx.line, LINE_RET);
    assert.strictEqual(nx.name, 'pesar');
  });

  await s.request('stepBack', { threadId: 1 });
  const sb = await s.stopAt();
  await check('stepBack volta uma linha no mesmo passo de tempo', () => {
    assert.strictEqual(sb.reason, 'step');
    assert.strictEqual(sb.line, LINE_ACC);
  });

  await s.request('setBreakpoints', { source: { path: PROGRAM }, breakpoints: [] });
  await s.request('continue', { threadId: 1 });
  const fim = await s.stopAt();
  await check('sem breakpoints, continue vai ao fim do programa', () => {
    assert.strictEqual(fim.description, 'fim do programa');
  });

  await s.request('stepBack', { threadId: 1 });
  const depois = await s.stopAt();
  await check('depois do fim ainda da para voltar um passo, e o frame volta a ser main', () => {
    assert.strictEqual(depois.reason, 'step');
    assert.strictEqual(depois.name, 'main');
    assert.strictEqual(depois.line, LINE_ECHO);
  });

  const dc = await s.close();
  await check('disconnect responde e o adaptador encerra', () => {
    assert.strictEqual(dc.success, true);
    assert.strictEqual(dc.code, 0);
  });
}

// next passa por cima de `pesar`; stepIn entra; stepOut sai; a pilha tem dois quadros.
async function sessionSteps() {
  const s = openAdapter();
  await s.request('initialize', { adapterID: 'ofs', linesStartAt1: true, columnsStartAt1: true });
  await s.waitEvent('initialized');
  await s.request('launch', { program: PROGRAM, stopOnEntry: true, ofsPath: LAUNCHER });
  await s.request('setBreakpoints', { source: { path: PROGRAM }, breakpoints: [{ line: LINE_CALL }] });
  await s.request('configurationDone', {});
  await s.stopAt();

  await s.request('continue', { threadId: 1 });
  const onCall = await s.stopAt();
  await check('breakpoint na chamada `pesar(i)` para em main', () => {
    assert.strictEqual(onCall.reason, 'breakpoint');
    assert.strictEqual(onCall.line, LINE_CALL);
    assert.strictEqual(onCall.name, 'main');
    assert.strictEqual(onCall.frames.length, 1);
  });

  await s.request('stepIn', { threadId: 1 });
  const into = await s.stopAt();
  await check('stepIn entra em `pesar` (primeira linha da vein)', () => {
    assert.strictEqual(into.name, 'pesar');
    assert.strictEqual(into.line, LINE_PESAR_FIRST);
  });
  await check('pilha com dois quadros: pesar em cima, main embaixo na linha da chamada', () => {
    assert.strictEqual(into.frames.length, 2, `quadros: ${into.frames.length}`);
    assert.strictEqual(into.frames[1].name, 'main');
    assert.strictEqual(into.frames[1].line, LINE_CALL);
  });

  await s.request('stepOut', { threadId: 1 });
  const out = await s.stopAt();
  await check('stepOut sai de `pesar` e para em main (depois da chamada)', () => {
    assert.strictEqual(out.name, 'main');
    assert.strictEqual(out.frames.length, 1);
    assert.strictEqual(out.line, LINE_CYCLE);
  });

  await s.request('continue', { threadId: 1 });
  const again = await s.stopAt();
  await check('segundo breakpoint na chamada (proxima volta do laco)', () => {
    assert.strictEqual(again.line, LINE_CALL);
  });

  await s.request('next', { threadId: 1 });
  const over = await s.stopAt();
  await check('next passa por cima de `pesar`: para em main, sem entrar na chamada', () => {
    assert.strictEqual(over.reason, 'step');
    assert.strictEqual(over.name, 'main');
    assert.strictEqual(over.frames.length, 1);
    assert.strictEqual(over.line, LINE_CYCLE);
  });

  // breakpoint por um caminho que nao existe no disco: casa pelo nome do arquivo
  await s.request('setBreakpoints', { source: { path: PROGRAM }, breakpoints: [] });
  await s.request('setBreakpoints', { source: { path: path.join(work, 'outra-pasta', 'passos.ofs') }, breakpoints: [{ line: LINE_ACC }] });
  await s.request('continue', { threadId: 1 });
  const byName = await s.stopAt();
  await check('breakpoint com outro caminho de mesmo nome casa pelo nome do arquivo', () => {
    assert.strictEqual(byName.reason, 'breakpoint');
    assert.strictEqual(byName.line, LINE_ACC);
    assert.strictEqual(byName.name, 'pesar');
  });

  await s.close();
}

// args vai ao programa pela gravacao: o programa le com process.args().
async function sessionArgs() {
  const prog = path.join(work, 'args_prog.ofs');
  fs.writeFileSync(prog, [
    'attach {process}',
    'core main() {',
    '    forge argv = process.args();',
    '    forge i = 0;',
    '    while (i < ofs_array_len(argv)) {',
    '        echo("arg " + ofs_array_get(argv, i));',
    '        i++;',
    '    }',
    '}',
    ''
  ].join('\n'));
  const s = openAdapter();
  await s.request('initialize', { adapterID: 'ofs', linesStartAt1: true, columnsStartAt1: true });
  await s.waitEvent('initialized');
  const launch = await s.request('launch', { program: prog, stopOnEntry: false, ofsPath: LAUNCHER, args: ['alfa', 'beta gama'] });
  await check('launch com args sobe o replay sem aviso de argv', () => {
    assert.strictEqual(launch.success, true, launch.message);
    assert.ok(!s.events.some((e) => e.event === 'output' && /argv/.test(e.body.output)), 'aviso de argv saiu');
  });
  await s.request('configurationDone', {});
  await s.waitEvent('stopped');
  await check('o programa recebe os args (alfa e "beta gama")', () => {
    const text = s.events.filter((e) => e.event === 'output').map((e) => e.body.output).join('');
    assert.ok(text.includes('arg alfa'), text);
    assert.ok(text.includes('arg beta gama'), text);
  });
  await s.close();
}

// Recursao: a pilha vem do `onde` do fossil (quadro a quadro), nao da inferencia
// pelos passos, que nao enxerga as chamadas da mesma vein.
async function sessionRecursion() {
  const prog = path.join(work, 'recursao.ofs');
  const src = [
    'vein fat(n: stone) -> stone {',
    '    if (n <= 1) { return 1; }',
    '    return n * fat(n - 1);',
    '}',
    'core main() {',
    '    echo(fat(3));',
    '}',
    ''
  ].join('\n');
  fs.writeFileSync(prog, src);
  const base = src.split('\n').findIndex((l) => l.includes('return 1;')) + 1;
  const s = openAdapter();
  await s.request('initialize', { adapterID: 'ofs', linesStartAt1: true, columnsStartAt1: true });
  await s.waitEvent('initialized');
  await s.request('launch', { program: prog, stopOnEntry: true, ofsPath: LAUNCHER });
  await s.request('setBreakpoints', { source: { path: prog }, breakpoints: [{ line: base }] });
  await s.request('configurationDone', {});
  await s.stopAt();
  // 1a parada: fat(3); 2a: fat(2); 3a: fat(1), o caso base, com quatro quadros
  for (let k = 0; k < 3; k++) {
    await s.request('continue', { threadId: 1 });
    var deep = await s.stopAt();
    console.log('DBG parada', deep.line, deep.name, JSON.stringify(deep.frames.map((f) => [f.name, f.line])));
  }
  await check('recursao: pilha exata com os quatro quadros (fat, fat, fat, main)', () => {
    assert.strictEqual(deep.reason, 'breakpoint');
    assert.strictEqual(deep.line, base);
    assert.deepStrictEqual(deep.frames.map((f) => f.name), ['fat', 'fat', 'fat', 'main'], JSON.stringify(deep.frames.map((f) => f.name)));
  });
  await check('recursao: cada quadro de cima aponta a linha da chamada no fonte', () => {
    const lines = deep.frames.map((f) => f.line);
    assert.deepStrictEqual(lines, [base, 3, 3, 6], JSON.stringify(lines));
    assert.strictEqual(deep.frames[3].source.path, prog);
  });
  await s.close();
}

// Regressao: o VS Code sobe o adaptador por `node -e "...require(process.argv[1])" adapter.js`,
// com o adaptador carregado por require (nao como programa principal). Ele tem que ligar o
// stdin mesmo assim, senao sai com 0 antes de responder ao initialize.
async function sessionVSCodeLaunch(alvo, rotulo) {
  const child = cp.spawn(process.execPath, ["-e", "delete process.env.ELECTRON_RUN_AS_NODE;require(process.argv[1])", alvo], {
    env: { ...process.env, OFS_SEMI: "off" },
    stdio: ["pipe", "pipe", "pipe"]
  });
  child.stderr.on("data", (d) => process.stderr.write(`[adaptador] ${d}`));
  const exited = new Promise((resolve) => child.on("exit", (code) => resolve(code)));
  const resposta = await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("adaptador carregado por require nao respondeu ao initialize")), 10000);
    const reader = new FrameReader((msg) => {
      if (msg.type === "response" && msg.command === "initialize") {
        clearTimeout(timer);
        resolve(msg);
      }
    });
    child.stdout.on("data", (d) => reader.push(d));
    child.stdin.write(frame({ seq: 1, type: "request", command: "initialize", arguments: { adapterID: "ofs" } }));
  });
  await check(`adaptador carregado por require (${rotulo}) responde ao initialize`, () => {
    assert.strictEqual(resposta.success, true);
    assert.ok(resposta.body && resposta.body.supportsStepBack, "sem supportsStepBack");
  });
  child.stdin.end();
  await exited;
}

// estrato com valores de varias linhas (Array e monolith): o parser le o bloco inteiro
function checkEstrato() {
  const { parseEstrato } = require('../src/dap/session');
  const texto = [
    '  locais:',
    '    (nenhuma)',
    '  globais:',
    '    xs: Array<stone> = [',
    '        10,',
    '        20',
    '    ]',
    '    p: Pessoa = Pessoa {',
    '        nome: "ana",',
    '        idade: 3',
    '    }',
    '    n: stone = 7',
    '    vazio: Array<stone> = []',
    '',
  ].join('\n');
  const e = parseEstrato(texto);
  assert.strictEqual(e.globals.length, 4);
  assert.strictEqual(e.globals[0].value, '[\n        10,\n        20\n    ]');
  assert.strictEqual(e.globals[1].value, 'Pessoa {\n        nome: "ana",\n        idade: 3\n    }');
  assert.strictEqual(e.globals[2].value, '7');
  assert.strictEqual(e.globals[3].value, '[]');
  console.log('ok: estrato com valores de varias linhas');
}

async function main() {
  checkEstrato();
  await sessionMain();
  await sessionSteps();
  await sessionArgs();
  await sessionRecursion();
  await sessionVSCodeLaunch(ADAPTER, "como o VS Code o sobe");
  // o mesmo, com a pasta do adaptador por link simbolico (ln -s para a pasta de extensoes)
  const link = path.join(work, "adapter-link.js");
  fs.symlinkSync(ADAPTER, link);
  await sessionVSCodeLaunch(link, "caminho por link simbolico");
  fs.rmSync(work, { recursive: true, force: true });
  const sobrou = fs.readdirSync(os.tmpdir()).filter((n) => n.startsWith('ofs-dap-') && !tmpBefore.has(n));
  await check('nenhuma pasta de gravacao temporaria sobrou', () => {
    assert.deepStrictEqual(sobrou, []);
  });
  console.log(`dap: ${passed} verificacoes ok`);
}

main().catch((err) => {
  console.error('FAIL:', err && err.stack ? err.stack : err);
  process.exit(1);
});
