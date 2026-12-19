# Monitoramento de Rede — Plano de Instalação das Dependências

> Plano de instalação original v1.0, de 17/12/2026. A execução subsequente confirmou as ferramentas e os smoke tests; consulte [validação do ambiente](04-validacao-ambiente.md).

**Plano operacional complementar • versão 1.0 • 17/12/2026**

**Status: aguardando aprovação.** Nenhuma instalação, download de dependência, alteração de PATH, criação de serviço ou desenvolvimento foi realizado.

Este plano complementa a [Especificação Técnica e Fluxogramas](01-especificacao-tecnica.md). O objetivo é preparar a máquina Windows para desenvolver, compilar, testar e futuramente distribuir o monitor de rede, sem instalar ferramentas desnecessárias.

A máquina foi informada como não possuindo ambiente C#. A versão do Windows, arquitetura, ferramentas já instaladas, espaço e permissões ainda precisam ser inventariados. Os comandos documentados são para a etapa autorizada de execução, não para execução automática agora.

## 1. Estratégia e versões de referência

A arquitetura permanece C#/.NET, Windows Service, WPF + WebView2, React/TypeScript, SQLite e Named Pipes. O SDK .NET inclui o compilador C#, MSBuild, NuGet, templates e runtimes correspondentes; não é necessário instalar C# separadamente.

| Item | Decisão |
| --- | --- |
| .NET | .NET 10 LTS; SDK 10.0.405 como referência em 17/12/2026, validar patch de segurança e disponibilidade na execução |
| C# | Versão padrão do SDK/TFM .NET 10, sem recursos Preview |
| Node.js | 24 LTS, 24.24.0 como referência; priorizar linha madura compatível com ferramentas |
| npm | Versão fornecida pelo Node escolhido, registrar o número efetivo |
| Git | Git for Windows estável, reutilizar se existente e suportado |
| WebView2 | Evergreen Runtime; detectar e reutilizar se instalado |
| Build | CLI dotnet e npm; IDE gráfica facultativa |
| Sistema operacional | Windows suportado pelo .NET 10; arquitetura nativa x64 ou ARM64 a confirmar |
| Banco | SQLite incorporado ao aplicativo via NuGet, sem servidor |
| Instalação futura do aplicativo | Publicação self-contained por arquitetura e runtime WebView2 detectado pelo instalador |

A Microsoft registra o .NET 10 como LTS ativo até novembro de 2028, e o Node lista a linha 24 como LTS. O manifesto final deve refletir a versão realmente instalada e os patches de segurança disponíveis no dia da execução.

Não escolher .NET 11 STS ou versões alfa/preview simplesmente por serem mais recentes. Não misturar SDK x86, x64 e ARM64 sem necessidade.

## 2. Separação das dependências

### 2.1 Ferramentas da máquina de desenvolvimento

| Dependência | Obrigatória? | Instalação |
| --- | --- | --- |
| Windows compatível | Sim | Inventariar; não atualizar automaticamente |
| PowerShell existente | Sim | Reutilizar Windows PowerShell; PowerShell 7 opcional |
| WinGet / App Installer | Recomendado | Reutilizar; se ausente, instaladores oficiais |
| .NET SDK 10 | Sim | WinGet com ID exato ou instalador Microsoft |
| Git for Windows | Sim | Se necessário, origem oficial ou WinGet validado |
| Node.js 24 LTS + npm | Sim | MSI oficial da arquitetura ou pacote exato validado |
| WebView2 Evergreen Runtime | Sim para UI | Detectar antes de instalar |
| IDE | Não | VS Code ou Visual Studio compatível, caso o usuário deseje |
| SDK Windows adicional, C++ Build Tools | Não inicialmente | Somente se uma prova técnica exigir compilação nativa |
| iPerf3 | P1 | Binário/compilação verificável, apenas na fase de teste LAN |
| Empacotador MSI | Na distribuição | Avaliar WiX ou alternativa compatível/licenciada antes de instalar |

### 2.2 Dependências gerenciadas pelo projeto

Pacotes NuGet e npm ficam vinculados à solução, com versões exatas e lockfiles. Não instalar bibliotecas globalmente na máquina.

O ambiente não precisa de IIS, Apache, SQL Server, PostgreSQL, MySQL, PHP, Python, Docker, Npcap ou Wireshark para executar o escopo inicial. O monitor usa as APIs nativas do Windows. Nem todo coletor requer elevar privilégios; ETW avançado e instalação do serviço são decisões separadas.

## 3. Fluxograma geral de preparação

```mermaid
flowchart TD
  A(["Aprovar preparação de ambiente"]) --> B["Inventário somente leitura"]
  B --> C{"Windows, arquitetura, espaço e permissões compatíveis?"}
  C -- "Não" --> D["Relatar bloqueio e solicitar decisão"]
  C -- "Sim" --> E["Validar fontes, versões e instaladores"]
  E --> F["Instalar/reutilizar .NET SDK"]
  F --> G["Validar dotnet e templates"]
  G --> H["Instalar/reutilizar Git"]
  H --> I["Instalar/reutilizar Node.js e npm"]
  I --> J["Verificar WebView2; instalar se ausente"]
  J --> K["Validar PATH e registrar inventário final"]
  K --> L["Testar restore/build em sandbox temporária"]
  L --> M{"Todos os critérios passaram?"}
  M -- "Não" --> N["Diagnosticar e corrigir apenas etapa afetada"]
  N --> K
  M -- "Sim" --> O["Congelar manifesto e aprovar ambiente"]
  O --> P(["Liberar etapa de provas técnicas do projeto"])
```

## 4. Etapa 0 — Inventário e pré-requisitos

Executar inicialmente em PowerShell sem elevação. Não usar uma mudança de configuração para descobrir se ela seria necessária.

### 4.1 Coleta planejada (somente leitura)

```powershell
Get-CimInstance Win32_OperatingSystem |
    Select-Object Caption, Version, BuildNumber, OSArchitecture

Get-CimInstance Win32_ComputerSystem |
    Select-Object SystemType, TotalPhysicalMemory

Get-PSDrive -PSProvider FileSystem |
    Select-Object Name, Used, Free

$PSVersionTable | Select-Object PSVersion, PSEdition

'winget','dotnet','git','node','npm','npm.cmd' |
    ForEach-Object {
        Get-Command $_ -All -ErrorAction SilentlyContinue |
            Select-Object Name, Source, Version
    }

# Executar estas verificações somente se a ferramenta existir:
# winget --version
# dotnet --info
# dotnet --list-sdks
# dotnet --list-runtimes
# git --version
# node --version
# npm.cmd --version
```

Registrar: data/hora, Windows/build, arquitetura do SO/processo, espaço livre no disco do projeto e sistema, ferramentas e caminhos, versões SDK/runtime, presença do WebView2 e direitos do usuário. Detectar duplicidade de dotnet/node em PATH, não remover instalações prévias automaticamente.

### 4.2 Gates

- Windows precisa estar na matriz de suporte .NET 10 aplicável à edição e build. Windows 10 comum fora de suporte não deve ser presumido compatível para produção; verificar a edição e suporte efetivo.

- Proposta de espaço livre: 10 GB no mínimo para SDK, caches, instalações, build e testes; idealmente 20 GB para desenvolvimento confortável. Separar o teto futuro de 2 GB de histórico da aplicação. São estimativas, não medições do PC.

- A instalação em escopo de máquina pode exigir UAC/administrador; verificar política corporativa, se houver.

- Verificar que o diretório do projeto está acessível e gravável e que não se trata de conteúdo protegido.

- Verificar disponibilidade de acesso HTTPS a Microsoft, Git, Node, NuGet e npm; caso haja proxy, usar configuração aprovada. Não desabilitar TLS, Defender, firewall ou política de execução.

- Detectar reinicialização pendente e informar antes de iniciar uma instalação. Nenhum reinício automático não autorizado.

Se bloqueado, encerrar a etapa e apresentar alternativas. Não instalar ferramentas para contornar políticas da máquina.

## 5. Etapa 1 — Instalar o .NET SDK

### 5.1 Validação da origem e versão

Conferir versão escolhida na fonte oficial e se a instalação atual já atende. WinGet pode ficar atrás do canal Microsoft. Se a versão exata não aparecer, usar instalador oficial correspondente à arquitetura, verificando assinatura e hash publicado quando disponível.

```powershell
# Inspeção planejada:
winget source list
winget show --id Microsoft.DotNet.SDK.10 --exact --source winget --versions

# Conferir o manifesto exato antes de instalar:
winget show --id Microsoft.DotNet.SDK.10 --exact --source winget --version 10.0.405

# Somente após autorização, se o manifesto estiver disponível:
winget install --id Microsoft.DotNet.SDK.10 --exact --source winget --version 10.0.405
```

Não executar o exemplo com uma versão indisponível. Se houver patch aprovado mais recente da linha 10, substituir o número após verificar release e registrar a decisão. Caso WinGet não esteja disponível, usar [download oficial do .NET 10](https://dotnet.microsoft.com/download/dotnet/10.0) e escolher SDK Windows x64/ARM64 conforme inventário.

Não instalar separadamente o .NET Desktop Runtime correspondente na máquina de desenvolvimento: o SDK traz os runtimes necessários ao desenvolvimento. A máquina do usuário final receberá publicação self-contained ou runtime conforme estratégia de distribuição aprovada.

### 5.2 Validação após instalação

Abrir novo terminal (não sobrescrever PATH global nem forçar configuração do sistema). Executar:

```powershell
Get-Command dotnet -All
dotnet --version
dotnet --info
dotnet --list-sdks
dotnet --list-runtimes
dotnet new list worker
dotnet new list wpf
```

**Aceite:** dotnet acessível pelo executável correto; SDK 10 aprovado listado; runtimes Microsoft.NETCore.App e Microsoft.WindowsDesktop.App compatíveis no ambiente; templates Worker Service e WPF disponíveis. Se detectar SDK .NET 11 existente, ele pode coexistir; global.json do projeto selecionará a versão correta.

Falhas: PATH incorreto ou arquitetura incompatível → inspecionar caminho e instalação; ausência dos templates → verificar SDK, não apenas runtime; acesso ao feed falhou → verificar rede/proxy/certificados por procedimento autorizado.

## 6. Etapa 2 — Git

Caso exista instalação compatível, reutilizá-la sem upgrade global não autorizado. Caso falte, inspecionar o pacote e instalar apenas a versão aprovada, ou obter o instalador em [Git for Windows](https://git-scm.com/install/windows).

O projeto Git informa que o manifesto WinGet pode divergir da versão oficial, por isso registrar de qual canal se obteve o binário.

```powershell
# Planejamento de inspeção:
winget show --id Git.Git --exact --source winget --versions

# Instalação futura somente se necessária, na versão validada:
# winget install --id Git.Git --exact --source winget --version VERSAO_APROVADA

# Validação:
git --version
Get-Command git -All
git config --list --show-origin
```

O último comando pode listar configuração pessoal; manter o resultado no inventário local e sanitizar antes de compartilhar. Não alterar nome, e-mail, credential manager, repositórios, certificados, remotos ou configuração global existente. A inicialização do repositório deste projeto ocorrerá na fase de desenvolvimento.

## 7. Etapa 3 — Node.js e npm

React, TypeScript e Vite usam Node somente durante o desenvolvimento/build. O frontend compilado será empacotado como assets estáticos no aplicativo; o usuário final não precisa ter Node.

Escolha de referência: Node 24.24.0 LTS, com MSI oficial em [arquivo de download](https://nodejs.org/pt-br/download/archive/v24.24.0). Preferir a versão estável aprovada após revisar segurança e compatibilidade. Não usar um pacote identificado genericamente como “LTS” sem verificar a linha, pois pode instalar Node 26 em vez de 24.

Passos:

1. Verificar se já há Node compatível, gerenciador de versões e npm no PATH.

2. Se ausente, escolher MSI Windows x64/ARM64 da página oficial; comparar SHA-256 com os SHASUMS assinados da release e validar assinatura do instalador.

3. Instalar pela modalidade normal, sem extras de compilação nativa ou gerenciadores de pacotes globais.

4. Abrir novo terminal e validar.

```powershell
Get-Command node -All
Get-Command npm.cmd -All
node --version
node -p "process.arch"
npm.cmd --version
npm.cmd config get registry
```

Em PowerShell, npm.cmd pode ser chamado explicitamente caso o wrapper npm.ps1 seja bloqueado por política. Não modificar ExecutionPolicy para resolver um caso evitável. Confirmar o registry permitido e não enfileirar opções como strict-ssl=false.

**Aceite:** versões aprovadas, arquitetura nativa, npm funcional, nenhum conflito indevido no PATH e compatibilidade com Vite/TypeScript escolhidos. Não executar npm install -g de Vite, React ou TypeScript.

## 8. Etapa 4 — WebView2 Runtime

O WebView2 é utilizado pela interface WPF para exibir o frontend local. O Runtime é distinto do pacote NuGet Microsoft.Web.WebView2 (SDK de integração).

1. Detectar Runtime instalado pelo mecanismo oficial da Microsoft (registro Evergreen ou método de versão disponível na prova WPF).

2. Se existente e operacional, reutilizar. Não reinstalar o navegador Edge desnecessariamente.

3. Se ausente, obter [Evergreen Runtime pela documentação de distribuição](https://learn.microsoft.com/pt-br/microsoft-edge/webview2/concepts/distribution): bootstrapper para instalação online; instalador autônomo oficial para offline, conforme arquitetura e privilégios.

4. Validar assinatura, concluir instalação autorizada e registrar versão observada.

5. Na prova técnica, criar janela WPF temporária com WebView2 e carregar HTML local sem acesso externo. Confirmar abertura, versão, leitura de assets e encerramento.

**Aceite:** WebView2 Evergreen disponível e funcional, sem depender de servidor HTTP remoto. O Runtime poderá atualizar de forma independente; registrar a versão utilizada em testes em vez de congelá-lo indefinidamente.

## 9. Dependências NuGet previstas

As bibliotecas serão restauradas quando o projeto for criado, depois do gate de preparação. Toda referência terá versão exata aprovada e origem de pacote registrada. Não há instalação NuGet global.

| Projeto / função | Dependência planejada | Fase |
| --- | --- | --- |
| Domain e Application | BCL .NET, System.Text.Json, System.Net.NetworkInformation e APIs nativas conforme necessidade | P0 |
| ServiceHost | Microsoft.Extensions.Hosting.WindowsServices | P0 |
| Registro de eventos | Microsoft.Extensions.Logging.EventLog se necessário; verificar transitive | P0 |
| Storage | Microsoft.Data.Sqlite | P0 |
| WPF Desktop | Microsoft.Web.WebView2 | P0 |
| Windows metrics | System.Diagnostics.PerformanceCounter; validar APIs e cobertura | P0 |
| IPC e ACL | System.IO.Pipes / System.IO.Pipes.AccessControl conforme referência do framework e teste | P0 |
| Export JSON/CSV | System.Text.Json e implementação CSV segura ou biblioteca aprovada | P0 |
| Export PDF | Biblioteca PDF headless a selecionar após prova técnica e avaliação de licença | P0 antes de exportação |
| Testes .NET | Template MSTest compatível com SDK 10; pacotes do template fixados | P0 |
| Métricas TCP avançadas | Microsoft.Diagnostics.Tracing.TraceEvent somente se ETW for validado | P1 |
| WMI | System.Management somente se as APIs usadas realmente exigirem | Opcional |
| Empacotamento | Ferramenta de installer validada e aprovada | Entrega P0 |

Microsoft.Data.Sqlite traz por padrão o bundle nativo SQLitePCLRaw.bundle_e_sqlite3; portanto não será necessário instalar um serviço de banco de dados nem um executável SQLite isolado.

A biblioteca PDF será decidida explicitamente e não por hábito. PDFsharp/MigraDoc é candidato funcional, mas as versões 6.5+ publicam condição de licença dual AGPL/comercial; avaliar requisitos da distribuição e alternativas antes de adicionar qualquer dependência. Não presumir que a licença de versões antigas continua idêntica.

O número exato de pacotes e versões será congelado após a comprovação de compatibilidade, análise de vulnerabilidades, licenças e transitivas. Evitar selecionar versão só pelo número mais recente ou usar prévias.

## 10. Dependências npm previstas

| Pacote | Uso | Categoria |
| --- | --- | --- |
| react e react-dom | Componentes da interface | Runtime empacotado |
| echarts | Gráficos sincronizados e histórico | Runtime empacotado |
| typescript | Tipagem, compilação | Dev |
| vite | Build e servidor de desenvolvimento local | Dev |
| @vitejs/plugin-react | Integração do Vite com React | Dev |
| @types/react e @types/react-dom | Tipos e desenvolvimento | Dev |
| eslint e plugins necessários | Qualidade e lint | Dev |
| vitest | Testes unitários de componentes/lógica | Dev |
| @testing-library/react e @testing-library/jest-dom | Testes de interação | Dev |
| Playwright | Testes web isolados, se justificado | Opcional após P0 |

Não instalar um SDK JavaScript adicional para WebView2: a comunicação será realizada pela bridge documentada e tipada no aplicativo desktop. A UI não será distribuída com node_modules nem com servidor Vite ativo.

Registrar versões exatas e dependências transitivas no package-lock.json; usar npm ci em builds repetíveis. Revisar scripts de instalação e executar apenas de pacotes aprovados. Evitar buscar componentes desconhecidos sob nomes parecidos (typosquatting).

## 11. Controle de versões, segurança e reprodutibilidade

### 11.1 Artefatos que serão mantidos no repositório

| Arquivo | Finalidade |
| --- | --- |
| global.json | Fixar SDK .NET exato, rollForward desabilitado e sem preview |
| Directory.Packages.props | Centralizar versões NuGet |
| Directory.Build.props | Configuração e análise compartilhada |
| NuGet.Config | Origens permitidas e mapeamento quando necessário |
| packages.lock.json | Versões resolvidas de cada projeto |
| package.json | Engines, scripts e dependências frontend |
| package-lock.json | Árvore npm resolvida |
| versão Node/npm documentada | Reproduzir o build |
| docs/environment-manifest.md | Inventário, arquitetura, versões, origem e validações |
| docs/dependencies.md | Licenças, versões diretas/trânsito e revisão de segurança |
| scripts/check-environment.ps1 | Diagnóstico não destrutivo |
| scripts/setup-environment.ps1 | Instalador idempotente futuro, só após aprovação |

O manifesto deve manter números, data, arquitetura, origem, checksum/assinatura quando disponível e status. Exemplo conceitual do global.json, ajustado à versão que de fato for aprovada:

```json
{
  "sdk": {
    "version": "10.0.405",
    "rollForward": "disable",
    "allowPrerelease": false
  }
}
```

### 11.2 Comandos de validação depois que os arquivos do projeto existirem

Não executar agora; estes comandos dependem da criação futura da solução, dos lockfiles e do frontend.

```powershell
# Na raiz da solução:
dotnet restore --locked-mode
dotnet build -c Release --no-restore
dotnet test -c Release --no-build

# No diretório do frontend:
npm.cmd ci
npm.cmd run lint
npm.cmd run build
# Executar o script de teste definido em package.json.
```

Não executar restore --locked-mode antes da criação inicial dos lockfiles. Na primeira resolução aprovada, gerar lockfiles, validar graph e registrá-los. Atualizações futuras serão mudanças explícitas revisadas; nunca editar lockfile manualmente para mascarar falhas. Avaliar auditoria NuGet/npm, assinaturas/hashes e licenças. Vulnerabilidades críticas/altas sem mitigação aprovada bloqueiam entrega.

Não executar scripts remotos com Invoke-Expression, não ignorar falha de assinatura, não utilizar flags para desabilitar validação de hash. Não executar winget upgrade --all nem desmontar instalações existentes. Não instalar dependências de feeds arbitrários. Sem alterações de antivírus, firewall ou DNS.

### 11.3 Árvore de dependências

```mermaid
flowchart TD
  WIN["Windows compatível"] --> SDK[".NET SDK 10 + CLI"]
  WIN --> NODE["Node 24 + npm"]
  WIN --> WEB["WebView2 Evergreen"]
  WIN --> GIT["Git for Windows"]
  SDK --> NUGET["Restore NuGet com lockfiles"]
  NUGET --> SVC["Windows Service + SQLite"]
  NUGET --> WPF["WPF + SDK WebView2"]
  NODE --> NPM["npm ci com package-lock"]
  NPM --> FE["React + TypeScript + ECharts compilados"]
  FE --> WPF
  WEB --> WPF
  SVC --> IPC["IPC named pipe"]
  IPC --> WPF
  GIT --> MANIFEST["Manifestos e versões no repositório"]
```

## 12. Etapa 5 — Provas de funcionamento do ambiente

Depois da aprovação e instalação, verificar a ferramenta em uma pasta temporária exclusiva e controlada, sem criar código de produção. Remover apenas arquivos temporários efetivamente criados nessa pasta, após verificar caminho e autorização. Não registrar Windows Service real no smoke test inicial.

| ID | Prova | Critério de aceite |
| --- | --- | --- |
| ENV01 | Inventário | Windows, arquitetura, ferramentas e espaço documentados |
| ENV02 | CLI .NET | dotnet --info e SDK selecionado corretos |
| ENV03 | Console C# temporário | Restore, build e execução completam |
| ENV04 | Worker temporário | Template e build completam; executar em console, sem instalar serviço |
| ENV05 | WPF temporário | Build do target Windows e abertura de janela |
| ENV06 | SQLite temporário | Abrir DB em arquivo temporário, inserir/consultar e validar provider nativo |
| ENV07 | WebView2 temporário | Carregar conteúdo local e fechar normalmente |
| ENV08 | Git | Executável funcional e versão registrada; não alterar configuração global |
| ENV09 | Node/npm | Versão e arquitetura corretas; npm disponível |
| ENV10 | Frontend de prova | Restore de pacotes aprovados e build Vite/React mínimos |
| ENV11 | NuGet/npm | Fontes autorizadas, integridade, dependências e lockfiles verificáveis |
| ENV12 | PATH | Sem conflito que selecione SDK/runtime errado |
| ENV13 | Segurança | Nenhuma alteração indevida de política, portas ou serviço |
| ENV14 | Limpeza | Apenas arquivos de prova autorizados; inventário final e log de instalação preservados |

As provas que exigirem criação de projetos, download de pacotes ou abrir interface WPF estão separadas da instalação básica e serão executadas na fase aprovada. A prova do serviço real, ACL das Named Pipes, coletores ETW, Steam e testes de rede será F1 do projeto, com escopo e autorização próprios.

### Fluxo de validação e recuperação

```mermaid
flowchart TD
  A["Executar teste de ferramenta"] --> B{"Resultado esperado?"}
  B -- "Sim" --> C["Registrar versão, comando e resultado"]
  C --> D{"Próximo teste?"}
  D -- "Sim" --> A
  D -- "Não" --> E["Ambiente validado"]
  B -- "Não" --> F["Classificar: PATH, arquitetura, permissão, rede, restore ou runtime"]
  F --> G{"Correção segura e autorizada?"}
  G -- "Sim" --> H["Corrigir apenas componente afetado"]
  H --> A
  G -- "Não" --> I["Bloquear etapa, preservar log e pedir decisão"]
```

## 13. Política de instalação, rollback e manutenção

- Executar um componente por vez. Registrar estado anterior, versão, fonte, código de saída, necessidade de reinício e teste após instalação.

- Em caso de falha, interromper sequência. Diagnosticar sem reinstalar tudo.

- Não desinstalar versão preexistente porque um SDK diferente foi instalado. .NET permite coexistência; confirmar PATH e global.json.

- Se for necessário desfazer uma instalação, remover somente o componente recém-instalado e somente após identificar se não foi adotado por outros programas. Nunca remover WebView2 compartilhado sem verificar dependências; usar instalador oficial/Apps instalados.

- Se WinGet estiver indisponível, usar fornecedor oficial, sem instalar repositório de terceiros por conveniência.

- Se houver erro de proxy ou certificado, comunicar e corrigir por configuração autorizada; sem HTTP inseguro.

- Se o npm.ps1 for bloqueado, tentar npm.cmd, não alterar ExecutionPolicy sem necessidade.

- Antes de atualizar SDK ou Node, testar em ambiente controlado, revisar changelog, atualizar manifesto e lockfiles, rodar build/testes.

- Publicação futura self-contained inclui runtime .NET suportado para x64/ARM64 conforme alvo. Distribuir nova versão do aplicativo quando houver patch relevante do runtime incorporado. WebView2 continua sendo pré-requisito separado detectado pelo instalador.

### 13.1 Ferramentas adiadas para a fase correta

iPerf3: avaliar fonte/binário Windows confiável e arquitetura; instalar somente no cenário P1 autorizado, com outro host preparado. ETW: bibliotecas NuGet e privilégios opcionais em P1, sem driver de terceiros. Empacotador: selecionar versão e licença de WiX ou alternativa antes de preparar assinatura/installer. IDE: instalar caso necessária para depuração, não por obrigação.

## 14. Ordem de execução e aprovação

| Ordem | Ação | Condição de conclusão |
| --- | --- | --- |
| 0 | Inventariar a máquina | ENV01 e compatibilidade confirmados |
| 1 | Validar fontes e versões | Manifesto de instalação prévio |
| 2 | Instalar/reutilizar .NET 10 SDK | CLI e templates confirmados |
| 3 | Instalar/reutilizar Git | Versão e origem confirmadas |
| 4 | Instalar/reutilizar Node e npm | Versão/arquitetura confirmadas |
| 5 | Detectar e, se preciso, instalar WebView2 | Runtime confirmado |
| 6 | Reabrir terminal e revisar PATH | Ambiente consistente |
| 7 | Provas temporárias C#, Worker, WPF, SQLite e frontend | ENV03–ENV14 |
| 8 | Salvar manifesto e resultados | Ambiente reproduzível |
| 9 | Aprovar o ambiente | Liberar F1 da especificação técnica original |

**Gate de execução:** obter aprovação explícita para inventário + instalação básica; solicitar direitos administrativos somente se um passo exigir. Não registrar serviço, instalar ETW privilegiado, executar teste de velocidade ou começar a aplicação nessa etapa.

Após a instalação, relatar versões realmente instaladas, ferramentas reaproveitadas, falhas, ações não executadas e aprovação dos testes. Não afirmar que o ambiente está pronto sem passar pelos testes ENV.

## 15. Referências oficiais

- [Política de suporte .NET](https://dotnet.microsoft.com/pt-br/platform/support/policy) e [SDK .NET 10](https://dotnet.microsoft.com/download/dotnet/10.0).

- [Instalar .NET no Windows e matriz de suporte](https://learn.microsoft.com/pt-br/dotnet/core/install/windows).

- [WinGet: show](https://learn.microsoft.com/pt-br/windows/package-manager/winget/show) e [install](https://learn.microsoft.com/pt-br/windows/package-manager/winget/install).

- [Git for Windows](https://git-scm.com/install/windows).

- [Node.js: releases](https://nodejs.org/en/about/previous-releases) e [arquivo v24.24.0](https://nodejs.org/pt-br/download/archive/v24.24.0).

- [Vite: requisitos e início](https://vite.dev/guide/).

- [WebView2: Runtime e distribuição](https://learn.microsoft.com/pt-br/microsoft-edge/webview2/concepts/distribution) e [integração WPF](https://learn.microsoft.com/pt-br/microsoft-edge/webview2/get-started/wpf).

- [Windows Service com BackgroundService](https://learn.microsoft.com/en-us/dotnet/core/extensions/windows-service).

- [Microsoft.Data.Sqlite e biblioteca nativa](https://learn.microsoft.com/pt-br/dotnet/standard/data/sqlite/custom-versions).

- [Controle de versões de SDK e NuGet](https://learn.microsoft.com/dotnet/core/install/upgrade).

- [Licença atual PDFsharp/MigraDoc](https://docs.pdfsharp.net/LICENSE.html).

As referências foram consultadas no planejamento. Nenhuma fonte, versão efetivamente instalada, caminho local ou capacidade do PC foi confirmada por execução; isso ocorrerá após autorização.
