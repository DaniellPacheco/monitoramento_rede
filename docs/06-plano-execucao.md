# Plano de execução e gates

Este é o roteiro de trabalho derivado da [especificação técnica](01-especificacao-tecnica.md), capítulos 18, 21 e 22. O ambiente foi preparado e validado; o produto não possui código-fonte implementado. As fases são sequenciais por dependência, não estimativas de duração.

| Fase | Entregáveis | Gate de conclusão |
| --- | --- | --- |
| F0 — Planejamento e ambiente | Especificação, arquitetura, ADRs, fluxos, requisitos, dependências e testes de plataforma | Revisar decisões pendentes e aprovar provas técnicas; ambiente aprovado |
| F1 — Provas controladas | APIs Windows, métricas de interface/disco/CPU, IPC/ACL, fontes Steam e opções WAN autorizadas | Demonstrar disponibilidade, permissões, método, cobertura e fallback de cada fonte |
| F2 — Fundação | Solução modular C#, domínio, serviço, persistência SQLite, migrações e simulador | CA01–CA04, CA18, contratos e testes básicos |
| F3 — Coleta e UI | Sondas leves, TCP/HTTPS básico, métricas sincronizadas, UI, histórico e saúde do coletor | RF01–RF05, CA13, RNF01/02/05 |
| F4 — Diagnóstico e Steam | Sessões, regras, incidentes, qualidade e evidências | CA05, CA07–CA09, CA12, CA19 |
| F5 — Capacidade | Testes WAN controlados, cancelamento, orçamentos e resultados comparáveis | CA10–CA11 |
| F6 — Relatórios e lançamento P0 | Exportação PDF/CSV/JSON, instalação, segurança, retenção e benchmark | CA14–CA18, CA21–CA22 |
| F7 — P1 | DNS e fases avançadas TCP/HTTPS, rotas, teste LAN iPerf3, baseline e métricas por conexão quando autorizadas | CA06, CA20 e critérios P1 |
| F8 — P2 | Pareamento e correlação multiagente, integração autorizada com roteador | ADRs próprios, revisão de segurança e testes E2E distribuídos |

## Pendências a confirmar antes das etapas correspondentes

- Upload contratado e unidade de velocidade exibida pela Steam; a primeira referência informada foi 700 Mbps de download.
- Volume e características do disco da biblioteca Steam, adaptadores de rede e ambiente de benchmark.
- Endpoints autorizados, capacidade, metodologia, limites e custos dos testes WAN.
- Permissões de metadados Steam e eventuais privilégios adicionais para coleta por conexão; não os habilitar implicitamente.
- Orçamento de tráfego e armazenamento, disponibilidade de um segundo computador para iPerf3, licença da biblioteca PDF e ferramenta de empacotamento.

## Definição de pronto

Cada entrega deve ter critérios de aceite rastreados, testes de sucesso e falha, tratamento de ausência de dados, segurança revisada, documentação atualizada, resultados reproduzíveis e nenhuma falha crítica conhecida sem tratamento aprovado. A aprovação do ambiente não equivale a concluir F1 ou desenvolver a aplicação.

## Próxima ação

Realizar F1 com provas curtas e não invasivas, sem instalar serviço real nem executar testes de velocidade pesados automaticamente. Registrar o resultado e fechar as decisões técnicas antes de criar a solução de produção.
