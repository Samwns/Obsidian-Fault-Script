const vscode = require('vscode');
const cp = require('child_process');
const path = require('path');
const fs = require('fs');
const os = require('os');
const https = require('https');
const http = require('http');

const { KEYWORDS, TYPES, MODULES, MODULE_DOCS, BUILTINS, LOW_LEVEL_INTRINSICS, STDLIB_COMPLETIONS, HOVER_DOCS } = require('./shared/lang');
const lspClient = require('./lsp/client');
const lspAnalysis = require('./lsp/analysis');

const DIAGNOSTIC_REGEX = /^(.*):(\d+):(\d+):\s*(.*)$/;
// Matches new brace syntax: attach {name}  or  attach {F:path}
const ATTACH_LIB_REGEX  = /^\s*(?:attach|import)\s*\{\s*([A-Za-z_][A-Za-z0-9_.\-]*)\s*\}\s*$/;
const ATTACH_FILE_REGEX = /^\s*attach\s*\{\s*[Ff](?:ile)?:\s*([^}]+?)\s*\}\s*$/;
const ATTACH_REGEX = ATTACH_LIB_REGEX; // kept for back-compat references
const REGISTRY_URL = 'https://raw.githubusercontent.com/Samwns/Obsidian-Fault-Script/main/src/packages/registry.json';
const REGISTRY_CACHE_TTL_MS = 60 * 60 * 1000; // 1 hour
const VEIN_REGEX = /^\s*(?:(?:extern|rift)\s+)?vein\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(/;
const MONOLITH_REGEX = /^\s*monolith\s+([A-Za-z_][A-Za-z0-9_]*)(?:\s+layout\s+(?:native|packed|c))?\s*\{/;
const RELEASES_API = 'https://api.github.com/repos/Samwns/Obsidian-Fault-Script/releases/latest';

let extensionContextRef = null;
let managedCompilerPathCache = null;
let compilerInstallPromise = null;
let activeExecution = null;
let installedLibDecoration = null;
let outdatedLibDecoration = null;
let registryCache = null;
let registryCacheTime = 0;

function platformTriple() {
  if (process.platform === 'win32' && os.arch() === 'x64') return 'win32-x64';
  if (process.platform === 'linux' && os.arch() === 'x64') return 'linux-x64';
  if (process.platform === 'darwin' && os.arch() === 'arm64') return 'darwin-arm64';
  return null;
}

function getEmbeddedCompilerPath() {
  const triple = platformTriple();
  if (!triple || !extensionContextRef?.extensionPath) {
    return null;
  }

  const fileName = process.platform === 'win32' ? 'ofs.exe' : 'ofs';
  const candidate = path.join(extensionContextRef.extensionPath, 'bin', triple, fileName);
  return fs.existsSync(candidate) ? candidate : null;
}

function compilerHasNativeRuntime(ofsPath) {
  if (!ofsPath || ofsPath === 'ofs') {
    return true;
  }

  const compilerDir = path.dirname(ofsPath);
  return fs.existsSync(path.join(compilerDir, 'magma.o'));
}

function ensureDir(dirPath) {
  fs.mkdirSync(dirPath, { recursive: true });
}

function getManagedCompilerPath() {
  if (!extensionContextRef?.globalStorageUri?.fsPath) {
    return null;
  }

  const installDir = path.join(extensionContextRef.globalStorageUri.fsPath, 'compiler');
  ensureDir(installDir);
  return process.platform === 'win32'
    ? path.join(installDir, 'ofs.exe')
    : path.join(installDir, 'ofs');
}

function httpGetJson(url) {
  return new Promise((resolve, reject) => {
    const req = https.get(url, { headers: { 'User-Agent': 'obsidian-fault-src/vscode-extension' } }, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        resolve(httpGetJson(res.headers.location));
        return;
      }

      if (res.statusCode !== 200) {
        reject(new Error(`HTTP ${res.statusCode} while fetching ${url}`));
        return;
      }

      let raw = '';
      res.setEncoding('utf8');
      res.on('data', (chunk) => { raw += chunk; });
      res.on('end', () => {
        try {
          resolve(JSON.parse(raw));
        } catch (err) {
          reject(err);
        }
      });
    });
    req.on('error', reject);
  });
}

function downloadToFile(url, destPath) {
  return new Promise((resolve, reject) => {
    const file = fs.createWriteStream(destPath);
    const request = https.get(url, { headers: { 'User-Agent': 'obsidian-fault-src/vscode-extension' } }, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        file.close(() => {
          fs.rm(destPath, { force: true }, () => {
            resolve(downloadToFile(res.headers.location, destPath));
          });
        });
        return;
      }

      if (res.statusCode !== 200) {
        file.close(() => fs.rm(destPath, { force: true }, () => reject(new Error(`HTTP ${res.statusCode} while downloading asset`))));
        return;
      }

      res.pipe(file);
      file.on('finish', () => file.close(resolve));
    });

    request.on('error', (err) => {
      file.close(() => fs.rm(destPath, { force: true }, () => reject(err)));
    });
  });
}

function pickReleaseAsset(releaseData) {
  const assets = Array.isArray(releaseData?.assets) ? releaseData.assets : [];
  if (process.platform === 'linux' && os.arch() === 'x64') {
    return assets.find((a) => /^ofs-linux-x64-installer-.*\.tar\.gz$/.test(a.name))
      || assets.find((a) => a.name === 'ofs-linux-x64-installer.tar.gz');
  }

  if (process.platform === 'win32' && os.arch() === 'x64') {
    return assets.find((a) => /^ofs-windows-x64-installer-.*\.exe$/.test(a.name))
      || assets.find((a) => a.name === 'ofs-windows-x64-installer.exe');
  }

  if (process.platform === 'darwin' && os.arch() === 'arm64') {
    return assets.find((a) => /^ofs-macos-arm64-installer-.*\.pkg$/.test(a.name))
      || assets.find((a) => a.name === 'ofs-macos-arm64-installer.pkg');
  }

  return null;
}

async function installCompilerFromRelease(progress) {
  progress.report({ message: 'Checking latest OFS release...', increment: 10 });
  const release = await httpGetJson(RELEASES_API);
  const asset = pickReleaseAsset(release);
  if (!asset?.browser_download_url || !asset?.name) {
    throw new Error(`No compatible installer found for ${process.platform}-${os.arch()}`);
  }

  const managedPath = getManagedCompilerPath();
  if (!managedPath) {
    throw new Error('Could not prepare extension storage for compiler install');
  }

  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'ofs-ext-install-'));
  const assetPath = path.join(tmpDir, asset.name);

  progress.report({ message: `Downloading ${asset.name}...`, increment: 35 });
  await downloadToFile(asset.browser_download_url, assetPath);

  if (process.platform === 'linux') {
    const unpackDir = path.join(tmpDir, 'unpack');
    ensureDir(unpackDir);
    const extracted = await runExecFile('tar', ['-xzf', assetPath, '-C', unpackDir]);
    if (extracted.error) {
      throw new Error((extracted.stderr || extracted.stdout || 'Failed to extract Linux installer').trim());
    }

    const binaryCandidate = path.join(unpackDir, 'ofs');
    if (!fs.existsSync(binaryCandidate)) {
      throw new Error('Downloaded package does not contain compiler binary');
    }

    fs.copyFileSync(binaryCandidate, managedPath);
    fs.chmodSync(managedPath, 0o755);

    const installDir = path.dirname(managedPath);
    for (const runtimeFile of ['magma.o']) {
      const sourcePath = path.join(unpackDir, runtimeFile);
      if (fs.existsSync(sourcePath)) {
        fs.copyFileSync(sourcePath, path.join(installDir, runtimeFile));
      }
    }

    progress.report({ message: 'Compiler installed in extension storage.', increment: 45 });
    fs.rmSync(tmpDir, { recursive: true, force: true });
    return managedPath;
  }

  if (process.platform === 'win32') {
    progress.report({ message: 'Running Windows installer...', increment: 20 });
    const winInstall = await runExecFile('powershell', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      `Start-Process -FilePath '${assetPath.replace(/'/g, "''")}' -Verb RunAs -Wait`
    ]);
    if (winInstall.error) {
      throw new Error((winInstall.stderr || winInstall.stdout || 'Windows installer execution failed').trim());
    }
    fs.rmSync(tmpDir, { recursive: true, force: true });
    return 'ofs';
  }

  if (process.platform === 'darwin') {
    fs.rmSync(tmpDir, { recursive: true, force: true });
    throw new Error('Automatic install on macOS requires admin privileges. Install the .pkg from Releases.');
  }

  fs.rmSync(tmpDir, { recursive: true, force: true });
  throw new Error(`Unsupported platform: ${process.platform}-${os.arch()}`);
}

function getWorkspaceRoot() {
  return vscode.workspace.workspaceFolders?.[0]?.uri.fsPath || vscode.workspace.rootPath || undefined;
}

function getBundledCompilerPath() {
  const root = getWorkspaceRoot();
  if (!root) {
    return null;
  }

  const candidates = process.platform === 'win32'
    ? [
        path.join(root, 'ofs', 'ofscc', 'ofscc_v2.exe'),
        path.join(root, 'ofs', 'ofscc', 'ofscc.exe'),
        path.join(root, 'ofs', 'build', 'ofs.exe'),
        path.join(root, 'ofs', 'build', 'Release', 'ofs.exe')
      ]
    : [
        path.join(root, 'ofs', 'ofscc', 'ofscc_v2'),
        path.join(root, 'ofs', 'ofscc', 'ofscc'),
        path.join(root, 'ofs', 'build', 'ofs')
      ];

  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) {
      return candidate;
    }
  }

  return null;
}

function getOfsPath() {
  const configured = vscode.workspace.getConfiguration().get('ofs.path', 'ofs');
  if (configured && configured !== 'ofs') {
    return configured;
  }

  const preferEmbedded = vscode.workspace.getConfiguration().get('ofs.preferEmbeddedCompiler', true);
  if (preferEmbedded) {
    const embedded = getEmbeddedCompilerPath();
    if (embedded) {
      return embedded;
    }
  }

  const bundled = getBundledCompilerPath();
  if (bundled) {
    return bundled;
  }

  const managed = managedCompilerPathCache || getManagedCompilerPath();
  if (managed && fs.existsSync(managed)) {
    managedCompilerPathCache = managed;
    return managed;
  }

  return configured;
}

function getOfsPathForNativeBuild() {
  const configured = vscode.workspace.getConfiguration().get('ofs.path', 'ofs');
  if (configured && configured !== 'ofs') {
    return configured;
  }

  const bundled = getBundledCompilerPath();
  if (bundled && compilerHasNativeRuntime(bundled)) {
    return bundled;
  }

  const preferEmbedded = vscode.workspace.getConfiguration().get('ofs.preferEmbeddedCompiler', true);
  if (preferEmbedded) {
    const embedded = getEmbeddedCompilerPath();
    if (embedded && compilerHasNativeRuntime(embedded)) {
      return embedded;
    }
  }

  const managed = managedCompilerPathCache || getManagedCompilerPath();
  if (managed && fs.existsSync(managed) && compilerHasNativeRuntime(managed)) {
    managedCompilerPathCache = managed;
    return managed;
  }

  return configured;
}

function ensureCompilerExecutable(ofsPath) {
  if (!ofsPath || ofsPath === 'ofs' || process.platform === 'win32') {
    return ofsPath;
  }

  try {
    fs.chmodSync(ofsPath, 0o755);
  } catch {
    // Ignore chmod failures here and let execution report the real error later.
  }

  return ofsPath;
}

async function resolveReadyOfsPath() {
  if (compilerInstallPromise) {
    await compilerInstallPromise;
  }

  let ofsPath = getOfsPath();
  if (ofsPath !== 'ofs') {
    return ensureCompilerExecutable(ofsPath);
  }

  if (await commandExists('ofs')) {
    return 'ofs';
  }

  const autoInstall = vscode.workspace.getConfiguration().get('ofs.autoInstallCompiler', true);
  if (!autoInstall) {
    return null;
  }

  if (!compilerInstallPromise) {
    compilerInstallPromise = vscode.window.withProgress(
      {
        location: vscode.ProgressLocation.Notification,
        title: 'Installing OFS compiler',
        cancellable: false
      },
      async (progress) => installCompilerFromRelease(progress)
    ).then((installedPath) => {
      if (installedPath && installedPath !== 'ofs') {
        managedCompilerPathCache = installedPath;
      }
      vscode.window.showInformationMessage('OFS compiler installed and ready to use.');
      return installedPath;
    }).catch((err) => {
      vscode.window.showWarningMessage(`OFS compiler auto-install failed: ${err.message}`);
      return null;
    }).finally(() => {
      compilerInstallPromise = null;
    });
  }

  await compilerInstallPromise;
  ofsPath = getOfsPath();
  if (ofsPath === 'ofs' && !(await commandExists('ofs'))) {
    return null;
  }

  return ensureCompilerExecutable(ofsPath);
}

async function commandExists(commandName) {
  if (!commandName) {
    return false;
  }

  const checker = process.platform === 'win32' ? 'where' : 'which';
  const result = await runExecFile(checker, [commandName]);
  return !result.error;
}

async function ensureCompilerInstalledOnActivate() {
  const autoInstall = vscode.workspace.getConfiguration().get('ofs.autoInstallCompiler', true);
  if (!autoInstall) {
    return null;
  }

  const configured = vscode.workspace.getConfiguration().get('ofs.path', 'ofs');
  if (configured && configured !== 'ofs') {
    return configured;
  }

  const preferEmbedded = vscode.workspace.getConfiguration().get('ofs.preferEmbeddedCompiler', true);
  if (preferEmbedded) {
    const embedded = getEmbeddedCompilerPath();
    if (embedded) {
      return embedded;
    }
  }

  const bundled = getBundledCompilerPath();
  if (bundled) {
    return bundled;
  }

  const managed = getManagedCompilerPath();
  if (managed && fs.existsSync(managed)) {
    managedCompilerPathCache = managed;
    return managed;
  }

  if (await commandExists('ofs')) {
    return 'ofs';
  }

  if (compilerInstallPromise) {
    return compilerInstallPromise;
  }

  compilerInstallPromise = vscode.window.withProgress(
    {
      location: vscode.ProgressLocation.Notification,
      title: 'Installing OFS compiler',
      cancellable: false
    },
    async (progress) => installCompilerFromRelease(progress)
  ).then((installedPath) => {
    if (installedPath && installedPath !== 'ofs') {
      managedCompilerPathCache = installedPath;
    }
    vscode.window.showInformationMessage('OFS compiler installed and ready to use.');
    return installedPath;
  }).catch((err) => {
    vscode.window.showWarningMessage(`OFS compiler auto-install failed: ${err.message}`);
    return null;
  }).finally(() => {
    compilerInstallPromise = null;
  });

  return compilerInstallPromise;
}

async function setExecutionContext(running, paused) {
  await vscode.commands.executeCommand('setContext', 'ofs.executionRunning', running);
  await vscode.commands.executeCommand('setContext', 'ofs.executionPaused', paused);
}

function stopExecutionWatcher() {
  return undefined;
}

async function clearActiveExecution() {
  stopExecutionWatcher();
  activeExecution = null;
  await setExecutionContext(false, false);
}

function isProcessAlive(pid) {
  if (!pid) {
    return false;
  }

  try {
    process.kill(pid, 0);
    return true;
  } catch {
    return false;
  }
}

function startExecutionWatcher() {
  return undefined;
}

function normalizeTerminalChunk(chunk) {
  return String(chunk).replace(/\r?\n/g, '\r\n');
}

async function waitForShellIntegration(terminal, timeoutMs = 1500) {
  if (terminal.shellIntegration) {
    return terminal.shellIntegration;
  }

  return new Promise((resolve) => {
    let settled = false;
    const timer = setTimeout(() => {
      if (!settled) {
        settled = true;
        disposable.dispose();
        resolve(terminal.shellIntegration || null);
      }
    }, timeoutMs);

    const disposable = vscode.window.onDidChangeTerminalShellIntegration(({ terminal: changedTerminal, shellIntegration }) => {
      if (changedTerminal !== terminal || settled) {
        return;
      }

      settled = true;
      clearTimeout(timer);
      disposable.dispose();
      resolve(shellIntegration);
    });
  });
}

function getOrCreateExecutionTerminal(cwd, ofsPath) {
  if (cwd) {
    const env = {};
    const compilerDir = ofsPath && ofsPath !== 'ofs' ? path.dirname(ofsPath) : '';
    if (compilerDir && fs.existsSync(compilerDir)) {
      const pathKey = process.platform === 'win32' ? 'Path' : 'PATH';
      env[pathKey] = `${compilerDir}${path.delimiter}${process.env[pathKey] || process.env.PATH || ''}`;
    }
    const terminal = vscode.window.createTerminal({ name: 'OFS', cwd, env });
    terminal.show(true);
    return terminal;
  }

  const existingTerminal = vscode.window.activeTerminal;
  if (existingTerminal) {
    return existingTerminal;
  }

  const terminal = vscode.window.createTerminal({ name: 'OFS' });
  terminal.show(true);
  return terminal;
}

async function runCompiledExecutableInTerminal(compiled, terminalName) {
  await terminateActiveExecution({ silent: true });

  const terminal = getOrCreateExecutionTerminal();

  activeExecution = {
    paused: false,
    terminal,
    childProcess: null,
    shellExecution: null
  };

  await setExecutionContext(true, false);
  terminal.show(true);

  const shellIntegration = await waitForShellIntegration(terminal);
  if (shellIntegration) {
    const execution = shellIntegration.executeCommand(compiled.exePath, []);
    activeExecution.shellExecution = execution;
    execution.exitCode.then(async () => {
      await clearActiveExecution();
    }).catch(async () => {
      await clearActiveExecution();
    });
    return;
  }

  terminal.sendText(getExecutableRunCommand(compiled.exePath));
}

async function pauseActiveExecution() {
  if (!activeExecution) {
    vscode.window.showWarningMessage('Nenhuma execucao OFS ativa para pausar.');
    return;
  }

  if (process.platform === 'win32') {
    vscode.window.showWarningMessage('Pausar execucao no terminal atual nao e suportado no Windows.');
    return;
  }

  const pid = activeExecution.childProcess?.pid;
  if (!pid) {
    activeExecution.terminal?.sendText('\u001A', false);
    activeExecution.paused = true;
    await setExecutionContext(true, true);
    return;
  }

  try {
    process.kill(pid, 'SIGSTOP');
    activeExecution.paused = true;
    await setExecutionContext(true, true);
  } catch (err) {
    if (!isProcessAlive(pid)) {
      await clearActiveExecution();
      return;
    }
    vscode.window.showErrorMessage(`Falha ao pausar execucao OFS: ${err.message}`);
  }
}

async function resumeActiveExecution() {
  if (!activeExecution) {
    vscode.window.showWarningMessage('Nenhuma execucao OFS ativa para continuar.');
    return;
  }

  if (process.platform === 'win32') {
    vscode.window.showWarningMessage('Continuar execucao no terminal atual nao e suportado no Windows.');
    return;
  }

  const pid = activeExecution.childProcess?.pid;
  if (!pid) {
    activeExecution.terminal?.sendText('fg');
    activeExecution.paused = false;
    await setExecutionContext(true, false);
    return;
  }

  try {
    process.kill(pid, 'SIGCONT');
    activeExecution.paused = false;
    await setExecutionContext(true, false);
  } catch (err) {
    if (!isProcessAlive(pid)) {
      await clearActiveExecution();
      return;
    }
    vscode.window.showErrorMessage(`Falha ao continuar execucao OFS: ${err.message}`);
  }
}

async function terminateActiveExecution(options = {}) {
  if (!activeExecution) {
    if (!options.silent) {
      vscode.window.showWarningMessage('Nenhuma execucao OFS ativa para encerrar.');
    }
    return;
  }

  const pid = activeExecution.childProcess?.pid;
  if (activeExecution.liveServer) {
    if (activeExecution.watchers) {
      for (const watcher of activeExecution.watchers) {
        try { watcher.close(); } catch {}
      }
    }
    await new Promise((resolve) => activeExecution.liveServer.close(resolve));
    await clearActiveExecution();
    return;
  }
  if (!pid) {
    activeExecution.terminal?.sendText('\u0003', false);
    await clearActiveExecution();
    return;
  }

  try {
    if (process.platform === 'win32') {
      await runExecFile('taskkill', ['/PID', String(pid), '/T', '/F']);
    } else {
      process.kill(pid, 'SIGTERM');
    }
  } catch (err) {
    if (!isProcessAlive(pid)) {
      await clearActiveExecution();
      return;
    }

    vscode.window.showErrorMessage(`Falha ao encerrar execucao OFS: ${err.message}`);
    return;
  }

  activeExecution.paused = false;
  activeExecution.terminal?.show(true);
}

function getShellCommand(ofsPath, filePath) {
  const escapedOfs = ofsPath.replace(/"/g, '\\"');
  const escapedFile = filePath.replace(/"/g, '\\"');

  if (process.platform !== 'win32') {
    return `"${escapedOfs}" "${escapedFile}"`;
  }

  const terminalConfig = vscode.workspace.getConfiguration('terminal.integrated');
  const defaultProfile = terminalConfig.get('defaultProfile.windows', '');

  if (/cmd|command\s*prompt/i.test(defaultProfile)) {
    return `"${escapedOfs}" "${escapedFile}"`;
  }

  // Safe default for modern VS Code on Windows, where PowerShell/pwsh is common.
  return `& "${escapedOfs}" "${escapedFile}"`;
}

function getTerminalRunCommand(ofsPath, filePath) {
  const fileName = path.basename(filePath).replace(/"/g, '\\"');
  const compilerName = path.basename(ofsPath || 'ofs').toLowerCase();
  const isOfscc = compilerName.startsWith('ofscc');

  if (process.platform === 'win32') {
    if (isOfscc) {
      return `& "${ofsPath.replace(/"/g, '\\"')}" "${fileName}" -o "${fileName}.exe"`;
    }

    if (ofsPath === 'ofs' || compilerName === 'ofs.exe') {
      return `ofs run "${fileName}"`;
    }

    return `& "${ofsPath.replace(/"/g, '\\"')}" run "${fileName}"`;
  }

  if (isOfscc) {
    return `"${ofsPath.replace(/"/g, '\\"')}" "${fileName}" -o "${fileName}.bin"`;
  }

  if (ofsPath === 'ofs' || compilerName === 'ofs') {
    if (ofsPath === 'ofs') {
      return `ofs run "${fileName}"`;
    }
    return `"${ofsPath.replace(/"/g, '\\"')}" run "${fileName}"`;
  }

  return `"${ofsPath.replace(/"/g, '\\"')}" run "${fileName}"`;
}

function createRangeFromLineCol(document, line, col) {
  const lineIdx = Math.max(line - 1, 0);
  const colIdx = Math.max(col - 1, 0);
  const safeLine = Math.min(lineIdx, document.lineCount - 1);
  const safeCol = Math.min(colIdx, document.lineAt(safeLine).text.length);
  const start = new vscode.Position(safeLine, safeCol);
  const end = new vscode.Position(safeLine, Math.min(safeCol + 1, document.lineAt(safeLine).text.length));
  return new vscode.Range(start, end);
}

// Known stdlib library names -> filenames (mirrors compiler's STDLIB_NAMES map)
const STDLIB_NAMES = {
  'core':            'core.ofs',
  'math':            'math.ofs',
  'string':          'string.ofs',
  'io':              'io.ofs',
  'webserver':       'webserver.ofs',
  'oes':          'oes.ofs',
  'ofshtml':         'ofshtml.ofs',
  'odl':       'odl.ofs',
  'webui':           'webui.ofs',
  'serve':           'webserver.ofs',
  'bedrock':         'bedrock.ofs',
  'bedrock-packet':  'bedrock_packet.ofs',
  'terminal-colors': 'terminal_colors.ofs',
  'memory-modes':    'memory_modes.ofs',
  'rift':            'rift.ofs',
  'canvas':          'canvas.ofs',
  'window':          'window.ofs',
  'net-windows':     'net_windows.ofs',
  'oll-x11':         'oll_x11.ofs',
  'android':         'android.ofs',
  'android-http':    'android_http.ofs',
  'android-input':   'android_input.ofs',
  'android-webview': 'android_webview.ofs',
  'audio-android':   'audio_android.ofs',
  'audio-desktop':   'audio_desktop.ofs',
  'avi':             'avi.ofs',
  'oal-android':     'oal_android.ofs',
  'oal-runtime':     'oal_runtime.ofs',
  'oal-x11':         'oal_x11.ofs',
  'oal-macos':       'oal_macos.ofs',
  'oll-macos':       'oll_macos.ofs',
  'cocoa-macos':     'cocoa_macos.ofs',
  'png':             'png.ofs',
  'sha256':          'sha256.ofs',
  'tls':             'tls.ofs',
  'wav':             'wav.ofs',
  'zip':             'zip.ofs',
  'test-lib':        'test_lib.ofs',
  'fs':              'fs.ofs',
  'net':             'net.ofs',
  'http':            'http.ofs',
  'oll':             'oll.ofs',
  'ui':              'ui.ofs',
  'raster':          'raster.ofs',
  'ttf':             'ttf.ofs',
  'x11win':          'x11win.ofs',
  'icons':           'icons.ofs',
  'hashmap':         'hashmap.ofs',
  'strbuf':          'strbuf.ofs',
};

function getStdlibSearchDirs(docDir) {
  const dirs = [];
  const envPath = process.env.OFS_STDLIB_PATH;
  if (envPath) dirs.push(envPath);
  let d = docDir || '';
  for (let i = 0; i < 6 && d; i++) {
    const candidate = path.join(d, 'stdlib');
    if (fs.existsSync(candidate)) dirs.push(candidate);
    const repoCandidate = path.join(d, 'ofs', 'stdlib');
    if (fs.existsSync(repoCandidate)) dirs.push(repoCandidate);
    const parent = path.dirname(d);
    if (parent === d) break;
    d = parent;
  }
  dirs.push('/usr/local/share/ofs/stdlib', '/usr/share/ofs/stdlib');
  return dirs;
}

function resolveLibraryPath(libName, docDir) {
  const filename = STDLIB_NAMES[libName] || (libName + '.ofs');
  for (const dir of getStdlibSearchDirs(docDir)) {
    const candidate = path.join(dir, filename);
    if (fs.existsSync(candidate)) return candidate;
  }
  for (const base of getLibSearchPaths()) {
    const pkg = path.join(base, libName, 'libs', filename);
    if (fs.existsSync(pkg)) return pkg;
    const direct = path.join(base, filename);
    if (fs.existsSync(direct)) return direct;
  }

  let repo = docDir || '';
  for (let i = 0; i < 8 && repo; i++) {
    const pkg = path.join(repo, 'src/packages', 'src', libName, 'libs', filename);
    if (fs.existsSync(pkg)) return pkg;
    const parent = path.dirname(repo);
    if (parent === repo) break;
    repo = parent;
  }
  return null;
}

function getLibSearchPaths() {
  const env = process.env.OFS_LIB_PATH || '';
  const sep = process.platform === 'win32' ? ';' : ':';
  return env.split(sep).map((p) => p.trim()).filter(Boolean);
}

function resolveAttachPath(modulePath, docDir) {
  // attach {F:path} — explicit file reference
  const fileParts = modulePath.match(/^[Ff](?:ile)?:(.+)$/);
  if (fileParts) {
    const fp = fileParts[1].trim();
    const local = path.resolve(docDir, fp);
    if (fs.existsSync(local)) return local;
    for (const base of getLibSearchPaths()) {
      const candidate = path.resolve(base, fp);
      if (fs.existsSync(candidate)) return candidate;
    }
    return null;
  }

  // attach {name} — stdlib / package library
  const byName = resolveLibraryPath(modulePath, docDir);
  if (byName) return byName;

  // Fallback: treat as a direct relative file path
  const local = path.resolve(docDir, modulePath);
  if (fs.existsSync(local)) return local;

  for (const base of getLibSearchPaths()) {
    const candidate = path.resolve(base, modulePath);
    if (fs.existsSync(candidate)) return candidate;
  }

  return null;
}

function parseAttachTargets(sourceText) {
  const lines = sourceText.split(/\r?\n/);
  const targets = [];

  for (const line of lines) {
    let m = line.match(ATTACH_LIB_REGEX);
    if (m) { targets.push(m[1]); continue; }
    m = line.match(ATTACH_FILE_REGEX);
    if (m) { targets.push('F:' + m[1].trim()); }
  }

  return targets;
}

function extractModuleSymbols(sourceText) {
  const lines = sourceText.split(/\r?\n/);
  const symbols = [];

  for (const line of lines) {
    let m = line.match(VEIN_REGEX);
    if (m) {
      symbols.push({ name: m[1], kind: vscode.CompletionItemKind.Function });
      continue;
    }

    m = line.match(MONOLITH_REGEX);
    if (m) {
      symbols.push({ name: m[1], kind: vscode.CompletionItemKind.Struct });
    }
  }

  return symbols;
}

function collectAttachSymbols(document) {
  const docDir = path.dirname(document.fileName || '');
  const queue = parseAttachTargets(document.getText());
  const visitedFiles = new Set();
  const symbols = [];

  while (queue.length > 0) {
    const modulePath = queue.shift();
    const resolved = resolveAttachPath(modulePath, docDir);
    if (!resolved || visitedFiles.has(resolved)) {
      continue;
    }

    visitedFiles.add(resolved);

    let content = '';
    try {
      content = fs.readFileSync(resolved, 'utf8');
    } catch {
      continue;
    }

    symbols.push(...extractModuleSymbols(content));
    queue.push(...parseAttachTargets(content));
  }

  const dedup = new Map();
  for (const symbol of symbols) {
    if (!dedup.has(symbol.name)) {
      dedup.set(symbol.name, symbol);
    }
  }

  return Array.from(dedup.values());
}

const ANSI_REGEX = /\u001b\[[0-9;?]*[A-Za-z]/g;
// Cabecalhos do ofscc:
//   [ERRO SINTATICO arquivo:l:c]: msg   (antes so l:c; o arquivo e o do attach)
//   [ERRO SEMANTICO arquivo:l:c]: msg   (+ "voce quis dizer", "dica:")
//   [ERRO DE CONTRATO arquivo:l:c]: msg (+ "regra em arquivo:l:c")
//   [ERRO DE ATTACH arquivo:l]: msg
//   [AVISO DE TIPO arquivo:l:c]: msg
//   [fault E0042] l:c: msg
//   arquivo.ofs:l:c: msg                (formato legado)
const COMPILER_HEADER_REGEX = /^\[(ERRO SINTATICO|ERRO SEMANTICO|ERRO DE CONTRATO|ERRO DE ATTACH|AVISO DE TIPO|AVISO SEMANTICO)\s+(.+?)\]:\s*(.*)$/;
const COMPILER_FAULT_REGEX = /^\[fault (E\d+)\]\s*(\d+):(\d+):\s*(.*)$/;
// [;] do ofscc (ofs/ofscc/ofscc.ofs, semi_msg_forgot): grupo 1 = o texto, 2 = arquivo, 3 = linha, 4 = coluna
const SEMI_WARNING_REGEX = /^\[;\]\s*((?:você|voce|olvidaste|you)[^']*';')\s+(?:em|en|at)\s+(.+):(\d+):(\d+)(?:\s+\(.*\))?\s*$/;

function splitLocation(loc) {
  // "arquivo:l:c", "arquivo:l", "l:c" ou "l"; o arquivo pode conter ':' (Windows)
  let m = loc.match(/^(.*):(\d+):(\d+)$/);
  if (m) return { file: m[1].trim() || null, line: Number.parseInt(m[2], 10), col: Number.parseInt(m[3], 10) };
  m = loc.match(/^(\d+):(\d+)$/);
  if (m) return { file: null, line: Number.parseInt(m[1], 10), col: Number.parseInt(m[2], 10) };
  m = loc.match(/^(.*):(\d+)$/);
  if (m) return { file: m[1].trim() || null, line: Number.parseInt(m[2], 10), col: 1 };
  m = loc.match(/^(\d+)$/);
  if (m) return { file: null, line: Number.parseInt(m[1], 10), col: 1 };
  return null;
}

function parseCompilerMessages(output) {
  const messages = [];
  const lines = String(output || '').replace(ANSI_REGEX, '').split(/\r?\n/);
  let current = null;

  for (const rawLine of lines) {
    // ruido do indicador de progresso do compilador (spinner, "Reading", "done ...")
    if (rawLine.includes('\r') || /^\s*[\u2192\u2713\u2717]/.test(rawLine) || /^done\s/.test(rawLine)) {
      current = null;
      continue;
    }
    // ';' que falta (OFS_SEMI=warn): "[;] voce esqueceu o ';' em arq:l:c" (pt/es/en)
    let s = rawLine.match(SEMI_WARNING_REGEX);
    if (s) {
      current = {
        severity: 'warning', kind: 'semi', code: null, file: s[2].trim() || null,
        line: Number.parseInt(s[3], 10), col: Number.parseInt(s[4], 10),
        wholeLine: false, message: s[1].trim(), extra: []
      };
      messages.push(current);
      continue;
    }
    let m = rawLine.match(COMPILER_HEADER_REGEX);
    if (m) {
      const loc = splitLocation(m[2].trim());
      if (loc) {
        const kind = m[1];
        current = {
          severity: kind.startsWith('AVISO') ? 'warning' : 'error',
          kind,
          code: null,
          file: loc.file,
          line: loc.line,
          col: loc.col,
          wholeLine: kind === 'ERRO DE ATTACH',
          message: m[3].trim(),
          extra: []
        };
        messages.push(current);
        continue;
      }
    }
    m = rawLine.match(COMPILER_FAULT_REGEX);
    if (m) {
      current = {
        severity: 'error', kind: 'fault', code: m[1], file: null,
        line: Number.parseInt(m[2], 10), col: Number.parseInt(m[3], 10),
        wholeLine: false, message: m[4].trim(), extra: []
      };
      messages.push(current);
      continue;
    }
    m = rawLine.match(DIAGNOSTIC_REGEX);
    if (m && m[1].trim().endsWith('.ofs')) {
      current = {
        severity: 'error', kind: 'legacy', code: null, file: m[1].trim(),
        line: Number.parseInt(m[2], 10), col: Number.parseInt(m[3], 10),
        wholeLine: false, message: m[4].trim() || 'Unknown OFS error', extra: []
      };
      messages.push(current);
      continue;
    }
    // linhas de continuacao (indentadas) pertencem a ultima mensagem
    if (current && /^\s{2,}\S/.test(rawLine)) {
      const text = rawLine.trim();
      if (!text.startsWith('-->')) {
        current.extra.push(text);
      } else if (current.kind === 'ERRO SINTATICO') {
        current.extra.push(text.replace(/^-->\s*/, ''));
      }
      continue;
    }
    if (rawLine.trim() === '' ) {
      continue;
    }
    current = null;
  }
  return messages;
}

function compilerMessageText(msg) {
  const prefix = msg.code ? `[${msg.code}] ` : '';
  const extra = msg.extra.filter((l) => !/^\(um modulo verificado/.test(l));
  return prefix + [msg.message, ...extra].join('\n');
}

function sameFilePath(a, b, baseDir) {
  if (!a || !b) return false;
  const norm = (p) => path.resolve(baseDir, p);
  const na = norm(a);
  const nb = norm(b);
  return process.platform === 'win32' ? na.toLowerCase() === nb.toLowerCase() : na === nb;
}

function rangeForMessage(textLines, msg) {
  const lineIdx = Math.min(Math.max(msg.line - 1, 0), Math.max(textLines.length - 1, 0));
  const lineText = textLines[lineIdx] || '';
  if (msg.wholeLine) {
    const first = lineText.search(/\S/);
    return new vscode.Range(lineIdx, Math.max(first, 0), lineIdx, lineText.length);
  }
  const colIdx = Math.min(Math.max(msg.col - 1, 0), lineText.length);
  // realca a palavra/token que comeca na coluna indicada
  const rest = lineText.slice(colIdx);
  const word = rest.match(/^[A-Za-z_][A-Za-z0-9_]*/);
  const len = word ? word[0].length : 1;
  return new vscode.Range(lineIdx, colIdx, lineIdx, Math.min(colIdx + len, Math.max(lineText.length, colIdx + 1)));
}

// Devolve Map<caminho absoluto, Diagnostic[]>. Erros sem arquivo pertencem ao documento.
// Erros em arquivos `attach` vao para o proprio arquivo e, alem disso, um resumo
// aparece no documento (na linha do attach correspondente) para nao passar despercebido.
function parseDiagnosticsByFile(document, output) {
  const baseDir = path.dirname(document.fileName);
  const byFile = new Map();
  const docKey = document.fileName;
  const push = (key, diag) => {
    if (!byFile.has(key)) byFile.set(key, []);
    byFile.get(key).push(diag);
  };
  const docLines = document.getText().split(/\r?\n/);

  for (const msg of parseCompilerMessages(output)) {
    const severity = msg.severity === 'warning'
      ? vscode.DiagnosticSeverity.Warning
      : vscode.DiagnosticSeverity.Error;
    const text = compilerMessageText(msg);
    const isDoc = !msg.file || sameFilePath(msg.file, document.fileName, baseDir);

    if (isDoc) {
      const diag = new vscode.Diagnostic(rangeForMessage(docLines, msg), text, severity);
      diag.source = 'ofscc';
      if (msg.code) diag.code = msg.code;
      push(docKey, diag);
      continue;
    }

    let otherPath = path.resolve(baseDir, msg.file);
    if (!fs.existsSync(otherPath)) {
      const root = getWorkspaceRoot();
      if (root && fs.existsSync(path.resolve(root, msg.file))) {
        otherPath = path.resolve(root, msg.file);
      }
    }
    let otherLines = [];
    try { otherLines = fs.readFileSync(otherPath, 'utf8').split(/\r?\n/); } catch { /* arquivo ilegivel */ }
    const diag = new vscode.Diagnostic(rangeForMessage(otherLines, msg), text, severity);
    diag.source = 'ofscc';
    if (msg.code) diag.code = msg.code;
    push(otherPath, diag);

    // ponteiro no documento: linha do attach que traz o arquivo com problema
    const base = path.basename(msg.file);
    let attachLine = docLines.findIndex((l) => /^\s*attach\s*\{/.test(l) && l.includes(base));
    if (attachLine < 0) attachLine = docLines.findIndex((l) => /^\s*attach\s*\{/.test(l));
    if (attachLine < 0) attachLine = 0;
    const attachText = docLines[attachLine] || '';
    const pointer = new vscode.Diagnostic(
      new vscode.Range(attachLine, 0, attachLine, attachText.length),
      `${base}:${msg.line}:${msg.col}: ${msg.message}`,
      severity
    );
    pointer.source = 'ofscc';
    push(docKey, pointer);
  }
  return byFile;
}

function parseDiagnostics(document, output) {
  return parseDiagnosticsByFile(document, output).get(document.fileName) || [];
}

function parseFirstCompilerError(output) {
  const first = parseCompilerMessages(output).find((m) => m.severity === 'error');
  if (first) {
    return {
      line: first.line,
      col: first.col,
      file: first.file,
      message: compilerMessageText(first).split('\n')[0]
    };
  }

  const fallback = String(output || '').replace(ANSI_REGEX, '').split(/\r?\n/)
    .filter((l) => l.trim() && !l.includes('\r') && !/^\s*[\u2192\u2713\u2717]/.test(l)).join('\n').trim();
  return fallback ? { line: null, col: null, message: fallback } : null;
}

function runExecFile(command, args, options = {}) {
  return new Promise((resolve) => {
    cp.execFile(command, args, options, (error, stdout, stderr) => {
      resolve({ error, stdout, stderr });
    });
  });
}

function isWebSiteDocument(document) {
  if (document.languageId === 'html' || document.fileName.toLowerCase().endsWith('.html')) {
    return true;
  }
  if (document.languageId === 'odl' || document.fileName.toLowerCase().endsWith('.odl')) {
    return true;
  }
  const text = document.getText();
  return /^\s*(?:attach|import)\s*\{\s*webui\s*\}/m.test(text)
    || /\bwebui\.(?:serve|page|hero|nav|button|panel|grid|card|stack)\s*\(/.test(text)
    || /\bserve_html_(?:once|forever)\s*\(/.test(text)
    || /\bserve_(?:once|forever)\s*\([^,]+,\s*MIME_HTML\s*,/.test(text);
}

async function goLiveCurrentFile() {
  const editor = vscode.window.activeTextEditor;
  const activeFile = editor?.document?.fileName?.toLowerCase() || '';
  const isHtmlTarget = Boolean(editor) && (editor.document.languageId === 'html' || activeFile.endsWith('.html'));
  if (!editor || (!['ofs', 'odl'].includes(editor.document.languageId) && !isHtmlTarget)) {
    vscode.window.showErrorMessage('Open an OFS web program, an .odl document, or a generated .html target to Go Live.');
    return;
  }

  await editor.document.save();
  if (!isWebSiteDocument(editor.document)) {
    vscode.window.showWarningMessage('This OFS file does not declare a web site. Use attach {webui}, webui.serve(...), or an .odl document.');
    return;
  }

  const ofsPath = await resolveReadyOfsPath();
  if (!ofsPath) {
    vscode.window.showErrorMessage('OFS compiler not found. Enable ofs.autoInstallCompiler or configure ofs.path.');
    return;
  }

  const file = editor.document.fileName;
  const cwd = path.dirname(file);
  const port = vscode.workspace.getConfiguration().get('ofs.goLivePort', 8080);
  if (isHtmlTarget) {
    let liveVersion = Date.now();
    await terminateActiveExecution({ silent: true });

    const liveReloadScript = () => `<script>(()=>{let v=${liveVersion};setInterval(async()=>{try{const n=Number(await (await fetch('/__ofs_live')).text());if(n&&n!==v)location.reload()}catch{}},450)})();</script>`;
    const mime = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.ico': 'image/x-icon' };
    const rootDir = path.resolve(cwd);
    const liveServer = http.createServer((request, response) => {
      const requested = decodeURIComponent((request.url || '/').split('?')[0]);
      if (requested === '/__ofs_live') {
        response.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' });
        response.end(String(liveVersion));
        return;
      }
      const relative = requested === '/' ? path.basename(file) : requested.replace(/^\/+/, '');
      const target = path.resolve(rootDir, relative);
      if (!target.startsWith(rootDir + path.sep) && target !== rootDir) {
        response.writeHead(403).end('Forbidden');
        return;
      }
      fs.readFile(target, (error, data) => {
        if (error) {
          response.writeHead(404).end('Not found');
          return;
        }
        const ext = path.extname(target).toLowerCase();
        if (ext === '.html') {
          data = Buffer.from(String(data).replace('</body>', `${liveReloadScript()}</body>`));
        }
        response.writeHead(200, { 'Content-Type': mime[ext] || 'application/octet-stream', 'Cache-Control': 'no-store' });
        response.end(data);
      });
    });
    await new Promise((resolve, reject) => liveServer.once('error', reject).listen(port, '127.0.0.1', resolve));
    const watchers = [fs.watch(file, () => { liveVersion = Date.now(); })];
    for (const entry of fs.readdirSync(cwd)) {
      if (/\.(css|js|mjs|png|jpe?g|gif|svg|webp|ico)$/i.test(entry)) {
        watchers.push(fs.watch(path.join(cwd, entry), () => { liveVersion = Date.now(); }));
      }
    }
    activeExecution = { paused: false, terminal: null, childProcess: null, shellExecution: null, sourceFile: file, liveServer, watchers };
    await setExecutionContext(true, false);
    const url = `http://127.0.0.1:${port}`;
    vscode.window.showInformationMessage(`HTML Go Live running with live reload at ${url}`, 'Open Browser').then((choice) => {
      if (choice === 'Open Browser') vscode.env.openExternal(vscode.Uri.parse(url));
    });
    return;
  }

  if (editor.document.languageId === 'odl') {
    const outputDir = path.join(cwd, '.ofs-live');
    const outputFile = path.join(outputDir, 'index.html');
    let liveVersion = Date.now();
    let rebuildTimer = null;
    fs.mkdirSync(outputDir, { recursive: true });

    const compileLiveProject = async () => {
      const compileResult = await runExecFile(ofsPath, ['odl', file, '-o', outputFile], { cwd });
      if (compileResult.error) {
        const combined = `${compileResult.stdout || ''}\n${compileResult.stderr || ''}`.trim();
        vscode.window.showErrorMessage(combined || 'ODL compilation failed.');
        return false;
      }
      for (const entry of fs.readdirSync(cwd)) {
        const source = path.join(cwd, entry);
        const stat = fs.statSync(source);
        if (!stat.isFile()) continue;
        if (entry.endsWith('.oes')) {
          const result = await runExecFile(ofsPath, ['oes', source, '-o', path.join(outputDir, `${path.parse(entry).name}.css`)], { cwd });
          if (result.error) {
            vscode.window.showWarningMessage(`OES compile failed: ${entry}`);
          }
        } else if (/\.(js|mjs|css|png|jpe?g|gif|svg|webp|ico)$/i.test(entry)) {
          fs.copyFileSync(source, path.join(outputDir, entry));
        }
      }
      liveVersion = Date.now();
      return true;
    };

    if (!(await compileLiveProject())) return;

    await terminateActiveExecution({ silent: true });
    const liveReloadScript = `<script>(()=>{let v=${liveVersion};setInterval(async()=>{try{const n=Number(await (await fetch('/__ofs_live')).text());if(n&&n!==v)location.reload()}catch{}},450)})();</script>`;
    const mime = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.odl': 'text/odl; charset=utf-8', '.oes': 'text/oes; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp' };
    const liveServer = http.createServer((request, response) => {
      const requested = decodeURIComponent((request.url || '/').split('?')[0]);
      if (requested === '/__ofs_live') {
        response.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' });
        response.end(String(liveVersion));
        return;
      }
      const relative = requested === '/' ? 'index.html' : requested.replace(/^\/+/, '');
      const target = path.resolve(outputDir, relative);
      if (!target.startsWith(path.resolve(outputDir) + path.sep) && target !== outputFile) {
        response.writeHead(403).end('Forbidden');
        return;
      }
      fs.readFile(target, (error, data) => {
        if (error) {
          response.writeHead(404).end('Not found');
          return;
        }
        const ext = path.extname(target).toLowerCase();
        if (ext === '.html') {
          data = Buffer.from(String(data).replace('</body>', `${liveReloadScript}</body>`));
        }
        response.writeHead(200, { 'Content-Type': mime[ext] || 'application/octet-stream', 'Cache-Control': 'no-store' });
        response.end(data);
      });
    });
    await new Promise((resolve, reject) => liveServer.once('error', reject).listen(port, '127.0.0.1', resolve));
    const scheduleRebuild = () => {
      clearTimeout(rebuildTimer);
      rebuildTimer = setTimeout(() => compileLiveProject(), 120);
    };
    const watchers = [fs.watch(file, scheduleRebuild)];
    for (const entry of fs.readdirSync(cwd)) {
      if (/\.(oes|js|mjs|css)$/i.test(entry)) {
        watchers.push(fs.watch(path.join(cwd, entry), scheduleRebuild));
      }
    }
    activeExecution = { paused: false, terminal: null, childProcess: null, shellExecution: null, sourceFile: file, liveServer, watchers };
    await setExecutionContext(true, false);
    const url = `http://127.0.0.1:${port}`;
    vscode.window.showInformationMessage(`ODL Go Live running with live reload at ${url}`, 'Open Browser').then((choice) => {
      if (choice === 'Open Browser') vscode.env.openExternal(vscode.Uri.parse(url));
    });
    return;
  }

  const checkResult = await runExecFile(ofsPath, ['check', file], { cwd, env: compilerCheckEnv() });
  if (checkResult.error) {
    const combined = `${checkResult.stdout || ''}\n${checkResult.stderr || ''}`;
    const firstError = parseFirstCompilerError(combined);
    vscode.window.showErrorMessage(firstError?.message ? `OFS: ${firstError.message}` : 'OFS Go Live check failed.');
    return;
  }

  await terminateActiveExecution({ silent: true });

  const terminal = getOrCreateExecutionTerminal(cwd, ofsPath);
  activeExecution = {
    paused: false,
    terminal,
    childProcess: null,
    shellExecution: null,
    sourceFile: file
  };

  await setExecutionContext(true, false);
  terminal.show(true);

  const commandLine = getTerminalRunCommand(ofsPath, file);
  const shellIntegration = await waitForShellIntegration(terminal);
  if (shellIntegration) {
    const compilerName = path.basename(ofsPath || 'ofs').toLowerCase();
    const isOfscc = compilerName.startsWith('ofscc');
    const command = isOfscc ? ofsPath : ofsPath;
    const execution = shellIntegration.executeCommand(command, isOfscc ? [path.basename(file)] : ['run', path.basename(file)]);
    activeExecution.shellExecution = execution;
    execution.exitCode.then(async () => {
      await clearActiveExecution();
    }).catch(async () => {
      await clearActiveExecution();
    });
  } else {
    terminal.sendText(commandLine);
  }

  const url = `http://127.0.0.1:${port}`;
  vscode.window.showInformationMessage(`OFS Go Live running at ${url}`, 'Open Browser').then((choice) => {
    if (choice === 'Open Browser') {
      vscode.env.openExternal(vscode.Uri.parse(url));
    }
  });
}

let ollWebviewPanel = null;
let activeOllDoc = null;

function parseOllNodeTree(text) {
  const lines = text.split(/\r?\n/);
  const root = { kind: 'root', text: '', props: {}, children: [] };
  const stack = [root];

  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line || line.startsWith('//') || line.startsWith('/*')) continue;

    if (line === '}') {
      if (stack.length > 1) stack.pop();
      continue;
    }

    const openIdx = line.indexOf('{');
    if (openIdx !== -1) {
      const header = line.substring(0, openIdx).trim();
      const tagMatch = header.match(/^([a-zA-Z0-9_-]+)(?:\s+"([^"]*)")?/);
      if (tagMatch) {
        const node = {
          kind: tagMatch[1].toLowerCase(),
          text: tagMatch[2] || '',
          props: {},
          children: []
        };
        stack[stack.length - 1].children.push(node);
        stack.push(node);
      }
      continue;
    }

    const colonIdx = line.indexOf(':');
    if (colonIdx !== -1 && stack.length > 1) {
      const key = line.substring(0, colonIdx).trim();
      let val = line.substring(colonIdx + 1).trim();
      if (val.startsWith('"') && val.endsWith('"')) val = val.slice(1, -1);
      stack[stack.length - 1].props[key] = val;
    }
  }

  return root.children[0] || root;
}

function renderOllNodeToHtml(node) {
  if (!node) return '';
  const p = node.props || {};
  const styles = [];

  if (p.width) styles.push(`width: ${p.width}px;`);
  if (p.height) styles.push(`height: ${p.height}px;`);
  if (p.bg_color) styles.push(`background-color: ${p.bg_color};`);
  if (p.fg_color) styles.push(`color: ${p.fg_color};`);
  if (p.padding) styles.push(`padding: ${p.padding}px;`);
  if (p.margin) styles.push(`margin: ${p.margin}px;`);
  if (p.border_width) styles.push(`border: ${p.border_width}px solid ${p.border_color || '#444'};`);
  if (p.gap) styles.push(`gap: ${p.gap}px;`);

  const inner = (node.children || []).map(renderOllNodeToHtml).join('\n');
  const styleStr = styles.join(' ');
  const title = node.text || '';

  switch (node.kind) {
    case 'window':
      return `
        <div class="oll-window" style="${styleStr}">
          <div class="oll-titlebar">
            <div class="oll-title">${title || 'OLL Window'}</div>
            <div class="oll-controls"><span>─</span><span>□</span><span>✕</span></div>
          </div>
          <div class="oll-content">${inner}</div>
        </div>`;
    case 'column':
      return `<div class="oll-column" style="display:flex; flex-direction:column; ${styleStr}">${inner}</div>`;
    case 'row':
      return `<div class="oll-row" style="display:flex; flex-direction:row; align-items:center; ${styleStr}">${inner}</div>`;
    case 'card':
      return `<div class="oll-card" style="display:flex; flex-direction:column; border-radius:6px; ${styleStr}"><div class="oll-card-title">${title}</div>${inner}</div>`;
    case 'header':
      return `<div class="oll-header" style="font-weight:700; font-size:1.15em; ${styleStr}">${title}${inner}</div>`;
    case 'button':
      return `<button class="oll-button" style="cursor:pointer; border-radius:4px; font-weight:600; ${styleStr}">${title}${inner}</button>`;
    case 'label':
      return `<div class="oll-label" style="${styleStr}">${title}${inner}</div>`;
    case 'badge':
      return `<span class="oll-badge" style="display:inline-flex; align-items:center; justify-content:center; border-radius:999px; font-size:0.75em; font-weight:700; padding:2px 8px; ${styleStr}">${title}</span>`;
    case 'progress': {
      const pct = p.gap || 50;
      return `<div class="oll-progress" style="background:#222; border-radius:4px; height:12px; overflow:hidden; ${styleStr}"><div style="background:${p.border_color || '#a6e3a1'}; width:${pct}%; height:100%;"></div></div>`;
    }
    case 'input':
      return `<input class="oll-input" type="text" placeholder="${title}" value="${p.value || ''}" style="border-radius:4px; padding:6px 10px; background:#111; color:#fff; border:1px solid #444; ${styleStr}" />`;
    case 'checkbox':
      return `<label class="oll-checkbox" style="display:inline-flex; align-items:center; gap:6px; cursor:pointer; ${styleStr}"><input type="checkbox" ${p.active === 'true' ? 'checked' : ''} /><span>${title}</span></label>`;
    case 'editor':
      return `<div class="oll-editor" style="font-family:monospace; white-space:pre; border-radius:4px; ${styleStr}">${title || inner}</div>`;
    default:
      return `<div class="oll-box oll-${node.kind}" style="${styleStr}">${title}${inner}</div>`;
  }
}

function generateOllPreviewHtml(ollText) {
  const tree = parseOllNodeTree(ollText);
  const body = renderOllNodeToHtml(tree);
  return `<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>OLL Live Preview</title>
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0;
      padding: 16px;
      background: #0e0e16;
      color: #cdd6f4;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      display: flex;
      justify-content: center;
      align-items: flex-start;
      min-height: 100vh;
    }
    .oll-window {
      border-radius: 8px;
      box-shadow: 0 16px 40px rgba(0,0,0,0.6);
      overflow: hidden;
      display: flex;
      flex-direction: column;
      border: 1px solid rgba(255,255,255,0.1);
      width: 100%;
      max-width: 1200px;
    }
    .oll-titlebar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 8px 14px;
      background: rgba(0,0,0,0.3);
      border-bottom: 1px solid rgba(255,255,255,0.08);
      font-size: 12px;
      font-weight: 600;
      color: #a6adc8;
      user-select: none;
    }
    .oll-controls span {
      display: inline-block;
      margin-left: 8px;
      opacity: 0.6;
      cursor: pointer;
    }
    .oll-controls span:hover { opacity: 1; }
    .oll-content {
      padding: 12px;
      flex: 1;
      display: flex;
      flex-direction: column;
    }
    .oll-button:hover {
      filter: brightness(1.15);
      transform: translateY(-1px);
    }
    .oll-button:active {
      transform: translateY(0);
    }
  </style>
</head>
<body>
  ${body}
</body>
</html>`;
}

function showOllLivePreview(document) {
  if (!document) {
    const editor = vscode.window.activeTextEditor;
    if (editor) document = editor.document;
  }
  if (!document) return;

  activeOllDoc = document;
  const fileName = path.basename(document.fileName);

  if (ollWebviewPanel) {
    ollWebviewPanel.reveal(vscode.ViewColumn.Beside);
  } else {
    ollWebviewPanel = vscode.window.createWebviewPanel(
      'ofs.ollPreview',
      `OLL Preview: ${fileName}`,
      vscode.ViewColumn.Beside,
      { enableScripts: true }
    );

    ollWebviewPanel.onDidDispose(() => {
      ollWebviewPanel = null;
    });
  }

  ollWebviewPanel.title = `OLL Preview: ${fileName}`;
  ollWebviewPanel.webview.html = generateOllPreviewHtml(document.getText());
}

function updateOllWebview(document) {
  if (ollWebviewPanel && activeOllDoc && document.uri.toString() === activeOllDoc.uri.toString()) {
    ollWebviewPanel.webview.html = generateOllPreviewHtml(document.getText());
  }
}

function runCurrentFile() {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Open an .ofs file to run.');
    return;
  }

  const document = editor.document;
  document.save().then(async () => {
    const ofsPath = await resolveReadyOfsPath();
    if (!ofsPath) {
      vscode.window.showErrorMessage('OFS compiler not found. Enable ofs.autoInstallCompiler or configure ofs.path.');
      return;
    }

    const file = document.fileName;
    const cwd = path.dirname(file);
    const terminal = getOrCreateExecutionTerminal(cwd, ofsPath);

    const checkResult = await runExecFile(ofsPath, ['check', file], { cwd, env: compilerCheckEnv() });
    if (checkResult.error) {
      const combined = `${checkResult.stdout || ''}\n${checkResult.stderr || ''}`;
      const diagnostics = parseDiagnostics(document, combined);
      const firstError = parseFirstCompilerError(combined);

      if (diagnostics.length > 0) {
        const collection = vscode.languages.createDiagnosticCollection('ofs-run');
        collection.set(document.uri, diagnostics);
        setTimeout(() => collection.dispose(), 15000);
      }

      if (firstError?.line && firstError?.col) {
        vscode.window.showErrorMessage(`OFS line ${firstError.line}, col ${firstError.col}: ${firstError.message}`);
      } else if (firstError?.message) {
        vscode.window.showErrorMessage(`OFS: ${firstError.message}`);
      } else {
        vscode.window.showErrorMessage('OFS failed to run.');
      }
      return;
    }

    activeExecution = {
      paused: false,
      terminal,
      childProcess: null,
      shellExecution: null,
      sourceFile: file
    };

    await setExecutionContext(true, false);
    terminal.show(true);

    const commandLine = getTerminalRunCommand(ofsPath, file);
    const shellIntegration = await waitForShellIntegration(terminal);
    if (shellIntegration) {
      const compilerName = path.basename(ofsPath || 'ofs').toLowerCase();
      const isOfscc = compilerName.startsWith('ofscc');
      const execution = shellIntegration.executeCommand(ofsPath, isOfscc ? [path.basename(file)] : ['run', path.basename(file)]);
      activeExecution.shellExecution = execution;
      execution.exitCode.then(async () => {
        await clearActiveExecution();
      }).catch(async () => {
        await clearActiveExecution();
      });
      return;
    }

    terminal.sendText(commandLine);
  });
}

async function compileForNativeRun(document) {
  if (compilerInstallPromise) {
    await compilerInstallPromise;
  }

  const ofsPath = getOfsPathForNativeBuild();
  const cwd = path.dirname(document.fileName);
  const outDir = extensionContextRef?.globalStorageUri?.fsPath
    ? path.join(extensionContextRef.globalStorageUri.fsPath, 'native-bin')
    : path.join(cwd, '.ofs-bin');

  ensureDir(outDir);

  const baseName = path.basename(document.fileName, path.extname(document.fileName)).replace(/[^a-zA-Z0-9_-]/g, '_');
  const exeName = process.platform === 'win32' ? `${baseName}.exe` : baseName;
  const exePath = path.join(outDir, exeName);

  const buildResult = await runExecFile(ofsPath, ['build', document.fileName, '-o', exePath], { cwd });
  if (buildResult.error) {
    const combined = `${buildResult.stdout || ''}\n${buildResult.stderr || ''}`;
    const firstError = parseFirstCompilerError(combined);
    if (firstError?.line && firstError?.col) {
      vscode.window.showErrorMessage(`OFS build error line ${firstError.line}, col ${firstError.col}: ${firstError.message}`);
    } else {
      vscode.window.showErrorMessage(`OFS build failed: ${combined.trim() || 'unknown error'}`);
    }
    return null;
  }

  if (!fs.existsSync(exePath)) {
    const combined = `${buildResult.stdout || ''}\n${buildResult.stderr || ''}`.trim();
    const message = combined || 'OFS build terminou sem gerar o executavel esperado.';
    vscode.window.showErrorMessage(`OFS build failed: ${message}`);
    return null;
  }

  if (process.platform !== 'win32') {
    try {
      fs.chmodSync(exePath, 0o755);
    } catch {
      // Ignore permission adjustment failures and let execution report if needed.
    }
  }

  return { exePath, cwd, sourceFile: document.fileName };
}

function buildNativeDebugConfig(exePath, cwd) {
  const config = {
    name: 'OFS Native Launch',
    request: 'launch',
    program: exePath,
    cwd,
    args: [],
    stopAtEntry: false,
    externalConsole: false
  };

  if (process.platform === 'darwin') {
    return {
      ...config,
      type: 'cppdbg',
      MIMode: 'lldb'
    };
  }

  return {
    ...config,
    type: 'cppdbg',
    MIMode: 'gdb'
  };
}

function hasExtension(id) {
  return !!vscode.extensions.getExtension(id);
}

function getNativeDebuggerConfig(exePath, cwd) {
  if (hasExtension('ms-vscode.cpptools')) {
    return buildNativeDebugConfig(exePath, cwd);
  }

  if (hasExtension('vadimcn.vscode-lldb')) {
    return {
      name: 'OFS Native Launch (LLDB)',
      type: 'lldb',
      request: 'launch',
      program: exePath,
      cwd,
      args: []
    };
  }

  return null;
}

function getExecutableRunCommand(exePath) {
  const escaped = exePath.replace(/"/g, '\\"');
  if (process.platform === 'win32') {
    const terminalConfig = vscode.workspace.getConfiguration('terminal.integrated');
    const defaultProfile = terminalConfig.get('defaultProfile.windows', '');
    if (/cmd|command\s*prompt/i.test(defaultProfile)) {
      return `"${escaped}"`;
    }
    return `& "${escaped}"`;
  }
  return `"${escaped}"`;
}

async function ensureNativeDebuggerAvailable() {
  let debugConfig = getNativeDebuggerConfig('placeholder', process.cwd());
  if (debugConfig) {
    return true;
  }

  vscode.window.showInformationMessage('Instalando extensao de depuracao C/C++ (ms-vscode.cpptools)...');
  try {
    await vscode.commands.executeCommand('workbench.extensions.installExtension', 'ms-vscode.cpptools');
  } catch {
    // Checked below again.
  }

  debugConfig = getNativeDebuggerConfig('placeholder', process.cwd());
  return !!debugConfig;
}

function createNativeLaunchTemplate() {
  return [
    {
      name: 'OFS: Executar arquivo atual',
      type: 'ofs-native',
      request: 'launch',
      noDebug: true
    },
    {
      name: 'OFS: Depurar arquivo atual',
      type: 'ofs-native',
      request: 'launch'
    }
  ];
}

async function resolveOfsLaunchConfiguration(config) {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Abra um arquivo .ofs para executar ou depurar.');
    return undefined;
  }

  if (config?.noDebug) {
    runCurrentFile();
    return undefined;
  }

  await editor.document.save();
  const compiled = await compileForNativeRun(editor.document);
  if (!compiled) {
    return undefined;
  }

  let debugConfig = getNativeDebuggerConfig(compiled.exePath, compiled.cwd);
  if (!config?.noDebug && !debugConfig) {
    const available = await ensureNativeDebuggerAvailable();
    if (!available) {
      vscode.window.showErrorMessage('Depurador nativo indisponivel. Recarregue o VS Code apos instalar o depurador C/C++.');
      return undefined;
    }
    debugConfig = getNativeDebuggerConfig(compiled.exePath, compiled.cwd);
  }

  if (!debugConfig) {
    vscode.window.showErrorMessage('Falha ao configurar depurador nativo para OFS.');
    return undefined;
  }

  return {
    ...debugConfig,
    ...config,
    type: debugConfig.type,
    request: 'launch',
    name: config?.name || (config?.noDebug ? 'OFS: Executar arquivo atual' : 'OFS: Depurar arquivo atual'),
    program: compiled.exePath,
    cwd: compiled.cwd,
    args: Array.isArray(config?.args) ? config.args : [],
    externalConsole: false,
    console: 'internalConsole',
    internalConsoleOptions: 'openOnSessionStart',
    logging: {
      engineLogging: false,
      trace: false,
      traceResponse: false,
      moduleLoad: false,
      programOutput: true
    }
  };
}

async function runCurrentFileNative() {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Open an .ofs file to run.');
    return;
  }

  await editor.document.save();
  const compiled = await compileForNativeRun(editor.document);
  if (!compiled) return;

  await runCompiledExecutableInTerminal(compiled, 'OFS Native Run');
}

async function emitCurrentAssembly() {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Open an OFS file first.');
    return;
  }

  await editor.document.save();

  const ofsPath = await resolveReadyOfsPath();
  if (!ofsPath) {
    vscode.window.showErrorMessage('OFS compiler not found. Enable ofs.autoInstallCompiler or configure ofs.path.');
    return;
  }

  const document = editor.document;
  const parsed = path.parse(document.fileName);
  const asmBase = path.join(parsed.dir, parsed.name);
  const cwd = parsed.dir || getWorkspaceRoot() || undefined;
  const result = await runExecFile(ofsPath, ['asm', document.fileName, '-o', asmBase], { cwd });
  const combined = `${result.stdout || ''}${result.stderr || ''}`;

  if (result.error) {
    vscode.window.showErrorMessage(`OFS asm failed: ${combined.trim() || result.error.message}`);
    return;
  }

  const asmPath = `${asmBase}.s`;
  if (!fs.existsSync(asmPath)) {
    vscode.window.showErrorMessage('OFS asm terminou sem gerar o arquivo .s esperado.');
    return;
  }

  const doc = await vscode.workspace.openTextDocument(asmPath);
  await vscode.window.showTextDocument(doc, { preview: false });
  vscode.window.showInformationMessage(`OFS assembly emitted: ${path.basename(asmPath)}`);
}

async function debugCurrentFileNative() {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Open an .ofs file to debug.');
    return;
  }

  await editor.document.save();
  const compiled = await compileForNativeRun(editor.document);
  if (!compiled) return;

  const workspaceFolder = vscode.workspace.getWorkspaceFolder(editor.document.uri);
  let debugConfig = getNativeDebuggerConfig(compiled.exePath, compiled.cwd);
  if (!debugConfig) {
    vscode.window.showInformationMessage('Installing C/C++ debugger extension (ms-vscode.cpptools)...');
    try {
      await vscode.commands.executeCommand('workbench.extensions.installExtension', 'ms-vscode.cpptools');
    } catch {
      // keep handling below with explicit message
    }

    debugConfig = getNativeDebuggerConfig(compiled.exePath, compiled.cwd);
    if (!debugConfig) {
      vscode.window.showErrorMessage('Native debugger is not available yet. Reload VS Code after debugger extension installation.');
      return;
    }
  }

  const ok = await vscode.debug.startDebugging(workspaceFolder, debugConfig);
  if (!ok) {
    vscode.window.showWarningMessage('Native Debug could not start. Verify debugger extension setup.');
  }
}

// Diagnosticos de check: por documento (seq descarta resultados atrasados) e
// dos arquivos `attach` que o check do documento tocou.
const checkedExtraUris = new Map();
const checkRunSeq = new Map();

// Ambiente do compilador no check: OFS_SEMI=off (nunca reescreve o arquivo do
// usuario; com ofs.semicolonWarnings ligado, warn, que so avisa) e saida sem
// spinner/cor para o parser de diagnosticos.
function compilerCheckEnv(extra = {}) {
  const warnSemi = vscode.workspace.getConfiguration().get('ofs.semicolonWarnings', false);
  return {
    ...process.env,
    NO_COLOR: '1',
    OFS_PROGRESS: 'plain',
    OFS_ANIM: '0',
    OFS_SEMI: warnSemi ? 'warn' : 'off',
    ...extra
  };
}

// ofscc direto (OFSCC_MODE=check) quando o caminho e um ofscc ou um ofscc irmao
// do launcher `ofs` (bin/<triple>/ e ofs/ofscc/); senao o launcher `ofs check`.
function compilerCheckCommand(ofsPath, file) {
  const exe = process.platform === 'win32' ? 'ofscc.exe' : 'ofscc';
  let ofscc = null;
  if (path.basename(ofsPath).toLowerCase().startsWith('ofscc')) {
    ofscc = ofsPath;
  } else if (ofsPath !== 'ofs') {
    const sibling = path.join(path.dirname(ofsPath), exe);
    if (fs.existsSync(sibling)) ofscc = sibling;
  }

  if (!ofscc) {
    return { command: ofsPath, args: ['check', file], env: compilerCheckEnv() };
  }

  const env = compilerCheckEnv({ OFSCC_MODE: 'check', OFSCC_INPUT: file });
  if (!env.OFS_STDLIB_PATH) {
    const dir = path.dirname(ofscc);
    for (const candidate of [path.join(dir, 'stdlib'), path.join(dir, '..', 'stdlib')]) {
      if (fs.existsSync(candidate)) {
        env.OFS_STDLIB_PATH = candidate;
        break;
      }
    }
  }
  return { command: ofscc, args: [], env };
}

function clearCheckDiagnostics(document, diagnosticCollection) {
  checkRunSeq.delete(document.uri.toString());
  for (const old of checkedExtraUris.get(document.fileName) || []) {
    diagnosticCollection.delete(old);
  }
  checkedExtraUris.delete(document.fileName);
  diagnosticCollection.delete(document.uri);
}

async function runOfsCheck(document, diagnosticCollection) {
  if (!document || document.languageId !== 'ofs' || document.uri.scheme !== 'file') {
    return;
  }
  // com o servidor LSP ligado, ele publica os diagnosticos (ofs.lsp.enabled)
  if (lspClient.isLspActive()) {
    return;
  }

  const key = document.uri.toString();
  const seq = (checkRunSeq.get(key) || 0) + 1;
  checkRunSeq.set(key, seq);

  const ofsPath = await resolveReadyOfsPath();
  if (!ofsPath) {
    return;
  }

  const file = document.fileName;
  const { command, args, env } = compilerCheckCommand(ofsPath, file);
  const result = await runExecFile(command, args, {
    cwd: path.dirname(file),
    env,
    timeout: 60000,
    maxBuffer: 8 * 1024 * 1024
  });
  if (document.isClosed || checkRunSeq.get(key) !== seq) {
    return;
  }

  const combined = `${result.stdout || ''}\n${result.stderr || ''}`;
  const byFile = parseDiagnosticsByFile(document, combined);
  const diagnostics = byFile.get(document.fileName) || [];

  // limpa diagnosticos antigos de arquivos attach e aplica os novos
  for (const old of checkedExtraUris.get(document.fileName) || []) {
    diagnosticCollection.delete(old);
  }
  const extras = [];
  for (const [otherFile, list] of byFile) {
    if (otherFile !== document.fileName) {
      const uri = vscode.Uri.file(otherFile);
      diagnosticCollection.set(uri, list);
      extras.push(uri);
    }
  }
  checkedExtraUris.set(document.fileName, extras);

  if (!result.error) {
    // sucesso: ainda podem existir avisos ([;] com OFS_SEMI=warn, AVISO DE TIPO)
    diagnosticCollection.set(document.uri, diagnostics);
    return;
  }

  if (diagnostics.length === 0) {
    const fallbackRange = new vscode.Range(new vscode.Position(0, 0), new vscode.Position(0, 1));
    diagnosticCollection.set(document.uri, [
      new vscode.Diagnostic(
        fallbackRange,
        combined.replace(ANSI_REGEX, '').trim() || 'OFS check failed. Verify ofs.path and compiler installation.',
        vscode.DiagnosticSeverity.Error
      )
    ]);
    return;
  }

  diagnosticCollection.set(document.uri, diagnostics);
}

function checkCurrentFile(diagnosticCollection) {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== 'ofs') {
    vscode.window.showErrorMessage('Open an .ofs file to check.');
    return;
  }

  if (lspClient.isLspActive()) {
    vscode.window.showInformationMessage('OFS: os diagnósticos vêm do servidor de linguagem (ofs.lsp.enabled); salve o arquivo para atualizar.');
    return;
  }
  editor.document.save().then(async () => {
    await runOfsCheck(editor.document, diagnosticCollection);
    vscode.window.showInformationMessage('OFS check completed.');
  });
}

function registerCompletionProvider(context) {
  const provider = vscode.languages.registerCompletionItemProvider('ofs', {
    provideCompletionItems(document, position) {
      if (lspClient.isLspActive()) return [];
      const keywordItems = KEYWORDS.map((keyword) => {
        const item = new vscode.CompletionItem(keyword, vscode.CompletionItemKind.Keyword);
        item.insertText = keyword;
        return item;
      });

      const linePrefix = document.lineAt(position).text.slice(0, position.character);
      const inAttach = /\b(?:attach|import)\s*\{\s*[\w.-]*$/.test(linePrefix);

      const moduleItems = MODULES.map((moduleName) => {
        const item = new vscode.CompletionItem(moduleName, vscode.CompletionItemKind.Module);
        item.insertText = moduleName;
        item.detail = MODULE_DOCS[moduleName] || 'OFS stdlib/package module';
        return item;
      });

      if (inAttach) {
        return moduleItems;
      }

      const typeItems = TYPES.map((typeName) => {
        const item = new vscode.CompletionItem(typeName, vscode.CompletionItemKind.TypeParameter);
        item.insertText = typeName;
        item.detail = 'OFS type';
        return item;
      });

      const builtinItems = [...BUILTINS, ...LOW_LEVEL_INTRINSICS, ...STDLIB_COMPLETIONS].map((name) => {
        const item = new vscode.CompletionItem(name, vscode.CompletionItemKind.Function);
        item.insertText = name;
        item.detail = LOW_LEVEL_INTRINSICS.includes(name) ? 'OFS fault intrinsic' : 'OFS function/helper';
        return item;
      });

      const attachItems = collectAttachSymbols(document).map((symbol) => {
        const item = new vscode.CompletionItem(symbol.name, symbol.kind);
        item.insertText = symbol.name;
        item.detail = 'From attached library';
        return item;
      });

      return [...keywordItems, ...typeItems, ...moduleItems, ...builtinItems, ...attachItems];
    }
  }, '.', '{');

  context.subscriptions.push(provider);
}

// ── Package / library helper functions ──────────────────────────────────

function getInstalledPackagesDir() {
  if (process.platform === 'win32') {
    return path.join(process.env.APPDATA || os.homedir(), 'ofs', 'libs');
  }
  return path.join(os.homedir(), '.ofs', 'libs');
}

function getInstalledPackageInfo(name) {
  const pkgJsonPath = path.join(getInstalledPackagesDir(), name, 'ofspkg.json');
  if (!fs.existsSync(pkgJsonPath)) return null;
  try {
    return JSON.parse(fs.readFileSync(pkgJsonPath, 'utf8'));
  } catch {
    return null;
  }
}

async function fetchRegistryCached() {
  const now = Date.now();
  if (registryCache && (now - registryCacheTime) < REGISTRY_CACHE_TTL_MS) {
    return registryCache;
  }
  try {
    const data = await httpGetJson(REGISTRY_URL);
    registryCache = data;
    registryCacheTime = now;
    return data;
  } catch {
    return registryCache; // return stale cache on error, or null
  }
}

function getRegistryStableVersion(registry, name) {
  if (!Array.isArray(registry?.packages)) return null;
  const pkg = registry.packages.find((p) => p.name === name);
  return pkg?.channels?.stable || pkg?.channels?.latest || null;
}

function isVersionNewer(installedVer, registryVer) {
  // Returns true if registryVer is strictly newer than installedVer
  const toNum = (v) => (v || '0').split('.').map(Number);
  const a = toNum(installedVer);
  const b = toNum(registryVer);
  for (let i = 0; i < 3; i++) {
    if ((b[i] || 0) > (a[i] || 0)) return true;
    if ((b[i] || 0) < (a[i] || 0)) return false;
  }
  return false;
}

function ensureLibDecorationTypes() {
  if (!installedLibDecoration) {
    installedLibDecoration = vscode.window.createTextEditorDecorationType({
      color: '#7B4FBF',
      fontWeight: 'bold'
    });
  }
  if (!outdatedLibDecoration) {
    outdatedLibDecoration = vscode.window.createTextEditorDecorationType({
      color: '#C48A00',
      fontWeight: 'bold',
      textDecoration: 'underline dotted'
    });
  }
}

async function updateAttachDecorations(editor) {
  if (!editor || editor.document.languageId !== 'ofs') return;
  ensureLibDecorationTypes();

  const document = editor.document;
  const installedRanges = [];
  const outdatedRanges = [];

  let registry = null;
  try { registry = await fetchRegistryCached(); } catch { /* continue without registry */ }

  for (let i = 0; i < document.lineCount; i++) {
    const lineText = document.lineAt(i).text;
    const m = lineText.match(ATTACH_LIB_REGEX);
    if (!m) continue;

    const libName = m[1];
    const braceIdx = lineText.indexOf('{');
    const nameStart = lineText.indexOf(libName, braceIdx);
    if (nameStart < 0) continue;

    const range = new vscode.Range(
      new vscode.Position(i, nameStart),
      new vscode.Position(i, nameStart + libName.length)
    );

    const isStdlib = Object.prototype.hasOwnProperty.call(STDLIB_NAMES, libName);
    if (isStdlib) {
      installedRanges.push(range);
      continue;
    }

    const info = getInstalledPackageInfo(libName);
    if (!info) continue; // not installed — no decoration

    const registryVersion = getRegistryStableVersion(registry, libName);
    if (registryVersion && isVersionNewer(info.version, registryVersion)) {
      outdatedRanges.push(range);
    } else {
      installedRanges.push(range);
    }
  }

  editor.setDecorations(installedLibDecoration, installedRanges);
  editor.setDecorations(outdatedLibDecoration, outdatedRanges);
}

function registerAttachDecorations(context) {
  const refresh = (editor) => { if (editor) updateAttachDecorations(editor).catch(() => {}); };

  context.subscriptions.push(
    vscode.window.onDidChangeActiveTextEditor(refresh),
    vscode.workspace.onDidChangeTextDocument((e) => {
      const editor = vscode.window.activeTextEditor;
      if (editor && e.document === editor.document) refresh(editor);
    })
  );

  if (vscode.window.activeTextEditor) {
    refresh(vscode.window.activeTextEditor);
  }

  context.subscriptions.push({
    dispose() {
      if (installedLibDecoration) { installedLibDecoration.dispose(); installedLibDecoration = null; }
      if (outdatedLibDecoration)  { outdatedLibDecoration.dispose();  outdatedLibDecoration  = null; }
    }
  });
}

// ── File decorations (explorer colors) ───────────────────────────────────

function registerFileDecorations(context) {
  const provider = {
    provideFileDecoration(uri) {
      if (!uri.fsPath.toLowerCase().endsWith('.ofs')) {
        return undefined;
      }

      return {
        tooltip: 'Obsidian Fault Script file',
        color: new vscode.ThemeColor('charts.purple')
      };
    }
  };

  context.subscriptions.push(vscode.window.registerFileDecorationProvider(provider));
}

function registerHoverProvider(context) {
  const provider = vscode.languages.registerHoverProvider('ofs', {
    async provideHover(document, position) {
      if (lspClient.isLspActive()) return undefined;
      const range = document.getWordRangeAtPosition(position);
      if (!range) {
        // operador `?` de propagacao (nao e uma palavra)
        const qLine = document.lineAt(position.line).text;
        if (qLine[position.character] === '?' && !/^\s*\/\//.test(qLine)) {
          const qr = new vscode.Range(position.line, position.character, position.line, position.character + 1);
          const qmd = new vscode.MarkdownString();
          qmd.appendMarkdown('**?** (propagação)\n\n`expr?` desembrulha uma variante de `strata`: `Solid(v)?` e `Ore(v)?` valem `v`; `Crack(e)?` e `Barren?` saem da `vein` atual na hora (rodando os `seal`/`anchor` pendentes), propagando a falha.\n\n');
          qmd.appendMarkdown('Exemplo:\n');
          qmd.appendCodeblock('strata Outcome { Solid, Crack }\n\nvein ok() -> stone {\n    forge v = Solid(7)?\n    return v\n}', 'ofs');
          return new vscode.Hover(qmd, qr);
        }
        return undefined;
      }

      const word = document.getText(range);

      // Check if this word is a library name inside an attach {} on this line
      const lineText = document.lineAt(position.line).text;
      const attachMatch = lineText.match(ATTACH_LIB_REGEX);
      if (attachMatch && attachMatch[1] === word) {
        const libName = word;
        const md = new vscode.MarkdownString();
        md.isTrusted = false;

        const isStdlib = Object.prototype.hasOwnProperty.call(STDLIB_NAMES, libName);
        if (isStdlib) {
          md.appendMarkdown(`**${libName}** — *OFS stdlib*\n\n`);
          md.appendMarkdown('Biblioteca padrão instalada com o compilador OFS.');
          return new vscode.Hover(md, range);
        }

        const info = getInstalledPackageInfo(libName);
        if (info) {
          md.appendMarkdown(`**${libName}** — v${info.version || '?'}\n\n`);
          if (info.description) md.appendMarkdown(`${info.description}\n\n`);

          let registry = null;
          try { registry = await fetchRegistryCached(); } catch { /* no registry */ }
          const registryVersion = getRegistryStableVersion(registry, libName);
          if (registryVersion && isVersionNewer(info.version, registryVersion)) {
            md.appendMarkdown(`> $(warning) **Atualização disponível: v${registryVersion}** — execute \`reinfuse ${libName}\``);
          } else if (registryVersion) {
            md.appendMarkdown(`> $(check) Versão atual (estável: v${registryVersion})`);
          }
          return new vscode.Hover(md, range);
        }

        // Not installed
        md.appendMarkdown(`**${libName}** — *não instalado*\n\n`);
        md.appendMarkdown(`Execute \`infuse ${libName}\` para instalar.`);
        return new vscode.Hover(md, range);
      }

      // Fallback: keyword hover docs
      const doc = HOVER_DOCS[word];
      if (!doc) return undefined;

      const md = new vscode.MarkdownString();
      md.appendMarkdown(`**${word}**\n\n${doc.description}\n\n`);
      if (doc.context) {
        md.appendMarkdown(`**Contexto:** ${doc.context}\n\n`);
      }
      md.appendMarkdown('Exemplo:\n');
      md.appendCodeblock(doc.example, 'ofs');
      md.isTrusted = false;

      return new vscode.Hover(md, range);
    }
  });

  context.subscriptions.push(provider);
}

// Formatacao: `ofs fmt --stdin` (ferramenta escrita em OFS). Para formatar ao salvar,
// use a opcao padrao do VS Code: "[ofs]": { "editor.formatOnSave": true }.
// `fmt` e um comando do wrapper `ofs`; o compilador embutido/do workspace pode
// nao te-lo. Tenta o `ofs.path` configurado, o `ofs` do PATH e o caminho usado
// pelo resto da extensao, nessa ordem, e fica com o primeiro que funcionar.
async function runOfsFmt(text, cwd) {
  const configured = vscode.workspace.getConfiguration().get('ofs.path', 'ofs');
  const candidates = [...new Set([configured, 'ofs', getOfsPath()].filter(Boolean))];
  let lastError = null;
  for (const bin of candidates) {
    try {
      return await runOfsFmtWith(bin, text, cwd);
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError || new Error('ofs fmt indisponivel');
}

function runOfsFmtWith(bin, text, cwd) {
  return new Promise((resolve, reject) => {
    const proc = cp.spawn(bin, ['fmt', '--stdin'], { cwd, windowsHide: true });
    const out = [];
    const err = [];
    const timer = setTimeout(() => {
      proc.kill();
      reject(new Error('ofs fmt: tempo esgotado'));
    }, 30000);
    proc.stdout.on('data', (d) => out.push(d));
    proc.stderr.on('data', (d) => err.push(d));
    proc.on('error', (e) => {
      clearTimeout(timer);
      reject(e);
    });
    proc.on('close', (code) => {
      clearTimeout(timer);
      if (code !== 0) {
        reject(new Error(Buffer.concat(err).toString('utf8').trim() || `ofs fmt saiu com codigo ${code}`));
        return;
      }
      resolve(Buffer.concat(out).toString('utf8'));
    });
    proc.stdin.on('error', () => {});
    proc.stdin.end(text, 'utf8');
  });
}

function registerFormattingProvider(context) {
  const provider = vscode.languages.registerDocumentFormattingEditProvider('ofs', {
    async provideDocumentFormattingEdits(document) {
      if (!vscode.workspace.getConfiguration().get('ofs.format.enable', true)) {
        return [];
      }
      const folder = vscode.workspace.getWorkspaceFolder(document.uri);
      const cwd = folder ? folder.uri.fsPath : path.dirname(document.uri.fsPath);
      let formatted;
      try {
        formatted = await runOfsFmt(document.getText(), cwd);
      } catch (e) {
        vscode.window.showWarningMessage(`OFS: nao foi possivel formatar (${e.message})`);
        return [];
      }
      if (!formatted || formatted === document.getText()) {
        return [];
      }
      const whole = new vscode.Range(document.positionAt(0), document.positionAt(document.getText().length));
      return [vscode.TextEdit.replace(whole, formatted)];
    }
  });
  context.subscriptions.push(provider);
}

// ── ofs fossil (Ideia 2): mostrar no editor um ponto de uma gravacao ──────
// Roda `ofs fossil replay <arq.fossil> --to <alvo>`, mostra o estado (locais
// e globais) no canal "OFS Fossil" e marca a linha do passo no fonte. Proximo
// e anterior reexecutam com --to passo+1 / passo-1 (o replay e deterministico).
let fossilChannel = null;
let fossilDecoration = null;
const fossilState = { file: '', step: 0, target: '1' };

function readFossilSource(fossilPath) {
  try {
    const buf = fs.readFileSync(fossilPath);
    const nl1 = buf.indexOf(10);
    if (nl1 < 0 || buf.slice(0, nl1).toString() !== 'OFS-FOSSIL 1') {
      return '';
    }
    const nl2 = buf.indexOf(10, nl1 + 1);
    const parts = buf.slice(nl1 + 1, nl2).toString().split(' ');
    if (parts[0] !== 'S') {
      return '';
    }
    const n = parseInt(parts[2], 10);
    return buf.slice(nl2 + 1, nl2 + 1 + n).toString();
  } catch (_err) {
    return '';
  }
}

function fossilSourceFor(mainSrc, base) {
  if (!mainSrc) {
    return '';
  }
  if (path.basename(mainSrc) === base) {
    return mainSrc;
  }
  const sibling = path.join(path.dirname(mainSrc), base);
  return fs.existsSync(sibling) ? sibling : '';
}

function runFossilTarget(fossilPath, target) {
  if (!fossilChannel) {
    fossilChannel = vscode.window.createOutputChannel('OFS Fossil');
  }
  if (!fossilDecoration) {
    fossilDecoration = vscode.window.createTextEditorDecorationType({
      isWholeLine: true,
      backgroundColor: new vscode.ThemeColor('editor.stackFrameHighlightBackground'),
      overviewRulerColor: new vscode.ThemeColor('editorOverviewRuler.infoForeground')
    });
  }
  fossilState.file = fossilPath;
  fossilState.target = target;
  const args = ['fossil', 'replay', fossilPath, '--to', String(target)];
  cp.execFile(getOfsPath(), args, { cwd: path.dirname(fossilPath), maxBuffer: 16 * 1024 * 1024 }, async (_error, stdout, stderr) => {
    fossilChannel.clear();
    fossilChannel.append(`$ ofs ${args.join(' ')}\n${stdout || ''}${stderr || ''}`);
    fossilChannel.show(true);
    const m = /^fossil: passo (\d+) \| ([^|]*):(\d+) \|/m.exec(stdout || '');
    if (!m) {
      vscode.window.showWarningMessage(`ofs fossil: ${(stderr || '').trim() || 'ponto nao encontrado'}`);
      return;
    }
    fossilState.step = parseInt(m[1], 10);
    const src = fossilSourceFor(readFossilSource(fossilPath), m[2].trim());
    if (!src) {
      return;
    }
    const doc = await vscode.workspace.openTextDocument(src);
    const editor = await vscode.window.showTextDocument(doc, { preserveFocus: false, preview: false });
    const line = Math.max(0, parseInt(m[3], 10) - 1);
    const range = new vscode.Range(line, 0, line, 0);
    editor.setDecorations(fossilDecoration, [range]);
    editor.revealRange(range, vscode.TextEditorRevealType.InCenterIfOutsideViewport);
    vscode.window.setStatusBarMessage(`fossil: passo ${fossilState.step}`, 8000);
  });
}

async function fossilReplayCommand() {
  let fossilPath = '';
  const active = vscode.window.activeTextEditor;
  if (active && active.document.fileName.endsWith('.fossil')) {
    fossilPath = active.document.fileName;
  } else if (fossilState.file) {
    fossilPath = fossilState.file;
  }
  if (!fossilPath) {
    const pick = await vscode.window.showOpenDialog({ canSelectMany: false, filters: { Fossil: ['fossil'] } });
    if (!pick || pick.length === 0) {
      return;
    }
    fossilPath = pick[0].fsPath;
  }
  const target = await vscode.window.showInputBox({
    prompt: 'ofs fossil: ir para (passo, L<linha>, arquivo.ofs:<linha> ou nome da vein)',
    value: fossilState.target
  });
  if (!target) {
    return;
  }
  runFossilTarget(fossilPath, target.trim());
}

function fossilStepCommand(delta) {
  if (!fossilState.file || fossilState.step <= 0) {
    return fossilReplayCommand();
  }
  runFossilTarget(fossilState.file, String(Math.max(1, fossilState.step + delta)));
}

// ── Fault Refract: lava (rascunho ao vivo do editor) ──────────────────────
// O `ofs refract` (local e --remote) le, para cada arquivo observado, o
// rascunho em <raiz>/lava/<caminho absoluto sem a 1a barra> quando ele mudou
// por ultimo; senao, o arquivo do disco. Raiz: POSIX
// ${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>; Windows %TEMP%\ofs-refract
// (no Windows "C:\a\b.ofs" -> lava\C\a\b.ofs). Cada refract viva deixa
// <raiz>/pulse/<pid>; sem pulse de processo vivo a extensao nao grava nada.
// Mesma regra em ofs/ofscc/interpreter.ofs (rf_lava_init) e no wrapper.
const LAVA_DELAY_MS = 250;

function lavaRoot() {
  if (process.platform === 'win32') {
    return path.join(process.env.TEMP || process.env.TMP || os.tmpdir(), 'ofs-refract');
  }
  const base = process.env.XDG_RUNTIME_DIR || '/tmp';
  return path.join(base, `ofs-refract-${process.getuid()}`);
}

function lavaPathFor(root, filePath) {
  let abs = path.resolve(filePath);
  if (process.platform === 'win32') {
    abs = abs.replace(/\\/g, '/').replace(/^([A-Za-z]):/, '$1');
  }
  return path.join(root, 'lava', abs.replace(/^\/+/, ''));
}

// ha uma refract viva? (pasta 0700 do proprio usuario e um pulse de pid vivo)
function lavaSessionAlive(root) {
  try {
    const st = fs.lstatSync(root);
    if (!st.isDirectory()) {
      return false;
    }
    if (process.platform !== 'win32' && (st.uid !== process.getuid() || (st.mode & 0o077) !== 0)) {
      return false;
    }
    for (const name of fs.readdirSync(path.join(root, 'pulse'))) {
      if (!/^\d+$/.test(name)) {
        continue;
      }
      try {
        process.kill(Number(name), 0);
        return true;
      } catch (err) {
        if (err && err.code === 'EPERM') {
          return true;
        }
      }
    }
  } catch (_) {
    return false;
  }
  return false;
}

function isLavaDocument(document) {
  if (!document || document.uri.scheme !== 'file') {
    return false;
  }
  const name = document.fileName.toLowerCase();
  return name.endsWith('.ofs') || name.endsWith('.oal');
}

function registerRefractLava(context) {
  const timers = new Map();

  const enabled = () => vscode.workspace.getConfiguration().get('ofs.refract.liveEdits', true)
    && process.env.OFS_REFRACT_DRAFT !== '0';

  const cancel = (key) => {
    const t = timers.get(key);
    if (t) {
      clearTimeout(t);
      timers.delete(key);
    }
  };

  // apaga o rascunho: a refract volta a usar o arquivo do disco
  const drop = (document) => {
    const key = document.uri.toString();
    cancel(key);
    try {
      fs.unlinkSync(lavaPathFor(lavaRoot(), document.fileName));
    } catch (_) {
      // ja nao existia
    }
  };

  const write = (document) => {
    const key = document.uri.toString();
    timers.delete(key);
    if (document.isClosed || !document.isDirty) {
      drop(document);
      return;
    }
    const root = lavaRoot();
    if (!enabled() || !lavaSessionAlive(root)) {
      return;
    }
    const target = lavaPathFor(root, document.fileName);
    try {
      fs.mkdirSync(path.dirname(target), { recursive: true, mode: 0o700 });
      // tmp + rename: a refract nunca le um rascunho pela metade
      const tmp = path.join(path.dirname(target), `.${path.basename(target)}.${process.pid}.tmp`);
      fs.writeFileSync(tmp, document.getText(), { mode: 0o600 });
      fs.renameSync(tmp, target);
    } catch (_) {
      // sem lava: a refract segue com o disco
    }
  };

  context.subscriptions.push(
    vscode.workspace.onDidChangeTextDocument((event) => {
      const document = event.document;
      if (!isLavaDocument(document)) {
        return;
      }
      const key = document.uri.toString();
      if (!document.isDirty) {
        // desfez tudo: o conteudo voltou ao do disco
        drop(document);
        return;
      }
      if (!enabled()) {
        return;
      }
      cancel(key);
      timers.set(key, setTimeout(() => write(document), LAVA_DELAY_MS));
    }),
    vscode.workspace.onDidSaveTextDocument((document) => {
      if (isLavaDocument(document)) {
        drop(document);
      }
    }),
    vscode.workspace.onDidCloseTextDocument((document) => {
      if (isLavaDocument(document)) {
        drop(document);
      }
    }),
    {
      dispose() {
        for (const document of vscode.workspace.textDocuments) {
          if (isLavaDocument(document)) {
            drop(document);
          }
        }
      }
    }
  );
}

// ofs.lsp.enabled: sobe o servidor LSP (lsp/server.js) com o compilador da extensao.
// Desligado (padrao), nada disso roda e os recursos por regex seguem como sempre.
async function startLspIfEnabled(diagnosticCollection) {
  const ofsPath = await resolveReadyOfsPath();
  if (!ofsPath) {
    vscode.window.showWarningMessage('OFS: compilador não encontrado; o servidor de linguagem não foi iniciado.');
    return;
  }
  if (!(await lspAnalysis.probe(ofsPath))) {
    vscode.window.showWarningMessage(`OFS: o compilador em uso (${ofsPath}) não tem o índice de símbolos (ofs symbols); o servidor de linguagem não foi iniciado e os recursos por regex continuam.`);
    return;
  }
  lspClient.start(ofsPath, diagnosticCollection, () => {
    for (const doc of vscode.workspace.textDocuments) {
      runOfsCheck(doc, diagnosticCollection);
    }
  });
}

function activate(context) {
  extensionContextRef = context;
  if (context.globalStorageUri?.fsPath) {
    ensureDir(context.globalStorageUri.fsPath);
  }

  setExecutionContext(false, false);

  const diagnosticCollection = vscode.languages.createDiagnosticCollection('ofs');
  context.subscriptions.push(diagnosticCollection);

  const nativeRunCmd = vscode.commands.registerCommand('ofs.runNative', () => runCurrentFile());

  const nativeDebugCmd = vscode.commands.registerCommand('ofs.debugNative', async () => {
    const workspaceFolder = vscode.workspace.workspaceFolders?.[0];
    await vscode.debug.startDebugging(workspaceFolder, {
      type: 'ofs-native',
      request: 'launch',
      name: 'OFS: Depurar arquivo atual',
      noDebug: false
    });
  });

  const checkCmd = vscode.commands.registerCommand('ofs.checkFile', () => checkCurrentFile(diagnosticCollection));
  const asmCmd = vscode.commands.registerCommand('ofs.emitAssembly', () => emitCurrentAssembly());
  const goLiveCmd = vscode.commands.registerCommand('ofs.goLive', () => goLiveCurrentFile());
  const pauseCmd = vscode.commands.registerCommand('ofs.pauseExecution', () => pauseActiveExecution());
  const resumeCmd = vscode.commands.registerCommand('ofs.resumeExecution', () => resumeActiveExecution());
  const stopCmd = vscode.commands.registerCommand('ofs.stopExecution', () => terminateActiveExecution());
  const runOllCmd = vscode.commands.registerCommand('ofs.runOll', () => runOllNative());
  const previewOllCmd = vscode.commands.registerCommand('ofs.previewOll', () => showOllLivePreview());
  const fossilReplayCmd = vscode.commands.registerCommand('ofs.fossilReplay', () => fossilReplayCommand());
  const fossilNextCmd = vscode.commands.registerCommand('ofs.fossilNext', () => fossilStepCommand(1));
  const fossilBackCmd = vscode.commands.registerCommand('ofs.fossilBack', () => fossilStepCommand(-1));
  context.subscriptions.push(
    nativeRunCmd,
    nativeDebugCmd,
    checkCmd,
    asmCmd,
    goLiveCmd,
    pauseCmd,
    resumeCmd,
    stopCmd,
    runOllCmd,
    previewOllCmd,
    fossilReplayCmd,
    fossilNextCmd,
    fossilBackCmd,
    {
      dispose() {
        stopExecutionWatcher();
      }
    }
  );

  const debugProvider = vscode.debug.registerDebugConfigurationProvider(
    'ofs-native',
    {
      provideDebugConfigurations() {
        return createNativeLaunchTemplate();
      },
      async resolveDebugConfiguration(_folder, config) {
        if (!config || Object.keys(config).length === 0) {
          return resolveOfsLaunchConfiguration({ request: 'launch', noDebug: false });
        }
        return resolveOfsLaunchConfiguration(config);
      }
    },
    vscode.DebugConfigurationProviderTriggerKind.Dynamic
  );

  context.subscriptions.push(debugProvider);
  registerCompletionProvider(context);
  registerFileDecorations(context);
  registerHoverProvider(context);
  registerAttachDecorations(context);
  registerFormattingProvider(context);
  registerRefractLava(context);
  if (vscode.workspace.getConfiguration().get('ofs.lsp.enabled', false)) {
    lspClient.registerProviders(context);
    startLspIfEnabled(diagnosticCollection);
  }
  context.subscriptions.push(vscode.workspace.onDidChangeConfiguration((e) => {
    if (e.affectsConfiguration('ofs.lsp.enabled')) {
      vscode.window.showInformationMessage('OFS: a configuração do servidor de linguagem mudou; recarregue a janela para aplicar.');
    }
  }));

  ensureCompilerInstalledOnActivate();

  // um timer por documento: digitar em dois arquivos nao cancela o check do outro
  const checkTimers = new Map();
  const refreshDiagnostics = (document) => {
    const onType = vscode.workspace.getConfiguration().get('ofs.diagnosticsOnType', true);
    if (!onType || document.languageId !== 'ofs') {
      return;
    }

    const key = document.uri.toString();
    clearTimeout(checkTimers.get(key));
    checkTimers.set(key, setTimeout(() => {
      checkTimers.delete(key);
      runOfsCheck(document, diagnosticCollection);
    }, 450));
  };

  context.subscriptions.push(
    vscode.workspace.onDidOpenTextDocument((document) => {
      lspClient.openDocument(document);
      runOfsCheck(document, diagnosticCollection);
    }),
    vscode.workspace.onDidSaveTextDocument((document) => {
      lspClient.saveDocument(document);
      runOfsCheck(document, diagnosticCollection);
      updateOllWebview(document);
    }),
    vscode.workspace.onDidChangeTextDocument((event) => {
      lspClient.changeDocument(event.document);
      refreshDiagnostics(event.document);
      updateOllWebview(event.document);
    }),
    vscode.workspace.onDidCloseTextDocument((document) => {
      lspClient.closeDocument(document);
      clearTimeout(checkTimers.get(document.uri.toString()));
      checkTimers.delete(document.uri.toString());
      clearCheckDiagnostics(document, diagnosticCollection);
    })
  );

  if (vscode.window.activeTextEditor) {
    runOfsCheck(vscode.window.activeTextEditor.document, diagnosticCollection);
  }
}

function deactivate() {}

module.exports = {
  activate,
  deactivate
};
