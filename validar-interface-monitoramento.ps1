#Requires -Version 5.1
<#
  Valida APENAS as pendencias da interface do Monitoramento de Rede.
  Nao reinstala dependencias, nao registra servicos e nao altera configuracoes do Windows.
  Execute no PowerShell normal do usuario. -PrepareOnly gera as fontes para inspecao.
  Os testes usam uma pasta temporaria exclusiva; relatorio e logs sao preservados.
#>
[CmdletBinding()]
param([switch]$PrepareOnly, [switch]$SkipWebView2, [switch]$SkipFrontend)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('monitoramento-rede-interface-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$report = [ordered]@{ timestampUtc=[DateTime]::UtcNow.ToString('o'); workDirectory=$work; state='IN_PROGRESS'; tools=[ordered]@{}; tests=[ordered]@{}; errors=@() }
$transcript = Join-Path $work 'validacao-interface.log.txt'
$started = $false
$failure = $false

function Write-Utf8([string]$Path,[string]$Value) { [IO.File]::WriteAllText($Path,$Value,(New-Object Text.UTF8Encoding($false))) }
function Invoke-Checked([string]$Exe,[string[]]$Arguments) {
    & $Exe @Arguments | Out-Host
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) { throw "Comando $Exe falhou (codigo $exitCode): $($Arguments -join ' ')" }
}
function Get-CommandVersion([string]$Exe) {
    $output = @(& $Exe --version); $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0 -or $output.Count -eq 0) { throw "Falha verificando $Exe (codigo $exitCode)" }
    return ([string]$output[0]).Trim()
}
function Get-StableNpmVersion([string]$Package) {
    $output = @(& $script:npm view "$Package@latest" version --json --registry=https://registry.npmjs.org)
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) { throw "Falha consultando o pacote $Package no registro npm oficial." }
    $v = ($output -join "`n") | ConvertFrom-Json
    if ($v -isnot [string] -or $v -notmatch '^\d+\.\d+\.\d+$') { throw "Versao estavel nao confirmada para $Package." }
    return $v
}

$dotnet = Join-Path $env:ProgramFiles 'dotnet\dotnet.exe'
$node = Join-Path $env:ProgramFiles 'nodejs\node.exe'
$npm = Join-Path $env:ProgramFiles 'nodejs\npm.cmd'
$wpfDir = Join-Path $work 'WpfDiagnostic'
$frontDir = Join-Path $work 'FrontendDiagnostic'
$wpfProject = Join-Path $wpfDir 'WpfDiagnostic.csproj'
$webViewTrace = Join-Path $work 'webview2-diagnostico.log.txt'

try {
    Start-Transcript -Path $transcript | Out-Null; $started = $true
    Write-Host '=== Inventario das ferramentas existentes ===' -ForegroundColor Cyan
    foreach ($path in @($dotnet,$node,$npm)) { if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Ferramenta nao localizada: $path" } }
    $env:Path = ((@((Split-Path $dotnet),(Split-Path $node),$env:Path) -join ';') -split ';' | Where-Object { $_ } | Select-Object -Unique) -join ';'
    $sdkList = @(& $dotnet --list-sdks); $sdkListCode = $LASTEXITCODE
    if ($sdkListCode -ne 0) { throw 'Nao foi possivel listar SDKs .NET.' }
    $sdk = @($sdkList | ForEach-Object { if ($_ -match '^(10\.0\.\d+)\s+\[') { [version]$Matches[1] } } | Sort-Object -Descending | Select-Object -First 1)
    if ($sdk.Count -eq 0 -or $sdk[0] -lt [version]'10.0.405') { throw 'SDK 10.0.405 ou patch superior da linha 10 necessario.' }
    $nodeVersion = Get-CommandVersion $node; $npmVersion = Get-CommandVersion $npm
    if ($nodeVersion -notmatch '^v24\.\d+\.\d+$' -or [version]($nodeVersion.TrimStart('v')) -lt [version]'24.24.0') { throw "Node 24 LTS esperado; encontrado $nodeVersion." }
    $nodeArch = @(& $node -p 'process.arch'); $nodeArchCode = $LASTEXITCODE
    if ($nodeArchCode -ne 0 -or $nodeArch.Count -ne 1 -or $nodeArch[0] -ne 'x64') { throw 'Arquitetura Node x64 esperada.' }
    $report.tools = [ordered]@{dotnetSdk=$sdk[0].ToString();node=$nodeVersion;npm=$npmVersion;webView2Sdk='1.0.4402.50'}
    $report.tools | ConvertTo-Json | Write-Host
    Write-Utf8 (Join-Path $work 'global.json') (@{sdk=@{version=$sdk[0].ToString();rollForward='disable';allowPrerelease=$false}} | ConvertTo-Json -Depth 5)

    New-Item -ItemType Directory -Path $wpfDir,$frontDir | Out-Null
    # A versao WebView2 SDK abaixo ja foi restaurada e compilada no teste anterior.
    Write-Utf8 $wpfProject @'
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>WinExe</OutputType>
    <TargetFramework>net10.0-windows</TargetFramework>
    <UseWPF>true</UseWPF>
    <Nullable>enable</Nullable>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Microsoft.Web.WebView2" Version="1.0.4402.50" />
  </ItemGroup>
</Project>
'@
    Write-Utf8 (Join-Path $wpfDir 'Program.cs') @'
using System;
using System.IO;
using System.Diagnostics;
using System.Text.Json;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Threading;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length != 1) return 2;
        string logFile = Path.GetFullPath(args[0]);
        object logLock = new();
        void Log(string message)
        {
            lock (logLock) File.AppendAllText(logFile, $"{DateTimeOffset.Now:O} {message}{Environment.NewLine}");
        }
        int result = 1;
        Log("START WebView2/WPF diagnostic");
        try
        {
            var app = new Application { ShutdownMode = ShutdownMode.OnMainWindowClose };
            var view = new WebView2();
            var win = new Window { Width = 560, Height = 280, Title = "Monitoramento de Rede - teste WebView2", Content = view, WindowStartupLocation = WindowStartupLocation.CenterScreen };
            var watchdog = new DispatcherTimer { Interval = TimeSpan.FromSeconds(100) };
            bool closed = false;
            win.Closed += (_, _) => { closed = true; watchdog.Stop(); Log("Window.Closed"); };
            watchdog.Tick += (_, _) => { watchdog.Stop(); Log("FAIL: tempo limite global de 100s"); if (!closed) win.Close(); };
            view.CoreWebView2InitializationCompleted += (_, e) => Log($"InitializationCompleted: success={e.IsSuccess}; exception={e.InitializationException}");
            win.Loaded += async (_, _) =>
            {
                Log("Window.Loaded; WPF window created");
                try
                {
                    Log("Available runtime: " + CoreWebView2Environment.GetAvailableBrowserVersionString());
                    string userData = Path.Combine(Path.GetDirectoryName(logFile)!, "webview2-profile");
                    Log("Creating isolated user-data directory");
                    var env = await CoreWebView2Environment.CreateAsync(null, userData);
                    Log("Environment created: " + env.BrowserVersionString);
                    await view.EnsureCoreWebView2Async(env);
                    if (closed) return;
                    Log("CoreWebView2 initialized");
                    var core = view.CoreWebView2;
                    core.NavigationCompleted += (_, e) => Log($"NavigationCompleted: id={e.NavigationId}; success={e.IsSuccess}; status={e.WebErrorStatus}");
                    core.ProcessFailed += (_, e) => Log("ProcessFailed: " + e.ProcessFailedKind);
                    core.DOMContentLoaded += (_, e) => Log("DOMContentLoaded: id=" + e.NavigationId);
                    const string marker = "MONITORAMENTO_WEBVIEW2_OK";
                    core.NavigateToString("<!doctype html><html lang='pt-BR'><head><meta charset='utf-8'><title>Teste local</title></head><body style='font-family:Segoe UI;padding:24px'><h2>WebView2</h2><p id='network-monitor-smoke'>" + marker + "</p></body></html>");
                    Log("NavigateToString requested; waiting for marker");

                    var clock = Stopwatch.StartNew();
                    string? lastScriptError = null;
                    while (!closed && clock.Elapsed < TimeSpan.FromSeconds(45))
                    {
                        try
                        {
                            // Poll the actual DOM instead of assuming the first navigation is ours.
                            string json = await core.ExecuteScriptAsync("document.getElementById('network-monitor-smoke')?.textContent ?? null");
                            string? text = JsonSerializer.Deserialize<string?>(json);
                            if (String.Equals(text, marker, StringComparison.Ordinal))
                            {
                                result = 0;
                                Log("PASS: HTML rendered and DOM marker read by JavaScript");
                                break;
                            }
                        }
                        catch (Exception ex)
                        {
                            if (lastScriptError != ex.Message) { lastScriptError = ex.Message; Log("ExecuteScript warning: " + ex); }
                        }
                        await Task.Delay(300);
                    }
                    if (result != 0) Log("FAIL: DOM marker not returned before timeout or window closed");
                }
                catch (Exception ex) { Log($"FAIL: HRESULT=0x{ex.HResult:X8}; {ex}"); }
                finally { watchdog.Stop(); if (!closed) win.Close(); }
            };
            watchdog.Start();
            app.Run(win);
            view.Dispose();
        }
        catch (Exception ex) { Log($"FATAL: HRESULT=0x{ex.HResult:X8}; {ex}"); return 1; }
        Log("END: exit=" + result);
        return result;
    }
}
'@
    Write-Utf8 (Join-Path $frontDir 'tsconfig.json') '{"compilerOptions":{"target":"ES2022","module":"ESNext","moduleResolution":"bundler","jsx":"react-jsx","strict":true,"skipLibCheck":true},"include":["main.tsx"]}'
    Write-Utf8 (Join-Path $frontDir 'index.html') '<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>Frontend smoke</title></head><body><div id="root"></div><script type="module" src="/main.tsx"></script></body></html>'
    Write-Utf8 (Join-Path $frontDir 'main.tsx') @'
import React from "react";
import { createRoot } from "react-dom/client";
import * as echarts from "echarts";
const root = document.getElementById("root");
if (root) createRoot(root).render(<main>Interface validada - ECharts {echarts.version}</main>);
'@
    if ($PrepareOnly) { $report.state='SOURCES_PREPARED'; return }
    if ([Environment]::UserName -eq 'CodexSandboxOffline') { throw 'Rode os testes no PowerShell normal do usuario: o sandbox nao tem rede ou sessao desktop adequada.' }

    # Testes independentes: uma falha nao interrompe a segunda validacao.
    if (-not $SkipWebView2) {
        Write-Host "`n=== WPF + WebView2: inicializacao real e leitura de DOM ===" -ForegroundColor Cyan
        Push-Location $work
        try {
            Invoke-Checked $dotnet @('restore',$wpfProject,'--source','https://api.nuget.org/v3/index.json')
            Invoke-Checked $dotnet @('build',$wpfProject,'-c','Release','--no-restore')
            $report.tests['wpfBuild']='PASS'
            $exe = Join-Path $wpfDir 'bin\Release\net10.0-windows\WpfDiagnostic.exe'
            if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Executavel WPF nao encontrado.' }
            # Janela interativa e breve: o WebView2 precisa funcionar na sessao do usuario.
            $process = Start-Process -FilePath $exe -ArgumentList ('"' + $webViewTrace + '"') -PassThru
            if (-not $process.WaitForExit(120000)) {
                # Somente o processo filho criado pelo proprio teste sera encerrado se travar.
                $process.Kill(); $process.WaitForExit(); throw 'Teste WebView2 excedeu 120s.'
            }
            if ($process.ExitCode -ne 0) { throw "WebView2 retornou codigo $($process.ExitCode). Consulte o log detalhado." }
            if (-not (Test-Path -LiteralPath $webViewTrace -PathType Leaf) -or -not (Select-String -LiteralPath $webViewTrace -SimpleMatch 'PASS: HTML rendered and DOM marker read by JavaScript' -Quiet)) { throw 'Teste nao registrou prova de renderizacao e DOM.' }
            $report.tests['webView2Runtime']='PASS'
            Write-Host 'WebView2 aprovado.' -ForegroundColor Green
        } catch {
            $failure=$true; $report.tests['webView2Runtime']='FAIL'; $report.errors += ('WebView2: ' + $_.Exception.Message)
            Write-Host $_.Exception.Message -ForegroundColor Red
        } finally {
            if (Test-Path -LiteralPath $webViewTrace -PathType Leaf) { Get-Content -LiteralPath $webViewTrace | Out-Host }
            Pop-Location
        }
    } else { $report.tests['webView2Runtime']='SKIPPED' }

    if (-not $SkipFrontend) {
        Write-Host "`n=== React + TypeScript + Vite + ECharts: build de producao ===" -ForegroundColor Cyan
        Push-Location $frontDir
        try {
            $react = Get-StableNpmVersion 'react'
            $dependencies = [ordered]@{react=$react;'react-dom'=$react;echarts=(Get-StableNpmVersion 'echarts')}
            $devDependencies = [ordered]@{}
            foreach ($p in @('vite','typescript','@types/react','@types/react-dom')) { $devDependencies[$p]=Get-StableNpmVersion $p }
            $package = [ordered]@{name='monitoramento-rede-frontend-diagnostic';version='0.0.0';private=$true;type='module';scripts=@{build='tsc --noEmit && vite build'};dependencies=$dependencies;devDependencies=$devDependencies}
            Write-Utf8 (Join-Path $frontDir 'package.json') ($package | ConvertTo-Json -Depth 8)
            # Primeiro restore: lockfile local e versoes diretas exatas; scripts de instalacao desativados.
            Invoke-Checked $npm @('install','--ignore-scripts','--engine-strict','--no-audit','--no-fund','--registry=https://registry.npmjs.org')
            if (-not (Test-Path -LiteralPath (Join-Path $frontDir 'package-lock.json') -PathType Leaf)) { throw 'npm nao gerou package-lock.json.' }
            Invoke-Checked $npm @('run','build')
            if (-not (Test-Path -LiteralPath (Join-Path $frontDir 'dist\index.html') -PathType Leaf)) { throw 'Build nao produziu dist/index.html.' }
            if (@(Get-ChildItem -LiteralPath (Join-Path $frontDir 'dist\assets') -File -Filter '*.js' -ErrorAction SilentlyContinue).Count -eq 0) { throw 'Build nao produziu bundle JavaScript.' }
            $report.tests['frontendBuild']='PASS'
            $report.tests['frontendVersions']=[ordered]@{dependencies=$dependencies;devDependencies=$devDependencies}
            Write-Host 'Frontend aprovado.' -ForegroundColor Green
        } catch {
            $failure=$true; $report.tests['frontendBuild']='FAIL'; $report.errors += ('Frontend: ' + $_.Exception.Message)
            Write-Host $_.Exception.Message -ForegroundColor Red
        } finally { Pop-Location }
    } else { $report.tests['frontendBuild']='SKIPPED' }

    if ($report.tests['wpfBuild'] -eq 'PASS' -and $report.tests['webView2Runtime'] -eq 'PASS' -and $report.tests['frontendBuild'] -eq 'PASS') {
        $report.state='INTERFACE_VALIDATED'; Write-Host "`nINTERFACE VALIDADA" -ForegroundColor Green
    } elseif ($failure) { $report.state='PENDING_VALIDATION' }
    else { $report.state='PARTIAL_VALIDATION' }
} catch {
    $failure=$true; $report.state='BLOCKED'; $report.errors += $_.Exception.Message
    Write-Host $_.Exception.Message -ForegroundColor Red
} finally {
    $path = Join-Path $work 'relatorio-interface.json'
    Write-Utf8 $path ($report | ConvertTo-Json -Depth 12)
    Write-Host "`nEstado: $($report.state)"
    Write-Host "Relatorio: $path"
    Write-Host "Log geral: $transcript"
    Write-Host "Log WebView2: $webViewTrace (se executado)"
    if ($started) { Stop-Transcript | Out-Null }
}
if ($failure) { exit 1 }
