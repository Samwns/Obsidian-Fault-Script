#!/usr/bin/env node
// Adaptador de depuracao (DAP) do OFS, por stdio, sem dependencias.
//
// O programa roda como gravacao do `ofs fossil` (ver docs/TOOLS.md): o adaptador grava
// a execucao num .fossil temporario e depois anda por ela com `ofs fossil replay --dig`
// (session.js). Assim da para voltar no tempo (stepBack, reverseContinue).
//
// Pilha: o `onde` do fossil mostra a pilha real (quadros com arquivo, linha e vein, do
// topo ao fundo). Com um fossil antigo, que nao a mostra, a pilha e inferida pelos passos:
// quando a vein muda para a que estava logo abaixo na pilha, e um retorno; quando muda
// para outra, e uma chamada. Essa inferencia erra na recursao (mesma vein, um so quadro).
//
// Limites: uma thread; a pilha e inferida (ver acima) e so as variaveis do quadro do
// topo aparecem (o `estrato` so mostra o topo); args vai ao programa pela gravacao
// (`ofs fossil ... -- args`, o programa le com process.args()).
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const cp = require('child_process');
const { FrameReader, frame } = require('../shared/jsonrpc');
const { FossilSession, parseState, parseFrames, parseEnd, programOutput, parseEstrato } = require('./session');

const MAX_STEPS = 5000000; // teto de passos andados por um pedido (evita laco sem fim)
const MAX_JOURNAL = 200000; // passos guardados para voltar com a pilha certa
const SCOPE_LOCALS = 1;
const SCOPE_GLOBALS = 2;

let seq = 1;
function send(obj) {
  obj.seq = seq++;
  process.stdout.write(frame(obj));
}
function respond(req, body, ok = true, message) {
  const msg = { type: 'response', request_seq: req.seq, command: req.command, success: ok };
  if (ok) msg.body = body || {};
  else msg.message = message;
  send(msg);
}
function event(name, body) {
  send({ type: 'event', event: name, body: body || {} });
}
function output(text, category = 'console') {
  if (text) event('output', { category, output: text.endsWith('\n') ? text : `${text}\n` });
}

const state = {
  program: null,
  launcher: null,
  tmpDir: null,
  fossil: null,
  session: null,
  bps: new Map(), // caminho absoluto do arquivo -> Set de linhas
  files: new Map(), // nome-base -> caminhos absolutos conhecidos (programa, attach, breakpoints)
  stopOnEntry: true,
  current: null, // ultimo passo: { step, file, line, vein, source }
  frames: [], // pilha inferida, do fundo ao topo: { vein, file, line }
  journal: [], // [{ step, frames }] dos passos andados, para voltar com a pilha certa
  scopes: { locals: [], globals: [] },
  ended: false,
  configured: false
};

function defaultLauncher() {
  // repositorio antes do pacote: o bin/ empacotado pode ser de uma versao sem fossil
  const candidates = [
    process.env.OFS_DAP_LAUNCHER,
    path.resolve(__dirname, '..', '..', '..', 'packaging', 'linux', 'ofs'),
    path.resolve(__dirname, '..', '..', 'bin', 'linux-x64', 'ofs')
  ];
  return candidates.find((c) => c && fs.existsSync(c)) || null;
}

// Caminho registrado para um nome-base (o `onde` so mostra o nome-base).
function registerFile(p) {
  if (!p) return;
  const base = path.basename(p);
  const list = state.files.get(base) || [];
  if (!list.includes(p)) list.push(p);
  state.files.set(base, list);
}

function pathOf(name) {
  if (path.isAbsolute(name)) return name; // o onde mostra o caminho completo
  const base = path.basename(name);
  const known = state.files.get(base);
  if (known && known.length) return known[0];
  return state.program ? path.join(path.dirname(state.program), base) : base;
}

function frameSource(name) {
  if (!state.program) return null;
  const p = pathOf(name);
  return { name: path.basename(p), path: p };
}

// O arquivo do passo bate com o do breakpoint? Com caminho (o onde mostra o completo) compara
// o caminho; se o do breakpoint nao existe no disco, compara so o nome-base.
function sameFile(stFile, bpPath) {
  const full = path.isAbsolute(stFile) ? stFile : path.resolve(path.dirname(state.program), stFile);
  if (full === bpPath) return true;
  // caminho do breakpoint que nao existe no disco (outra pasta, ou so o nome): casa pelo nome
  if (stFile.includes('/') || stFile.includes('\\')) {
    return !fs.existsSync(bpPath) && path.basename(bpPath) === path.basename(stFile);
  }
  return path.basename(bpPath) === stFile;
}

function isBreakpoint(st) {
  if (!st) return false;
  for (const [bpPath, lines] of state.bps) {
    if (lines.has(st.line) && sameFile(st.file, bpPath)) return true;
  }
  return false;
}

function hasBreakpoints() {
  for (const lines of state.bps.values()) if (lines.size) return true;
  return false;
}

function frameOf(st) {
  return { vein: st.vein, file: st.file, line: st.line };
}

function cloneFrames(frames) {
  return frames.map((f) => ({ ...f }));
}

// Passo para a frente: a vein que estava logo abaixo na pilha = retorno; outra = chamada.
function advanceFrames(prev, st) {
  const fr = state.frames;
  if (!fr.length) {
    fr.push(frameOf(st));
    return;
  }
  if (prev.vein !== st.vein || prev.file !== st.file) {
    const below = fr[fr.length - 2];
    if (below && below.vein === st.vein && below.file === st.file) {
      fr.pop();
    } else {
      // a linha da chamada fica no quadro de quem chamou
      fr[fr.length - 1].line = prev.line;
      fr[fr.length - 1].file = prev.file;
      fr.push(frameOf(st));
      return;
    }
  }
  fr[fr.length - 1] = frameOf(st);
}

// Atualiza o estado a partir de um texto do replay. `fwd`: passo para a frente. Voltar
// (cava, ir) restaura a pilha guardada para aquele passo, se ele estiver no diario.
function absorb(text, fwd) {
  const st = parseState(text);
  if (!st) return null;
  const prev = state.current;
  const real = parseFrames(text);
  if (real.length) {
    // pilha exata do fossil: nada de inferir
    state.frames = real.map((f) => ({ vein: f.vein, file: f.file, line: f.line }));
  } else if (fwd && prev) {
    advanceFrames(prev, st);
  } else {
    let idx = -1;
    for (let i = state.journal.length - 1; i >= 0; i--) {
      if (state.journal[i].step === st.step) {
        idx = i;
        break;
      }
    }
    if (idx >= 0) {
      state.frames = cloneFrames(state.journal[idx].frames);
      state.journal.length = idx;
    } else {
      state.frames = [frameOf(st)];
      state.journal = [];
    }
    state.frames[state.frames.length - 1] = frameOf(st);
  }
  state.current = st;
  state.ended = false;
  state.journal.push({ step: st.step, frames: cloneFrames(state.frames) });
  if (state.journal.length > MAX_JOURNAL) state.journal.splice(0, state.journal.length - MAX_JOURNAL);
  return st;
}

// Uma ida ou volta no replay. Devolve { end, st }; a saida do programa sai no evento output.
async function stepOnce(cmd, fwd) {
  const text = await state.session.command(cmd);
  output(programOutput(text), 'stdout');
  const end = parseEnd(text);
  if (end) {
    state.ended = true;
    output(`fim do programa (passo ${end.step}, codigo ${end.code})`, 'console');
    return { end: true, st: null };
  }
  return { end: false, st: absorb(text, fwd) };
}

// Variaveis do quadro do topo (o `estrato` so mostra o topo). So quando parar.
async function finish() {
  if (!state.current || state.ended) return;
  const est = await state.session.command('estrato');
  state.scopes = parseEstrato(est);
}

// Anda passo a passo enquanto `keepGoing(profundidade, profundidadeInicial)` for verdade,
// parando antes se um breakpoint cair no caminho. Devolve o motivo da parada.
async function stepWhile(keepGoing) {
  const d0 = state.frames.length;
  for (let g = 0; g < MAX_STEPS; g++) {
    const r = await stepOnce('segue 1', true);
    if (r.end) return 'end';
    if (!r.st) return 'step';
    if (isBreakpoint(r.st)) return 'breakpoint';
    if (!keepGoing(state.frames.length, d0)) return 'step';
  }
  return 'step';
}

// Anda ate o proximo breakpoint ou ate o fim. Sem breakpoints, vai direto ao fim (rapido);
// com breakpoints, passo a passo, para a pilha ficar certa no ponto de parada.
async function continueForward() {
  if (!hasBreakpoints()) {
    const r = await stepOnce('segue 100000000', true);
    return r.end ? 'end' : 'step';
  }
  return stepWhile(() => true);
}

// Volta ate o breakpoint anterior: junta as ocorrencias antes do passo atual.
async function reverseToBreakpoint() {
  const s0 = state.current;
  const start = s0 ? s0.step : 1;
  let best = null;
  for (const [bpPath, lines] of state.bps) {
    const base = path.basename(bpPath);
    for (const line of lines) {
      await state.session.command('ir 1');
      for (let g = 0; g < MAX_STEPS; g++) {
        const st = parseState(await state.session.command(`ir ${base}:${line}`));
        if (!st || st.step >= start) break;
        if (best === null || st.step > best) best = st.step;
      }
    }
  }
  if (best === null) {
    await stepOnce('ir 1', false);
    return 'entry';
  }
  const r = await stepOnce(`ir ${best}`, false);
  return r.end ? 'end' : 'breakpoint';
}

function stopped(reason, description) {
  event('stopped', { reason, description: description || '', threadId: 1, allThreadsStopped: true });
}

async function reportStop(kind) {
  if (kind === 'end') {
    stopped('step', 'fim do programa');
    return;
  }
  await finish();
  stopped(kind === 'breakpoint' ? 'breakpoint' : kind === 'entry' ? 'entry' : 'step');
}

// Fila: os pedidos do DAP andam um de cada vez no mesmo processo de replay.
// Um pedido que falha responde com erro (req) ou, se for so um evento, vira saida.
let chain = Promise.resolve();
function queued(req, fn) {
  chain = chain.then(async () => {
    try {
      await fn(req);
    } catch (err) {
      if (req && req.seq !== undefined) respond(req, null, false, String(err && err.message));
      else output(`erro: ${err && err.message}`, 'stderr');
    }
  });
}

// Lista os arquivos do programa (principal e attach) pelo `symbols`, para casar breakpoints
// e mostrar o caminho certo dos quadros. Falha em silencio: so o principal fica conhecido.
function loadSourceFiles() {
  registerFile(state.program);
  try {
    const r = cp.spawnSync('bash', [state.launcher, 'symbols', state.program], {
      cwd: path.dirname(state.program),
      env: { ...process.env, OFS_SEMI: 'off', NO_COLOR: '1', OFS_ANIM: '0' },
      encoding: 'utf8',
      timeout: 120000
    });
    const i = (r.stdout || '').indexOf('{');
    if (i < 0) return;
    const sj = JSON.parse(r.stdout.slice(i));
    for (const f of sj.files || []) registerFile(path.resolve(path.dirname(state.program), f));
  } catch (_err) {
    // sem a lista: o nome-base e a pasta do programa bastam
  }
}

async function startProgram(req) {
  const a = req.arguments || {};
  if (!a.program) throw new Error('launch: falta "program"');
  state.program = path.resolve(a.cwd || path.dirname(a.program), a.program);
  if (!fs.existsSync(state.program)) throw new Error(`programa não existe: ${state.program}`);
  state.launcher = a.ofsPath || defaultLauncher();
  if (!state.launcher) throw new Error('nenhum launcher ofs encontrado (defina ofsPath ou OFS_DAP_LAUNCHER)');
  state.stopOnEntry = a.stopOnEntry !== false;
  const progArgs = Array.isArray(a.args) ? a.args.map((x) => String(x)) : [];
  loadSourceFiles();

  state.tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'ofs-dap-'));
  state.fossil = path.join(state.tmpDir, `${path.basename(state.program, '.ofs')}.fossil`);
  const stdinFd = a.stdinFile ? fs.openSync(a.stdinFile, 'r') : 'ignore';
  const recArgs = ['fossil', state.program, '-o', state.fossil];
  if (progArgs.length) recArgs.push('--', ...progArgs);
  const rec = await new Promise((resolve) => {
    const child = cp.spawn('bash', [state.launcher, ...recArgs], {
      cwd: path.dirname(state.program),
      env: { ...process.env, OFS_SEMI: 'off', NO_COLOR: '1', OFS_ANIM: '0' },
      stdio: [stdinFd, 'pipe', 'pipe']
    });
    let err = '';
    child.stderr.on('data', (d) => { err += d.toString('utf8'); });
    child.stdout.on('data', () => {}); // a saida do programa sai na reproducao
    child.on('close', (code) => resolve({ code, err }));
  });
  if (typeof stdinFd === 'number') fs.closeSync(stdinFd);
  if (rec.code !== 0 || !fs.existsSync(state.fossil)) {
    throw new Error(`falha ao gravar a execução: ${rec.err.trim() || `codigo ${rec.code}`}`);
  }
  state.session = new FossilSession({
    launcher: state.launcher,
    fossil: state.fossil,
    cwd: path.dirname(state.program),
    onStderr: (t) => output(t, 'stderr')
  });
  const first = await state.session.start();
  absorb(first, false);
  await finish();
  respond(req, {});
}

function handleRequest(req) {
  const a = req.arguments || {};
  switch (req.command) {
    case 'initialize':
      respond(req, {
        supportsConfigurationDoneRequest: true,
        supportsStepBack: true,
        supportsTerminateRequest: true,
        supportsEvaluateForHovers: false,
        exceptionBreakpointFilters: []
      });
      event('initialized');
      return;
    case 'launch':
      queued(req, startProgram);
      return;
    case 'setBreakpoints': {
      const src = a.source && a.source.path ? path.resolve(a.source.path) : (state.program || 'programa.ofs');
      const lines = new Set((a.breakpoints || []).map((b) => b.line));
      if (lines.size) {
        state.bps.set(src, lines);
        registerFile(src);
      } else {
        state.bps.delete(src);
      }
      respond(req, { breakpoints: (a.breakpoints || []).map((b) => ({ verified: true, line: b.line })) });
      return;
    }
    case 'setExceptionBreakpoints':
      respond(req, {});
      return;
    case 'configurationDone':
      state.configured = true;
      respond(req, {});
      queued(null, async () => {
        if (state.stopOnEntry) return reportStop('entry');
        const kind = await continueForward();
        return reportStop(kind);
      });
      return;
    case 'threads':
      respond(req, { threads: [{ id: 1, name: 'main' }] });
      return;
    case 'stackTrace': {
      const cur = state.current;
      const frames = [];
      if (cur && state.ended) {
        frames.push({ id: 1, name: 'fim do programa', source: frameSource(cur.file), line: cur.line, column: 1 });
      } else if (cur) {
        // quadro 1 = o topo; os de baixo vem depois, na ordem da pilha inferida
        const top = state.frames.slice().reverse();
        top.forEach((f, i) => {
          frames.push({ id: i + 1, name: f.vein, source: f.file ? frameSource(f.file) : undefined, line: f.line, column: 1 });
        });
      }
      respond(req, { stackFrames: frames, totalFrames: frames.length });
      return;
    }
    case 'scopes':
      respond(req, {
        scopes: [
          { name: 'Locais', variablesReference: SCOPE_LOCALS, expensive: false },
          { name: 'Globais', variablesReference: SCOPE_GLOBALS, expensive: false }
        ]
      });
      return;
    case 'variables': {
      const list = a.variablesReference === SCOPE_LOCALS ? state.scopes.locals
        : a.variablesReference === SCOPE_GLOBALS ? state.scopes.globals : [];
      respond(req, { variables: list.map((v) => ({ name: v.name, value: v.value, type: v.type, variablesReference: 0 })) });
      return;
    }
    case 'continue':
      respond(req, { allThreadsContinued: true });
      queued(null, async () => reportStop(await continueForward()));
      return;
    case 'next':
      // passa por cima: para quando a profundidade volta a ser a inicial (ou nao aumenta)
      respond(req, {});
      queued(null, async () => reportStop(await stepWhile((d, d0) => d > d0)));
      return;
    case 'stepIn':
      respond(req, {});
      queued(null, async () => reportStop(await stepWhile(() => false)));
      return;
    case 'stepOut':
      // sai da vein atual: para quando a profundidade cai abaixo da inicial
      respond(req, {});
      queued(null, async () => reportStop(await stepWhile((d, d0) => d >= d0)));
      return;
    case 'stepBack':
      respond(req, {});
      queued(null, async () => {
        const r = await stepOnce('cava 1', false);
        return reportStop(r.end ? 'end' : 'step');
      });
      return;
    case 'reverseContinue':
      respond(req, {});
      queued(null, async () => reportStop(await reverseToBreakpoint()));
      return;
    case 'pause':
      respond(req, {});
      return;
    case 'terminate':
    case 'disconnect':
      queued(req, async () => {
        await cleanup();
        respond(req, {});
        setImmediate(() => process.exit(0));
      });
      return;
    default:
      respond(req, null, false, `pedido sem suporte: ${req.command}`);
  }
}

async function cleanup() {
  if (state.session) await state.session.close();
  state.session = null;
  if (state.tmpDir) fs.rmSync(state.tmpDir, { recursive: true, force: true });
  state.tmpDir = null;
}

const reader = new FrameReader((msg) => {
  if (msg.type === 'request') handleRequest(msg);
}, (err) => process.stderr.write(`[ofs-dap] ${err.message}\n`));

// O VS Code nao roda este arquivo como programa principal: sobe o adaptador com
// `node -e "delete process.env.ELECTRON_RUN_AS_NODE;require(process.argv[1])" <adaptador>`.
// Por isso `require.main === module` e falso ali, o stdin nao era ligado e o adaptador
// saia com 0 antes de responder ao initialize. Entrada = executado direto ou por esse require.
// realpath: a pasta da extensao pode ser um link simbolico (ln -s para ~/.vscode/extensions).
function mesmoArquivo(caminho) {
  try {
    return fs.realpathSync(caminho) === fs.realpathSync(__filename);
  } catch (_err) {
    return false;
  }
}
const ehEntrada = require.main === module
  || (!!process.argv[1] && mesmoArquivo(process.argv[1]));
if (ehEntrada) {
  process.stdin.on('data', (chunk) => reader.push(chunk));
  process.stdin.on('end', () => {
    cleanup().finally(() => process.exit(0));
  });
  // saida abrupta (o cliente matou o processo): apaga a pasta da gravacao mesmo assim
  process.on('exit', () => {
    if (state.tmpDir) {
      try {
        fs.rmSync(state.tmpDir, { recursive: true, force: true });
      } catch (_err) {
        // nada a fazer
      }
    }
  });
  process.on('SIGTERM', () => {
    cleanup().finally(() => process.exit(0));
  });
}

module.exports = { handleRequest, isBreakpoint, sameFile };
