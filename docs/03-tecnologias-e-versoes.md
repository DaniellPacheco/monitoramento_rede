# Tecnologias e versões

**Baseline técnica validada em 17/12/2026.** Esta lista deriva da especificação aprovada para preparação e dos testes de ambiente, não de uma aplicação já implementada. A versão do SDK está fixada em `global.json`; a linha Node em `.node-version`. As versões dos pacotes de produção serão confirmadas e registradas em lockfiles quando os projetos forem criados.

## Plataforma e ferramentas

| Componente | Versão de referência validada | Papel |
| --- | --- | --- |
| Windows | Windows 11 Pro, build 26300, x64 | Plataforma de execução inicial |
| .NET SDK | 10.0.405 LTS | Compilador C#, MSBuild, NuGet, CLI e templates |
| Microsoft.NETCore.App | 10.0.16 | Runtime .NET |
| Microsoft.WindowsDesktop.App | 10.0.16 | Runtime WPF |
| Microsoft.AspNetCore.App | 10.0.16 | Runtime disponível; sem servidor HTTP obrigatório na P0/P1 |
| Git for Windows | 2.56.1.windows.2 | Versionamento |
| Node.js | 24.24.0 LTS (x64) | Build frontend |
| npm | 11.21.3 | Resolução e lockfiles npm |
| WebView2 Evergreen Runtime | 159.0.4402.55 | Exibição local dos assets da UI; atualizável |
| Microsoft.Web.WebView2 | 1.0.4402.50 | SDK NuGet validado na prova WPF |

## Backend e desktop

| Projeto / finalidade | Tecnologia / pacote | Situação |
| --- | --- | --- |
| Domain e Application | C# / .NET 10, BCL e System.Text.Json | Planejado |
| Serviço residente | Windows Service / .NET Worker | Template e integração validados |
| Windows Services | Microsoft.Extensions.Hosting.WindowsServices 10.0.16 | Smoke test aprovado, sem registrar serviço real |
| Banco local | Microsoft.Data.Sqlite 10.0.16, SQLite nativo transitivo | Smoke test aprovado |
| UI desktop | WPF / WebView2, assets locais | Compilação e renderização local aprovadas |
| Comunicação local | Named Pipes Windows e ACL | Prova técnica pendente |
| Métricas | APIs nativas Windows, IP Helper, contadores | Planejadas; disponibilidade por prova técnica |
| Diagnóstico avançado | ETW / TraceEvent, estatísticas TCP estendidas | P1; opcional e sujeito a permissões |
| Exportação PDF | Biblioteca headless a selecionar | Decisão pendente de prova/licença |
| Testes C# | MSTest, integração e E2E | Planejados |

## Frontend

O teste utilizou versões diretas exatas do registry oficial, compilou TypeScript com verificação estática, gerou um build de produção Vite e confirmou o bundle JavaScript. Esses números constituem a referência testada, não um lockfile de produção.

| Pacote | Versão testada |
| --- | --- |
| react | 19.3.1 |
| react-dom | 19.3.1 |
| echarts | 6.1.0 |
| vite | 8.4.4 |
| typescript | 7.1.2 |
| @types/react | 19.3.4 |
| @types/react-dom | 19.3.0 |

React e ECharts serão empacotados com a interface desktop; Node e npm serão ferramentas de desenvolvimento, não pré-requisitos do usuário final. ESLint, Vitest, Testing Library e demais ferramentas serão avaliadas e versionadas no momento de configurar o frontend.

## Reprodutibilidade

- .NET: `global.json`, `Directory.Packages.props`, `NuGet.Config`, `packages.lock.json` e restore bloqueado após a primeira resolução aprovada.
- npm: `package.json` com versões diretas definidas, `package-lock.json`, `npm ci`, declaração de engines e comandos de teste.
- Fixar versões exatas e revisar licenças, fontes, integridade e vulnerabilidades. Atualizações de segurança são alterações explícitas, testadas e registradas.
- Não é necessário instalar SQL Server, Docker, IIS, Apache, Python, PHP, Npcap, Wireshark ou Visual Studio completo para o MVP.
- iPerf3, ETW avançado e empacotador de instalação ficam nas fases indicadas na [especificação](01-especificacao-tecnica.md), não são dependências previamente validadas.

As referências oficiais estão no [plano de instalação](02-plano-instalacao.md); resultados detalhados na [validação do ambiente](04-validacao-ambiente.md).
