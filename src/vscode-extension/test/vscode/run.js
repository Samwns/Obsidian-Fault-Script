#!/usr/bin/env node
// Roda a extensao no VS Code de verdade (test/vscode/index.js, via --extensionTestsPath)
// e mostra a tabela de casos. Nao baixa nada e nao usa o seu perfil do VS Code:
// perfil de usuario, pasta de extensoes e copia do workspace sao temporarios e somem no fim.
//   npm run test:vscode            (dentro de src/vscode-extension)
//   node src/vscode-extension/test/vscode/run.js
// Variaveis opcionais:
//   OFS_VSCODE_BIN   comando do VS Code (padrao: code)
//   OFS_VSCODE_TMP   pasta onde criar o temporario (padrao: a pasta temporaria do sistema)
//   OFS_VSCODE_KEEP  1 = nao apaga o perfil e a copia do workspace (para depurar)
'use strict';

const cp = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const os = require('os');
const path = require('path');

const EXT = path.resolve(__dirname, '..', '..');
const ROOT = path.resolve(EXT, '..', '..');
const LAUNCHER = path.join(ROOT, 'src', 'packaging', 'linux', 'ofs');
const MODELO = path.join(__dirname, 'workspace');
const INDEX = path.join(__dirname, 'index.js');
const CODE = process.env.OFS_VSCODE_BIN || 'code';
const LIMITE_MS = 420000;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// processos da rodada: o ambiente carrega a marca OFS_VSCODE_RUN_ID (herdada pelo VS Code,
// pela extensao, pelo LSP e pelo adaptador DAP); nada fora desta rodada e tocado.
function procsDaRodada(id) {
  const out = [];
  for (const pid of fs.readdirSync('/proc')) {
    if (!/^\d+$/.test(pid) || Number(pid) === process.pid) continue;
    // o processo pode sair entre as leituras (VS Code esta fechando): qualquer falha = ignora
    try {
      const env = fs.readFileSync(`/proc/${pid}/environ`, 'utf8');
      if (!env.split('\0').includes(`OFS_VSCODE_RUN_ID=${id}`)) continue;
      const cmd = fs.readFileSync(`/proc/${pid}/cmdline`, 'utf8').replace(/\0/g, ' ').trim();
      out.push({ pid: Number(pid), cmd });
    } catch (_e) {
      continue;
    }
  }
  return out;
}

function escrever(arq, obj) {
  fs.mkdirSync(path.dirname(arq), { recursive: true });
  fs.writeFileSync(arq, JSON.stringify(obj, null, 2) + '\n', 'utf8');
}

function linhaTabela(c) {
  const det = String(c.detalhe || '').replace(/\|/g, '/').replace(/\n/g, ' ');
  return `| ${c.ok ? 'passou' : 'FALHOU'} | ${c.nome} | ${det} |`;
}

async function main() {
  for (const [nome, arq] of [['launcher', LAUNCHER], ['index.js', INDEX], ['workspace', MODELO]]) {
    if (!fs.existsSync(arq)) throw new Error(`${nome} nao encontrado: ${arq}`);
  }
  fs.accessSync(LAUNCHER, fs.constants.X_OK);

  const base = fs.mkdtempSync(path.join(process.env.OFS_VSCODE_TMP || os.tmpdir(), 'ofs-vscode-'));
  const ud = path.join(base, 'perfil');
  const exts = path.join(base, 'extensoes');
  const tmp = path.join(base, 'tmp');
  const ws = path.join(base, 'workspace');
  const resultado = path.join(base, 'resultado.json');
  const log = path.join(base, 'vscode.log');
  const id = crypto.randomBytes(8).toString('hex');
  let codigo = 1;
  let saida = null;
  try {
    fs.mkdirSync(exts, { recursive: true });
    fs.mkdirSync(tmp, { recursive: true });
    fs.cpSync(MODELO, ws, { recursive: true });

    // perfil temporario: sem atualizacoes, telemetria, confianca de workspace ou tela inicial
    escrever(path.join(ud, 'User', 'settings.json'), {
      'security.workspace.trust.enabled': false,
      'telemetry.telemetryLevel': 'off',
      'update.mode': 'none',
      'extensions.autoUpdate': false,
      'extensions.autoCheckUpdates': false,
      'workbench.startupEditor': 'none',
      'workbench.tips.enabled': false
    });
    // configuracao do workspace de teste: o launcher do repositorio, nunca o do PATH
    escrever(path.join(ws, '.vscode', 'settings.json'), {
      'ofs.path': LAUNCHER,
      'ofs.lsp.enabled': true,
      'ofs.autoInstallCompiler': false,
      'ofs.preferEmbeddedCompiler': false,
      'ofs.diagnosticsOnType': true,
      'ofs.semicolonWarnings': false
    });

    const env = {
      ...process.env,
      OFS_SEMI: 'off',
      NO_COLOR: '1',
      TMPDIR: tmp,
      OFS_VSCODE_RUN_ID: id,
      OFS_VSCODE_RESULT: resultado,
      OFS_VSCODE_LAUNCHER: LAUNCHER
    };
    const args = [
      '--disable-workspace-trust',
      '--disable-gpu',
      '--no-sandbox',
      '--ozone-platform=x11',
      `--extensionDevelopmentPath=${EXT}`,
      `--extensionTestsPath=${INDEX}`,
      `--user-data-dir=${ud}`,
      `--extensions-dir=${exts}`,
      '--disable-extensions',
      ws
    ];
    const fd = fs.openSync(log, 'w');
    // o `code` do sistema devolve logo (sobe o processo grafico e sai); o resultado vem pelo JSON
    const filho = cp.spawn(CODE, args, { env, stdio: ['ignore', fd, fd] });
    const saiu = new Promise((res) => filho.on('exit', (c) => res(c)));
    const inicio = Date.now();
    while (!fs.existsSync(resultado)) {
      if (Date.now() - inicio > LIMITE_MS) break;
      await sleep(250);
    }
    await Promise.race([saiu, sleep(3000)]);
    // espera o VS Code desta rodada fechar sozinho (o runner encerra o processo)
    const fimEsp = Date.now();
    while (procsDaRodada(id).length && Date.now() - fimEsp < 20000) await sleep(250);
    const orfaos = procsDaRodada(id);
    for (const p of orfaos) {
      try { process.kill(p.pid, 'SIGTERM'); } catch (_e) { /* ja saiu */ }
    }
    await sleep(500);
    for (const p of procsDaRodada(id)) {
      try { process.kill(p.pid, 'SIGKILL'); } catch (_e) { /* ja saiu */ }
    }
    fs.closeSync(fd);

    if (!fs.existsSync(resultado)) {
      saida = fs.readFileSync(log, 'utf8').split('\n').slice(-30).join('\n');
      console.error('O VS Code nao gravou o resultado (ver o log abaixo).');
      console.error(saida);
      return 1;
    }
    const r = JSON.parse(fs.readFileSync(resultado, 'utf8'));
    console.log(`VS Code ${r.versaoVSCode}: ${r.passou} passou, ${r.falhou} falhou (${(r.ms / 1000).toFixed(1)} s)`);
    console.log('');
    console.log('| resultado | caso | detalhe |');
    console.log('|---|---|---|');
    for (const c of r.casos || []) console.log(linhaTabela(c));
    if (r.erroGeral) console.log(`\nErro geral: ${r.erroGeral}`);
    if (orfaos.length) {
      console.log('\nProcessos orfaos encerrados pelo runner (FALHA):');
      for (const p of orfaos) console.log(`  ${p.pid} ${p.cmd}`);
    } else {
      console.log('\nNenhum processo da rodada sobrou (ofscc, fossil, adaptador ou LSP).');
    }
    const ok = r.ok && orfaos.length === 0;
    codigo = ok ? 0 : 1;
    return codigo;
  } finally {
    if (process.env.OFS_VSCODE_KEEP === '1') {
      console.log(`\nPerfil e workspace mantidos em: ${base}`);
    } else {
      fs.rmSync(base, { recursive: true, force: true });
    }
  }
}

main().then((c) => process.exit(c), (e) => {
  console.error(e && e.stack ? e.stack : e);
  process.exit(1);
});
