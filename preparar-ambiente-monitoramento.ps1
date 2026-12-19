#Requires -Version 5.1
<#
  Monitoramento de Rede - preparacao e validacao do ambiente de desenvolvimento.
  Execute no PowerShell NORMAL do usuario do Windows. O WinGet pode solicitar UAC.
  -CheckOnly: somente inventario; -SkipSmokeTests: instala, mas nao atesta prontidao.
  Nao registra servicos, nao altera firewall/DNS/ExecutionPolicy e nao cria codigo de producao.
#>
[CmdletBinding()]
param([switch]$CheckOnly, [switch]$SkipSmokeTests)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$sdkMinimum = [version]'10.0.405'
$nodeMinimum = [version]'24.24.0'
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('monitoramento-rede-validacao-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$report = [ordered]@{ timestampUtc = [DateTime]::UtcNow.ToString('o'); workDirectory = $work; state = 'IN_PROGRESS'; inventory = [ordered]@{}; checks = [ordered]@{}; errors = @() }
$transcript = Join-Path $work 'instalacao.log.txt'
$transcriptStarted = $false
$failed = $false

function Write-Step([string]$Message) { Write-Host "`n=== $Message ===" -ForegroundColor Cyan }
function Invoke-Checked([string]$Exe, [string[]]$Arguments) {
    & $Exe @Arguments | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "$Exe retornou codigo $LASTEXITCODE ao executar: $($Arguments -join ' ')" }
}
function Write-Utf8([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}
function Refresh-SessionPath {
    # Atualiza somente o processo atual; nao modifica o PATH persistente.
    $entries = @([Environment]::GetEnvironmentVariable('Path','Machine'), [Environment]::GetEnvironmentVariable('Path','User'), $env:Path) -join ';'
    $env:Path = (($entries -split ';' | Where-Object { $_ } | Select-Object -Unique) -join ';')
}
function Find-LocalTool([string]$Name, [string[]]$Candidates = @()) {
    foreach ($p in $Candidates) { if ($p -and (Test-Path -LiteralPath $p -PathType Leaf -ErrorAction SilentlyContinue)) { return $p } }
    foreach ($cmd in @(Get-Command $Name -All -ErrorAction SilentlyContinue)) {
        if ($cmd.CommandType -eq 'Application' -and $cmd.Source -notmatch 'OpenAI\.CodexPrimaryRuntime') { return $cmd.Source }
    }
    return $null
}
function Get-Tools {
    $pf = $env:ProgramFiles
    [ordered]@{
        dotnet = Find-LocalTool 'dotnet.exe' @((Join-Path $pf 'dotnet\dotnet.exe'), (Join-Path $env:USERPROFILE '.dotnet\dotnet.exe'))
        git = Find-LocalTool 'git.exe' @((Join-Path $pf 'Git\cmd\git.exe'))
        node = Find-LocalTool 'node.exe' @((Join-Path $pf 'nodejs\node.exe'))
        npm = Find-LocalTool 'npm.cmd' @((Join-Path $pf 'nodejs\npm.cmd'))
        winget = Find-LocalTool 'winget.exe'
    }
}
function Get-Sdk([string]$Dotnet) {
    if (-not $Dotnet) { return $null }
    $lines = @(& $Dotnet --list-sdks)
    if ($LASTEXITCODE -ne 0) { return $null }
    $versions = @($lines | ForEach-Object { if ($_ -match '^(10\.0\.\d+)\s+\[') { [version]$Matches[1] } } | Sort-Object -Descending)
    if ($versions.Count -gt 0) { return $versions[0] }; return $null
}
function Get-Node([string]$Exe) {
    if (-not $Exe) { return $null }
    # Windows PowerShell 5.1 pode interromper o processo nativo se Select-Object
    # -First for usado no pipeline; capture toda a saida e o exit code primeiro.
    $output = @(& $Exe --version)
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0 -or $output.Count -eq 0) { return $null }
    $v = [string]$output[0]
    $v = $v.Trim()
    if ($v -match '^v(\d+\.\d+\.\d+)$') { return [version]$Matches[1] }; return $null
}
function Get-WebView2 {
    $guid = '{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
    $keys = @("HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\$guid", "HKLM:\SOFTWARE\Microsoft\EdgeUpdate\Clients\$guid", "HKCU:\Software\Microsoft\EdgeUpdate\Clients\$guid")
    foreach ($key in $keys) {
        $item = Get-ItemProperty -LiteralPath $key -Name pv -ErrorAction SilentlyContinue
        if ($item -and $item.pv -match '^\d+\.\d+\.\d+\.\d+$' -and [version]$item.pv -gt [version]'0.0.0.0') { return [string]$item.pv }
    }
    # Fallback: confirma o executavel do runtime, nao somente uma pasta existente.
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, $env:LOCALAPPDATA)) {
        if (-not $base) { continue }
        $root = Join-Path $base 'Microsoft\EdgeWebView\Application'
        foreach ($dir in @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
            if ($dir.Name -match '^\d+\.\d+\.\d+\.\d+$' -and (Test-Path -LiteralPath (Join-Path $dir.FullName 'msedgewebview2.exe') -PathType Leaf)) { return $dir.Name }
        }
    }
    return $null
}
function Install-Winget([string]$Id, [string]$Version = '') {
    if (-not $script:tools.winget) { throw 'WinGet nao esta acessivel neste usuario. Use o PowerShell normal do Windows e valide winget --version.' }
    $wingetArgs = @('--id',$Id,'--exact','--source','winget')
    if ($Version) { $wingetArgs += @('--version',$Version) }
    # Exibir metadados antes de executar. Nao aceitar licencas de forma automatica.
    Invoke-Checked $script:tools.winget (@('show') + $wingetArgs)
    Invoke-Checked $script:tools.winget (@('install') + $wingetArgs)
    Refresh-SessionPath
    $script:tools = Get-Tools
}
function Test-Manifest([string]$Id, [string]$Version) {
    if (-not $script:tools.winget) { return $false }
    & $script:tools.winget show --id $Id --exact --source winget --version $Version | Out-Host
    return ($LASTEXITCODE -eq 0)
}
function Assert-Payload([string]$File, [string]$Algorithm, [string]$Expected) {
    if ((Get-FileHash -LiteralPath $File -Algorithm $Algorithm).Hash -ne $Expected.ToUpperInvariant()) { throw 'Hash do instalador diverge da referencia oficial.' }
    $signature = Get-AuthenticodeSignature -LiteralPath $File
    if ($signature.Status -ne 'Valid') { throw "Assinatura digital nao valida: $($signature.Status)" }
    Write-Host "Assinatura validada: $($signature.SignerCertificate.Subject)"
}
function Install-DotnetOfficial {
    $manifestUrl = 'https://builds.dotnet.microsoft.com/dotnet/release-metadata/10.0/releases.json'
    $meta = Invoke-RestMethod -Uri $manifestUrl
    $sdk = @($meta.releases | ForEach-Object { $_.sdks; $_.sdk } | Where-Object version -eq $sdkMinimum.ToString() | Select-Object -First 1)
    if ($sdk.Count -ne 1) { throw 'SDK exato nao encontrado no manifesto oficial. Consulte https://dotnet.microsoft.com/download/dotnet/10.0' }
    $file = @($sdk[0].files | Where-Object { $_.rid -eq 'win-x64' -and $_.name -match '\.exe$' } | Select-Object -First 1)
    if ($file.Count -ne 1 -or $file[0].hash -notmatch '^[0-9a-fA-F]{128}$') { throw 'Manifesto do instalador x64 incompleto.' }
    $uri = [uri]$file[0].url
    if ($uri.Scheme -ne 'https' -or $uri.Host -notin @('builds.dotnet.microsoft.com','download.visualstudio.microsoft.com','download.microsoft.com','dotnetcli.blob.core.windows.net')) { throw 'Origem do instalador nao aprovada.' }
    $dest = Join-Path $work ('dotnet-sdk-' + $sdkMinimum + '-win-x64.exe')
    Invoke-WebRequest -UseBasicParsing -Uri $uri -OutFile $dest
    Assert-Payload $dest 'SHA512' $file[0].hash
    $proc = Start-Process -FilePath $dest -ArgumentList '/install','/passive','/norestart' -Wait -PassThru
    if ($proc.ExitCode -eq 3010) { throw 'Instalador solicita reinicializacao. Reinicie manualmente e execute o script novamente.' }
    if ($proc.ExitCode -ne 0) { throw "Falha no instalador .NET: $($proc.ExitCode)" }
    Refresh-SessionPath
    $script:tools = Get-Tools
}
function Install-NodeOfficial {
    $v = 'v' + $nodeMinimum.ToString()
    $name = "node-$v-x64.msi"
    $base = "https://nodejs.org/dist/$v"
    $sums = (Invoke-WebRequest -UseBasicParsing -Uri "$base/SHASUMS256.txt").Content
    $match = [regex]::Match($sums, '(?m)^([0-9a-fA-F]{64})\s+\*?' + [regex]::Escape($name) + '\s*$')
    if (-not $match.Success) { throw 'SHA256 do instalador Node nao encontrado na origem oficial.' }
    $dest = Join-Path $work $name
    Invoke-WebRequest -UseBasicParsing -Uri "$base/$name" -OutFile $dest
    Assert-Payload $dest 'SHA256' $match.Groups[1].Value
    $proc = Start-Process -FilePath 'msiexec.exe' -ArgumentList ('/i "' + $dest + '" /passive /norestart') -Wait -PassThru
    if ($proc.ExitCode -eq 3010) { throw 'Instalador Node solicita reinicializacao. Reinicie manualmente e execute novamente.' }
    if ($proc.ExitCode -ne 0) { throw "Falha na instalacao Node: $($proc.ExitCode)" }
    Refresh-SessionPath
    $script:tools = Get-Tools
}
function Get-NuGetStable([string]$Package, [string]$Major = '') {
    $index = Invoke-RestMethod -Uri ('https://api.nuget.org/v3-flatcontainer/' + $Package.ToLowerInvariant() + '/index.json')
    $v = @($index.versions | Where-Object { $_ -match '^\d+\.\d+\.\d+(\.\d+)?$' -and (-not $Major -or $_.StartsWith($Major + '.')) } | Sort-Object { [version]$_ } -Descending | Select-Object -First 1)
    if ($v.Count -ne 1) { throw "Versao estavel nao encontrada para $Package" }; return [string]$v[0]
}
function New-SmokeProject([string]$Name, [string]$Csproj, [string]$Code) {
    $dir = Join-Path $work $Name
    New-Item -ItemType Directory -Path $dir | Out-Null
    $project = Join-Path $dir "$Name.csproj"
    Write-Utf8 $project $Csproj
    Write-Utf8 (Join-Path $dir 'Program.cs') $Code
    Invoke-Checked $script:tools.dotnet @('restore',$project,'--source','https://api.nuget.org/v3/index.json')
    Invoke-Checked $script:tools.dotnet @('build',$project,'-c','Release','--no-restore')
    return $project
}
function Get-NpmStable([string]$Package) {
    $output = & $script:tools.npm view "$Package@latest" version --json --registry=https://registry.npmjs.org
    if ($LASTEXITCODE -ne 0) { throw "Falha consultando $Package no npm oficial." }
    $v = ($output -join "`n") | ConvertFrom-Json
    if ($v -isnot [string] -or $v -notmatch '^\d+\.\d+\.\d+$') { throw "Versao estavel nao confirmada de $Package" }; return $v
}

try {
    Start-Transcript -Path $transcript | Out-Null; $transcriptStarted = $true
    Write-Step 'Inventario inicial (somente leitura)'
    $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
    $free = [math]::Round((Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':'))).Free / 1GB, 2)
    $os = [Environment]::OSVersion.Version.ToString()
    $script:tools = Get-Tools
    $sdk = Get-Sdk $tools.dotnet; $node = Get-Node $tools.node; $webview = Get-WebView2
    $report.inventory['initial'] = [ordered]@{ os = $os; arch = $arch; freeGB = $free; tools = $tools; dotnetSdk10 = [string]$sdk; nodeVersion = [string]$node; webView2 = $webview }
    $report.inventory.initial | ConvertTo-Json -Depth 5 | Write-Host
    if ($CheckOnly) { $report.state = 'INVENTORY_ONLY'; return }
    if ([Environment]::UserName -eq 'CodexSandboxOffline') { throw 'Execute o instalador no seu PowerShell normal, nao na conta isolada do Codex.' }
    if ($arch -ne 'AMD64') { throw "Este instalador foi preparado para x64; arquitetura detectada: $arch." }
    if ([Environment]::OSVersion.Version.Build -lt 22000) { throw 'Windows 11 compativel esperado; conferir suporte da edicao antes da instalacao.' }
    if ($free -lt 10) { throw "Espaco livre insuficiente para o planejamento ($free GB; recomendado pelo menos 10 GB)." }

    Write-Step '.NET 10 LTS SDK'
    if (-not $sdk -or $sdk -lt $sdkMinimum) {
        if (Test-Manifest 'Microsoft.DotNet.SDK.10' $sdkMinimum.ToString()) { Install-Winget 'Microsoft.DotNet.SDK.10' $sdkMinimum.ToString() } else { Install-DotnetOfficial }
    }
    $sdk = Get-Sdk $tools.dotnet
    if (-not $sdk -or $sdk -lt $sdkMinimum) { throw 'SDK .NET 10 esperado nao foi localizado. Abra um terminal novo e repita.' }
    $report.checks['dotnetSdk'] = $sdk.ToString()
    Write-Step 'Git for Windows'
    if (-not $tools.git) { Install-Winget 'Git.Git' }
    if (-not $tools.git) { throw 'Git nao localizado apos instalacao.' }
    $gitOutput = @(& $tools.git --version)
    $gitExit = $LASTEXITCODE
    if ($gitExit -ne 0 -or $gitOutput.Count -eq 0 -or [string]$gitOutput[0] -notmatch '^git version ') { throw "Git nao funciona (codigo $gitExit)." }
    $report.checks['git'] = [string]$gitOutput[0]

    Write-Step 'Node.js 24 LTS e npm'
    if ($node -and $node.Major -ne 24) { throw "Node $node ja esta instalado. Nao substituiremos outra linha sem decisao explicita." }
    if (-not $node -or $node -lt $nodeMinimum -or -not $tools.npm) {
        $id = $null
        foreach ($candidate in @('OpenJS.NodeJS.24','OpenJS.NodeJS.LTS')) { if (Test-Manifest $candidate $nodeMinimum.ToString()) { $id = $candidate; break } }
        if ($id) { Install-Winget $id $nodeMinimum.ToString() } else { Install-NodeOfficial }
    }
    $node = Get-Node $tools.node
    if (-not $node -or $node.Major -ne 24 -or $node -lt $nodeMinimum -or -not $tools.npm) { throw 'Node 24/npm nao confirmados.' }
    $nodeArch = & $tools.node -p 'process.arch'
    if ($LASTEXITCODE -ne 0 -or $nodeArch -ne 'x64') { throw 'Node nao corresponde a arquitetura x64.' }
    $npmOutput = @(& $tools.npm --version)
    $npmExit = $LASTEXITCODE
    if ($npmExit -ne 0 -or $npmOutput.Count -eq 0 -or [string]$npmOutput[0] -notmatch '^\d+\.\d+\.\d+') { throw "npm nao funciona (codigo $npmExit)." }
    $report.checks['node'] = $node.ToString(); $report.checks['npm'] = [string]$npmOutput[0]

    Write-Step 'WebView2 Runtime'
    if (-not $webview) { Install-Winget 'Microsoft.EdgeWebView2Runtime' }
    $webview = Get-WebView2
    if (-not $webview) { throw 'WebView2 nao localizado; consulte o instalador Evergreen oficial da Microsoft.' }
    $report.checks['webView2'] = $webview
    $report.inventory['final'] = [ordered]@{ tools = $tools; sdk = $sdk.ToString(); node = $node.ToString(); webView2 = $webview }
    if ($SkipSmokeTests) { $report.state = 'TOOLS_INSTALLED_NOT_FULLY_VALIDATED'; return }

    Write-Step 'Fixar SDK no diretorio isolado e validar templates/runtimes'
    Push-Location $work
    try {
        Write-Utf8 (Join-Path $work 'global.json') ((@{ sdk = @{version=$sdk.ToString(); rollForward='disable'; allowPrerelease=$false} } | ConvertTo-Json -Depth 5))
        Invoke-Checked $tools.dotnet @('--info')
        Invoke-Checked $tools.dotnet @('--list-runtimes')
        Invoke-Checked $tools.dotnet @('new','list','worker')
        Invoke-Checked $tools.dotnet @('new','list','wpf')
        $report.checks['dotnetCli'] = 'PASS'

        Write-Step 'Smoke test C# e SQLite'
        $sqlite = Get-NuGetStable 'Microsoft.Data.Sqlite' '10'
        $consoleProject = New-SmokeProject 'SqliteSmoke' @"
<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net10.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Data.Sqlite" Version="$sqlite" /></ItemGroup></Project>
"@ @'
using System;
using Microsoft.Data.Sqlite;
using var connection = new SqliteConnection("Data Source=:memory:");
connection.Open();
using var command = connection.CreateCommand();
command.CommandText = "CREATE TABLE sample(value INTEGER); INSERT INTO sample VALUES(42);";
command.ExecuteNonQuery();
command.CommandText = "SELECT value FROM sample;";
if (Convert.ToInt64(command.ExecuteScalar()) != 42) throw new Exception("SQLite smoke failed");
Console.WriteLine("C# + SQLite smoke PASS");
'@
        Invoke-Checked $tools.dotnet @('run','--project',$consoleProject,'-c','Release','--no-build')
        $report.checks['csharpSqlite'] = "PASS (Microsoft.Data.Sqlite $sqlite)"

        Write-Step 'Smoke test Worker (sem registrar servico)'
        $worker = Join-Path $work 'WorkerSmoke'
        Invoke-Checked $tools.dotnet @('new','worker','--name','WorkerSmoke','--output',$worker,'--framework','net10.0','--no-restore')
        $workerProject = Join-Path $worker 'WorkerSmoke.csproj'
        Invoke-Checked $tools.dotnet @('restore',$workerProject,'--source','https://api.nuget.org/v3/index.json')
        Invoke-Checked $tools.dotnet @('build',$workerProject,'-c','Release','--no-restore')
        $servicePackage = Get-NuGetStable 'Microsoft.Extensions.Hosting.WindowsServices' '10'
        $serviceSmoke = New-SmokeProject 'ServiceIntegrationSmoke' @"
<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net10.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Extensions.Hosting.WindowsServices" Version="$servicePackage" /></ItemGroup></Project>
"@ @'
using System;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.DependencyInjection;
var builder = Host.CreateApplicationBuilder(args);
builder.Services.AddWindowsService();
using var host = builder.Build();
Console.WriteLine("WindowsServices integration smoke PASS (service not registered)");
'@
        Invoke-Checked $tools.dotnet @('run','--project',$serviceSmoke,'-c','Release','--no-build')
        $report.checks['workerBuild'] = "PASS (Microsoft.Extensions.Hosting.WindowsServices $servicePackage)"

        Write-Step 'Smoke test WPF + WebView2 (janela fecha automaticamente)'
        $webPackage = Get-NuGetStable 'Microsoft.Web.WebView2'
        $wpf = New-SmokeProject 'WpfSmoke' @"
<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>WinExe</OutputType><TargetFramework>net10.0-windows</TargetFramework><UseWPF>true</UseWPF></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Web.WebView2" Version="$webPackage" /></ItemGroup></Project>
"@ @'
using System;
using System.Windows;
using System.Windows.Threading;
using Microsoft.Web.WebView2.Wpf;
using Microsoft.Web.WebView2.Core;
internal static class Program {
    [STAThread] static int Main() {
        int result = 1;
        var app = new Application();
        var view = new WebView2();
        var win = new Window { Width=520, Height=260, Title="Validacao WebView2", Content=view };
        var timeout = new DispatcherTimer { Interval=TimeSpan.FromSeconds(25) };
        timeout.Tick += (_,__) => { timeout.Stop(); win.Close(); };
        win.Loaded += async (_,__) => {
            try {
                var env = await CoreWebView2Environment.CreateAsync(null, System.IO.Path.Combine(System.AppContext.BaseDirectory, "webview-data"));
                await view.EnsureCoreWebView2Async(env);
                view.CoreWebView2.NavigationCompleted += async (s,e) => {
                    try { if (e.IsSuccess && (await view.ExecuteScriptAsync("document.title")) == "\"PASS\"") result=0; } catch { }
                    win.Close();
                };
                view.NavigateToString("<html><head><title>PASS</title></head><body><h1>WebView2 OK</h1></body></html>");
            } catch { win.Close(); }
        };
        timeout.Start(); app.Run(win); timeout.Stop(); view.Dispose(); return result;
    }
}
'@
        Invoke-Checked $tools.dotnet @('run','--project',$wpf,'-c','Release','--no-build')
        $report.checks['wpfWebView2'] = "PASS (Microsoft.Web.WebView2 $webPackage)"

        Write-Step 'Smoke test frontend React/TypeScript/ECharts/Vite'
        $front = Join-Path $work 'FrontendSmoke'
        New-Item -ItemType Directory -Path $front | Out-Null
        $deps = [ordered]@{}; $dev = [ordered]@{}
        foreach ($p in @('react','react-dom','echarts')) { $deps[$p] = Get-NpmStable $p }
        foreach ($p in @('vite','typescript','@types/react','@types/react-dom')) { $dev[$p] = Get-NpmStable $p }
        Write-Utf8 (Join-Path $front 'package.json') (([ordered]@{name='network-monitor-environment-smoke';version='0.0.0';private=$true;type='module';scripts=@{build='tsc --noEmit && vite build'};dependencies=$deps;devDependencies=$dev} | ConvertTo-Json -Depth 8))
        Write-Utf8 (Join-Path $front 'tsconfig.json') '{"compilerOptions":{"target":"ES2022","module":"ESNext","moduleResolution":"bundler","jsx":"react-jsx","strict":true,"skipLibCheck":true},"include":["main.tsx"]}'
        Write-Utf8 (Join-Path $front 'index.html') '<!doctype html><html><head><meta charset="utf-8"/></head><body><div id="root"></div><script type="module" src="/main.tsx"></script></body></html>'
        Write-Utf8 (Join-Path $front 'main.tsx') 'import React from "react"; import {createRoot} from "react-dom/client"; import * as echarts from "echarts"; const root=document.getElementById("root"); if(root) createRoot(root).render(<main>Ambiente OK - ECharts {echarts.version}</main>);'
        Push-Location $front
        try {
            Invoke-Checked $tools.npm @('install','--ignore-scripts','--engine-strict','--no-audit','--no-fund','--registry=https://registry.npmjs.org')
            if (-not (Test-Path -LiteralPath (Join-Path $front 'package-lock.json'))) { throw 'npm nao gerou lockfile.' }
            Invoke-Checked $tools.npm @('run','build')
            if (-not (Test-Path -LiteralPath (Join-Path $front 'dist\index.html'))) { throw 'Build frontend nao gerou index.html.' }
        } finally { Pop-Location }
        $report.checks['frontend'] = 'PASS'; $report.checks['frontendPackages'] = @{dependencies=$deps;devDependencies=$dev}
    } finally { Pop-Location }
    $report.state = 'READY_DEVELOPMENT_ENVIRONMENT'
    Write-Host "`nAMBIENTE VALIDADO - pronto para iniciar provas tecnicas do projeto." -ForegroundColor Green
} catch {
    $failed = $true; $report.state = 'BLOCKED'; $report.errors += $_.Exception.Message
    Write-Host "`nBLOQUEADO: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    $jsonPath = Join-Path $work 'relatorio-ambiente.json'
    Write-Utf8 $jsonPath ($report | ConvertTo-Json -Depth 12)
    Write-Host "`nRelatorio: $jsonPath"
    Write-Host "Log: $transcript"
    Write-Host "Estado: $($report.state)"
    if ($transcriptStarted) { Stop-Transcript | Out-Null }
}
if ($failed) { exit 1 }
