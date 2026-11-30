// Testes da extensao dentro do VS Code de verdade (extension host), sem stub: o
// processo do VS Code carrega este arquivo pelo --extensionTestsPath e chama run().
// Mini-runner proprio (sem mocha): cada caso roda em sequencia, falha isolada, e no fim
// grava o resultado em JSON (OFS_VSCODE_RESULT) e encerra o processo.
// Quem monta o perfil, a copia do workspace e le o JSON e o run.js (npm run test:vscode).
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const vscode = require('vscode');

const EXT_ID = 'Obsidian-Fault.obsidian-fault-script';
const LAUNCHER = process.env.OFS_VSCODE_LAUNCHER || '';
const RUN_ID = process.env.OFS_VSCODE_RUN_ID || '';
const RESULT = process.env.OFS_VSCODE_RESULT || path.join(os.tmpdir(), 'ofs-vscode-resultado.json');
const TEMPO_CASO_MS = 150000;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function afirmar(cond, msg) {
  if (!cond) throw new Error(msg);
}

async function esperar(desc, ms, pred) {
  const fim = Date.now() + ms;
  for (;;) {
    let v;
    try {
      v = await pred();
    } catch (_e) {
      v = undefined;
    }
    if (v) return v;
    if (Date.now() > fim) throw new Error(`tempo esgotado (${ms} ms): ${desc}`);
    await sleep(150);
  }
}

function comTempo(promessa, ms, desc) {
  let t;
  const limite = new Promise((_, rej) => {
    t = setTimeout(() => rej(new Error(`caso travou (${ms} ms): ${desc}`)), ms);
  });
  return Promise.race([promessa, limite]).finally(() => clearTimeout(t));
}

// --- processos da rodada: marcados pela variavel OFS_VSCODE_RUN_ID no ambiente (herdada
// pela extensao, pelo servidor LSP e pelo adaptador DAP). Nao toca nos processos alheios.
function lerProc(pid, arquivo) {
  try {
    return fs.readFileSync(`/proc/${pid}/${arquivo}`);
  } catch (_e) {
    return null;
  }
}

function ppidDe(pid) {
  const st = lerProc(pid, 'stat');
  if (!st) return -1;
  const txt = st.toString('utf8');
  return Number(txt.slice(txt.lastIndexOf(')') + 2).split(' ')[1]);
}

function envDe(pid) {
  const raw = lerProc(pid, 'environ');
  const out = {};
  if (!raw) return out;
  for (const par of raw.toString('utf8').split('\0')) {
    const i = par.indexOf('=');
    if (i > 0) out[par.slice(0, i)] = par.slice(i + 1);
  }
  return out;
}

function procsDaRodada() {
  const out = [];
  if (!RUN_ID) return out;
  for (const pid of fs.readdirSync('/proc')) {
    if (!/^\d+$/.test(pid) || Number(pid) === process.pid) continue;
    const env = envDe(pid);
    if (env.OFS_VSCODE_RUN_ID !== RUN_ID) continue;
    const cmd = (lerProc(pid, 'cmdline') || Buffer.alloc(0)).toString('utf8').replace(/\0/g, ' ').trim();
    if (cmd) out.push({ pid: Number(pid), cmd, env });
  }
  return out;
}

function lspFilhos() {
  return procsDaRodada().filter((p) => /lsp\/server\.js/.test(p.cmd) && ppidDe(p.pid) === process.pid);
}

// --- posicoes e localizacoes -------------------------------------------------------
const ws = () => vscode.workspace.workspaceFolders[0].uri.fsPath;
const arq = (nome) => path.join(ws(), nome);
const uriDe = (nome) => vscode.Uri.file(arq(nome));
const lerArq = (nome) => fs.readFileSync(arq(nome), 'utf8');

// Posicao (0-based) do n-esimo `token` na primeira linha que contem `dica`.
function posicao(texto, dica, token, nth = 0) {
  const linhas = texto.split('\n');
  const l = linhas.findIndex((x) => x.includes(dica));
  afirmar(l >= 0, `linha nao achada no fonte: ${dica}`);
  let c = -1;
  for (let k = 0; k <= nth; k++) c = linhas[l].indexOf(token, c + 1);
  afirmar(c >= 0, `token nao achado na linha: ${token}`);
  return new vscode.Position(l, c);
}

function linhaDe(texto, dica) {
  const l = texto.split('\n').findIndex((x) => x.includes(dica));
  afirmar(l >= 0, `linha nao achada: ${dica}`);
  return l; // 0-based
}

function locais(r) {
  const arr = Array.isArray(r) ? r : r ? [r] : [];
  return arr.map((l) => {
    const uri = l.targetUri || l.uri;
    const range = l.targetRange || l.range;
    return { arquivo: path.basename(uri.fsPath), linha: range.start.line, coluna: range.start.character };
  });
}

async function esperarLocais(desc, uri, pos, cmd) {
  return esperar(desc, 90000, async () => {
    const r = await vscode.commands.executeCommand(cmd, uri, pos);
    const l = locais(r);
    return l.length ? l : undefined;
  });
}

async function abrir(nome) {
  const doc = await vscode.workspace.openTextDocument(uriDe(nome));
  await vscode.window.showTextDocument(doc, { preview: false });
  return doc;
}

const diagsDe = (nome) => vscode.languages.getDiagnostics(uriDe(nome));

// --- mini-runner ------------------------------------------------------------------
const casos = [];
const resultados = [];
let lspOk = false;
let dapOk = false;

function caso(nome, fn, opts = {}) {
  casos.push({ nome, fn, opts });
}

async function executar() {
  for (const c of casos) {
    const inicio = Date.now();
    const pre = c.opts.requer === 'lsp' ? lspOk : c.opts.requer === 'dap' ? dapOk : true;
    if (!pre) {
      resultados.push({ nome: c.nome, ok: false, ms: 0, detalhe: 'pulado: pre-requisito falhou' });
      continue;
    }
    try {
      const detalhe = await comTempo(Promise.resolve().then(c.fn), TEMPO_CASO_MS, c.nome);
      resultados.push({ nome: c.nome, ok: true, ms: Date.now() - inicio, detalhe: detalhe || '' });
      if (c.opts.marca === 'lsp') lspOk = true;
      if (c.opts.marca === 'dap') dapOk = true;
    } catch (e) {
      resultados.push({ nome: c.nome, ok: false, ms: Date.now() - inicio, detalhe: String(e && e.message ? e.message : e) });
      if (c.opts.marca === 'lsp') lspOk = false;
      if (c.opts.marca === 'dap') dapOk = false;
    }
  }
}

// ======================================================================================
// CASOS: extensao e servidor LSP
// ======================================================================================
caso('extensao ativa com --disable-extensions', async () => {
  const ext = vscode.extensions.getExtension(EXT_ID);
  afirmar(ext, `extensao ${EXT_ID} nao encontrada`);
  await ext.activate();
  afirmar(ext.isActive, 'extensao nao ativou');
  const cfg = vscode.workspace.getConfiguration();
  afirmar(cfg.get('ofs.lsp.enabled') === true, 'ofs.lsp.enabled nao veio true do workspace');
  afirmar(cfg.get('ofs.path') === LAUNCHER, `ofs.path diferente do launcher: ${cfg.get('ofs.path')}`);
  return `versao do VS Code ${vscode.version}; ofs.path = launcher do repositorio`;
});

caso('LSP: servidor sobe como filho da extensao, com o launcher do repositorio', async () => {
  const f = await esperar('servidor LSP (lsp/server.js) como filho da extensao', 120000, () => lspFilhos()[0]);
  const env = envDe(f.pid);
  afirmar(env.OFS_LSP_COMPILER === LAUNCHER, `compilador do LSP e ${env.OFS_LSP_COMPILER}, nao o launcher`);
  afirmar(!/bin\/linux-x64/.test(env.OFS_LSP_COMPILER || ''), 'LSP usou o compilador embutido');
  return `pid ${f.pid}; OFS_LSP_COMPILER = launcher do repositorio`;
}, { marca: 'lsp' });

caso('LSP diagnostico: erro.ofs na linha 3, coluna 10 (identificador indefinido)', async () => {
  const doc = await abrir('erro.ofs');
  const d = await esperar('diagnostico de erro.ofs', 90000, () =>
    diagsDe('erro.ofs').find((x) => x.message.includes('identificador indefinido')));
  // compilador: erro.ofs:3:10 (1-based) = linha 2, coluna 9 (0-based) do token naoExiste
  afirmar(d.range.start.line === 2, `linha ${d.range.start.line + 1}, esperada 3`);
  afirmar(d.range.start.character === 9, `coluna ${d.range.start.character + 1}, esperada 10`);
  afirmar(doc.getText(new vscode.Range(d.range.start, d.range.end)) === 'naoExiste', 'intervalo nao cobre naoExiste');
  return `${d.message}; intervalo em 3:10 ate ${d.range.end.line + 1}:${d.range.end.character + 1}`;
}, { requer: 'lsp' });

caso('LSP definicao: dobro (vein) em principal.ofs leva a util.ofs', async () => {
  const doc = await abrir('principal.ofs');
  const pos = posicao(doc.getText(), 'forge r = dobro', 'dobro');
  const alvo = posicao(lerArq('util.ofs'), 'vein dobro', 'dobro');
  const l = await esperarLocais('definicao de dobro', doc.uri, pos, 'vscode.executeDefinitionProvider');
  afirmar(l[0].arquivo === 'util.ofs', `arquivo ${l[0].arquivo}`);
  afirmar(l[0].linha === alvo.line && l[0].coluna === alvo.character, `alvo ${l[0].linha}:${l[0].coluna}`);
  return `util.ofs:${l[0].linha + 1}:${l[0].coluna + 1}`;
}, { requer: 'lsp' });

caso('LSP definicao: metodo p.soma() leva a impl de Ponto em util.ofs', async () => {
  const doc = await abrir('principal.ofs');
  const pos = posicao(doc.getText(), 'echo(p.soma())', 'soma');
  const alvo = posicao(lerArq('util.ofs'), 'vein soma', 'soma');
  const l = await esperarLocais('definicao de soma', doc.uri, pos, 'vscode.executeDefinitionProvider');
  afirmar(l[0].arquivo === 'util.ofs' && l[0].linha === alvo.line && l[0].coluna === alvo.character,
    `alvo ${l[0].arquivo}:${l[0].linha}:${l[0].coluna}`);
  return `util.ofs:${l[0].linha + 1}:${l[0].coluna + 1}`;
}, { requer: 'lsp' });

caso('LSP definicao: Ponto (monolith de arquivo anexado) em principal.ofs', async () => {
  const doc = await abrir('principal.ofs');
  const pos = posicao(doc.getText(), 'forge p: Ponto', 'Ponto');
  const alvo = posicao(lerArq('util.ofs'), 'monolith Ponto', 'Ponto');
  const l = await esperarLocais('definicao de Ponto', doc.uri, pos, 'vscode.executeDefinitionProvider');
  afirmar(l[0].arquivo === 'util.ofs' && l[0].linha === alvo.line, `alvo ${l[0].arquivo}:${l[0].linha}`);
  return `util.ofs:${l[0].linha + 1}`;
}, { requer: 'lsp' });

caso('LSP referencias: dobro (declaracao em util.ofs e uso em principal.ofs)', async () => {
  const doc = await abrir('util.ofs');
  const pos = posicao(doc.getText(), 'vein dobro', 'dobro');
  const r = await esperar('referencias de dobro', 90000, async () => {
    const refs = await vscode.commands.executeCommand('vscode.executeReferenceProvider', doc.uri, pos);
    return refs && refs.length >= 2 ? refs : undefined;
  });
  const arqs = r.map((x) => `${path.basename(x.uri.fsPath)}:${x.range.start.line + 1}`);
  afirmar(arqs.some((s) => s.startsWith('util.ofs:')), `sem a declaracao: ${arqs}`);
  afirmar(arqs.some((s) => s.startsWith('principal.ofs:')), `sem o uso em principal.ofs: ${arqs}`);
  return arqs.join(', ');
}, { requer: 'lsp' });

function textoHover(hs) {
  return hs.map((h) => h.contents.map((c) => (typeof c === 'string' ? c : c.value)).join('\n')).join('\n');
}

caso('LSP hover: assinatura e doc de dobro e de soma', async () => {
  const doc = await abrir('principal.ofs');
  const pHover = posicao(doc.getText(), 'forge r = dobro', 'dobro');
  const txt = await esperar('hover de dobro', 90000, async () => {
    const hs = await vscode.commands.executeCommand('vscode.executeHoverProvider', doc.uri, pHover);
    const t = hs && hs.length ? textoHover(hs) : '';
    return /dobro\(v: stone\) -> stone/.test(t) ? t : undefined;
  });
  afirmar(/Dobra o valor de entrada/.test(txt), `sem a doc de dobro: ${txt}`);
  const pSoma = posicao(doc.getText(), 'echo(p.soma())', 'soma');
  const txt2 = textoHover(await vscode.commands.executeCommand('vscode.executeHoverProvider', doc.uri, pSoma));
  afirmar(/soma\(self\)|soma\(/.test(txt2) && /Soma as duas coordenadas/.test(txt2), `hover de soma: ${txt2}`);
  return 'dobro(v: stone) -> stone + doc; soma com doc';
}, { requer: 'lsp' });

caso('LSP completar: membros depois de `p.` (soma, x)', async () => {
  const doc = await abrir('principal.ofs');
  const linha = doc.getText().split('\n').findIndex((x) => x.includes('echo(p.soma())'));
  const col = doc.lineAt(linha).text.indexOf('p.soma') + 2;
  const pos = new vscode.Position(linha, col);
  const labels = await esperar('completar apos p.', 90000, async () => {
    const lista = await vscode.commands.executeCommand('vscode.executeCompletionItemProvider', doc.uri, pos, '.');
    const l = lista ? lista.items.map((i) => (typeof i.label === 'string' ? i.label : i.label.label)) : [];
    return l.includes('soma') ? l : undefined;
  });
  afirmar(labels.includes('x'), `sem o campo x: ${labels.slice(0, 12)}`);
  return `membros: ${labels.filter((l) => ['soma', 'x', 'y'].includes(l)).join(', ')}`;
}, { requer: 'lsp' });

caso('LSP completar: palavras-chave e vein anexada (dobro) fora de um membro', async () => {
  const doc = await abrir('principal.ofs');
  const linha = doc.getText().split('\n').findIndex((x) => x.includes('echo(p.soma())'));
  const pos = new vscode.Position(linha, 4); // inicio de `echo`
  const labels = await esperar('completar no corpo de main', 90000, async () => {
    const lista = await vscode.commands.executeCommand('vscode.executeCompletionItemProvider', doc.uri, pos);
    const l = lista ? lista.items.map((i) => (typeof i.label === 'string' ? i.label : i.label.label)) : [];
    return l.includes('forge') ? l : undefined;
  });
  for (const w of ['forge', 'cycle', 'dobro']) afirmar(labels.includes(w), `falta ${w}`);
  return 'forge, cycle e dobro (anexada) aparecem';
}, { requer: 'lsp' });

caso('LSP renomear: dobro em util.ofs (anexado) renomeia tambem principal.ofs', async () => {
  await vscode.commands.executeCommand('workbench.action.closeAllEditors');
  const doc = await abrir('util.ofs');
  const pos = posicao(doc.getText(), 'vein dobro', 'dobro');
  const edit = await esperar('renomear dobro', 90000, async () => {
    const e = await vscode.commands.executeCommand('vscode.executeDocumentRenameProvider', doc.uri, pos, 'duplica');
    return e && e.size ? e : undefined;
  });
  const arqs = {};
  for (const [uri, edits] of edit.entries()) {
    const nome = path.basename(uri.fsPath);
    arqs[nome] = edits.map((x) => ({ novo: x.newText, linha: x.range.start.line + 1 }));
  }
  afirmar(arqs['util.ofs'] && arqs['principal.ofs'], `arquivos no WorkspaceEdit: ${Object.keys(arqs)}`);
  for (const [nome, es] of Object.entries(arqs)) {
    for (const e of es) afirmar(e.novo === 'duplica', `novo nome errado em ${nome}: ${e.novo}`);
  }
  // o WorkspaceEdit so e inspecionado, nao aplicado: os arquivos ficam como estavam
  afirmar(lerArq('util.ofs').includes('vein dobro'), 'rename aplicou no disco (nao deveria)');
  return Object.entries(arqs).map(([n, es]) => `${n}: linhas ${es.map((e) => e.linha).join(',')}`).join('; ');
}, { requer: 'lsp' });

caso('LSP texto nao salvo: erro novo aparece sem gravar e sem arquivo temporario sobrando', async () => {
  await vscode.commands.executeCommand('workbench.action.closeAllEditors');
  const doc = await abrir('principal.ofs');
  const original = lerArq('principal.ofs');
  const linhaAlvo = linhaDe(doc.getText(), 'echo(r)');
  const editor = vscode.window.activeTextEditor;
  await editor.edit((eb) => eb.insert(new vscode.Position(linhaAlvo, 0), '    echo(semNome)\n'));
  afirmar(doc.isDirty, 'documento nao ficou sujo');
  const d = await esperar('diagnostico do texto nao salvo', 90000, () =>
    diagsDe('principal.ofs').find((x) => x.message.includes('semNome')));
  afirmar(d.range.start.line === linhaAlvo, `linha ${d.range.start.line + 1}, esperada ${linhaAlvo + 1}`);
  afirmar(lerArq('principal.ofs') === original, 'o arquivo em disco mudou sem salvar');
  // o temporario (.principal.lsp-*.ofs) so existe durante a analise
  await esperar('limpeza do temporario', 10000, () =>
    fs.readdirSync(ws()).filter((n) => n.includes('.principal.lsp-')).length === 0);
  // desfazer: volta ao disco e o diagnostico novo some
  await vscode.window.showTextDocument(doc, { preview: false });
  await vscode.commands.executeCommand('workbench.action.files.revert');
  await esperar('documento voltar ao disco', 20000, () => !doc.isDirty);
  await esperar('diagnostico do texto nao salvo sumir', 90000, () =>
    !diagsDe('principal.ofs').some((x) => x.message.includes('semNome')));
  return `erro em ${d.range.start.line + 1}:${d.range.start.character + 1} (${d.message}); disco intacto; revert limpou`;
}, { requer: 'lsp' });

// ======================================================================================
// CASOS: depurador (DAP) sobre o fossil, com a configuracao `ofs`
// Sequencia (depura.ofs): fat(1) = 1, fat(2) = 2, fat(3) = 6; main soma 9.
// ======================================================================================
const dap = { paradas: [], saida: '', tracker: null };

function sessao() {
  const s = vscode.debug.activeDebugSession;
  afirmar(s, 'nenhuma sessao de depuracao ativa');
  return s;
}

async function esperarParada(n, ms = 60000) {
  await esperar(`parada ${n} (stopped)`, ms, () => dap.paradas.length >= n);
  return dap.paradas[n - 1];
}

// Manda o pedido DAP (continue, stepIn, next, stepOut, stepBack, reverseContinue) e espera
// a proxima parada (evento `stopped`), contando pelo indice: sem corrida com o evento.
async function andar(cmd) {
  const n = dap.paradas.length;
  await sessao().customRequest(cmd, { threadId: 1 });
  return esperarParada(n + 1);
}

async function pilha() {
  const r = await sessao().customRequest('stackTrace', { threadId: 1 });
  return r.stackFrames;
}

async function variaveis(frameId) {
  const s = sessao();
  const sc = await s.customRequest('scopes', { frameId });
  const out = {};
  for (const e of sc.scopes) {
    const v = await s.customRequest('variables', { variablesReference: e.variablesReference });
    for (const x of v.variables) if (!(x.name in out)) out[x.name] = x.value;
  }
  return out;
}

const nomesPilha = (fr) => fr.map((f) => f.name).join(',');
let L = {}; // linhas 1-based de depura.ofs

caso('DAP: sessao `ofs` sobe com breakpoints e para na entrada', async () => {
  const texto = lerArq('depura.ofs');
  L = {
    if: linhaDe(texto, 'if (n < 2)') + 1,
    ret: linhaDe(texto, 'return n * fat(n - 1)') + 1,
    tot: linhaDe(texto, 'total = total + fat(i)') + 1,
    echo: linhaDe(texto, 'echo(total)') + 1
  };
  const uri = uriDe('depura.ofs');
  dap.tracker = vscode.debug.registerDebugAdapterTrackerFactory('ofs', {
    createDebugAdapterTracker() {
      return {
        onDidSendMessage(m) {
          if (m.type !== 'event') return;
          if (m.event === 'stopped') dap.paradas.push(m.body);
          if (m.event === 'output' && m.body) dap.saida += m.body.output || '';
        }
      };
    }
  });
  vscode.debug.addBreakpoints([
    new vscode.SourceBreakpoint(new vscode.Location(uri, new vscode.Position(L.tot - 1, 0))),
    new vscode.SourceBreakpoint(new vscode.Location(uri, new vscode.Position(L.ret - 1, 0)))
  ]);
  const cfg = {
    type: 'ofs', request: 'launch', name: 'OFS teste (integracao)',
    program: arq('depura.ofs'), cwd: ws(), stopOnEntry: true, ofsPath: LAUNCHER
  };
  const ok = await vscode.debug.startDebugging(vscode.workspace.workspaceFolders[0], cfg);
  afirmar(ok, 'startDebugging recusou a configuracao');
  const p = await esperarParada(1);
  afirmar(p.reason === 'entry', `motivo da parada: ${p.reason}`);
  return `parada de entrada (reason=entry); breakpoints nas linhas ${L.tot} e ${L.ret}`;
}, { marca: 'dap' });

caso('DAP: continue para no breakpoint de main (total = total + fat(i)), total = 0', async () => {
  const p = await andar('continue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(fr[0].name === 'main' && fr[0].line === L.tot, `topo ${fr[0].name}:${fr[0].line}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.total === '0', `total = ${v.total}, esperado 0`);
  return `main:${fr[0].line}, total = 0`;
}, { requer: 'dap' });

caso('DAP: stepIn entra em fat(1) com pilha (fat, main) e n = 1', async () => {
  const p = await andar('stepIn');
  afirmar(p.reason === 'step', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(nomesPilha(fr) === 'fat,main', `pilha: ${nomesPilha(fr)}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.n === '1', `n = ${v.n}, esperado 1`);
  return `pilha ${nomesPilha(fr)}; n = 1`;
}, { requer: 'dap' });

caso('DAP: stepOut sai de fat(1) e para em main (pilha de 1 quadro)', async () => {
  const p = await andar('stepOut');
  afirmar(p.reason === 'step', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(nomesPilha(fr) === 'main', `pilha: ${nomesPilha(fr)}`);
  return `main:${fr[0].line}`;
}, { requer: 'dap' });

caso('DAP: continue para no breakpoint de main (i = 2), total = 1', async () => {
  const p = await andar('continue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(fr[0].name === 'main' && fr[0].line === L.tot, `topo ${fr[0].name}:${fr[0].line}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.total === '1', `total = ${v.total}, esperado 1`);
  return 'main, total = 1';
}, { requer: 'dap' });

caso('DAP: stepIn em fat(2) e next dentro de fat (linha da chamada recursiva)', async () => {
  let p = await andar('stepIn');
  afirmar(p.reason === 'step', `stepIn motivo: ${p.reason}`);
  let fr = await pilha();
  afirmar(nomesPilha(fr) === 'fat,main', `pilha de fat(2): ${nomesPilha(fr)}`);
  let v = await variaveis(fr[0].id);
  afirmar(v.n === '2', `n = ${v.n}, esperado 2`);
  p = await andar('next');
  // a linha da chamada recursiva tem breakpoint: o adaptador pode reportar step ou breakpoint
  afirmar(p.reason === 'step' || p.reason === 'breakpoint', `next motivo: ${p.reason}`);
  fr = await pilha();
  afirmar(fr[0].name === 'fat' && fr[0].line === L.ret, `topo ${fr[0].name}:${fr[0].line}, esperado fat:${L.ret}`);
  return `next (${p.reason}) em fat:${fr[0].line}`;
}, { requer: 'dap' });

caso('DAP: continue para no breakpoint de main (i = 3), total = 3', async () => {
  const p = await andar('continue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(fr[0].name === 'main' && fr[0].line === L.tot, `topo ${fr[0].name}:${fr[0].line}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.total === '3', `total = ${v.total}, esperado 3 (1 + fat(2))`);
  return 'main, total = 3';
}, { requer: 'dap' });

caso('DAP: breakpoint dentro de fat(3): pilha (fat, main) e n = 3', async () => {
  const p = await andar('continue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(nomesPilha(fr) === 'fat,main', `pilha: ${nomesPilha(fr)}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.n === '3', `n = ${v.n}, esperado 3`);
  return `pilha ${nomesPilha(fr)}; n = 3`;
}, { requer: 'dap' });

caso('DAP: recursao: fat(2) dentro de fat(3) mostra (fat, fat, main) com linhas de chamada', async () => {
  const p = await andar('continue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(nomesPilha(fr) === 'fat,fat,main', `pilha da recursao: ${nomesPilha(fr)}`);
  afirmar(fr[0].line === L.ret && fr[1].line === L.ret && fr[2].line === L.tot,
    `linhas ${fr.map((f) => f.line).join(',')} (esperado ${L.ret},${L.ret},${L.tot})`);
  const v = await variaveis(fr[0].id);
  afirmar(v.n === '2', `n do quadro de cima = ${v.n}, esperado 2`);
  return `pilha ${nomesPilha(fr)}; linhas ${fr.map((f) => f.line).join(',')}; n topo = 2`;
}, { requer: 'dap' });

caso('DAP: continue ate o fim do programa (fim do programa, saida 9)', async () => {
  const p = await andar('continue');
  afirmar(p.description === 'fim do programa', `descricao: ${p.description}`);
  afirmar(/\b9\b/.test(dap.saida), `saida sem o 9: ${JSON.stringify(dap.saida)}`);
  return `stopped: ${p.description}; saida = ${JSON.stringify(dap.saida.trim())}`;
}, { requer: 'dap' });

caso('DAP: stepBack depois do fim volta um passo (sai do fim)', async () => {
  const p = await andar('stepBack');
  afirmar(p.reason === 'step', `motivo: ${p.reason}`);
  const fr = await pilha();
  afirmar(fr.length && fr[0].name !== 'fim do programa', `ainda no fim: ${nomesPilha(fr)}`);
  // o passo de volta cai no echo(total), logo depois do laco, em main
  afirmar(fr[0].name === 'main' && fr[0].line === L.echo, `topo ${fr[0].name}:${fr[0].line}, esperado main:${L.echo}`);
  return `topo ${fr[0].name}:${fr[0].line}`;
}, { requer: 'dap' });

caso('DAP: reverseContinue volta ao breakpoint anterior', async () => {
  const p = await andar('reverseContinue');
  afirmar(p.reason === 'breakpoint', `motivo: ${p.reason}`);
  const fr = await pilha();
  // o anterior, indo para tras a partir do fim, e a chamada fat(2) dentro de fat(3): pilha (fat, fat, main), n = 2
  afirmar(nomesPilha(fr) === 'fat,fat,main' && fr[0].line === L.ret, `pilha ${nomesPilha(fr)} linha ${fr[0].line}, esperado fat,fat,main em ${L.ret}`);
  const v = await variaveis(fr[0].id);
  afirmar(v.n === '2', `n = ${v.n}, esperado 2`);
  return `breakpoint em fat:${fr[0].line} (pilha ${nomesPilha(fr)}; n = 2)`;
}, { requer: 'dap' });

caso('DAP: disconnect encerra a sessao sem adaptador, fossil ou ofscc vivos', async () => {
  const fimSessao = new Promise((res) => {
    const d = vscode.debug.onDidTerminateDebugSession(() => { d.dispose(); res(true); });
  });
  await vscode.debug.stopDebugging(sessao());
  await esperar('sessao terminar', 30000, () => fimSessao);
  vscode.debug.removeBreakpoints(vscode.debug.breakpoints);
  if (dap.tracker) dap.tracker.dispose();
  const restos = () => procsDaRodada().filter((p) => /dap\/adapter\.js|fossil|ofscc/.test(p.cmd));
  await esperar('adaptador e fossil encerrarem', 15000, () => restos().length === 0);
  const tmpOfs = fs.readdirSync(os.tmpdir()).filter((n) => n.startsWith('ofs-'));
  afirmar(tmpOfs.length === 0, `pastas temporarias sobrando: ${tmpOfs}`);
  return 'adaptador, fossil e ofscc encerrados; pastas temporarias limpas';
}, { requer: 'dap' });

// ======================================================================================
async function main() {
  const inicio = Date.now();
  let erroGeral = null;
  try {
    await executar();
  } catch (e) {
    erroGeral = String(e && e.message ? e.message : e);
  }
  const passou = resultados.filter((r) => r.ok).length;
  const falhou = resultados.length - passou;
  const out = {
    ok: !erroGeral && falhou === 0,
    erroGeral,
    versaoVSCode: vscode.version,
    passou,
    falhou,
    ms: Date.now() - inicio,
    casos: resultados
  };
  fs.writeFileSync(RESULT, JSON.stringify(out, null, 2), 'utf8');
  process.exit(out.ok ? 0 : 1);
}

exports.run = function run() {
  // o resultado sai pelo arquivo JSON; o processo termina em main() (process.exit)
  return main().catch((e) => {
    fs.writeFileSync(RESULT, JSON.stringify({ ok: false, erroGeral: String(e && e.stack || e), casos: resultados }, null, 2), 'utf8');
    process.exit(1);
  });
};
