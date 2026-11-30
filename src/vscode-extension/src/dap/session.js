// Motor do depurador: um processo `ofs fossil replay <arq> --dig` por sessao, falado por
// pipe. O modo --dig le comandos do stdin e imprime "(fossil) " antes de cada leitura;
// esse prompt separa as respostas. Sem dependencias.
//
// Comandos usados (ver docs/TOOLS.md, "ofs fossil", modo interativo):
//   segue [n]  avanca; cava [n] volta; ir <passo|arquivo.ofs:linha|vein>; onde; estrato; sai.
'use strict';

const cp = require('child_process');

const PROMPT = '(fossil) ';
const STATE_RE = /^fossil: passo (\d+) \| (.*?):(\d+) \| vein (\S+)\s*$/m;
const END_RE = /^fossil: fim do programa \(passo (\d+), codigo (-?\d+)\)/m;
// quadro da pilha real do `onde` (quadro 0 = o topo; ver fs_frame_line no interpreter)
const FRAME_RE = /^fossil: quadro (\d+) \| (.*?):(\d+) \| vein (\S+)\s*$/gm;
const SRC_RE = /^  (\d+) \| (.*)$/m;

class FossilSession {
  // launcher: caminho do launcher `ofs`; fossil: arquivo gravado; onStderr: texto do stderr.
  constructor({ launcher, fossil, cwd, onStderr }) {
    this.launcher = launcher;
    this.fossil = fossil;
    this.cwd = cwd;
    this.onStderr = onStderr || (() => {});
    this.buf = '';
    this.waiter = null;
    this.exited = false;
    this.exitCode = null;
    this.queue = Promise.resolve();
    this.child = null;
  }

  // Sobe o processo e devolve o texto inicial (passo 1).
  start() {
    const env = { ...process.env, OFS_SEMI: 'off', NO_COLOR: '1', OFS_ANIM: '0' };
    this.child = cp.spawn('bash', [this.launcher, 'fossil', 'replay', this.fossil, '--dig'], {
      cwd: this.cwd,
      env,
      stdio: ['pipe', 'pipe', 'pipe'],
      detached: true
    });
    this.child.stdout.on('data', (d) => {
      this.buf += d.toString('utf8');
      this._tryResolve();
    });
    this.child.stderr.on('data', (d) => this.onStderr(d.toString('utf8')));
    this.child.stdin.on('error', () => {});
    this.child.on('exit', (code) => {
      this.exited = true;
      this.exitCode = code;
      this._flushEnd();
    });
    return this._next();
  }

  _tryResolve() {
    if (!this.waiter) return;
    const i = this.buf.indexOf(PROMPT);
    if (i < 0) return;
    const text = this.buf.slice(0, i);
    this.buf = this.buf.slice(i + PROMPT.length);
    const w = this.waiter;
    this.waiter = null;
    w(text);
  }

  _flushEnd() {
    if (!this.waiter) return;
    const w = this.waiter;
    this.waiter = null;
    const rest = this.buf;
    this.buf = '';
    w(rest);
  }

  _next() {
    return new Promise((resolve) => {
      this.waiter = resolve;
      this._tryResolve();
      if (this.exited) this._flushEnd();
    });
  }

  // Envia um comando e devolve a resposta (texto ate o proximo prompt). Um por vez.
  command(text) {
    const run = () => {
      if (this.exited) return Promise.resolve('');
      this.child.stdin.write(`${text}\n`);
      return this._next();
    };
    const p = this.queue.then(run, run);
    this.queue = p.catch(() => {});
    return p;
  }

  // Encerra: `sai` e, se nao sair, mata o grupo (inclui as camadas de fork).
  close() {
    if (!this.child) return Promise.resolve();
    const child = this.child;
    return new Promise((resolve) => {
      if (this.exited) return resolve();
      const timer = setTimeout(() => {
        try {
          process.kill(-child.pid, 'SIGKILL');
        } catch (_err) {
          // o grupo ja nao existe
        }
      }, 1500);
      child.once('exit', () => {
        clearTimeout(timer);
        resolve();
      });
      try {
        child.stdin.write('sai\n');
        child.stdin.end();
      } catch (_err) {
        // stdin fechado: o timer mata o grupo
      }
    });
  }
}

// Estado de um texto de resposta: passo, arquivo, linha, vein e linha do fonte.
function parseState(text) {
  const m = STATE_RE.exec(text);
  if (!m) return null;
  const src = SRC_RE.exec(text);
  return {
    step: parseInt(m[1], 10),
    file: m[2].trim(),
    line: parseInt(m[3], 10),
    vein: m[4],
    source: src ? src[2] : ''
  };
}

// Pilha real do `onde`, do fundo ao topo: [{ vein, file, line }]. Vazia quando o
// fossil nao mostra a pilha (versao antiga): o adaptador infere a pilha pelos passos.
function parseFrames(text) {
  const frames = [];
  FRAME_RE.lastIndex = 0;
  let m;
  while ((m = FRAME_RE.exec(text)) !== null) {
    frames.push({ depth: parseInt(m[1], 10), file: m[2].trim(), line: parseInt(m[3], 10), vein: m[4] });
  }
  frames.sort((a, b) => b.depth - a.depth);
  return frames.map(({ vein, file, line }) => ({ vein, file, line }));
}

function parseEnd(text) {
  const m = END_RE.exec(text);
  return m ? { step: parseInt(m[1], 10), code: parseInt(m[2], 10) } : null;
}

// Saida do programa: linhas da resposta que nao sao o cabecalho do depurador.
function programOutput(text) {
  const out = [];
  for (const line of text.split('\n')) {
    if (line === '') continue;
    if (/^fossil: (passo \d+ \||fim do programa)/.test(line)) continue;
    if (/^fossil: quadro \d+ \|/.test(line)) continue;
    if (/^  \d+ \| /.test(line)) continue;
    out.push(line);
  }
  return out.join('\n');
}

// Saida do `estrato`: locais e globais (linhas com 4 espacos e `nome: tipo = valor`).
// Valor de Array ou monolith com itens ocupa varias linhas: a linha da variavel
// termina em `[` ou `{`; os itens vem com 8 espacos e o bloco fecha numa linha
// so com `]` ou `}` (4 espacos). O valor guardado junta essas linhas com "\n".
function parseEstrato(text) {
  const scopes = { locals: [], globals: [] };
  let cur = null;
  let open = null;
  for (const line of text.split('\n')) {
    if (open) {
      open.value += '\n' + line;
      if (/^\s{4}[\]}]\s*$/.test(line)) open = null;
      continue;
    }
    if (/^\s{2}locais:\s*$/.test(line)) { cur = scopes.locals; continue; }
    if (/^\s{2}globais:\s*$/.test(line)) { cur = scopes.globals; continue; }
    const m = /^\s{4}([A-Za-z_][A-Za-z0-9_]*): (\S+) = (.*)$/.exec(line);
    if (m && cur) {
      const v = { name: m[1], type: m[2], value: m[3] };
      cur.push(v);
      if (/[\[{]$/.test(v.value)) open = v;
    }
  }
  return scopes;
}

module.exports = { FossilSession, parseState, parseFrames, parseEnd, programOutput, parseEstrato };
