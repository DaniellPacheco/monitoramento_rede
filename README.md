# Monitoramento de Rede

Aplicação desktop para Windows destinada à observabilidade e ao diagnóstico da conexão com a Internet, com foco em identificar gargalos locais, da rede residencial, da operadora e de destinos específicos, incluindo a Steam.

O sistema será uma caixa-preta de conectividade: coleta contínua, histórico, correlação de métricas, hipóteses fundamentadas e relatórios de evidências. A responsabilidade por uma falha externa não será atribuída automaticamente sem evidências suficientes.

## Estado do projeto

- Planejamento técnico, requisitos, arquitetura, fluxogramas e critérios de aceite documentados.
- Ambiente Windows validado em 17/12/2026: .NET 10, Git, Node 24, npm, SQLite, Worker Service, WPF, WebView2 e build React/TypeScript/Vite/ECharts.
- **O código-fonte da aplicação ainda não foi desenvolvido.** O próximo passo é a etapa F1 de provas técnicas da especificação, antes da implementação da fundação.

## Documentação

| Documento | Conteúdo |
| --- | --- |
| [Especificação técnica](docs/01-especificacao-tecnica.md) | 23 capítulos: requisitos, arquitetura, métricas, Steam, regras de diagnóstico, segurança, dados, interface, testes e backlog |
| [Plano de instalação](docs/02-plano-instalacao.md) | Pré-requisitos, ordem de instalação, dependências, validação, rollback e referências |
| [Tecnologias e versões](docs/03-tecnologias-e-versoes.md) | Stack planejada, versões verificadas e dependências por fase |
| [Validação do ambiente](docs/04-validacao-ambiente.md) | Resultados dos testes e limites de validação |
| [Decisões arquiteturais](docs/05-decisoes-arquiteturais.md) | ADRs e princípios de implementação |
| [Plano de execução](docs/06-plano-execucao.md) | Fases, gates e próximos passos |
| [Fluxogramas](docs/diagramas/README.md) | 17 diagramas Mermaid editáveis |
| [Manifesto de versões](docs/ambiente-validado.json) | Snapshot estruturado do ambiente validado |

## Preparação do ambiente

Em um Windows x64 compatível, abrir um PowerShell normal na raiz do projeto. Ler os scripts antes de executá-los. A política é configurada somente no processo filho, sem alteração permanente do Windows:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\preparar-ambiente-monitoramento.ps1 -CheckOnly
```

Se for necessário preparar uma nova máquina:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\preparar-ambiente-monitoramento.ps1
```

Para verificar exclusivamente o funcionamento da interface, sem reinstalar dependências:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\validar-interface-monitoramento.ps1
```

Os scripts exigem acesso normal aos fornecedores oficiais e aos registries NuGet/npm. Podem solicitar permissões administrativas durante uma instalação, mas não registram o serviço da aplicação, não alteram DNS/firewall e não executam testes pesados de rede. O diagnóstico de interface usa uma janela temporária que fecha automaticamente. Logs e relatórios são gerados em pastas temporárias exclusivas; não devem ser publicados por conter caminhos locais.

## Estrutura inicial

```text
monitoramento_rede/
  README.md
  global.json
  .node-version
  .gitignore
  preparar-ambiente-monitoramento.ps1
  validar-interface-monitoramento.ps1
  docs/
    01-especificacao-tecnica.md
    02-plano-instalacao.md
    03-tecnologias-e-versoes.md
    04-validacao-ambiente.md
    05-decisoes-arquiteturais.md
    06-plano-execucao.md
    ambiente-validado.json
    diagramas/
```

Os diretórios `src/`, `tests/` e `installer/` serão criados na fase de implementação, conforme a arquitetura documentada. Os arquivos de configuração de versão são referências do ambiente aprovado; as dependências da aplicação serão congeladas em seus lockfiles no desenvolvimento.

## Princípios

Monitoramento local por padrão, sem captura de payload, sem administração remota desnecessária, testes ativos limitados e diagnósticos explicáveis. Valores ausentes não são zeros. O monitor não deve provocar os próprios problemas que pretende medir.
