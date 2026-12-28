# Sem param()/[Parameter]: um script "avancado" ganha parametros comuns do
# PowerShell (-OutVariable, -OutBuffer...) e entao `-o saida` fica ambiguo.
# $args recebe tudo como veio da linha de comando.
$ArgsFromUser = @($args)

$ErrorActionPreference = "Stop"
$OfsVersion = "__OFS_VERSION__"
$Repo = "Samwns/Obsidian-Fault-Script"

# OFS_STDLIB_PATH sozinha tambem vale: as ferramentas (test, twin, ui...) a leem.
if (-not $env:OFS_STDLIB -and $env:OFS_STDLIB_PATH) { $env:OFS_STDLIB = $env:OFS_STDLIB_PATH }
if (-not $env:OFS_STDLIB) {
    $bundledStdlib = Join-Path $PSScriptRoot 'stdlib'
    if (Test-Path $bundledStdlib) {
        $env:OFS_STDLIB = $bundledStdlib.Replace('\', '/')
    }
}
# O ofscc le OFS_STDLIB_PATH (o attach {modulo} procura ali): espelha OFS_STDLIB.
if (-not $env:OFS_STDLIB_PATH -and $env:OFS_STDLIB) {
    $env:OFS_STDLIB_PATH = $env:OFS_STDLIB
}
# Alvo do ofscc no proprio Windows. Sem OFSCC_TARGET o ofscc nao pega as variantes
# _windows da stdlib (fs_sys_windows, random_windows...): o attach {fs} do magma caia no
# fs_sys POSIX e o link falhava (opendir/readdir/closedir sem simbolo). Com o triple do
# host, o ofscc escolhe as variantes certas e aplica as regras de ABI do Windows.
$script:HostTarget = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'aarch64-pc-windows-msvc' } else { 'x86_64-pc-windows-msvc' }
if (-not $env:OFSCC_TARGET) { $env:OFSCC_TARGET = $script:HostTarget }

$dllDirs = @(
    $PSScriptRoot,
    $env:OFS_DLL_DIR,
    (Join-Path $env:ProgramFiles 'LLVM\bin'),
    (Join-Path $env:ProgramFiles 'Git\mingw64\bin'),
    'C:\msys64\ucrt64\bin'
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

if ($dllDirs.Count -gt 0) {
    $env:PATH = (($dllDirs -join ';') + ';' + $env:PATH)
}

$Ofscc = Join-Path $PSScriptRoot 'ofscc.exe'
if (-not (Test-Path $Ofscc)) {
    $resolved = Get-Command 'ofscc.exe' -ErrorAction SilentlyContinue
    if ($resolved) { $Ofscc = $resolved.Path }
}
function Get-LlvmIrFlags {
    if ($env:OFS_LLVM_IR_FLAGS) {
        return @($env:OFS_LLVM_IR_FLAGS -split '\s+')
    }
    # sem clang no PATH nao ha o que ajustar: o `ofs run` (interpretado) nao precisa dele, e
    # chamar um comando inexistente com $ErrorActionPreference = Stop derrubava qualquer comando
    if (-not (Get-Command clang -ErrorAction SilentlyContinue)) { return @() }
    $clangVersion = (& clang --version 2>$null | Out-String)
    if ($clangVersion -match 'version 14\.') {
        return @("-mllvm", "-opaque-pointers")
    }
    return @()
}

# Alinhamento das funcoes do programa, igual ao launcher Linux: OFS_ALIGN=2^n (expoente,
# padrao 6 = 64 bytes; 0 desliga). Valor invalido e erro (exit 2) na checagem abaixo.
function Get-OfsAlignFlags {
    $a = $env:OFS_ALIGN
    if (-not $a) { $a = '6' }
    if ($a -cmatch '^([1-9]|1[0-2])$') { return @('-mllvm', "-align-all-functions=$a") }
    return @()
}

$LlvmIrFlags = @(Get-LlvmIrFlags) + @(Get-OfsAlignFlags)

function Invoke-OfsccEnv {
    param(
        [Parameter(Mandatory = $true)][string] $InputPath,
        [Parameter(Mandatory = $true)][string] $Mode,
        [string] $IrOutput
    )

    $vars = @{ OFSCC_INPUT = $InputPath; OFSCC_MODE = $Mode }
    if ($IrOutput) { $vars.OFSCC_C_OUT = $IrOutput }
    Invoke-EnvBlock $vars { & $Ofscc }
}

function Show-Banner {
@"

 ______        ______      ______
/\  __ \      /\  ___\    /\  ___\
\ \ \/\ \     \ \  __\    \ \___  \
 \ \_____\     \ \_\       \/\_____\
  \/_____/      \/_/        \/_____/

"@ | Write-Host
}

function Show-Version {
    Show-Banner
    Write-Output "ofs $OfsVersion - Obsidian Fault Script"
    Write-Output "status: stable"
}

function Show-Usage {
    Show-Banner
    Write-Output @"
ofs - Obsidian Fault Script compiler v$OfsVersion

Usage:
  ofs <file.ofs>                        Run a script directly (interpreted)
  ofs run    <file.ofs> [--native]      Run interpreted (or --native temporary build)
  ofs build  <file.ofs> [-o output] [--debug]  Compile to native (OFS_OPT=0|1|2|3|s, default 2)
  ofs build --target android <app.oal|app.ofs> [-o app.apk] [--manifest f] [--install] [--serial id]
                                        Build an Android APK (needs Android SDK + NDK + JDK)
  ofs check  <file.ofs>                 Type-check only (no output)
  ofs tokens <file.ofs>                 Print token stream (debug)
  ofs ast    <file.ofs>                 Print AST (debug)
  ofs symbols <file.ofs>                Definitions and references as JSON (editor base)
  ofs ir     <file.ofs>                 Emit LLVM IR (debug)
  ofs asm    <file.ofs>                 Emit target-native assembly
  ofs odl    <file.odl> [-o page.html]  Compile ODL to HTML
  ofs oes    <file.oes> [-o style.css]  Compile OES to CSS
  ofs translate <file.c> [-o out.ofs]   Translate C to OFS (formatted)
  ofs translate <file> --to odl|oes     Import HTML or CSS
  ofs lsp                               Language server over stdio (for editors)
  ofs refract <file.ofs>                Run and apply every saved edit without restarting (--quiet)
  ofs fossil  <file.ofs> [-o out.fossil] Run and record the external inputs
  ofs fossil replay <f.fossil>          Replay the recording (--to, --back N, --dig, --layer)
  ofs test    [folder]                  Run *.ofs that have a .expected file (--run, --twin)
  ofs twin    <file.ofs>                Run interpreted and native, compare outputs
  ofs fmt     [--check] [--diff] [--stdin] [--semi [--fmt]] [targets]
                                        Format .ofs in place (polish = fmt)
  ofs doc     [dir|file.ofs]            Generated docs (-o out, --check, --docs dir)
  ofs quarry  <subcommand>              Packages: add, remove, list, search, update, install, publish
  ofs ui      <file.oll> [-o out.ppm]   Render an OLL layout to a PPM image
  ofs clean                             Remove temporary build artifacts
  ofs language [en|pt|es]               Show or change the CLI language
  ofs version                           Print compiler version
  ofs update                            Update to the latest release
  ofs help                              Show this help message
"@
}

function Get-LatestTag {
    $url = "https://github.com/$Repo/releases/latest"
    $response = Invoke-WebRequest -UseBasicParsing -Uri $url -MaximumRedirection 5
    $final = $response.BaseResponse.ResponseUri.AbsoluteUri
    return ($final -split '/')[-1]
}

function Invoke-Update {
    $latest = Get-LatestTag
    if (-not $latest) {
        throw "ofs update: failed to fetch latest release tag"
    }
    if ($latest -eq "v$OfsVersion") {
        Write-Output "OFS is already up to date ($latest)"
        return
    }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("ofs-update-" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $asset = "ofs-windows-x64-installer-$latest.exe"
    $installer = Join-Path $tmp $asset
    $url = "https://github.com/$Repo/releases/download/$latest/$asset"
    Write-Output "Downloading $asset..."
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $installer
    $process = Start-Process -FilePath $installer -ArgumentList "/S" -Wait -PassThru
    if ($process.ExitCode -ne 0) {
        throw "ofs update: installer failed with exit code $($process.ExitCode)"
    }
    Remove-Item $tmp -Recurse -Force

    $resolvedOfs = Get-Command 'ofs.cmd' -ErrorAction SilentlyContinue
    $ofsCmd = if ($resolvedOfs) { $resolvedOfs.Path } else { Join-Path $PSScriptRoot 'ofs.cmd' }
    $output = & $ofsCmd version | Out-String
    if ($output -notmatch "ofs $($latest.TrimStart('v')) - Obsidian Fault Script") {
        throw "ofs update: installed version did not match $latest"
    }
    Write-Output "Update completed to $latest"
}

# ---------------------------------------------------------------------------
# Alvo Android (aarch64, API 26+): `ofs build --target android app.oal|app.ofs`
# Mesmo fluxo do wrapper Linux (src/packaging/linux/ofs, android_build):
#   oalc -> .ofs -> ofscc (OFSCC_TARGET=android) -> clang do NDK -> lib<nome>.so
#   -> aapt2 link + jar (lib/ sem compressao) -> zipalign -> apksigner.
# Env: ANDROID_SDK / ANDROID_HOME / ANDROID_SDK_ROOT (padrao
#      %LOCALAPPDATA%\Android\Sdk), ANDROID_NDK / ANDROID_NDK_HOME (opcional),
#      JAVA_HOME, OFS_SOURCE (pasta ofs/ do repo), OFS_ANDROID_KEYSTORE,
#      OFS_ANDROID_BUILD.
# ---------------------------------------------------------------------------
function Stop-Android([string] $Message) {
    [Console]::Error.WriteLine("ofs android: $Message")
    exit 1
}
function Write-AndroidStep([string] $Message) { [Console]::Error.WriteLine("==> $Message") }

function Get-NewestChild([string] $Dir, [string] $Filter) {
    if (-not (Test-Path $Dir)) { return $null }
    $items = @(Get-ChildItem -Path $Dir -Directory -Filter $Filter -ErrorAction SilentlyContinue)
    if ($items.Count -eq 0) { return $null }
    $sorted = $items | Sort-Object {
        $v = [version]'0.0'
        $m = [regex]::Match($_.Name, '\d+(\.\d+)*')
        if ($m.Success) {
            $txt = $m.Value
            if ($txt -notmatch '\.') { $txt = "$txt.0" }
            $tmp = $null
            if ([version]::TryParse($txt, [ref] $tmp)) { $v = $tmp }
        }
        $v
    }
    return ($sorted | Select-Object -Last 1).FullName
}

function Find-JavaTool([string] $Name) {
    $dirs = @()
    if ($env:JAVA_HOME) { $dirs += (Join-Path $env:JAVA_HOME 'bin') }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $base) { continue }
        $dirs += (Join-Path $base 'Android\Android Studio\jbr\bin')
        foreach ($vendor in @('Eclipse Adoptium', 'Java', 'Microsoft', 'Zulu', 'Amazon Corretto')) {
            $vdir = Join-Path $base $vendor
            if (Test-Path $vdir) {
                Get-ChildItem $vdir -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending |
                    ForEach-Object { $dirs += (Join-Path $_.FullName 'bin') }
            }
        }
    }
    foreach ($d in $dirs) {
        $c = Join-Path $d "$Name.exe"
        if (Test-Path $c) { return $c }
    }
    $cmd = Get-Command "$Name.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Path }
    return $null
}

# Pasta com tools\<nome>.ofs (instalada ao lado do ofs.ps1, ou o repo via OFS_SOURCE).
function Find-OfsTool([string] $Name) {
    $cands = @($env:OFS_SOURCE, $PSScriptRoot, (Join-Path $PSScriptRoot '..\..\..\ofs'), (Join-Path $PSScriptRoot '..\ofs'))
    foreach ($c in $cands) {
        if ($c -and (Test-Path (Join-Path $c "tools\$Name.ofs"))) { return (Join-Path $c "tools\$Name.ofs") }
    }
    return $null
}
function Find-OfsccSource {
    $cands = @($env:OFS_SOURCE, $PSScriptRoot, (Join-Path $PSScriptRoot '..\..\..\ofs'), (Join-Path $PSScriptRoot '..\ofs'))
    foreach ($c in $cands) {
        if ($c -and (Test-Path (Join-Path $c 'ofscc\ofscc.ofs'))) { return (Join-Path $c 'ofscc\ofscc.ofs') }
    }
    return $null
}

# Roda o ofscc com variaveis de ambiente (restauradas depois). Retorna @(codigo, log).
function Invoke-OfsccAndroid {
    param([string] $Compiler, [string] $InputPath, [string] $IrOut, [string] $Target)
    $saved = @{}
    $vars = @{
        OFSCC_INPUT = $InputPath.Replace('\', '/'); OFSCC_MODE = 'ir'; OFSCC_C_OUT = $IrOut
        OFSCC_TARGET = $(if ($Target) { $Target } else { $script:HostTarget })
        OFS_STDLIB_PATH = $env:OFS_STDLIB; OFS_STDLIB = $env:OFS_STDLIB
    }
    foreach ($k in $vars.Keys) {
        $saved[$k] = [Environment]::GetEnvironmentVariable($k)
        [Environment]::SetEnvironmentVariable($k, $(if ($vars[$k]) { $vars[$k] } else { $null }))
    }
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try {
        if (Test-Path $IrOut) { Remove-Item $IrOut -Force }
        $log = (& $Compiler 2>&1 | Out-String)
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
    return @($code, $log)
}

function Invoke-Native([string] $Exe, [string[]] $ToolArgs, [string] $What) {
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & $Exe @ToolArgs | Out-Host; $code = $LASTEXITCODE } finally { $ErrorActionPreference = $prev }
    if ($code -ne 0) { Stop-Android "$What falhou (codigo $code)" }
}

function Get-StaleBy([string] $Target, [string[]] $Dirs) {
    if (-not (Test-Path $Target)) { return $true }
    $t = (Get-Item $Target).LastWriteTimeUtc
    foreach ($d in $Dirs) {
        if (-not $d -or -not (Test-Path $d)) { continue }
        $n = Get-ChildItem $d -Recurse -Filter *.ofs -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTimeUtc -gt $t } | Select-Object -First 1
        if ($n) { return $true }
    }
    return $false
}

# Liga um .ll de host (Windows) com o runtime magma.o.
function Link-HostIr([string] $Ll, [string] $Exe) {
    $lk = Invoke-HostLink $Ll $Exe 'O2'
    if ($lk[0] -ne 0) { Write-Host $lk[1]; Stop-Android "clang (link de ferramenta) falhou (codigo $($lk[0]))" }
}

# ofscc com suporte a OFSCC_TARGET (o instalado pode ser anterior a isso).
function Get-AndroidOfscc([string] $Cache) {
    $probe = Join-Path $Cache 'probe.ofs'
    [IO.File]::WriteAllText($probe, "core main() { echo(`"x`") }`n", (New-Object System.Text.UTF8Encoding $false))
    $probeLl = Join-Path $Cache 'probe.ll'
    $r = Invoke-OfsccAndroid $Ofscc $probe $probeLl 'android'
    if ($r[0] -eq 0 -and (Test-Path $probeLl) -and (Select-String -Path $probeLl -Pattern 'aarch64' -Quiet)) { return $Ofscc }
    $src = Find-OfsccSource
    if (-not $src) { Stop-Android "o ofscc instalado nao tem OFSCC_TARGET e o fonte do OFS nao foi achado. Rode 'ofs update' ou defina OFS_SOURCE=<repo>\ofs" }
    $bin = Join-Path $Cache 'ofscc.exe'
    if (Get-StaleBy $bin @((Split-Path $src -Parent))) {
        Write-AndroidStep "compilando ofscc do fonte ($src)"
        $ll = Join-Path $Cache 'ofscc.ll'
        $r = Invoke-OfsccAndroid $Ofscc $src $ll ''
        if ($r[0] -ne 0 -or -not (Test-Path $ll)) { Write-Host $r[1]; Stop-Android 'falha ao compilar o ofscc do fonte' }
        Link-HostIr $ll $bin
        Remove-Item $ll -ErrorAction SilentlyContinue
    }
    return $bin
}

# Compila uma ferramenta .ofs (ex.: tools\oalc.ofs) para o host, com cache.
function Get-AndroidTool([string] $Name, [string] $Cache, [string] $Compiler) {
    $src = Find-OfsTool $Name
    if (-not $src) { Stop-Android "tools\$Name.ofs nao encontrado (reinstale o OFS ou defina OFS_SOURCE=<repo>\ofs)" }
    $bin = Join-Path $Cache "$Name.exe"
    $key = Join-Path $Cache "$Name.key"
    $want = (Get-Item $Compiler).LastWriteTimeUtc.Ticks.ToString() + '|' + $Compiler
    $have = if (Test-Path $key) { (Get-Content $key -Raw).Trim() } else { '' }
    if ((Get-StaleBy $bin @((Split-Path $src -Parent), $env:OFS_STDLIB)) -or $have -ne $want) {
        Write-AndroidStep "compilando $Name"
        $ll = Join-Path $Cache "$Name.ll"
        $r = Invoke-OfsccAndroid $Compiler $src $ll ''
        if ($r[0] -ne 0 -or -not (Test-Path $ll)) { Write-Host $r[1]; Stop-Android "falha ao compilar $Name" }
        Link-HostIr $ll $bin
        Remove-Item $ll -ErrorAction SilentlyContinue
        [IO.File]::WriteAllText($key, $want)
    }
    return $bin
}

function Invoke-AndroidBuild {
    param([string] $InputFile, [string] $Output, [string] $Manifest, [bool] $Install, [string] $Serial)

    # --- ferramentas externas ---
    $sdk = $null
    foreach ($c in @($env:ANDROID_SDK, $env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk'))) {
        if ($c -and (Test-Path $c)) { $sdk = $c; break }
    }
    if (-not $sdk) {
        Stop-Android "Android SDK nao encontrado. Instale o Android Studio (ou as command-line tools) e defina ANDROID_SDK (padrao: %LOCALAPPDATA%\Android\Sdk). Precisa de ndk\, build-tools\ e platforms\ (sdkmanager `"ndk;29.0.14206865`" `"build-tools;37.0.0`" `"platforms;android-34`")."
    }
    $ndk = $null
    foreach ($c in @($env:ANDROID_NDK, $env:ANDROID_NDK_HOME, $env:ANDROID_NDK_ROOT)) {
        if ($c -and (Test-Path $c)) { $ndk = $c; break }
    }
    if (-not $ndk) { $ndk = Get-NewestChild (Join-Path $sdk 'ndk') '*' }
    if (-not $ndk) { Stop-Android "NDK nao encontrado em $sdk\ndk. Instale: sdkmanager `"ndk;29.0.14206865`" (ou Android Studio > SDK Manager > SDK Tools > NDK)." }
    $bt = Get-NewestChild (Join-Path $sdk 'build-tools') '*'
    if (-not $bt) { Stop-Android "build-tools nao encontrado em $sdk\build-tools. Instale: sdkmanager `"build-tools;37.0.0`"" }
    $aapt2 = Join-Path $bt 'aapt2.exe'; $zipalign = Join-Path $bt 'zipalign.exe'; $apksigner = Join-Path $bt 'apksigner.bat'
    foreach ($t in @($aapt2, $zipalign, $apksigner)) {
        if (-not (Test-Path $t)) { Stop-Android "ferramenta ausente em build-tools: $t (reinstale build-tools)" }
    }
    $plat = Get-NewestChild (Join-Path $sdk 'platforms') 'android-*'
    if (-not $plat -or -not (Test-Path (Join-Path $plat 'android.jar'))) { Stop-Android "android.jar nao encontrado em $sdk\platforms. Instale: sdkmanager `"platforms;android-34`"" }
    $triple = 'aarch64-linux-android26'
    $cc = Join-Path $ndk 'toolchains\llvm\prebuilt\windows-x86_64\bin\clang.exe'
    if (-not (Test-Path $cc)) { Stop-Android "clang do NDK nao encontrado: $cc (esse NDK e para Windows x64?)" }
    $keytool = Find-JavaTool 'keytool'
    $jar = Find-JavaTool 'jar'
    if (-not $keytool) { Stop-Android "JDK nao encontrado (keytool/apksigner precisam de Java 17+). Instale um JDK (ex.: winget install EclipseAdoptium.Temurin.17.JDK) ou defina JAVA_HOME." }
    if (-not $env:JAVA_HOME) { $env:JAVA_HOME = (Split-Path (Split-Path $keytool -Parent) -Parent) }
    $jdkBin = Split-Path $keytool -Parent
    $env:PATH = "$jdkBin;$env:PATH"
    if (-not (Get-Command clang -ErrorAction SilentlyContinue) -and $InputFile -match '\.oal$') {
        Stop-Android "clang (LLVM) nao esta no PATH; ele compila o oalc no host. Instale LLVM (winget install LLVM.LLVM)."
    }

    $stdlib = $env:OFS_STDLIB
    if (-not $stdlib) { Stop-Android 'stdlib do OFS nao encontrada (defina OFS_STDLIB).' }
    $cache = Join-Path $env:LOCALAPPDATA 'ofs\android'
    New-Item -ItemType Directory -Force -Path $cache | Out-Null
    $aOfscc = Get-AndroidOfscc $cache

    if (-not (Test-Path $InputFile)) { Stop-Android "arquivo nao encontrado: $InputFile" }
    $absInput = (Resolve-Path $InputFile).Path
    $inDir = Split-Path $absInput -Parent
    $app = [IO.Path]::GetFileNameWithoutExtension($absInput)
    $apkDir = if ($env:OFS_ANDROID_BUILD) { $env:OFS_ANDROID_BUILD } else { Join-Path $inDir "build\android\$app" }
    $out = if ($env:OFS_ANDROID_BUILD) { $apkDir } else { Join-Path $jobDir 'android' }
    foreach ($d in @('obj', 'apk')) { if (Test-Path (Join-Path $out $d)) { Remove-Item (Join-Path $out $d) -Recurse -Force } }
    New-Item -ItemType Directory -Force -Path (Join-Path $out 'obj'), (Join-Path $out 'apk\lib\arm64-v8a') | Out-Null
    $entry = $absInput
    $manifestPath = $Manifest

    if ($absInput -match '\.oal$') {
        $oalc = Get-AndroidTool 'oalc' $cache $aOfscc
        Write-AndroidStep "oalc: $([IO.Path]::GetFileName($absInput)) -> AndroidManifest.xml + ${app}_oal.ofs"
        $env:OALC_INPUT = $absInput.Replace('\', '/'); $env:OALC_OUT_DIR = $out.Replace('\', '/'); $env:OALC_TARGET = 'android'
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { & $oalc; $code = $LASTEXITCODE } finally { $ErrorActionPreference = $prev; Remove-Item Env:OALC_INPUT, Env:OALC_OUT_DIR, Env:OALC_TARGET -ErrorAction SilentlyContinue }
        if ($code -ne 0) { Stop-Android "oalc falhou em $absInput" }
        $entry = Join-Path $out "${app}_oal.ofs"
        if (-not $manifestPath) { $manifestPath = Join-Path $out 'AndroidManifest.xml' }
        foreach ($d in @('res', 'assets')) { if (Test-Path (Join-Path $out $d)) { Remove-Item (Join-Path $out $d) -Recurse -Force } }
        $iconTxt = Join-Path $out 'oal_icon.txt'
        if (Test-Path $iconTxt) {
            New-Item -ItemType Directory -Force -Path (Join-Path $out 'res\mipmap') | Out-Null
            $icon = (Get-Content $iconTxt -Raw).Trim()
            if (-not (Test-Path $icon)) { Stop-Android "icone nao encontrado: $icon" }
            Copy-Item $icon (Join-Path $out 'res\mipmap\ic_launcher.png') -Force
        }
        $assetsTxt = Join-Path $out 'oal_assets.txt'
        if (Test-Path $assetsTxt) {
            $assetsDir = (Get-Content $assetsTxt -Raw).Trim()
            if (-not (Test-Path $assetsDir)) { Stop-Android "pasta de assets nao encontrada: $assetsDir" }
            New-Item -ItemType Directory -Force -Path (Join-Path $out 'assets') | Out-Null
            Copy-Item (Join-Path $assetsDir '*') (Join-Path $out 'assets') -Recurse -Force
        }
    }
    if (-not $manifestPath) {
        if (Test-Path (Join-Path $inDir 'AndroidManifest.xml')) { $manifestPath = Join-Path $inDir 'AndroidManifest.xml' }
        elseif (Test-Path (Join-Path $inDir 'android\AndroidManifest.xml')) { $manifestPath = Join-Path $inDir 'android\AndroidManifest.xml' }
        else {
            $manifestPath = Join-Path $out 'AndroidManifest.xml'
            $pkgname = ([regex]::Replace($app, '[^a-zA-Z0-9]', '_')).ToLowerInvariant()
            $xml = @"
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="org.ofs.$pkgname" android:versionCode="1" android:versionName="0.1.0">
    <uses-sdk android:minSdkVersion="26" android:targetSdkVersion="34" />
    <application android:label="$app" android:hasCode="false" android:extractNativeLibs="true"
        android:theme="@android:style/Theme.NoTitleBar.Fullscreen">
        <activity android:name="android.app.NativeActivity" android:label="$app" android:exported="true"
            android:configChanges="orientation|screenSize|keyboardHidden|screenLayout|uiMode">
            <meta-data android:name="android.app.lib_name" android:value="$pkgname" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
"@
            [IO.File]::WriteAllText($manifestPath, $xml, (New-Object System.Text.UTF8Encoding $false))
        }
    }
    if (-not (Test-Path $manifestPath)) { Stop-Android "manifesto nao encontrado: $manifestPath" }
    $manifestText = [IO.File]::ReadAllText($manifestPath)
    $libname = 'main'
    $m = [regex]::Match($manifestText, 'android\.app\.lib_name"[^>]*android:value="([^"]*)"')
    if ($m.Success) { $libname = $m.Groups[1].Value }
    $pkg = ''
    $m = [regex]::Match($manifestText, 'package="([^"]*)"')
    if ($m.Success) { $pkg = $m.Groups[1].Value }
    if (-not $Output) { $Output = Join-Path $apkDir "$app-debug.apk" }
    if (-not [IO.Path]::IsPathRooted($Output)) { $Output = Join-Path (Get-Location).Path $Output }

    # --- runtime magma (cache) e app em IR aarch64 ---
    Write-AndroidStep 'IR aarch64: runtime magma'
    $magmaSrc = Join-Path $stdlib 'runtime\magma.ofs'
    if (-not (Test-Path $magmaSrc)) { Stop-Android "runtime nao encontrado: $magmaSrc (reinstale o OFS: stdlib\runtime\)" }
    $magmaO = Join-Path $cache 'magma-aarch64.o'
    $stale = (-not (Test-Path $magmaO)) -or ((Get-Item $magmaSrc).LastWriteTimeUtc -gt (Get-Item $magmaO).LastWriteTimeUtc) -or ((Get-Item $aOfscc).LastWriteTimeUtc -gt (Get-Item $magmaO).LastWriteTimeUtc)
    if ($stale) {
        $magmaLl = Join-Path $cache 'magma.ll'
        $r = Invoke-OfsccAndroid $aOfscc $magmaSrc $magmaLl 'android'
        if ($r[0] -ne 0 -or -not (Test-Path $magmaLl)) { Write-Host $r[1]; Stop-Android "ofscc falhou em $magmaSrc" }
        Invoke-Native $cc @("--target=$triple", '-O2', '-fPIC', '-Wno-override-module', '-c', $magmaLl, '-o', $magmaO) 'clang do NDK (magma)'
    }
    Write-AndroidStep "IR aarch64: $([IO.Path]::GetFileName($entry))"
    $appLl = Join-Path $out 'obj\app.ll'
    $r = Invoke-OfsccAndroid $aOfscc $entry $appLl 'android'
    if ($r[0] -ne 0 -or -not (Test-Path $appLl) -or (Get-Item $appLl).Length -eq 0) { Write-Host $r[1]; Stop-Android "ofscc falhou em $entry" }

    Write-AndroidStep "clang do NDK ($triple) -> lib$libname.so"
    $appO = Join-Path $out 'obj\app.o'
    Invoke-Native $cc @("--target=$triple", '-O2', '-fPIC', '-Wno-override-module', '-c', $appLl, '-o', $appO) 'clang do NDK (app)'
    $so = Join-Path $out "apk\lib\arm64-v8a\lib$libname.so"
    Invoke-Native $cc @("--target=$triple", '-shared', '-o', $so, $appO, $magmaO,
        '-Wl,--allow-multiple-definition', '-Wl,-init,__ofs_init_globals',
        '-u', 'ANativeActivity_onCreate', '-Wl,-z,max-page-size=16384',
        '-landroid', '-llog', '-laaudio', '-lm') 'link da .so'

    # --- APK ---
    Write-AndroidStep 'APK: aapt2 + jar + zipalign + apksigner'
    $unsigned = Join-Path $out 'unsigned.apk'; $aligned = Join-Path $out 'aligned.apk'
    $resArgs = @()
    if (Test-Path (Join-Path $out 'res')) {
        $resZip = Join-Path $out 'res.zip'
        Invoke-Native $aapt2 @('compile', '--dir', (Join-Path $out 'res'), '-o', $resZip) 'aapt2 compile'
        $resArgs = @($resZip)
    }
    Remove-Item $unsigned, $aligned -ErrorAction SilentlyContinue
    Invoke-Native $aapt2 (@('link', '-o', $unsigned, '--manifest', $manifestPath, '-I', (Join-Path $plat 'android.jar')) + $resArgs) 'aapt2 link'
    # lib/ precisa ficar SEM compressao (zipalign alinha o .so a 16 KB). O `jar`
    # do JDK grava "stored"; sem ele, cai no .NET (deflate; ok com extractNativeLibs=true).
    if ($jar) {
        if (Test-Path (Join-Path $out 'assets')) { Invoke-Native $jar @('--update', '--no-manifest', '--file', $unsigned, '-C', $out, 'assets') 'jar (assets)' }
        Invoke-Native $jar @('--update', '--no-manifest', '--no-compress', '--file', $unsigned, '-C', (Join-Path $out 'apk'), 'lib') 'jar (lib)'
    } else {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::Open($unsigned, 'Update')
        try {
            $roots = @(@{ Dir = (Join-Path $out 'apk'); Sub = 'lib' })
            if (Test-Path (Join-Path $out 'assets')) { $roots += @{ Dir = $out; Sub = 'assets' } }
            foreach ($rt in $roots) {
                $base = $rt.Dir
                Get-ChildItem (Join-Path $base $rt.Sub) -Recurse -File | ForEach-Object {
                    $rel = $_.FullName.Substring($base.Length).TrimStart('\', '/').Replace('\', '/')
                    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel, 'Optimal')
                }
            }
        } finally { $zip.Dispose() }
    }
    Invoke-Native $zipalign @('-f', '-P', '16', '4', $unsigned, $aligned) 'zipalign'

    $ks = if ($env:OFS_ANDROID_KEYSTORE) { $env:OFS_ANDROID_KEYSTORE } else { Join-Path $env:USERPROFILE '.android\debug.keystore' }
    if (-not (Test-Path $ks)) {
        $ks = Join-Path $cache 'debug.keystore'
        if (-not (Test-Path $ks)) {
            Write-AndroidStep "gerando keystore de debug ($ks)"
            Invoke-Native $keytool @('-genkeypair', '-keystore', $ks, '-storepass', 'android', '-keypass', 'android',
                '-alias', 'androiddebugkey', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000',
                '-dname', 'CN=Android Debug,O=Android,C=US') 'keytool'
        }
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $Output -Parent) | Out-Null
    Invoke-Native $apksigner @('sign', '--ks', $ks, '--ks-pass', 'pass:android', '--key-pass', 'pass:android',
        '--ks-key-alias', 'androiddebugkey', '--out', $Output, $aligned) 'apksigner'
    Remove-Item $unsigned, $aligned, "$Output.idsig" -ErrorAction SilentlyContinue
    Write-Output "APK: $Output"

    if ($Install) {
        $adb = Join-Path $sdk 'platform-tools\adb.exe'
        if (-not (Test-Path $adb)) {
            $c = Get-Command adb.exe -ErrorAction SilentlyContinue
            if ($c) { $adb = $c.Path } else { Stop-Android 'adb nao encontrado. Instale: sdkmanager "platform-tools"' }
        }
        $adbArgs = @()
        $ser = if ($Serial) { $Serial } else { $env:ANDROID_SERIAL }
        if ($ser) { $adbArgs += @('-s', $ser) }
        Write-AndroidStep "instalando e abrindo $pkg"
        Invoke-Native $adb ($adbArgs + @('install', '-r', $Output)) 'adb install'
        Invoke-Native $adb ($adbArgs + @('shell', 'am', 'start', '-n', "$pkg/android.app.NativeActivity")) 'adb shell am start'
    }
}

# ---------------------------------------------------------------------------
# Paridade com o wrapper Linux (src/packaging/linux/ofs): fmt/polish, doc,
# quarry, test, twin, ui, refract, fossil, clean, language. Ferramentas .ofs
# (tools\*.ofs) sao compiladas para o host com cache em %LOCALAPPDATA%\ofs\tools.
# Regra: estas funcoes devolvem um codigo inteiro; mensagens vao por Write-Host
# ou [Console]::Error, nunca pelo fluxo de saida (senao o `exit` quebra).
# ---------------------------------------------------------------------------
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
$OfsTestTimeout = if ($env:OFS_TEST_TIMEOUT) { [int]$env:OFS_TEST_TIMEOUT } else { 30 }

function Stop-Ofs([string] $Message) {
    [Console]::Error.WriteLine("ofs: $Message")
    exit 1
}

function Get-AbsPath([string] $P) {
    return [IO.Path]::GetFullPath((Join-Path (Get-Location).Path $P))
}

# Roda um bloco com variaveis de ambiente definidas (valor $null remove) e restaura depois.
function Invoke-EnvBlock([hashtable] $Vars, [scriptblock] $Block) {
    $saved = @{}
    foreach ($k in $Vars.Keys) {
        $saved[$k] = [Environment]::GetEnvironmentVariable($k)
        [Environment]::SetEnvironmentVariable($k, $Vars[$k])
    }
    try {
        & $Block
    } finally {
        foreach ($k in $Vars.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
}

# Programa interativo (saida direto no console); devolve o codigo de saida.
function Invoke-ToolInherit {
    param([string] $Exe, [string] $WorkDir = (Get-Location).Path)
    $p = Start-Process -FilePath $Exe -WorkingDirectory $WorkDir -NoNewWindow -Wait -PassThru
    return $p.ExitCode
}

# Roda um programa sem janela e captura stdout/stderr (UTF-8). Espera no maximo
# TimeoutSec (0 = sem limite). Devolve @{ Code; Out; Err; TimedOut }.
function Invoke-Capture {
    param([string] $Exe, [string[]] $Arguments = @(), [string] $WorkDir, [int] $TimeoutSec = 0)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = ((@($Arguments) | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } }) -join ' ')
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    $p = [System.Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    $timedOut = $false
    if ($TimeoutSec -gt 0) {
        if (-not $p.WaitForExit($TimeoutSec * 1000)) {
            $timedOut = $true
            try { $p.Kill() } catch { }
        }
    }
    [void]$p.WaitForExit()
    $code = if ($timedOut) { 124 } else { $p.ExitCode }
    return @{ Code = $code; Out = $outTask.Result; Err = $errTask.Result; TimedOut = $timedOut }
}

# Normaliza a saida como o _ofs_norm do wrapper Linux: sem cores, sem CR,
# caminhos temporarios viram <TMP> e somem as linhas de progresso do ofscc.
function Normalize-OfsOut([string] $Text) {
    if (-not $Text) { return '' }
    $t = $Text -replace "\x1b\[[0-9;]*[A-Za-z]", ''
    $t = $t -replace "`r", ''
    $tmp = [IO.Path]::GetTempPath().TrimEnd('\')
    $t = $t -replace [regex]::Escape($tmp), '<TMP>'
    $lines = @($t -split "`n" | Where-Object { $_ -notmatch '^\s*(Parsing|Checking|Forging|Linking|Running|Interpreting)\s.*(ok|ms)' })
    return ($lines -join "`n")
}

function Get-FirstDiff([string] $A, [string] $B) {
    $la = @($A -split "`n")
    $lb = @($B -split "`n")
    $max = [Math]::Max($la.Count, $lb.Count)
    for ($k = 0; $k -lt $max; $k++) {
        $x = if ($k -lt $la.Count) { $la[$k] } else { '' }
        $y = if ($k -lt $lb.Count) { $lb[$k] } else { '' }
        if ($x -cne $y) { return "linha $($k + 1): nativo='$x' interpretado='$y'" }
    }
    return ''
}

function Get-FirstError([string] $Log) {
    $hit = @($Log -split "`n" | Where-Object { $_ -match '(?i)error|erro' } | Select-Object -First 1)
    if ($hit.Count -gt 0) { return ([string]$hit[0]).Trim() }
    return ''
}

# Bibliotecas do link Windows: ws2_32 sempre; bcrypt se o IR usa BCryptGenRandom
# (random_windows); OFS_LINK_LIBS do usuario (ex.: "-lssl -lcrypto" ou "foo.lib").
function Get-WinLinkLibs([string] $Ll) {
    $libs = @('-lws2_32')  # plume no Windows e plume_win32.ofs (kernel32), sem pthread
    if (Select-String -Path $Ll -Pattern 'BCryptGenRandom' -SimpleMatch -Quiet) { $libs += '-lbcrypt' }
    if (Select-String -Path $Ll -Pattern '@magma__cast(' -SimpleMatch -Quiet) {
        [Console]::Error.WriteLine('ofs: aviso: magma.cast nao existe no Windows (so Linux e macOS); o runtime devolve erro')
    }
    if ($env:OFS_LINK_LIBS) { $libs += @($env:OFS_LINK_LIBS -split '\s+' | Where-Object { $_ }) }
    return ,$libs
}

# Runtime Windows: OFS_RUNTIME ou magma.o ao lado do ofs.ps1 (a instalacao traz o seu).
function Get-WinRuntime {
    foreach ($c in @($env:OFS_RUNTIME, (Join-Path $PSScriptRoot 'magma.o'))) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    Stop-Ofs 'runtime Windows (magma.o) nao encontrado (defina OFS_RUNTIME)'
}

# clang (LLVM) liga um .ll do host com o runtime. Devolve @(codigo, log): nao sai do script.
# Garante o clang (LLVM): se faltar, instala pelo winget (como o pacote do Linux, que
# declara clang como dependencia) e poe C:\Program Files\LLVM\bin no PATH desta sessao.
function Confirm-Clang {
    if (Get-Command clang -ErrorAction SilentlyContinue) { return $true }
    $llvmBin = Join-Path $env:ProgramFiles 'LLVM\bin'
    if (-not (Test-Path (Join-Path $llvmBin 'clang.exe')) -and (Get-Command winget -ErrorAction SilentlyContinue)) {
        [Console]::Error.WriteLine("ofs: o 'ofs build' precisa do LLVM (clang); instalando com o winget, so desta vez...")
        & winget install --id LLVM.LLVM -e --silent --accept-package-agreements --accept-source-agreements | Out-Host
    }
    if (Test-Path (Join-Path $llvmBin 'clang.exe')) {
        $env:PATH = "$llvmBin;$env:PATH"
        return $true
    }
    return $false
}

function Invoke-HostLink([string] $Ll, [string] $Exe, [string] $Opt = 'O2') {
    if (-not (Confirm-Clang)) {
        return @(1, "ofs: o clang (LLVM) nao foi encontrado no PATH. O 'ofs run' funciona sem ele; o 'ofs build' (e o 'ofs run --native') precisa dele para gerar o .exe.`nInstale com: winget install LLVM.LLVM   (depois abra um terminal novo)`n")
    }
    $libs = Get-WinLinkLibs $Ll
    # $Opt vazio = sem flag -O (o --debug do launcher Linux: o clang liga como esta)
    $optArgs = @()
    if ($Opt) { $optArgs = @("-$Opt") }
    $clangArgs = @('-Wno-override-module') + $LlvmIrFlags + $optArgs + @('-Wl,/OPT:REF', '-Wl,/force:multiple', $Ll, (Get-WinRuntime)) + $libs + @('-o', $Exe)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $log = (& clang @clangArgs 2>&1 | Out-String)
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    return @($code, $log)
}

# Ferramenta .ofs do repo (tools\<nome>.ofs) compilada para o host, com cache.
function Get-HostTool([string] $Name) {
    $src = Find-OfsTool $Name
    if (-not $src) { Stop-Ofs "tools\$Name.ofs nao encontrado (reinstale o OFS ou defina OFS_SOURCE=<repo>\ofs)" }
    $cache = Join-Path $env:LOCALAPPDATA 'ofs\tools'
    New-Item -ItemType Directory -Force -Path $cache | Out-Null
    $bin = Join-Path $cache "$Name.exe"
    $key = Join-Path $cache "$Name.key"
    $want = (Get-Item $Ofscc).LastWriteTimeUtc.Ticks.ToString() + '|' + $Ofscc
    $have = if (Test-Path $key) { (Get-Content $key -Raw).Trim() } else { '' }
    if ((Get-StaleBy $bin @((Split-Path $src -Parent), $env:OFS_STDLIB)) -or $have -ne $want) {
        [Console]::Error.WriteLine("ofs: compilando a ferramenta $Name (primeira vez)...")
        $ll = Join-Path $cache "$Name.ll"
        $r = Invoke-OfsccAndroid $Ofscc $src $ll ''
        if ($r[0] -ne 0 -or -not (Test-Path $ll)) { Write-Host $r[1]; Stop-Ofs "falha ao compilar $Name" }
        $lk = Invoke-HostLink $ll $bin 'O2'
        Remove-Item $ll -ErrorAction SilentlyContinue
        if ($lk[0] -ne 0) { Write-Host $lk[1]; Stop-Ofs "falha ao ligar $Name" }
        [IO.File]::WriteAllText($key, $want)
    }
    return $bin
}

# Compila um .ofs para um binario de teste (IR + link). Devolve $true se deu certo.
function Build-NativeTemp([string] $Src, [string] $Bin, [ref] $Log) {
    $ll = "$Bin.ll"
    $r = Invoke-OfsccAndroid $Ofscc $Src $ll ''
    $Log.Value = $r[1]
    if ($r[0] -ne 0 -or -not (Test-Path $ll)) { return $false }
    $lk = Invoke-HostLink $ll $Bin 'O2'
    Remove-Item $ll -ErrorAction SilentlyContinue
    if ($lk[0] -ne 0) { $Log.Value = $lk[1]; return $false }
    return (Test-Path $Bin)
}

# ofs twin: interpretado x nativo; compara codigo, stdout e stderr normalizados.
function Invoke-OfsTwinCore([string] $File, [ref] $Msg) {
    $f = (Resolve-Path -LiteralPath $File).ProviderPath
    $t = Join-Path ([IO.Path]::GetTempPath()) ('ofs-twin-' + [Guid]::NewGuid().ToString('N'))
    $nDir = Join-Path $t 'n'
    $iDir = Join-Path $t 'i'
    New-Item -ItemType Directory -Path $nDir, $iDir -Force | Out-Null
    $Msg.Value = ''
    try {
        $bin = Join-Path $t 'bin.exe'
        $log = ''
        if (-not (Build-NativeTemp $f $bin ([ref] $log))) {
            $Msg.Value = 'nativo nao compilou: ' + (Get-FirstError $log)
            return $false
        }
        $nr = Invoke-Capture -Exe $bin -WorkDir $nDir -TimeoutSec $script:OfsTestTimeout
        $ir = Invoke-EnvBlock @{ OFSCC_MODE = 'run'; OFSCC_INPUT = $f } { Invoke-Capture -Exe $Ofscc -WorkDir $iDir -TimeoutSec $script:OfsTestTimeout }
        if ($nr.Code -ne $ir.Code) { $Msg.Value = "codigo de saida: nativo=$($nr.Code) interpretado=$($ir.Code)"; return $false }
        $nO = Normalize-OfsOut $nr.Out
        $iO = Normalize-OfsOut $ir.Out
        if ($nO -cne $iO) { $Msg.Value = 'stdout difere: ' + (Get-FirstDiff $nO $iO) + '  (nativo x interpretado)'; return $false }
        $nE = Normalize-OfsOut $nr.Err
        $iE = Normalize-OfsOut $ir.Err
        if ($nE -cne $iE) { $Msg.Value = 'stderr difere: ' + (Get-FirstDiff $nE $iE) + '  (nativo x interpretado)'; return $false }
        return $true
    } finally {
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-TwinCommand([string[]] $TArgs) {
    if ($TArgs.Count -eq 0 -or $TArgs[0] -in @('-h', '--help')) {
        Write-Host 'uso: ofs twin <arquivo.ofs>'
        if ($TArgs.Count -gt 0) { return 0 }
        return 2
    }
    $file = $TArgs[0]
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { [Console]::Error.WriteLine("ofs twin: arquivo nao encontrado: $file"); return 2 }
    $msg = ''
    if (Invoke-OfsTwinCore $file ([ref] $msg)) { Write-Host "iguais: $file"; return 0 }
    Write-Host "diferem: ${file}: $msg"
    return 1
}

function Invoke-TestCommand([string[]] $TArgs) {
    $mode = 'native'
    $dir = ''
    foreach ($a in $TArgs) {
        if ($a -eq '--run') { $mode = 'run' }
        elseif ($a -eq '--twin') { $mode = 'twin' }
        elseif ($a -in @('-h', '--help')) { Write-Host 'uso: ofs test [--run] [--twin] [pasta]   (padrao: ./tests)'; return 0 }
        elseif ($a.StartsWith('-')) { [Console]::Error.WriteLine("ofs test: opcao desconhecida: $a"); return 2 }
        else { $dir = $a }
    }
    if (-not $dir) { $dir = 'tests' }
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { [Console]::Error.WriteLine("ofs test: pasta nao encontrada: $dir"); return 2 }
    $pass = 0; $fail = 0; $total = 0
    $t = Join-Path ([IO.Path]::GetTempPath()) ('ofs-test-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $t | Out-Null
    try {
        $files = @(Get-ChildItem -LiteralPath $dir -Recurse -File -Filter '*.ofs' | Sort-Object FullName)
        foreach ($item in $files) {
            $f = $item.FullName
            $expected = [IO.Path]::ChangeExtension($f, '.expected')
            if (-not (Test-Path -LiteralPath $expected)) { continue }
            $total++
            $w = Join-Path $t 'w'
            if (Test-Path $w) { Remove-Item $w -Recurse -Force }
            New-Item -ItemType Directory -Path $w | Out-Null
            $why = ''
            $r = $null
            if ($mode -eq 'twin') {
                $msg = ''
                if (-not (Invoke-OfsTwinCore $f ([ref] $msg))) { $why = "twin: $msg" }
            }
            if (-not $why) {
                if ($mode -eq 'run') {
                    $r = Invoke-EnvBlock @{ OFSCC_MODE = 'run'; OFSCC_INPUT = $f } { Invoke-Capture -Exe $Ofscc -WorkDir $w -TimeoutSec $script:OfsTestTimeout }
                } else {
                    $bin = Join-Path $t 'bin.exe'
                    $log = ''
                    if (Build-NativeTemp $f $bin ([ref] $log)) {
                        $r = Invoke-Capture -Exe $bin -WorkDir $w -TimeoutSec $script:OfsTestTimeout
                    } else {
                        $why = 'nao compilou: ' + (Get-FirstError $log)
                    }
                    Remove-Item $bin -ErrorAction SilentlyContinue
                }
            }
            if (-not $why) {
                $o = Normalize-OfsOut $r.Out
                $e = Normalize-OfsOut ([IO.File]::ReadAllText($expected))
                if ($o -cne $e) { $why = 'saida difere do .expected: ' + (Get-FirstDiff $e $o) }
            }
            if (-not $why) { $pass++; Write-Host "ok    $f" }
            else { $fail++; Write-Host "FAIL  $f  ($why)" }
        }
    } finally {
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host "resumo: $pass ok, $fail falha(s), $total teste(s)"
    if ($fail -gt 0) { return 1 }
    return 0
}

# Pasta do fonte do OFS (ofs\ofscc\ofscc.ofs): OFS_SOURCE, o repo, ou a instalacao.
function Find-OfsSourceDir {
    $cands = @($env:OFS_SOURCE, $PSScriptRoot, (Join-Path $PSScriptRoot '..\..\..\ofs'), (Join-Path $PSScriptRoot '..\ofs'))
    foreach ($c in $cands) {
        if ($c -and (Test-Path (Join-Path $c 'ofscc\ofscc.ofs'))) { return (Resolve-Path -LiteralPath $c).ProviderPath }
    }
    return $null
}

# fmt / polish: formatador ofsfmt.ofs. --semi so poe o `;` que falta; --fmt junto.
function Invoke-FmtCommand([string[]] $FArgs) {
    $check = $false; $diff = $false; $useStdin = $false; $semi = $false; $fmtflag = $false
    $targets = @()
    foreach ($a in $FArgs) {
        if ($a -eq '--check') { $check = $true }
        elseif ($a -eq '--diff') { $diff = $true }
        elseif ($a -eq '--stdin') { $useStdin = $true }
        elseif ($a -eq '--semi') { $semi = $true }
        elseif ($a -eq '--fmt') { $fmtflag = $true }
        elseif ($a -in @('-h', '--help')) { Write-Host 'uso: ofs fmt [--check] [--diff] [--stdin] [--semi [--fmt]] [arquivo.ofs|pasta ...]'; return 0 }
        elseif ($a.StartsWith('-')) { [Console]::Error.WriteLine("ofs fmt: opcao desconhecida: $a"); return 2 }
        else { $targets += $a }
    }
    $tool = Get-HostTool 'ofsfmt'
    $mode = 'fmt'
    if ($semi) { $mode = 'semi' }
    if ($semi -and $fmtflag) { $mode = 'both' }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('ofsfmt-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $outFile = Join-Path $tmp 'out.ofs'
    try {
        if ($useStdin) {
            $inFile = Join-Path $tmp 'in.ofs'
            $ms = New-Object System.IO.MemoryStream
            [Console]::OpenStandardInput().CopyTo($ms)
            [IO.File]::WriteAllBytes($inFile, $ms.ToArray())
            Invoke-EnvBlock @{ OFSFMT_MODE = $mode; OFSFMT_INPUT = $inFile; OFSFMT_OUTPUT = $outFile } { Invoke-ToolInherit $tool } | Out-Null
            if (-not (Test-Path $outFile)) { [Console]::Error.WriteLine('ofs fmt: o formatador nao gerou saida'); return 1 }
            $bytes = [IO.File]::ReadAllBytes($outFile)
            $stdout = [Console]::OpenStandardOutput()
            $stdout.Write($bytes, 0, $bytes.Length)
            $stdout.Flush()
            return 0
        }
        if ($targets.Count -eq 0) { $targets = @('.') }
        $files = @()
        foreach ($t in $targets) {
            if (Test-Path -LiteralPath $t -PathType Container) {
                $files += @(Get-ChildItem -LiteralPath $t -Recurse -File -Filter '*.ofs' | Where-Object { $_.FullName -notmatch '\\\.git\\' } | Sort-Object FullName | ForEach-Object { $_.FullName })
            } elseif (Test-Path -LiteralPath $t -PathType Leaf) {
                $files += (Resolve-Path -LiteralPath $t).ProviderPath
            } else {
                [Console]::Error.WriteLine("ofs fmt: alvo nao encontrado: $t")
                return 2
            }
        }
        $changed = 0; $failed = 0
        foreach ($f in $files) {
            if (Test-Path $outFile) { Remove-Item $outFile -Force }
            Invoke-EnvBlock @{ OFSFMT_MODE = $mode; OFSFMT_INPUT = $f; OFSFMT_OUTPUT = $outFile } { Invoke-ToolInherit $tool } | Out-Null
            if (-not (Test-Path $outFile)) { [Console]::Error.WriteLine("ofs fmt: falhou em $f"); $failed++; continue }
            $h1 = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
            $h2 = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash
            if ($h1 -eq $h2) { continue }
            $changed++
            if ($diff) {
                $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
                try {
                    if (Get-Command git -ErrorAction SilentlyContinue) { & git --no-pager diff --no-index --no-color -- $f $outFile | Out-Host }
                    else { Write-Host "--- $f"; Write-Host "+++ $f (formatado)" }
                } finally { $ErrorActionPreference = $prev }
            } elseif ($check) {
                Write-Host $f
            } else {
                Copy-Item -LiteralPath $outFile -Destination $f -Force
                Write-Host "formatado: $f"
            }
        }
        if ($failed -gt 0) { return 1 }
        if ($check -and $changed -gt 0) { [Console]::Error.WriteLine("ofs fmt: $changed arquivo(s) precisam de formatacao"); return 1 }
        return 0
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Caminho relativo (sem unidade) de $Target a partir de $Base: o ofsdoc separa
# OFSDOC_INPUT por ':', entao C:\... nao serve. Devolve $null se nao der.
function Get-RelPathNoColon([string] $Base, [string] $Target) {
    $b = [IO.Path]::GetFullPath($Base).TrimEnd('\') + '\'
    $t = [IO.Path]::GetFullPath($Target)
    if ($t.TrimEnd('\') -eq $b.TrimEnd('\')) { return '.' }
    $rel = [Uri]::UnescapeDataString((New-Object Uri $b).MakeRelativeUri((New-Object Uri $t)).ToString()) -replace '/', '\'
    if ($rel -match '^[a-zA-Z]+:' -or $rel -match '^file') { return $null }
    return $rel.TrimEnd('\')
}

# doc: ofsdoc.ofs (auto-documentacao). Entradas padrao: stdlib, tools e ofscc do fonte.
function Invoke-DocCommand([string[]] $DArgs) {
    $src = Find-OfsSourceDir
    if (-not $src) { [Console]::Error.WriteLine('ofs doc: fonte do OFS (ofs\ofscc\ofscc.ofs) nao encontrado; defina OFS_SOURCE=<repo>\ofs'); return 2 }
    $out = ''; $check = $false; $dump = $false; $docs = ''; $title = ''; $repo = ''; $lang = ''
    $inputs = @()
    for ($k = 0; $k -lt $DArgs.Count; $k++) {
        $a = $DArgs[$k]
        if ($a -in @('-o', '--output')) { $k++; if ($k -lt $DArgs.Count) { $out = $DArgs[$k] } }
        elseif ($a -eq '--check') { $check = $true }
        elseif ($a -eq '--dump') { $dump = $true }
        elseif ($a -eq '--docs') { $k++; if ($k -lt $DArgs.Count) { $docs = $DArgs[$k] } }
        elseif ($a -eq '--title') { $k++; if ($k -lt $DArgs.Count) { $title = $DArgs[$k] } }
        elseif ($a -eq '--repo') { $k++; if ($k -lt $DArgs.Count) { $repo = $DArgs[$k] } }
        elseif ($a -eq '--lang') { $k++; if ($k -lt $DArgs.Count) { $lang = $DArgs[$k] } }
        else { $inputs += $a }
    }
    $root = ''
    if ($inputs.Count -eq 0) {
        $inputs = @((Join-Path $src 'stdlib'), (Join-Path $src 'tools'), (Join-Path $src 'ofscc'))
        $root = Split-Path $src -Parent
        if (-not $repo) { $repo = "https://github.com/$Repo" }
        if (-not $docs) { $d = Join-Path $root 'docs'; if (Test-Path $d) { $docs = $d } }
        if (-not $title) { $title = 'OFS' }
    } else {
        if (-not $docs -and (Test-Path 'docs')) { $docs = 'docs' }
        if (-not (Test-Path -LiteralPath $inputs[0])) { [Console]::Error.WriteLine("ofs doc: entrada nao encontrada: $($inputs[0])"); return 2 }
        if (-not $title) { $title = (Split-Path (Get-AbsPath $inputs[0]) -Leaf) -replace '\.ofs$', '' }
    }
    if (-not $out) { $out = 'docs_api' }
    $tool = Get-HostTool 'ofsdoc'
    $base = (Get-Location).Path
    $parts = @()
    foreach ($i in $inputs) {
        $abs = Get-AbsPath $i
        $rel = Get-RelPathNoColon $base $abs
        if (-not $rel) { [Console]::Error.WriteLine("ofs doc: entrada em outra unidade nao suportada no Windows: $i (use um caminho na mesma unidade)"); return 2 }
        $parts += $rel
    }
    $docsAbs = if ($docs) { Get-AbsPath $docs } else { $null }
    $vars = @{
        OFSDOC_INPUT = ($parts -join ':')
        OFSDOC_OUT = (Get-AbsPath $out)
        OFSDOC_DOCS = $docsAbs
        OFSDOC_CHECK = $(if ($check) { '1' } else { '0' })
        OFSDOC_DUMP = $(if ($dump) { '1' } else { '0' })
        OFSDOC_TITLE = $title
        OFSDOC_REPO = $repo
        OFSDOC_ROOT = $(if ($root) { $root } else { $null })
        OFSDOC_LANG = $(if ($lang) { $lang } else { $env:OFS_LANG })
        OFSDOC_ASSETS = (Join-Path $src 'tools\ofsdoc')
    }
    return (Invoke-EnvBlock $vars { Invoke-ToolInherit $tool $base })
}

# quarry: gerenciador de pacotes (tools\quarry.ofs).
function Invoke-QuarryCommand([string[]] $QArgs) {
    if ($QArgs.Count -eq 0) { Write-Host 'usage: ofs quarry <subcommand> [...]'; return 2 }
    if ($QArgs[0] -in @('-h', '--help', 'help')) {
        Write-Host 'usage: ofs quarry <subcommand> [...]'
        Write-Host '  add <package>[@version|@channel]  add to ofs.claim, resolve, install and write ofs.lode'
        Write-Host '  remove <package>                  drop from the project and delete orphans'
        Write-Host '  list                              installed packages and versions'
        Write-Host '  search [term]                     search the registry'
        Write-Host '  update [package]                  raise versions within the ofs.claim ranges'
        Write-Host '  install                           install what ofs.claim/ofs.lode ask for (sha256 verified)'
        Write-Host '  publish [--out d] [--origin url] [--deposit registry.json]  build .tar.gz + registry entry'
        Write-Host 'Option: --registry <ofs-libs|url|path>   Env: OFS_QUARRY_REGISTRY, OFS_LIB_HOME'
        Write-Host 'OFS Libs is the default registry; use --registry ofs-core for the previous OFS registry'
        return 0
    }
    $sub = $QArgs[0]
    $rest = @()
    if ($QArgs.Count -gt 1) { $rest = @($QArgs[1..($QArgs.Count - 1)]) }
    $tool = Get-HostTool 'quarry'
    $qcache = if ($env:QUARRY_CACHE) { $env:QUARRY_CACHE } else { Join-Path $env:LOCALAPPDATA 'ofs\quarry' }
    $vars = @{ PWD = (Get-Location).Path; QUARRY_CMD = $sub; QUARRY_ARGS = ($rest -join "`n"); QUARRY_CACHE = $qcache }
    return (Invoke-EnvBlock $vars { Invoke-ToolInherit $tool })
}

# ui: renderiza um layout OLL (oll.ofs) para PPM, como `ofs ui` no Linux.
function Invoke-UiCommand([string[]] $UArgs) {
    $inFile = ''; $out = ''
    for ($k = 0; $k -lt $UArgs.Count; $k++) {
        $a = $UArgs[$k]
        if ($a -in @('-o', '--output')) { $k++; if ($k -lt $UArgs.Count) { $out = $UArgs[$k] } }
        elseif (-not $inFile) { $inFile = $a }
    }
    if (-not $inFile) { Show-Usage; return 2 }
    if (-not (Test-Path -LiteralPath $inFile -PathType Leaf)) { [Console]::Error.WriteLine("ofs ui: arquivo nao encontrado: $inFile"); return 2 }
    if (-not $out) { $out = (Split-Path $inFile -Leaf) -replace '\.[^.]*$', '' ; $out = "${out}_preview.ppm" }
    $absIn = (Resolve-Path -LiteralPath $inFile).ProviderPath.Replace('\', '/')
    $absOut = (Get-AbsPath $out).Replace('\', '/')
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('ofs-ui-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $runner = Join-Path $tmp 'runner.ofs'
        $ll = Join-Path $tmp 'runner.ll'
        $exe = Join-Path $tmp 'runner.exe'
        $template = @'
attach {F:oll.ofs}
vein main() -> void {
    forge root_id = oll.load("__IN__")
    if (root_id < 0) {
        echo("Error: failed to parse OLL layout: __IN__")
        exit(1)
    }
    oll.compute_layout(root_id)
    forge root_n = oll.get_node(root_id)
    forge w = root_n.box_w
    if (w <= 0) { w = 1024 }
    forge h = root_n.box_h
    if (h <= 0) { h = 768 }
    echo("OLL UI: __ARG__ (" + ofs_stone_to_obsidian(w) + "x" + ofs_stone_to_obsidian(h) + ")")
    echo("Total nodes: " + ofs_stone_to_obsidian(oll.node_count()))
    forge cv = canvas.create(w, h)
    oll.render(cv)
    canvas.save_ppm(cv, "__OUT__")
    echo("Rendered layout preview saved to: __ARG_OUT__")
}
'@
        $src = $template.Replace('__IN__', $absIn).Replace('__ARG_OUT__', $out).Replace('__ARG__', $inFile).Replace('__OUT__', $absOut)
        [IO.File]::WriteAllText($runner, $src, $Utf8NoBom)
        $log = ''
        $r = Invoke-OfsccAndroid $Ofscc $runner $ll ''
        if ($r[0] -ne 0 -or -not (Test-Path $ll)) { Write-Host $r[1]; Stop-Ofs 'falha ao compilar o runner de ui' }
        $lk = Invoke-HostLink $ll $exe 'O2'
        if ($lk[0] -ne 0) { Write-Host $lk[1]; Stop-Ofs 'falha ao ligar o runner de ui' }
        return (Invoke-ToolInherit $exe)
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# refract: roda interpretado e troca ao vivo as veins editadas (local).
# `--remote` (adb, app Android) nao existe no Windows.
function Invoke-RefractCommand([string[]] $RArgs) {
    $remote = $false; $rFile = ''
    foreach ($a in $RArgs) {
        if ($a -eq '--remote') { $remote = $true }
        elseif ($a -in @('--quiet', '-q')) { $env:OFS_REFRACT_QUIET = '1' }
        elseif (-not $rFile) { $rFile = $a }
    }
    if ($remote) {
        [Console]::Error.WriteLine("ofs refract --remote: ainda nao existe no Windows (usa adb e o agente do app Android). Use 'ofs refract <arq.ofs>' ou rode no Linux.")
        return 2
    }
    if (-not $rFile) { Show-Usage; return 2 }
    if ([IO.Path]::GetExtension($rFile).ToLowerInvariant() -ne '.ofs') {
        [Console]::Error.WriteLine('ofs refract: use um arquivo .ofs (o programa roda interpretado; .oal: ofs refract --remote)')
        return 2
    }
    if (-not (Test-Path -LiteralPath $rFile -PathType Leaf)) { [Console]::Error.WriteLine("ofs refract: arquivo nao encontrado: $rFile"); return 2 }
    $abs = (Resolve-Path -LiteralPath $rFile).ProviderPath
    return (Invoke-EnvBlock @{ OFS_REFRACT = '1'; OFSCC_INPUT = $abs; OFSCC_MODE = 'run' } { Invoke-ToolInherit $Ofscc })
}

# fossil: grava as entradas externas de uma execucao; `fossil replay` reproduz.
function Invoke-FossilCommand([string[]] $FArgs) {
    $to = ''; $back = ''; $dig = $false; $layer = ''; $out = ''
    $pos = @()
    for ($k = 0; $k -lt $FArgs.Count; $k++) {
        $a = $FArgs[$k]
        if ($a -eq '--to') { $k++; if ($k -lt $FArgs.Count) { $to = $FArgs[$k] } }
        elseif ($a -eq '--back') { $k++; if ($k -lt $FArgs.Count) { $back = $FArgs[$k] } }
        elseif ($a -eq '--layer') { $k++; if ($k -lt $FArgs.Count) { $layer = $FArgs[$k] } }
        elseif ($a -in @('--dig', '-i')) { $dig = $true }
        elseif ($a -in @('-o', '--output')) { $k++; if ($k -lt $FArgs.Count) { $out = $FArgs[$k] } }
        else { $pos += $a }
    }
    if ($pos.Count -eq 0) { Show-Usage; return 2 }
    if ($pos[0] -eq 'replay') {
        if ($pos.Count -lt 2) { [Console]::Error.WriteLine('ofs fossil replay: indique o arquivo .fossil'); return 2 }
        $ff = $pos[1]
        if (-not (Test-Path -LiteralPath $ff -PathType Leaf)) { [Console]::Error.WriteLine("ofs fossil replay: '$ff' nao existe"); return 2 }
        $vars = @{
            OFSCC_INPUT = $null; OFSCC_MODE = 'run'; OFS_FOSSIL = 'replay'
            OFS_FOSSIL_FILE = (Resolve-Path -LiteralPath $ff).ProviderPath
            OFS_FOSSIL_TO = $to; OFS_FOSSIL_BACK = $back
            OFS_FOSSIL_DIG = $(if ($dig) { '1' } else { '0' })
            OFS_FOSSIL_LAYER = $layer
        }
        return (Invoke-EnvBlock $vars { Invoke-ToolInherit $Ofscc })
    }
    $src0 = $pos[0]
    if ([IO.Path]::GetExtension($src0).ToLowerInvariant() -ne '.ofs') {
        [Console]::Error.WriteLine('ofs fossil: use um arquivo .ofs (ou: ofs fossil replay arq.fossil)')
        return 2
    }
    if (-not (Test-Path -LiteralPath $src0 -PathType Leaf)) { [Console]::Error.WriteLine("ofs fossil: '$src0' nao existe"); return 2 }
    $abs = (Resolve-Path -LiteralPath $src0).ProviderPath
    if (-not $out) { $out = [IO.Path]::GetFileNameWithoutExtension($src0) + '.fossil' }
    return (Invoke-EnvBlock @{ OFS_FOSSIL = 'record'; OFS_FOSSIL_FILE = $out; OFSCC_INPUT = $abs; OFSCC_MODE = 'run' } { Invoke-ToolInherit $Ofscc })
}

# Limpe somente trabalhos identificados do launcher cujo processo ja saiu.
function Remove-StaleOfsJobs {
    Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Directory -Filter 'ofs-job-*' -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Name -match '^ofs-job-([1-9][0-9]{0,8})-[a-f0-9]{32}$' -and
            -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
            (Test-Path -LiteralPath (Join-Path $_.FullName '.ofs-job') -PathType Leaf) -and
            -not (Get-Process -Id ([int]$Matches[1]) -ErrorAction SilentlyContinue)) {
            Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function New-OfsJob {
    Remove-StaleOfsJobs
    $dir = Join-Path ([IO.Path]::GetTempPath()) ("ofs-job-$PID-" + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($dir)
    [IO.File]::WriteAllText((Join-Path $dir '.ofs-job'), '')
    if (-not $env:OFS_QUARTZ_CACHE) { $env:OFS_QUARTZ_CACHE = Join-Path $dir 'quartz' }
    if (-not $env:OFS_MAGMA_CACHE) { $env:OFS_MAGMA_CACHE = Join-Path $dir 'magma' }
    return $dir
}

function Remove-OfsJob([string] $JobDir) {
    foreach ($key in @('OFS_QUARTZ_CACHE', 'OFS_MAGMA_CACHE')) {
        $value = [Environment]::GetEnvironmentVariable($key)
        if ($value -and (Split-Path -Parent $value) -eq $JobDir) {
            [Environment]::SetEnvironmentVariable($key, $null)
        }
    }
    Remove-Item -LiteralPath $JobDir -Recurse -Force -ErrorAction SilentlyContinue
}

function Invoke-CleanCommand {
    Remove-StaleOfsJobs
    Write-Host 'Clean complete.'
    return 0
}

# language: idioma da CLI, guardado em %APPDATA%\ofs\lang (como ~/.config/ofs/lang no Linux).
function Invoke-LanguageCommand([string[]] $LArgs) {
    $cfgDir = Join-Path $env:APPDATA 'ofs'
    $cfgFile = Join-Path $cfgDir 'lang'
    $current = $env:OFS_LANG
    if (-not $current -and (Test-Path $cfgFile)) { $current = (Get-Content $cfgFile -TotalCount 1).Trim() }
    if (-not $current) { $current = 'en' }
    $want = if ($LArgs.Count -gt 0) { $LArgs[0] } else { '' }
    if (-not $want) {
        Write-Host "ofs language: $current"
        Write-Host 'available: en pt es'
        Write-Host 'usage: ofs language <en|pt|es>'
        return 0
    }
    if ($want -notin @('en', 'pt', 'es')) { [Console]::Error.WriteLine("ofs language: idioma invalido '$want' (use en, pt ou es)"); return 2 }
    New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
    [IO.File]::WriteAllText($cfgFile, "$want`n", $Utf8NoBom)
    Write-Host "ofs language: $want"
    return 0
}

# Nivel de otimizacao do clang na ligacao, igual ao launcher Linux: OFS_OPT=0|1|2|3|s
# (padrao 2; `--debug` = 0, sem flag -O). Devolve o nome da flag sem o '-' ('' com 0).
function Get-OfsOptFlag {
    $o = $env:OFS_OPT
    if (-not $o) { $o = '2' }
    if ($o -ceq '0') { return '' }
    if ($o -ceq '1') { return 'O1' }
    if ($o -ceq '2') { return 'O2' }
    if ($o -ceq '3') { return 'O3' }
    if ($o -ceq 's') { return 'Os' }
    Stop-Ofs "OFS_OPT deve ser 0, 1, 2, 3 ou s (0 = sem otimizar o IR; padrao 2)"
}

# ofs lsp: servidor de linguagem por stdio (o mesmo lsp/server.js do Linux). O compilador
# que ele usa e o ofscc.exe do pacote (sem bash no Windows). O processo herda o stdin/stdout.
function Invoke-LspCommand([string[]] $LArgs) {
    $srv = $null
    $candidatos = @($env:OFS_LSP_SERVER, (Join-Path $PSScriptRoot 'lsp\server.js'), (Join-Path $PSScriptRoot '..\..\vscode-extension\src\lsp\server.js'))
    foreach ($c in $candidatos) {
        if ($c -and (Test-Path $c)) { $srv = $c; break }
    }
    if (-not $srv) { [Console]::Error.WriteLine('ofs lsp: servidor LSP (lsp/server.js) nao encontrado'); return 1 }
    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) { [Console]::Error.WriteLine('ofs lsp: node nao encontrado (o servidor LSP roda em Node.js 18 ou mais novo)'); return 1 }
    if (-not $env:OFS_LSP_COMPILER) { $env:OFS_LSP_COMPILER = $Ofscc }
    $argLine = '"' + $srv + '"'
    foreach ($a in $LArgs) { $argLine += ' ' + $a }
    $p = Start-Process -FilePath $node.Source -ArgumentList $argLine -NoNewWindow -Wait -PassThru
    return $p.ExitCode
}

# ofs translate <arquivo.c> [-o saida.ofs]: C para OFS, como o launcher Linux. O resultado
# passa pelo `ofs fmt`; sem -o, sai no stdout.
function Invoke-CTranslate([string] $InputFile, [string] $Output) {
    if ([IO.Path]::GetExtension($InputFile).ToLowerInvariant() -ne '.c') {
        [Console]::Error.WriteLine('ofs translate: a entrada deve ser um arquivo .c')
        return 2
    }
    $tmp = $Output
    if (-not $tmp) { $tmp = Join-Path ([IO.Path]::GetTempPath()) ('ofs-translate-' + [guid]::NewGuid().ToString('N') + '.ofs') }
    $code = Invoke-EnvBlock @{ OFS_SEMI = 'off'; OFSCC_MODE = 'translate'; OFSCC_INPUT = (Get-AbsPath $InputFile); OFSCC_OUTPUT = (Get-AbsPath $tmp) } { Invoke-ToolInherit $Ofscc }
    if ($code -ne 0) { return $code }
    Invoke-FmtCommand @($tmp) | Out-Null
    if (-not $Output) {
        [Console]::Out.Write([IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8))
        Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue
    }
    return 0
}

$argsList = @()
foreach ($arg in $ArgsFromUser) {
    if ($null -ne $arg) { $argsList += $arg.ToString() }
}

$cmd = if ($argsList.Count -gt 0) { $argsList[0] } else { "help" }
$langFile = Join-Path $env:APPDATA 'ofs\lang'
if (-not $env:OFS_LANG -and (Test-Path $langFile)) { $env:OFS_LANG = (Get-Content $langFile -TotalCount 1).Trim() }
if ($cmd -in @("version", "--version", "-v")) {
    Show-Version
    exit 0
}
if ($cmd -in @("help", "--help", "-h")) {
    Show-Usage
    exit 0
}
if ($cmd -eq "update") {
    Invoke-Update
    exit 0
}

$toolRest = @()
if ($argsList.Count -gt 1) { $toolRest = @($argsList[1..($argsList.Count - 1)]) }
if ($cmd -eq "language") { exit (Invoke-LanguageCommand $toolRest) }

if (-not (Test-Path $Ofscc)) {
    throw "ofs: self-hosted compiler not found: $Ofscc"
}

if ($cmd -in @("fmt", "polish")) { exit (Invoke-FmtCommand $toolRest) }
if ($cmd -eq "doc") { exit (Invoke-DocCommand $toolRest) }
if ($cmd -eq "quarry") { exit (Invoke-QuarryCommand $toolRest) }
if ($cmd -eq "test") { exit (Invoke-TestCommand $toolRest) }
if ($cmd -eq "twin") { exit (Invoke-TwinCommand $toolRest) }
if ($cmd -eq "ui") { exit (Invoke-UiCommand $toolRest) }
if ($cmd -eq "refract") {
    $jobDir = New-OfsJob
    try { exit (Invoke-RefractCommand $toolRest) }
    finally { Remove-OfsJob $jobDir }
}
if ($cmd -eq "fossil") { exit (Invoke-FossilCommand $toolRest) }
if ($cmd -eq "clean") { exit (Invoke-CleanCommand) }
if ($cmd -eq "lsp") { exit (Invoke-LspCommand $toolRest) }

# OFS_OPT valido como no launcher Linux (sensivel a maiuscula)
if ($env:OFS_OPT -and ($env:OFS_OPT -cnotin @('0', '1', '2', '3', 's'))) {
    [Console]::Error.WriteLine('ofs: OFS_OPT deve ser 0, 1, 2, 3 ou s (0 = sem otimizar o IR; padrao 2)')
    exit 2
}
# OFS_ALIGN: 0 a 12 (expoente de 2), como no launcher Linux
if ($env:OFS_ALIGN -and ($env:OFS_ALIGN -cnotmatch '^(0|[1-9]|1[0-2])$')) {
    [Console]::Error.WriteLine('ofs: OFS_ALIGN deve ser 0 a 12 (expoente de 2; padrao 6)')
    exit 2
}

$rest = if ($argsList.Count -gt 1) { $argsList[1..($argsList.Count - 1)] } else { @() }
$mode = $cmd
$inputFile = ""
$output = ""
$translateTo = ""
$targetOs = "native"
$targetExplicit = $false
$androidManifest = ""
$androidInstall = $false
$androidSerial = ""

if ($mode -notin @("check", "tokens", "ast", "symbols", "ir", "asm", "build", "run", "assay", "odl", "oes", "translate")) {
    $inputFile = $mode
    $extension = [IO.Path]::GetExtension($inputFile).ToLowerInvariant()
    if ($extension -eq ".odl") { $mode = "odl" }
    elseif ($extension -eq ".oes") { $mode = "oes" }
    else { $mode = "run" }
}

$runNative = $false
$progArgs = @()

for ($i = 0; $i -lt $rest.Count; $i++) {
    if ($rest[$i] -in @("-o", "--output")) {
        $i++
        if ($i -lt $rest.Count) { $output = $rest[$i] }
    } elseif ($rest[$i] -eq "--to") {
        $i++
        if ($i -lt $rest.Count) { $translateTo = $rest[$i] }
    } elseif ($rest[$i] -in @("--target", "-t")) {
        $i++
        if ($i -lt $rest.Count) { $targetOs = $rest[$i]; $targetExplicit = $true }
    } elseif ($rest[$i] -like "--target=*") {
        $targetOs = $rest[$i].Substring(9)
        $targetExplicit = $true
    } elseif ($rest[$i] -eq "--manifest") {
        $i++
        if ($i -lt $rest.Count) { $androidManifest = $rest[$i] }
    } elseif ($rest[$i] -eq "--install") {
        $androidInstall = $true
    } elseif ($rest[$i] -eq "--serial") {
        $i++
        if ($i -lt $rest.Count) { $androidSerial = $rest[$i] }
    } elseif ($rest[$i] -eq "--native") {
        $runNative = $true
    } elseif ($rest[$i] -eq "--debug") {
        # sem otimizar (OFS_OPT=0), como o launcher Linux
        $env:OFS_OPT = "0"
    } elseif ($rest[$i] -eq "--release") {
        # contratos (bearing/settle/grain): sem checagem em execucao
        $env:OFS_CONTRACTS = "0"
    } elseif (-not $inputFile) {
        $inputFile = $rest[$i]
    } else {
        $progArgs += $rest[$i]
    }
}

if (-not $inputFile) {
    Show-Usage
    exit 2
}

if ($mode -eq "build" -and $targetOs -eq "android") {
    $jobDir = New-OfsJob
    try {
        Invoke-AndroidBuild -InputFile $inputFile -Output $output -Manifest $androidManifest -Install $androidInstall -Serial $androidSerial
    } finally { Remove-OfsJob $jobDir }
    exit 0
}

$inputExt = [IO.Path]::GetExtension($inputFile).ToLowerInvariant()
if ($inputExt -eq ".oll" -and $mode -in @("build", "run")) {
    Stop-Ofs "Para .oll no Windows use 'ofs ui'."
}
if ($inputExt -eq ".oal") {
    $inputFile = (Resolve-Path -LiteralPath $inputFile -ErrorAction Stop).Path.Replace('\', '/')
    if ($mode -eq "run") { $runNative = $true }
}

$name = [IO.Path]::GetFileNameWithoutExtension($inputFile)
$work = Join-Path ([IO.Path]::GetTempPath()) "ofs-$name-$PID"
$ll = "$work.ll"

# ofs translate <arq.c>: C para OFS (sem --to); com --to odl|oes, importa HTML/CSS (abaixo)
if ($mode -eq "translate" -and -not $translateTo) {
    exit (Invoke-CTranslate $inputFile $output)
}

if ($mode -in @("odl", "oes", "translate")) {
    $toolName = if ($mode -eq "translate") {
        if ($translateTo -eq "odl") { "odlc" }
        elseif ($translateTo -eq "oes") { "oesc" }
        else { throw "ofs translate: --to must be odl or oes" }
    } elseif ($mode -eq "odl") { "odlc" } else { "oesc" }
    $tool = Join-Path $PSScriptRoot "tools\$toolName.ofs"
    if (-not (Test-Path $tool)) { throw "ofs: web language tool not found: $tool" }
    $toolLl = "$work-tool.ll"
    $toolExe = "$work-tool.exe"
    Invoke-OfsccEnv -InputPath $tool -Mode "ir" -IrOutput $toolLl
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $lk = Invoke-HostLink $toolLl $toolExe 'O3'
    if ($lk[0] -ne 0) { [Console]::Error.Write($lk[1]); exit $lk[0] }
    if (-not $output) {
        if ($mode -eq "odl") { $output = "$name.html" }
        elseif ($mode -eq "oes") { $output = "$name.css" }
        else { $output = "$name.$translateTo" }
    }
    if ($toolName -eq "odlc") {
        $env:ODLC_INPUT = (Resolve-Path $inputFile).Path
        $env:ODLC_OUTPUT = [IO.Path]::GetFullPath($output)
        $env:ODLC_DIRECTION = if ($mode -eq "translate") { "from-html" } else { "" }
    } else {
        $env:OESC_INPUT = (Resolve-Path $inputFile).Path
        $env:OESC_OUTPUT = [IO.Path]::GetFullPath($output)
        $env:OESC_DIRECTION = if ($mode -eq "translate") { "from-css" } else { "" }
    }
    & $toolExe
    $exitCode = $LASTEXITCODE
    Remove-Item $toolLl, $toolExe -ErrorAction SilentlyContinue
    exit $exitCode
}

if ($mode -in @("check", "tokens", "ast", "symbols")) {
    # symbols: JSON das definicoes e referencias (base do LSP), como no launcher Linux
    Invoke-OfsccEnv -InputPath $inputFile -Mode $mode
    exit $LASTEXITCODE
}

if ($mode -eq "ir") {
    if (-not $output) { $output = "$name.ll" }
    Invoke-OfsccEnv -InputPath $inputFile -Mode "ir" -IrOutput $output
    exit $LASTEXITCODE
}

if ($mode -eq "asm") {
    if (-not $inputFile) { Stop-Ofs "uso: ofs asm <arquivo.ofs> [--target <triple>] [-o <saida.s>]" }
    if ($inputExt -ne ".ofs") { Stop-Ofs "ofs asm: a entrada deve ser um arquivo .ofs: $inputFile" }
    if (-not (Test-Path -LiteralPath $inputFile -PathType Leaf)) { Stop-Ofs "ofs asm: arquivo nao encontrado: $inputFile" }
    if (-not $output) { $output = "$name.s" }
    if (-not $output.EndsWith(".s")) { $output = "$output.s" }
    $previousTarget = $env:OFSCC_TARGET
    if ($targetExplicit) { $env:OFSCC_TARGET = $targetOs }
    try {
        Invoke-OfsccEnv -InputPath $inputFile -Mode "ir" -IrOutput $ll
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        if (-not (Confirm-Clang)) { Stop-Ofs "o clang (LLVM) nao foi encontrado no PATH: instale com winget install LLVM.LLVM" }
        $clangArgs = @("-Wno-override-module") + @($LlvmIrFlags) + @("-S", $ll, "-o", $output)
        if ($targetExplicit) { $clangArgs = @("-Wno-override-module", "--target=$targetOs") + @($LlvmIrFlags) + @("-S", $ll, "-o", $output) }
        & clang @clangArgs
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Remove-Item $ll -ErrorAction SilentlyContinue
        if ($null -eq $previousTarget) { Remove-Item Env:OFSCC_TARGET -ErrorAction SilentlyContinue }
        else { $env:OFSCC_TARGET = $previousTarget }
    }
    Write-Output "ASM: $output"
    exit $LASTEXITCODE
}

if ($mode -eq "assay") {
    # casos de borda das veins com contrato (A5.1), interpretado
    Invoke-OfsccEnv -InputPath $inputFile -Mode "assay"
    exit $LASTEXITCODE
}

# programa com interface (attach {F:app.oal}): o interpretador nao abre janelas,
# entao o run compila e abre (como --native)
if ($mode -eq "run" -and -not $runNative -and $inputExt -eq ".ofs" -and (Test-Path $inputFile)) {
    if (Select-String -Path $inputFile -Pattern '^\s*[#$]?attach\s*\{F:[^}]*\.oal\s*\}' -Quiet) { $runNative = $true }
}

if ($mode -in @("build", "run")) {
    $jobDir = New-OfsJob
    try {
        if ($mode -eq "run" -and -not $runNative) {
            Invoke-OfsccEnv -InputPath $inputFile -Mode "run"
            exit $LASTEXITCODE
        }
        $ll = Join-Path $jobDir "app.ll"
        if ($mode -eq "run") { $output = Join-Path $jobDir "app.exe" }
        elseif (-not $output) { $output = $name }
        Invoke-OfsccEnv -InputPath $inputFile -Mode "ir" -IrOutput $ll
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        $lk = Invoke-HostLink $ll $output (Get-OfsOptFlag)
        if ($lk[0] -ne 0) { [Console]::Error.Write($lk[1]); exit $lk[0] }
        if ($mode -eq "run") {
            & $output @progArgs
            exit $LASTEXITCODE
        }
        Write-Output "Built: $output"
        exit 0
    } finally { Remove-OfsJob $jobDir }
}

throw "ofs: unknown command '$cmd'"
