# Monitoramento de Rede — Especificação Técnica e Fluxogramas

> Linha de base de arquitetura e requisitos, v0.9, de 17/12/2026. O ambiente de desenvolvimento foi validado posteriormente; nenhuma funcionalidade de produção está implementada. Consulte [validação do ambiente](04-validacao-ambiente.md) e [tecnologias e versões](03-tecnologias-e-versoes.md).

**Especificação técnica e funcional • versão 0.9 • 17/12/2026**

**Status:** planejamento para aprovação. Nenhum componente da aplicação foi implementado, instalado ou executado.

**Projeto:** monitoramento_rede. **Plataforma inicial:** Windows. **Cenário de referência:** conexão residencial de 700 Mbps de download, com relatos de download intermitente e desempenho abaixo do esperado na Steam. Há relato anterior de lentidão em mais de um computador e de conexão cabeada diretamente ao modem.

**Decisão central:** construir uma caixa-preta de conectividade capaz de correlacionar medições de rede, recursos locais, destinos e testes controlados. O produto não prometerá identificar com certeza a infraestrutura interna da operadora ou da Steam sem evidências adicionais.

Este documento é a linha de base para implementação. Valores de configuração, metas e decisões técnicas são propostas a validar na aprovação; métricas reais somente existirão após a execução dos testes.

## 1. Problema, objetivos e limites

O Speedtest pode mostrar boa capacidade em um servidor específico enquanto um download real apresenta interrupções, por diferenças de caminho, destino, concorrência, aplicação ou processamento local. O sistema deve observar essas condições simultaneamente.

### 1.1 Objetivos

- Reconstruir qualquer incidente de lentidão ocorrido enquanto o coletor estava ativo.

- Identificar perda de conectividade, degradação, microinterrupções observáveis, aumento de latência e saturação.

- Separar gargalos do computador, Ethernet/Wi-Fi, roteador, acesso à Internet, rota e servidor remoto.

- Investigar o download da Steam sem assumir que toda queda a zero é falha de Internet.

- Comparar períodos, computadores, destinos, famílias IP e regiões de download.

- Produzir evidências reproduzíveis para suporte técnico e operadora.

- Preservar privacidade, autonomia e baixo impacto na rede.

### 1.2 Fora do escopo da primeira versão

- Capturar conteúdo de navegação, mensagens, credenciais, TLS ou arquivos baixados.

- Alterar automaticamente roteador, DNS, firewall, driver ou configuração Steam.

- Prometer diagnóstico de cada roteador intermediário ou distinguir definitivamente falha da operadora, trânsito e CDN quando não há evidência suficiente.

- Administração de redes de terceiros, varreduras de endereços, interceptação de tráfego de outros usuários.

- Nuvem obrigatória, autenticação externa, IA obrigatória ou acesso remoto da central.

- Medir o sinal óptico da fibra sem interface autorizada do equipamento.

### 1.3 Atores

- **Operador local:** visualiza, inicia/cancela testes, marca sessões Steam e exporta relatórios.

- **Administrador do Windows:** instala, configura serviço e permissões, habilita coletores opcionais e atualiza o aplicativo.

- **Agente coletor:** registra, testa e calcula incidentes automaticamente dentro de um orçamento.

- **Destinatário do relatório:** analisa evidências compartilhadas pelo operador, sem acesso ao aplicativo ou aos demais dados locais.

## 2. Topologia observada e fronteiras de visibilidade

O software deve manter uma topologia lógica por dispositivo, interface, gateway, rede e destino. A topologia é uma visão parcial, derivada das informações do Windows e dos testes permitidos.

```mermaid
flowchart TD
  PC["Computador monitorado"] --> NIC["Ethernet ou Wi-Fi"]
  NIC --> GW["Gateway local / modem ou roteador"]
  GW --> ISP["Rede de acesso da operadora"]
  ISP --> TRANSIT["Interconexão / trânsito"]
  TRANSIT --> CDN["CDN / servidor Steam"]
  ISP --> EXT["Destinos externos independentes"]
  PC -. "CPU, disco, processos, adaptador" .-> A["Agente local"]
  A -. "Sondas leves e medições" .-> GW
  A -. "Sondas autorizadas" .-> EXT
  A -. "Conexões observadas" .-> CDN
```

**Visibilidade direta:** recursos do computador, estado da interface, gateway configurado, conexões observáveis e resultados dos testes originados neste computador.

**Visibilidade indireta:** rede da operadora, trânsito, interconexões e servidor de destino. Saltos e latências de traceroute são observações de sondas, não acesso ao equipamento nem prova isolada de falha.

**Referência de velocidade:** 700 Mbps equivalem a 87,5 MB/s teóricos, antes de custos de protocolos e limitações externas. 20 MB/s = 160 Mbps; 20 Mbps = 2,5 MB/s. A interface mostrará Mbps como padrão e MB/s quando relevante, sem converter ausência de dados em zero.

## 3. Requisitos funcionais e escopo de entrega

Prioridades: **P0** indispensável para diagnóstico local; **P1** versão completa local; **P2** evolução distribuída. Não há implementação autorizada até aprovação da arquitetura.

| ID | Requisito | Prioridade |
| --- | --- | --- |
| RF01 | Descobrir interfaces, rota padrão, IP, tipo de rede e capacidade negociada | P0 |
| RF02 | Registrar tráfego, CPU, memória, disco, erros e descartes com timestamps alinhados | P0 |
| RF03 | Monitorar gateway e destinos independentes, latência, perda e disponibilidade, com corroboração TCP/HTTPS básica | P0 |
| RF04 | Monitorar estados do agente, conectores, sono, reinício e ausência de coleta | P0 |
| RF05 | Exibir indicadores em tempo real, histórico e linha do tempo correlacionada | P0 |
| RF06 | Permitir sessão de diagnóstico Steam e reconhecer interrupções da transferência | P0 |
| RF07 | Executar testes de velocidade controlados, com cancelamento e orçamento | P0 |
| RF08 | Detectar, agrupar, classificar e encerrar incidentes com evidências | P0 |
| RF09 | Exportar relatório PDF, CSV e pacote JSON auditável | P0 |
| RF10 | Mapear conexões TCP e respectivos processos e destinos, com limitações explícitas | P0 |
| RF11 | Coletar métricas por conexão/processo quando suportadas e autorizadas | P1 |
| RF12 | Medir DNS e fases avançadas de TCP/HTTPS, latência em carga e testes de fluxo único/múltiplo | P1 |
| RF13 | Registrar traceroute IPv4/IPv6, alterações observáveis de caminho e ASN quando resolvível | P1 |
| RF14 | Realizar teste LAN com servidor iPerf3 previamente autorizado | P1 |
| RF15 | Comparar sessões Steam A/B com parâmetros e condições documentados | P1 |
| RF16 | Aprender baseline por rede, interface, destino e faixa horária | P1 |
| RF17 | Gerenciar retenção, exportação, backups e restauração | P0 |
| RF18 | Comparar múltiplos computadores autorizados e receber agentes autenticados | P2 |
| RF19 | Integrar modem/roteador por protocolo oficial e somente leitura, quando disponível | P2 |

### 3.1 Casos de uso

- **UC01:** instalar e configurar. Selecionar adaptador e plano; validar permissões; iniciar monitoramento.

- **UC02:** acompanhar qualidade continuamente. Abrir o dashboard; visualizar métricas reais e estado do coletor.

- **UC03:** investigar lentidão. Selecionar data/hora ou incidente; comparar rede, CPU, disco e destino.

- **UC04:** analisar Steam. Iniciar sessão manual ou detectar atividade; registrar transferência; classificar interrupções.

- **UC05:** testar capacidade. Escolher destinos/modo; exibir consumo e interferência; executar e comparar.

- **UC06:** inspecionar rota. Selecionar destino observado; executar sondas em frequência limitada; comparar caminhos.

- **UC07:** compartilhar evidências. Definir período; revisar campos; anonimizar; gerar exportação.

- **UC08:** manter o aplicativo. Verificar saúde do serviço, ajustar limites, pausar e atualizar sem perder evidências.

## 4. Arquitetura lógica e tecnológica

### 4.1 Estratégia

Monólito modular com separação de domínio, casos de uso, infraestrutura e apresentação. O agente residente deve operar mesmo com a interface fechada e sem Internet. A arquitetura admite migração futura para múltiplos agentes sem dependência de uma nuvem.

A primeira versão será local, com **C#/.NET LTS suportado**, Windows Service, SQLite e interface desktop WPF com WebView2 hospedando a interface React + TypeScript + ECharts empacotada. O canal local será uma API IPC versionada por named pipe, sem porta HTTP aberta no caso padrão. Esta decisão refina a sugestão anterior de API local: evita expor um serviço de administração da máquina ao navegador ou à LAN. A API pode receber um adaptador HTTP autenticado na evolução distribuída.

A versão exata do SDK, runtime, pacotes e ferramentas deve ser congelada na aprovação do ambiente. Não usar dependências preview em produção.

```mermaid
flowchart TD
  UI["Interface desktop: React / WebView2"] --> BR["Host desktop e bridge tipada"]
  BR --> IPC["API local IPC / named pipe"]
  IPC --> APP["Casos de uso"]
  APP --> DOM["Domínio: métricas, sessão, incidentes"]
  SVC["Windows Service"] --> SCH["Agendador e orçamentos"]
  SCH --> COL["Coletores passivos"]
  SCH --> PRB["Sondas e testes ativos"]
  COL --> Q["Fila limitada / normalização"]
  PRB --> Q
  Q --> STORE["Persistência SQLite"]
  Q --> ENG["Motor de regras"]
  ENG --> STORE
  APP --> STORE
  APP --> EXP["Exportação"]
  COL --> OS["APIs Windows e metadados Steam"]
  PRB --> NET["Gateway / destinos autorizados"]
```

### 4.2 Responsabilidades e contratos internos

| Componente | Responsabilidade | Não deve fazer |
| --- | --- | --- |
| Domain | Entidades, medidas, regras e estados | Acessar Windows, arquivos ou rede |
| Application | Orquestrar coleta, sessão, consultas e exportação | Renderizar UI |
| WindowsAdapter | Ler APIs locais, processos, contadores, interface e relógio | Decidir culpa do incidente |
| ProbeAdapter | ICMP, DNS, TCP, HTTPS, rota, transferência e LAN | Executar testes sem orçamento |
| SteamAdapter | Identificar processos, conexões e metadados disponíveis | Modificar jogos ou capturar payload |
| Persistence | Repositórios, transações, migrações e retenção | Alterar fatos coletados |
| Diagnostics | Aplicar regras versionadas e emitir evidências | Inventar métricas faltantes |
| ServiceHost | Hospedar workers, inicialização, recuperação e IPC | Exigir UI aberta |
| Desktop | Painéis, configurações, acessibilidade e ações | Escrever diretamente no banco |
| Export | Gerar PDF e dados estruturados, com privacidade | Reenviar dados sem autorização |

### 4.3 Organização planejada do repositório

- src/NetworkMonitor.Domain

- src/NetworkMonitor.Application

- src/NetworkMonitor.Infrastructure.Windows

- src/NetworkMonitor.Infrastructure.Network

- src/NetworkMonitor.Infrastructure.Storage

- src/NetworkMonitor.Service

- src/NetworkMonitor.Desktop

- src/NetworkMonitor.WebUI

- src/NetworkMonitor.Export

- tests/Unit, Integration, E2E, Performance

- docs/architecture, adr, requirements, flows, api, validation

- installer/, scripts/ (somente scripts de instalação, atualização e desenvolvimento aprovados)

Regra de dependência: adaptadores dependem dos contratos da aplicação; domínio não conhece infraestrutura. Testes usam relógio, sondas e coletores simuláveis.

### 4.4 Decisões arquiteturais (ADRs)

| ADR | Decisão | Motivo |
| --- | --- | --- |
| ADR-001 | Windows primeiro | APIs nativas e cenário atual |
| ADR-002 | Serviço residente separado da UI | Coleta contínua |
| ADR-003 | SQLite local com WAL e escritor único | Persistência simples e consultas concorrentes |
| ADR-004 | IPC local por named pipe com ACL | Menor superfície de exposição |
| ADR-005 | Métricas normalizadas com qualidade e origem | Evidência auditável |
| ADR-006 | Regras determinísticas, versionadas | Explicabilidade e testes |
| ADR-007 | Testes ativos limitados e opt-in | Não interferir no problema |
| ADR-008 | Coleta de metadados, sem payload | Privacidade |
| ADR-009 | Interface desacoplada e assets locais | Funcionar offline |
| ADR-010 | Coleta privilegiada opcional | Menor privilégio |
| ADR-011 | Agentes remotos apenas na P2 | Evitar complexidade prematura |

## 5. Fluxo do ciclo de vida do serviço

### 5.1 Inicialização e recuperação

```mermaid
flowchart TD
  A(["Inicialização do Windows"]) --> B["Iniciar serviço"]
  B --> C["Carregar configuração e abrir banco"]
  C --> D{"Configuração e banco válidos?"}
  D -- "Não" --> E["Registrar erro e operar em modo degradado"]
  E --> F["Tentar recuperação limitada / informar UI"]
  F --> C
  D -- "Sim" --> G["Detectar interfaces, rota e permissões"]
  G --> H["Criar sessão do coletor e perfis de rede"]
  H --> I["Iniciar coletores e sondas leves"]
  I --> J{"Rede ou ambiente mudou?"}
  J -- "Sim" --> K["Fechar época de rede, marcar lacuna e redescobrir"]
  K --> G
  J -- "Não" --> L["Normalizar, persistir e avaliar regras"]
  L --> M{"Parada solicitada?"}
  M -- "Não" --> J
  M -- "Sim" --> N["Cancelar testes, drenar fila e fechar banco"]
  N --> O(["Serviço parado"])
```

Estados do serviço: STARTING → RUNNING ↔ DEGRADED → STOPPING → STOPPED; FAULTED se falha fatal. Modo DEGRADED preserva coletores independentes. O serviço não reinicia em laço sem backoff; o Service Control Manager pode recuperá-lo conforme política instalada.

Ao detectar suspensão, troca de interface, alteração do gateway, VPN, reinício, mudança de relógio ou perda de privilégios, criar evento próprio. Não classificar a ausência de amostras durante suspensão ou desligamento como indisponibilidade de Internet.

### 5.2 Pipeline de coleta e persistência

```mermaid
flowchart TD
  A["Tick monotônico do agendador"] --> B["Selecionar coletores devidos"]
  B --> C["Coletar com timeout e cancelamento"]
  C --> D{"Amostra válida?"}
  D -- "Sim" --> E["Normalizar unidades, origem e qualidade"]
  D -- "Não" --> F["Gerar estado de erro, timeout ou indisponível"]
  E --> G["Fila limitada, sequência e época de rede"]
  F --> G
  G --> H["Persistir em lote transacional"]
  H --> I{"Persistência OK?"}
  I -- "Não" --> J["Retentativa limitada / registrar perda de amostras"]
  I -- "Sim" --> K["Atualizar agregados e janela de regras"]
  K --> L["Publicar atualização e incidente"]
  J --> M["Expor saúde degradada"]
  L --> A
  M --> A
```

Cada coleta é isolada; timeout ou exceção de um adaptador não interrompe os outros. O agendador usa relógio monotônico para duração e UTC para registro. Os timestamps exibidos usam o fuso local configurado. Fila com limite; em pressão de memória, priorizar eventos, incidentes e amostras essenciais, registrar quantas foram descartadas e nunca bloquear indefinidamente.

## 6. Catálogo de métricas e aquisição

### 6.1 Monitoramento passivo

| Métrica | Unidade / cadência proposta | Origem e interpretação |
| --- | --- | --- |
| Tráfego RX/TX da interface | Mbps / 1 s | Deltas dos contadores de bytes do adaptador; inclui protocolos/tráfego local |
| Link negociado RX/TX | Mbps / 5 s e mudança | Interface Windows; não é velocidade de Internet |
| Estado e tipo de interface | estado / evento + 5 s | Operacional, Ethernet, Wi-Fi, VPN, virtual |
| Erros e descartes RX/TX | delta / 5 s | Contadores de adaptador; disponibilidade depende do driver |
| Wi-Fi | RSSI ou sinal, banda, canal, taxas / 5–15 s | Somente se a interface disponibilizar dados |
| CPU total e por núcleo | % / 1 s | Contadores de sistema; saturação de um núcleo é relevante |
| CPU por processo observado | % normalizado / 1–5 s | PID + horário de início evitam confundir PIDs reutilizados |
| Memória / pressão | MiB, % / 5 s | Uso e disponibilidade; paginação quando obtível |
| Disco por volume relevante | MiB/s, ms, fila, % atividade / 1 s | Associação ao volume da biblioteca Steam quando confirmada |
| Conexões TCP | endpoints, estado, PID / 5 s | Snapshot IPv4/IPv6; não representa por si só bytes por processo |
| TCP retransmissões | delta/rate / 5 s | Estatística global; por conexão apenas se coletor suportado |
| Fluxo específico de aplicação | bytes/s e qualidade / 1–5 s | ETW ou estatísticas TCP quando suportadas; caso contrário desconhecido/estimado |
| Eventos locais | timestamp / evento | Suspensão, link, troca de rede, falhas de coleta |

APIs preferenciais: interfaces e estatísticas por APIs Win32/IP Helper (como GetIfEntry2) e bibliotecas .NET; conexões por GetExtendedTcpTable ou equivalente; CPU e disco por contadores de desempenho e APIs de processos. Prototipar permissões e disponibilidade antes de fixar coletores. Estatísticas TCP estendidas e ETW são opcionais, com escopo explícito e sem payload. Não supor que todos os protocolos de uma aplicação sejam TCP.

O cálculo de tráfego deve usar o intervalo real: (delta de bytes × 8) ÷ duração em segundos ÷ 1.000.000. Se o contador diminuir por reset, a amostra derivada é inválida. O período de uso é registrado efetivamente; não se presume que todos os ticks durem exatamente um segundo.

### 6.2 Sondas ativas

| Tipo | Cadência inicial | Resultado |
| --- | --- | --- |
| Gateway ICMP, se responder | 1 s | RTT e respostas |
| Três destinos externos independentes | 5 s por destino, escalonados | RTT, sucesso e perda ICMP por destino |
| DNS para resolver configurado | 60 s | Tempo, erro, resultado A/AAAA e modo cache identificado quando possível |
| TCP para serviço permitido | 30–60 s | Conexão, duração e erro |
| HTTPS de baixo volume | 60 s | DNS quando separável, TCP/TLS, TTFB, status e duração |
| Traceroute | Manual ou incidente com cooldown ≥ 5 min | Saltos respondentes, RTT, família IP e destino |
| Speedtest / transferência | Manual; agenda opt-in | Taxa útil, volume, destino, fluxos, protocolo e contexto |
| iPerf3 LAN | Manual e autorizado | Capacidade LAN por direção, tratamento de retransmissões se exibidas |

Para cada sonda, registrar parâmetros, timeout, destino solicitado e endereço efetivo, família IP, interface/rota quando conhecida, resultado e tamanho/amostras. Os destinos de terceiros precisam aceitar o tipo de teste escolhido. Respeitar limites publicados; sem varreduras, sondas agressivas ou downloads massivos não autorizados.

Resolutores IP públicos podem servir como alvos de conectividade ICMP quando permitem, mas não devem ser usados como servidores de teste de banda. O conjunto de alvos deve ser configurável: pelo menos três destinos em infraestruturas independentes e, quando possível, uma referência da operadora. Serviços sem suporte a ICMP são testados com uma sonda autorizada TCP/HTTPS; o resultado não é rotulado como perda ICMP.

### 6.3 Qualidade e normalização

| Estado | Significado |
| --- | --- |
| VALID | Medição válida com método conhecido |
| TIMEOUT | Sonda iniciada que não respondeu dentro do limite |
| ERROR | Falha de execução ou protocolo |
| NOT_SUPPORTED | Recurso ou métrica indisponível |
| SKIPPED | Sonda deliberadamente não executada: pausa, orçamento, tráfego |
| ESTIMATED | Inferência, não medição direta |
| STALE | Valor anterior fora da janela de atualidade |

**Importante:** timeout ICMP é observação de ausência de resposta, não prova isolada de descarte de tráfego de usuário. Um valor ausente é nulo, nunca zero. Não interpolar amostras para produzir diagnósticos.

Perda ICMP = timeouts ÷ sondas ICMP efetivamente enviadas × 100, excluindo SKIPPED e falhas locais de execução. Exibir número de amostras e intervalo. Jitter operacional = média das diferenças absolutas entre RTTs sucessivos válidos, separados por lacunas; registrar método. Latência: mediana, p95 e máximo com número de respostas; não combinar LAN, WAN e destinos diferentes em uma única média.

## 7. Estratégia de monitoramento e conectividade

O agente monitora gateway, múltiplos destinos e observações TCP/HTTPS. Evita a conclusão falsa de falta de Internet quando um único destino bloqueia ICMP.

```mermaid
flowchart TD
  A["Nova rodada de observação"] --> B{"Interface ativa e coleta saudável?"}
  B -- "Não" --> C["Evento local ou lacuna de coleta"]
  B -- "Sim" --> D{"Gateway responde ou há evidência local alternativa?"}
  D -- "Não" --> E{"Destinos externos respondem?"}
  E -- "Sim" --> F["Gateway pode não responder ICMP: manter observação"]
  E -- "Não" --> G["Suspeita local / gateway; confirmar por outro dispositivo"]
  D -- "Sim" --> H{"Múltiplos destinos independentes falham?"}
  H -- "Sim" --> I["Confirmar TCP/HTTPS e estado de interface"]
  I --> J{"Falha corroborada?"}
  J -- "Sim" --> K["Incidente de conectividade externa provável"]
  J -- "Não" --> L["Sinal ICMP isolado / inconclusivo"]
  H -- "Não" --> M{"Um destino específico degrada?"}
  M -- "Sim" --> N["Analisar destino e rota; manter demais como controle"]
  M -- "Não" --> O["Conectividade normal nos alvos observados"]
  C --> P["Persistir evidência"]
  F --> P
  G --> P
  K --> P
  L --> P
  N --> P
  O --> P
```

Conectividade será apresentada por escopo (local, externo geral, destino específico, DNS), não como uma simples luz verde/vermelha. O monitoramento externo a cada 5 s pode não detectar interrupções menores que o intervalo de sondagem. O tráfego local a cada 1 s e eventos de interface complementam essa limitação.

Não inferir recuperação durante intervalos sem observação; abrir/encerrar eventos com incerteza temporal proporcional à cadência. Armazenar primeiro e último ponto observado e duração estimada.

## 8. Testes de capacidade e desempenho

### 8.1 Método WAN

Testes de velocidade devem informar exatamente o que mediram: taxa útil no destino/teste, não uma medida absoluta da última milha.

- Executar fluxo único e múltiplos fluxos em métodos separados. Compará-los com o mesmo destino, família IP e condições quando possível.

- Usar endpoints de medição oficialmente disponibilizados ou sob controle do usuário. Provedores de teste serão adaptadores; termos de uso, compatibilidade, disponibilidade e capacidade do servidor devem ser validados antes da implementação.

- Medir download por bytes efetivamente recebidos ÷ tempo monotônico da janela útil. Não gravar o arquivo de teste no disco; consumir em buffer limitado e descartar.

- Medir upload somente em endpoint autorizado, registrando bytes enviados e critério de confirmação do servidor quando disponível.

- Medir latência antes, durante e depois; distinguir latência ociosa e sob carga. Comparar por destino.

- Registrar aquecimento, duração útil, volume, fluxos, servidor, HTTP status, conexão física, CPU, disco, tráfego concorrente e interrupções.

- Impor timeout, máximo de bytes e cancelamento. Sinalizar amostra curta, truncada, saturação local, transferência concorrente ou servidor incapaz como limitação.

- Não executar transmissão em paralelo com outro teste pesado. Um perfil de teste controlado poderá ser autorizado durante uma sessão Steam apenas para experimento explicitamente marcado como interferente.

### 8.2 Orçamento de tráfego

Proposta conservadora: agenda de banda desativada por padrão; download manual até 1 GB por destino/teste, upload até 250 MB, duração útil pretendida de 5–10 s e orçamento total inicial de 2 GB por sessão. Limites configuráveis, exibidos antes de executar. Se um limite impedir janela adequada, marcar resultado parcial em vez de extrapolar.

A 700 Mbps, 10 s em capacidade teórica equivalem a aproximadamente 875 MB transferidos. Por isso não executar speedtests de minuto a minuto.

### 8.3 Fluxo de teste controlado

```mermaid
flowchart TD
  A(["Usuário solicita teste"]) --> B["Selecionar modo, destino, duração e orçamento"]
  B --> C["Validar endpoint, rede, autorização e espaço"]
  C --> D{"Condições e orçamento válidos?"}
  D -- "Não" --> E["Recusar com motivo e alternativas"]
  D -- "Sim" --> F{"Steam ou tráfego concorrente elevado?"}
  F -- "Sim" --> G["Adiar ou pedir autorização para teste interferente"]
  G --> H{"Usuário autoriza?"}
  H -- "Não" --> E
  H -- "Sim" --> I["Registrar interferência e baseline"]
  F -- "Não" --> I
  I --> J["Executar teste isolado e monitorar recursos"]
  J --> K{"Cancelado, erro ou limite atingido?"}
  K -- "Sim" --> L["Parar transferência e registrar parcial"]
  K -- "Não" --> M["Calcular taxa útil, latência e estabilidade"]
  L --> N["Persistir método, dados e contexto"]
  M --> N
  N --> O["Exibir resultado com qualidade e comparabilidade"]
```

### 8.4 Método LAN e controle de variáveis

Para isolar Ethernet/Wi-Fi, executar iPerf3 somente entre computador monitorado e outro equipamento autorizado na mesma rede, com servidor preparado pelo usuário. Testar cada direção; evitar considerar a capacidade do servidor ou do cliente como ilimitada. Registrar cabo/Wi-Fi, velocidade negociada, porta, duração, fluxos e uso de CPU.

Testes A/B sugeridos: cabo em outra porta; outro dispositivo na mesma rede; conexão alternativa confiável; Wi-Fi versus Ethernet; IPv4 versus IPv6; região Steam A versus B; mesma sessão/jogo em condições comparáveis. As mudanças são ações manuais orientadas, não ações automatizadas pelo software.

## 9. Integração especializada com a Steam

### 9.1 Fontes e confiabilidade

1. Tráfego da interface selecionada (medição direta total, NÃO representa exclusivamente Steam).

2. Processos Steam identificados por caminho/assinatura observável e PID com tempo de início, não somente pelo nome.

3. Conexões identificadas por processo, IP remoto, porta, protocolo quando acessível e horário.

4. Medição por processo/conexão por ETW ou recurso TCP suportado e autorizado. Se incompleta, mostrar cobertura; não apresentar como total.

5. Logs locais da Steam disponíveis ao usuário, lidos incrementalmente e em modo somente leitura. Formato e disponibilidade não são garantia de API oficial; detector versionado, tolerante a mudanças e sem dependência crítica. Nunca coletar tokens, payload ou conteúdo do jogo.

6. Marcação manual de início, pausa e fim; entradas opcionais sobre região, jogo e configuração de limite de download.

O Windows Service pode não ter acesso aos arquivos do perfil do usuário. A integração deve usar permissões explícitas de leitura ou componente desktop não privilegiado que extraia apenas metadados necessários. A indisponibilidade de logs não impede a sessão.

### 9.2 Sessão e classificação de interrupções

Estados: IDLE → OBSERVING → TRANSFERRING ↔ INTERRUPTED/PROCESSING_SUSPECTED → COMPLETED/CANCELLED. UNKNOWN quando não há cobertura suficiente. Não inferir TRANSFERRING apenas de conexões abertas; exigir atribuição de fluxo, log confiável ou confirmação manual com tráfego contextual.

Proposta inicial de detecção: queda da taxa observada por ≥ 5 s abaixo de 10% da mediana dos 60 s anteriores de uma sessão ativa, com mínimo de 30 amostras válidas e referência anterior ≥ 10 Mbps. Pausa solicitada, instalação sem download, falta de amostras, troca de servidor e teste concorrente são eventos diferentes. Com dados apenas de interface, a queda é de tráfego do computador, atribuída à sessão com confiança limitada.

### 9.3 Fluxograma Steam

```mermaid
flowchart TD
  A["Sessão iniciada ou atividade Steam detectada"] --> B["Identificar fontes, cobertura e contexto"]
  B --> C{"Transferência atribuível ou sessão confirmada?"}
  C -- "Não" --> D["Observar; atribuição desconhecida"]
  C -- "Sim" --> E["Registrar rede, disco, CPU, conexões e sondas"]
  E --> F{"Queda de transferência persistente?"}
  F -- "Não" --> G["Continuar sessão"]
  G --> E
  F -- "Sim" --> H{"Pausa ou etapa de instalação confirmada?"}
  H -- "Sim" --> I["Registrar atividade esperada, sem falha de rede"]
  H -- "Não" --> J{"Disco ou CPU saturados e correlacionados?"}
  J -- "Sim" --> K["Gargalo de processamento/armazenamento provável"]
  J -- "Não" --> L{"Alvos externos também degradados?"}
  L -- "Sim" --> M["Investigar LAN e conectividade externa"]
  L -- "Não" --> N{"Só destino Steam apresenta evidência anômala?"}
  N -- "Sim" --> O["Suspeita de rota/CDN específica"]
  N -- "Não" --> P["Causa inconclusiva; solicitar teste comparativo"]
  I --> Q["Persistir incidente ou evento com evidências"]
  K --> Q
  M --> Q
  O --> Q
  P --> Q
  D --> E
  Q --> R{"Sessão terminou?"}
  R -- "Não" --> E
  R -- "Sim" --> S["Resumo comparativo e histórico"]
```

### 9.4 Métricas do relatório por sessão

Período, fonte da taxa (direta por aplicação, estimada, interface ou desconhecida), total transferido quando mensurável, média sobre tempo ativo observado, mediana, p95, pico em janela definida, eventos de interrupção, tempo sem progresso observável, CPU/disco simultâneos, destinos observados, disponibilidade externa, perfil de rede, testes concorrentes e fatores de confusão.

Exibir taxa instantânea e média com unidades. A média de sessão não exclui pausas silenciosamente: mostrar média em tempo total observado e média em janelas ativas separadamente. Mudanças de servidor e uso de múltiplas conexões são registradas, mas não equivalem automaticamente à mudança de região.

## 10. Roteamento e diagnóstico de caminho

O módulo Route Analyzer coleta caminhos observáveis para servidores independentes e endpoints Steam conhecidos que possam ser sondados, manualmente ou quando um incidente justifica investigação.

- Registrar origem, destino lógico, IP realmente sondado, IPv4/IPv6, método, timestamp, interface, máximo de saltos e timeout.

- Usar mecanismo de traceroute limitado (equivalente a tracert) e ferramenta de perda por hop somente quando permitida. Não depender do texto localizado de utilitários, salvo adaptador dedicado com testes de parser.

- Reter a sequência de endereços respondentes, RTT por amostra, saltos não respondentes e conclusão do destino.

- Calcular fingerprint de caminho com família IP e saltos observados, sem inventar nós ausentes.

- ASN/titular via base ou serviço autorizado, opcional; guardar fonte, timestamp e classificação desconhecida quando ausente.

- Comparar somente destinos equivalentes e caminhos observáveis; mudanças podem refletir balanceamento ECMP e não falha.

- ICMP pode usar caminhos diferentes do fluxo TCP/UDP real, e routers intermediários podem limitar respostas. Perda em hop intermediário com destinos posteriores normais não prova problema de encaminhamento. Degradação persistente até o destino é pista, não prova de quem é responsável.

### Fluxo de análise de rota

```mermaid
flowchart TD
  A["Destino selecionado ou incidente"] --> B{"Destino sondável e cooldown disponível?"}
  B -- "Não" --> C["Marcar não executado e explicar"]
  B -- "Sim" --> D["Executar rota limitada IPv4 ou IPv6"]
  D --> E["Registrar saltos, RTT, não respostas e destino"]
  E --> F{"Destino final respondeu?"}
  F -- "Não" --> G["Resultado incompleto; combinar TCP/HTTPS"]
  F -- "Sim" --> H["Comparar com histórico equivalente"]
  H --> I{"Anomalia persiste até o destino?"}
  I -- "Não" --> J["Sem evidência de perda de trânsito no teste"]
  I -- "Sim" --> K["Suspeita de degradação de caminho"]
  G --> L["Armazenar rota e limitações"]
  J --> L
  K --> L
```

## 11. Motor de diagnóstico e regras de negócio

### 11.1 Estratégia

O motor é determinístico, executado a cada nova janela. Usa regras versionadas e produz uma lista de hipóteses, com evidências favoráveis, contrárias e ausentes. Uma hipótese não é uma afirmação causal. O sistema sempre pode concluir INCONCLUSIVO.

As regras abaixo são limiares iniciais propostos, não resultados medidos nem requisitos impostos à operadora. Devem ser calibrados e configuráveis. Falhas do coletor não entram como perda de rede.

### 11.2 Regras iniciais

| Código | Condição inicial para candidato a incidente | Resultado / contraevidência |
| --- | --- | --- |
| RN01 | Interface inativa, negociação reduzida ou erros crescentes | Local; validar troca de interface, sono e hardware |
| RN02 | Gateway antes responsivo falha em ≥ 3 sondas consecutivas e destinos externos falham | Suspeita LAN/gateway; não distinguir dispositivo sozinho |
| RN03 | Gateway saudável e ≥ 2 destinos independentes falham em 3 rodadas de 5 s, corroboradas por TCP/HTTPS | Conectividade externa provável, sem atribuir operadora específica |
| RN04 | Perda ICMP ≥ 5% por destino em 5 min, ≥ 40 sondas, com repetição/corroboradores | Degradação observada; se só ICMP, confiança baixa |
| RN05 | p95 RTT externo > max(2 × p95 baseline, baseline + 30 ms) por ≥ 60 s, amostra suficiente | Latência anormal em destino; comparar gateway e carga |
| RN06 | Latência sob carga aumenta ≥ 30 ms em comparação pareada, com carga demonstrada | Congestionamento/filas prováveis; não localizar sozinho |
| RN07 | Queda Steam conforme sessão e disco relevante ativo ≥ 90% com fila/latência elevada por ≥ 10 s | Armazenamento provável; exigir correlação temporal |
| RN08 | Queda Steam e CPU/núcleo/threads relevantes saturados por ≥ 10 s | Processamento provável; CPU total baixa não descarta núcleo saturado |
| RN09 | Queda Steam e demais controles normais, com evidência específica de destino | CDN/rota/aplicação como hipóteses; sem evidência direta desconhecido |
| RN10 | Transferências independentes baixas em dois dispositivos cabeados, mesmos horários, capacidade LAN adequada | Infraestrutura compartilhada/WAN mais provável |
| RN11 | DNS falha mas conexão por IP autorizada funciona | Problema de resolução provável; distinguir cache e falha remota |
| RN12 | Teste ativo concorrente, VPN, suspensão, troca de rede ou falta de cobertura | Resultado contaminado ou inconclusivo; registrar contexto |
| RN13 | Teste controlado abaixo de 70% da referência configurada em 2 ou mais destinos, repetido em condições válidas | Capacidade abaixo da referência observada; não comprova descumprimento contratual |

RN07 considera disponibilidade e semântica do contador de atividade; porcentagem isolada não basta. RN13 usa inicialmente o plano de 700 Mbps ou baseline configurado, com teste explícito de pico/capacidade, nunca o tráfego passivo.

RN04 só avalia a janela se houver cobertura mínima e alvos historicamente responsivos. RN05 requer baseline válido, ≥ 10 RTTs válidos na janela de 60 s e quantidade mínima definida no baseline. RN06 exige latência ociosa e sob carga coletadas no mesmo destino, com pelo menos 5 amostras válidas por condição; durante teste autorizado, usar sondas leves em intervalo de até 1 s se permitido pelo endpoint e orçamento. Medições com cobertura insuficiente aparecem como parciais.

### 11.3 Baseline e severidade

Baseline por dispositivo + época/perfil de rede + interface + destino + família IP + método + condição de carga. Começar com limites fixos; após ≥ 48 h de observação válida e ≥ 200 amostras válidas por segmento, calcular mediana, p95 e dispersão robusta, excluindo testes interferentes, lacunas e ocorrências conhecidas. A faixa horária só será ativada quando tiver cobertura suficiente.

Classificação de severidade:

- Informativo: alteração de rota ou contexto sem degradação corroborada.

- Aviso: degradação persistente ou repetida com impacto possível.

- Crítico: indisponibilidade corroborada ou degradação forte e sustentada.

- Indeterminado: insuficiência de dados; não tratar como normal.

Confiança heurística, não probabilidade estatística: **alta** quando há ao menos duas fontes independentes coerentes, sem contradição relevante e cobertura adequada; **moderada** com evidências coerentes de uma fonte e algum controle; **baixa** com um indício isolado; **inconclusiva** se faltar dado essencial ou houver contradição. Não elevar confiança automaticamente por múltiplas métricas derivadas do mesmo contador.

### 11.4 Fluxograma de decisão

```mermaid
flowchart TD
  A["Janela temporal sincronizada"] --> B{"Dados válidos e cobertura suficiente?"}
  B -- "Não" --> C["Hipótese inconclusiva + dados faltantes"]
  B -- "Sim" --> D["Avaliar regras locais, WAN, destino, aplicação"]
  D --> E["Gerar hipóteses e evidências favoráveis"]
  E --> F["Identificar contraevidências e fatores de confusão"]
  F --> G{"Evidência independente corrobora?"}
  G -- "Sim" --> H["Aumentar confiança conforme regra"]
  G -- "Não" --> I["Manter baixa/moderada ou inconclusiva"]
  H --> J["Classificar severidade e escopo"]
  I --> J
  C --> J
  J --> K["Vincular ao incidente e sugerir próximo teste"]
  K --> L["Salvar versão da regra, janela e referências às amostras"]
```

### 11.5 Ciclo de vida de incidentes

CANDIDATE → OPEN → RECOVERING → CLOSED. CANDIDATE pode voltar a NORMAL sem abrir ocorrência; OPEN pode receber novas hipóteses; RECOVERING volta a OPEN se piorar; CLOSED é imutável quanto às evidências originais, com revisão registrada separadamente. Proposta de histerese: 3 rodadas válidas para abrir falha persistente e 3 rodadas saudáveis para recuperar; regras de sessão mantêm suas janelas específicas. Incidentes correlacionados próximos são vinculados ao mesmo evento raiz hipotético, sem apagar os eventos individuais.

Um alerta não deve disparar a cada amostra. Deduplicação por dispositivo, época de rede, escopo, destino e família de regra; cooldown configurável. Alertas locais opcionais por severidade. A resolução manual registra justificativa sem alterar as métricas.

### Fluxograma de incidente

```mermaid
flowchart TD
  A(["Normal"]) --> B{"Anomalia candidata?"}
  B -- "Não" --> A
  B -- "Sim" --> C["CANDIDATE: acumular evidências"]
  C --> D{"Critério de persistência atingido?"}
  D -- "Não" --> X{"Anomalia ainda presente?"}
  X -- "Sim" --> C
  X -- "Não" --> A
  D -- "Sim" --> E["OPEN: registrar impacto e hipóteses"]
  E --> F{"Janela saudável?"}
  F -- "Não" --> E
  F -- "Sim" --> G["RECOVERING"]
  G --> H{"Recuperação confirmada?"}
  H -- "Não" --> Y{"Voltou a falhar?"}
  Y -- "Sim" --> E
  Y -- "Não" --> G
  H -- "Sim" --> I["CLOSED: fixar evidências e duração observada"]
  I --> A
```

## 12. Modelo de dados e armazenamento

### 12.1 Princípios

SQLite local, WAL, um escritor serializado e leitores com consultas limitadas. Usar tabelas específicas por família de métricas, evitando uma linha por atributo por segundo. As medidas originais são append-only, exceto expurgo configurado; os agregados e hipóteses podem ser reconstruídos.

PKs internas UUID ou inteiros monotônicos conforme volume; chaves externas habilitadas. Tempos UTC em epoch_ms inteiro, tempo monotônico associado a boot/session; janelas [início, fim). Todo registro de medida inclui device_id, collector_session_id, network_epoch_id quando aplicável, observed_at_utc, quality, source/version e sequência, evitando misturar redes. Para dados não válidos, valor numérico nulo e estado/erro separado.

### 12.2 Entidades, campos e cardinalidades

| Tabela | Campos principais e finalidade |
| --- | --- |
| devices | id, label, platform, agent_version, created_at, last_seen |
| collector_sessions | id, device_id, boot_id, start/end_utc, stop_reason, clock_status, version |
| network_profiles | id, device_id, label, type, gateway_fingerprint, created_at |
| network_epochs | id, session_id, profile_id, started_at, ended_at, change_reason |
| interfaces | id, device_id, interface_guid/luid, name, type, status, first/last_seen |
| targets | id, label, host, port, family_preference, probe_types, consent/authorization, enabled |
| host_samples | id, session_id, epoch_id, at, cpu_total, cpu_max_core, memory_used, memory_available, quality |
| interface_samples | id, interface_id, session/epoch, at, rx_bytes, tx_bytes, rx_bps, tx_bps, link_rx_bps, link_tx_bps, errors/discards, signal, quality |
| disk_samples | id, device_id, volume_id, at, read/write_bps, activity_pct, read/write_latency_ms, queue, quality |
| process_samples | id, device_id, process_key, at, cpu_pct, memory, io_bytes_when_available, network_bytes_when_available, quality |
| probe_samples | id, epoch_id, target_id, at, type, actual_ip, family, duration_ms, status, rtt_ms, bytes, method, error |
| connection_observations | id, epoch_id, at, process_key, protocol, local/remote endpoint, state, bytes_delta_optional, source, quality |
| test_runs | id, epoch_id, target_id, mode, profile_json, requested/start/end, state, budget, bytes, throughput_bps, quality, context |
| test_intervals | id, run_id, at, bytes_delta, duration_ms, throughput_bps, latency_ms_optional |
| route_runs | id, epoch_id, target_id, actual_ip, initiated_at, completed_at, method, fingerprint, completion_status |
| route_hops | id, route_id, ordinal, sample_no, ip_nullable, rtt_ms_nullable, outcome, asn_nullable |
| app_sessions | id, device_id, epoch_id, app_type, initiated_at, started_at, ended_at, state, region_optional, attribution |
| app_session_events | id, app_session_id, at, type, source, context, quality |
| incidents | id, epoch_id, category, scope, severity, state, start, last_seen, end, confidence, rule_version |
| incident_evidence | id, incident_id, rule_id, window_start/end, source_type, observation_ref, interpretation, polarity, immutable_summary |
| aggregates_1m / aggregates_1h | scope, metric, bucket_start, count_valid, count_missing, min, max, sum, p50/p95 where computed, method_version |
| events | id, session, epoch, at, type, component, severity, sanitized_detail |
| settings | scope, key, validated_value, updated_at, revision |
| exports | id, requested_at, status, manifest_hash, date_range, anonymized, format |
| schema_migrations | version, checksum, applied_at |

Índices: (device/epoch, at), (interface/at), (target_id, type, at), (app_session_id, at), (incident state, start), (route_id, ordinal), (run_id, at). Unicidade por source/sequence/session nas famílias que podem repetir eventos. A listagem de conexões tem limite por tick, com indicador de truncamento; endpoints completos terão retenção menor e anonimização no export.

### 12.3 Relações essenciais

```mermaid
erDiagram
  DEVICES ||--o{ COLLECTOR_SESSIONS : inicia
  DEVICES ||--o{ NETWORK_PROFILES : conhece
  COLLECTOR_SESSIONS ||--o{ NETWORK_EPOCHS : segmenta
  NETWORK_PROFILES ||--o{ NETWORK_EPOCHS : contextualiza
  DEVICES ||--o{ INTERFACES : possui
  INTERFACES ||--o{ INTERFACE_SAMPLES : mede
  NETWORK_EPOCHS ||--o{ PROBE_SAMPLES : observa
  TARGETS ||--o{ PROBE_SAMPLES : recebe
  NETWORK_EPOCHS ||--o{ TEST_RUNS : executa
  TEST_RUNS ||--o{ TEST_INTERVALS : divide
  NETWORK_EPOCHS ||--o{ ROUTE_RUNS : investiga
  ROUTE_RUNS ||--o{ ROUTE_HOPS : contem
  DEVICES ||--o{ APP_SESSIONS : registra
  APP_SESSIONS ||--o{ APP_SESSION_EVENTS : possui
  NETWORK_EPOCHS ||--o{ INCIDENTS : apresenta
  INCIDENTS ||--o{ INCIDENT_EVIDENCE : suporta
```

### 12.4 Retenção, volume e integridade

Proposta: dados brutos 7 dias; conexões detalhadas 48 h; agregados de 1 min por 90 dias, de 1 h por 365 dias; incidentes e resumos de evidências por 365 dias; todos configuráveis. Limite inicial de armazenamento 2 GB com advertência em 80%, limite rígido e redução ordenada por antiguidade. Não garantir 7 dias de bruto em todas as máquinas: o volume depende de adaptadores, volumes e conexões. Se o teto conflitar com retenção, preservar incidentes e agregados, reduzir dados brutos, notificar e registrar expurgo.

Agregação de perda deve combinar contadores de sucessos/timeouts, não médias porcentuais. Taxas médias ponderadas por duração e cobertura. Percentis de agregados de nível superior não podem ser calculados pela média dos percentis; manter distribuição resumida/sketch validado ou marcar indisponível.

Banco: lotes de 1–2 s, transações, configuração de busy timeout, checkpoint adequado, backup consistente via mecanismo SQLite, migração versionada com backup anterior e validação de integridade. Nunca copiar apenas o arquivo principal durante WAL ativo como método de backup sem procedimento consistente. Na falha de disco, interromper escrita de forma segura e informar perdas; não mostrar verde por falta de suporte amostral.

Estimativa e teste de carga obrigatórios: a 1 s, cada série tem 86.400 observações/dia. O modelo de linha ampla e agregação reduz multiplicação por métrica. Medir tamanho real e definir política final após teste de 72 h.

## 13. Contratos de comunicação UI–serviço

### 13.1 Protocolo IPC

Named pipe com ACL restringindo a operadores locais autorizados e administrador. Mensagens UTF-8 JSON com envelope versionado, tamanho máximo inicial de 1 MiB por mensagem, leitura delimitada por length prefix, timeout e cancelamento. A UI não deve abrir o arquivo SQLite.

Exemplo de requisição (estrutura conceitual, não código implementado):

```json
{
  "version": "1",
  "requestId": "a1b2c3",
  "method": "metrics.query",
  "params": {
    "deviceId": "device-local",
    "fromUtc": "2026-12-17T23:00:00Z",
    "toUtc": "2026-12-17T23:15:00Z",
    "series": [
      "interface.rx_bps",
      "host.cpu_pct"
    ],
    "resolution": "5s",
    "limit": 2000
  }
}
```

```json
{
  "version": "1",
  "requestId": "a1b2c3",
  "ok": true,
  "result": {
    "resolution": "5s",
    "coverage": 0.97,
    "rows": [
      {
        "atUtc": "2026-12-17T23:00:00Z",
        "values": {
          "rx_bps": 160000000,
          "cpu_pct": 12.4
        },
        "quality": "VALID"
      }
    ],
    "nextCursor": null
  }
}
```

### 13.2 Operações

| Método | Parâmetros / finalidade |
| --- | --- |
| health.get | Estado, versão, último tick, banco, permissões, fila e coletores |
| configuration.get | Perfil atual, revisão, plano e orçamentos |
| configuration.update | Alterações permitidas, expectedRevision; validação de concorrência |
| devices.list / interfaces.list | Inventário autorizado e disponibilidade |
| targets.list / targets.upsert | Alvos com validação de método, destino e escopo |
| metrics.query | Escopo, período UTC, séries, resolução, cursor e limite |
| metrics.subscribe | Série ao vivo, sequência, heartbeat, cancelamento |
| incidents.list / incidents.get | Filtros, paginação e evidências |
| incidents.annotate | Comentário do operador, sem alterar fatos |
| tests.create / tests.get / tests.cancel | Perfil, estimativa, confirmação, estado/progresso, cancelamento |
| routes.create / routes.get / routes.list | Destino, família, execução e histórico |
| steam.sessions.start / stop / list / get | Sessão, contexto, indicadores e interrupções |
| exports.create / get / cancel | Período, filtros, formato, opção de anonimização; tarefa assíncrona |
| monitoring.pause / resume | Duração, motivo; não simular indisponibilidade |

Códigos de erro: INVALID_ARGUMENT, UNAUTHORIZED, FORBIDDEN, NOT_FOUND, CONFLICT, BUSY, BUDGET_EXCEEDED, TARGET_NOT_ALLOWED, INSUFFICIENT_DATA, NOT_SUPPORTED, TIMEOUT, STORAGE_UNAVAILABLE, INTERNAL. Retorno com código estável, mensagem PT-BR e detalhes sanitizados. Não revelar stacktrace ou caminho sensível.

Para testes/exportações, idempotencyKey evita duplicatas por duplo clique; IDs do trabalho retornados imediatamente. Cancelamento é cooperativo, exige confirmação de término por status. Consultas são limitadas a 2.000 pontos por série por resposta (proposta), com agregação adequada e cursores opacos. Versão incompatível deve mostrar atualização necessária, sem duplicar comandos.

### 13.3 Tarefas assíncronas

QUEUED → RUNNING → COMPLETED ou PARTIAL/FAILED/CANCELLED. Deferimento por tráfego/orçamento permanece QUEUED com motivo e prazo. Quando o serviço reinicia, tarefa ativa é marcada INTERRUPTED/FAILED com dados parciais; não reiniciar download pesado automaticamente sem nova autorização. Exportações podem ser refeitas sob solicitação.

Eventos em tempo real contêm seq, timestamp e topic. Após reconexão, UI solicita snapshot e reconsulta lacunas, não presume sequência contínua.

## 14. Especificação de interface e experiência do usuário

A experiência deve privilegiar o diagnóstico: hierarquia visual, consistência, fluidez e segurança. Interface em português do Brasil, com unidades explícitas, foco visível, teclado, contraste adequado e gráficos distinguíveis sem depender apenas de cor.

### 14.1 Navegação

| Tela | Conteúdo / ações |
| --- | --- |
| Visão geral | Estado por escopo (LAN/Internet/destinos/Steam), tráfego RX/TX, latência, perda, recursos, incidente atual; pausar e investigar |
| Tempo real | Gráficos sincronizados; alvo/interface; janela 5 min/15 min/1 h; seleção de ponto e zoom |
| Diagnóstico | Incidentes, linha temporal, hipóteses, evidências a favor/contra, confiança, próximos testes |
| Steam | Sessão ativa, fonte da taxa, downloads/tráfego e disco/CPU, endpoints, interrupções; iniciar/encerrar sessão |
| Testes | Escolha do método, destino, consumo estimado, pré-validação, progresso, cancelar, resultados comparativos |
| Rotas | Saltos, RTT, lacunas, família IP, comparação histórica, controle de execução |
| Computador | Interfaces, CPU, disco, memória, processos monitorados, permissões e cobertura |
| Histórico | Filtros por período, dispositivo, rede, destino; agregação e comparação |
| Relatórios | Seleção de período/incident, revisão, anonimização, PDF/CSV/JSON |
| Configurações | Plano, alvo, cadência, orçamento, retenção, privilégios, backup/restore, logs do agente |

### 14.2 Campos, validações e padrão visual

- Plano download/upload em Mbps: download inicial 700 informado pelo usuário; upload desconhecido a preencher; aceitar valor positivo com precisão de 0,1 Mbps; não presumir upload.

- Rede selecionada automaticamente pela rota padrão, com escolha manual e indicação de VPN, virtual ou múltiplas rotas.

- Alvos: nome legível, host/IP, tipo de sonda autorizado, família IP, porta quando aplicável, timeout e estado ativo. Validar formato e quantidade; bloquear endereços não permitidos pelo perfil.

- Frequência, duração, orçamento e retenção: apresentar unidades, mínimo/máximo e efeito no tráfego/armazenamento.

- Datas: seletor e timezone; intervalo válido, sem solicitar futuro silenciosamente; dados mais antigos aparecem agregados conforme retenção.

- Filtros persistem durante sessão; default último 15 min, adaptador ativo e alvos principais.

- Gráficos com eixo temporal compartilhado: tráfego (Mbps, opcional MB/s), RTT (ms), perda (% com amostras/denominador), CPU/disco (% com latência de disco em ms separada). Linhas/áreas sem misturar escalas; lacunas visíveis; tooltip com timestamp, fonte, método e qualidade.

- Mostrar valor actual, tendência e faixa de referência; não desenhar limite do plano como se fosse garantia por servidor.

- Cores funcionais: normal, aviso, crítico e desconhecido; ícone/label acompanham a cor. Sem alarmes decorativos.

- Listas longas paginadas ou virtualizadas; preservar contexto da seleção ao voltar.

### 14.3 Estados da interface

| Estado | Tratamento |
| --- | --- |
| Loading | Skeleton discreto; indicadores sem zero artificial |
| Empty | Explicar ausência de medições e ação iniciar coleta |
| Offline | Informar falta de Internet sem impedir leitura do histórico |
| Service unavailable | Reconectar com backoff; exibir instrução do serviço |
| Partial / degraded | Mostrar quais coletores não estão disponíveis |
| Stale | Exibir última atualização e ocultar rótulo de atual |
| Error | Mensagem acionável e id de suporte sanitizado |
| Busy | Exibir operação em curso e bloqueios aplicáveis |
| Cancelled | Mostrar dados parciais, se houver |
| Permission required | Explicar privilégio necessário e funcionamento alternativo |

### 14.4 Fluxo principal de investigação

```mermaid
flowchart TD
  A["Dashboard: lentidão ou alerta"] --> B["Selecionar incidente e instante"]
  B --> C["Visualizar gráficos sincronizados"]
  C --> D["Ler hipóteses, evidências e qualidade"]
  D --> E{"É preciso confirmar?"}
  E -- "Sim" --> F["Selecionar teste recomendado"]
  F --> G["Revisar consumo, contexto e autorização"]
  G --> H["Executar e anexar resultado ao incidente"]
  H --> C
  E -- "Não" --> I["Revisar relatório e dados brutos"]
  I --> J["Exportar evidências ou manter histórico"]
```

## 15. Relatórios de evidência

### 15.1 Conteúdo mínimo

1. Identificação do período, timezone, plano e versão do aplicativo/regras.

2. Dispositivo(s) identificados por pseudônimo; tipo de conexão, link negociado e perfil de rede.

3. Método, destino, IP/família quando autorizado, tipo de sonda, amostragem, tamanho e cobertura.

4. Resumo de capacidade, disponibilidade observada, perda, latência p50/p95, jitter definido e duração de incidentes.

5. Linha temporal sincronizada do incidente com CPU, disco, tráfego, gateway e alvos externos.

6. Testes WAN/LAN controlados e comparação com baseline/plano sem afirmar garantia de velocidade por destino.

7. Sessões Steam, interrupções, taxa e origem da atribuição, região informada e destinos quando permitido.

8. Hipóteses, confiança, evidências favoráveis/contrárias, fatores de confusão e lacunas.

9. Rotas observadas e limitações do método.

10. Manifesto de exportação e referências aos dados brutos, com SHA-256 dos arquivos e versão do esquema.

**PDF:** relatório humano. **CSV:** tabelas de dados por família, separador e codificação documentados, datas ISO 8601, unidades no cabeçalho; proteger contra injeção de fórmulas em campos textuais. **JSON:** pacote estruturado com esquema versionado, qualidade, contexto e evidências. O usuário escolhe compartilhar; envio automático não faz parte do escopo.

O hash permite conferir integridade do pacote exportado, não certifica autenticidade perante terceiros ou prova responsabilidade da operadora.

### Fluxo de exportação

```mermaid
flowchart TD
  A["Selecionar período, filtros e formatos"] --> B["Prévia: métricas, contexto e campos sensíveis"]
  B --> C{"Usuário confirma anonimização e exportação?"}
  C -- "Não" --> D["Cancelar sem gerar arquivo"]
  C -- "Sim" --> E["Fixar snapshot consistente"]
  E --> F["Gerar PDF / CSV / JSON"]
  F --> G["Aplicar sanitização e manifesto SHA-256"]
  G --> H{"Validação concluída?"}
  H -- "Não" --> I["Reportar erro, sem publicar arquivo inválido"]
  H -- "Sim" --> J["Salvar no destino escolhido e apresentar resultado"]
```

## 16. Segurança, privacidade e permissões

### 16.1 Modelo de ameaças

| Risco | Mitigação obrigatória |
| --- | --- |
| Processo local não autorizado envia comandos | ACL na named pipe, autenticação da identidade Windows, autorização por método, testes negativos |
| UI WebView2 abre conteúdo remoto que acessa bridge | Assets empacotados, navegação externa bloqueada, CSP, origem verificada, bridge tipada e mínima |
| Injeção em SQL | Consultas parametrizadas, limites e validação de filtros |
| Injeção em comandos de diagnóstico | APIs nativas; quando ferramenta externa indispensável usar executável fixo, argumentos estruturados, sem shell |
| Endpoint arbitrário/abuso de sondas | Allowlist por método, portas/destinos validados, orçamento, timeout, revalidação de DNS e redirecionamentos |
| Leitura indevida de logs, IP e processos | Coleta mínima por padrão; ACL no diretório de dados; anonimização e retenção |
| Escalada de privilégios do serviço | Conta dedicada/restrita, privilégio mínimo, recursos elevados opcionais e auditados |
| Exposição em LAN/Internet | IPC local e sem porta de gestão aberta na P0/P1 |
| Dependência comprometida | Versões fixadas, inventário SBOM, verificação de integridade/assinaturas, revisão e atualização |
| Arquivo exportado malicioso | Encoding, sanitização CSV, nomes/caminho validados, geração segura e escrita atômica |
| Corrupção do banco ou perda de dados | Backup consistente, migrações validadas e política de recuperação |
| Injeção via logs/nomes de processos | Tratar dados como não confiáveis, sanitizar UI/relatórios |

### 16.2 Permissões

Instalação e configuração de acesso ao serviço: administrador local. O serviço usa identidade restrita com ACL específica; operador autorizado lê e executa testes dentro dos limites configurados. Alterações de alvos privilegiados, limites máximos, permissões, configuração global ou habilitação de ETW exigem administrador. Não solicitar privilégio administrativo para abrir o dashboard se não for necessário.

Arquivos de configuração e banco em diretório de dados da aplicação com ACL. Segredos futuros protegidos via DPAPI ou armazenamento de credenciais do Windows; P0/P1 não têm credenciais remotas por padrão. Logs técnicos rotativos e sem dados sensíveis desnecessários. Atualizações só por instalador verificado, com rollback.

A telemetria padrão não sai do computador; sondas externas e testes são comunicações de rede explícitas. Nenhum agente será instalado em outro dispositivo sem autorização. Em P2, TLS/mTLS, pareamento explícito, revogação, escopo por dispositivo, proteção anti-replay e ACL no coletor central serão requisitos.

### 16.3 Privacidade de exportação

Por padrão exportar pseudônimo do dispositivo, mascarar IPs privados/identificadores, omitir nomes de usuários e caminhos completos. IPs remotos e rotas podem ser necessários à investigação; prévia permite incluí-los conscientemente. Não registrar URLs de navegação, tokens ou pacotes completos, e não compartilhar nada automaticamente.

## 17. Resiliência e requisitos não funcionais

Metas de engenharia propostas, mensuráveis em máquina Windows de referência com um adaptador ativo, sem teste pesado. Registrar configuração do hardware no benchmark.

| ID | Meta e forma de verificar |
| --- | --- |
| RNF01 | Agente em regime estável: CPU média ≤ 2% total e RAM ≤ 150 MiB durante 30 min; medir p95 e ETW separado |
| RNF02 | UI com dashboard aberto: atualizar até 2 s após leitura coletada, p95 em condições normais |
| RNF03 | Consultar 24 h agregadas: p95 ≤ 1 s com base de teste de 7 dias |
| RNF04 | Teste pesado cancelado: parar novas transferências em até 2 s, p95 |
| RNF05 | Coleta leve: sem testes de banda, manter média de tráfego de sonda ≤ 10 kbit/s por 30 min, excluir tráfego monitorado |
| RNF06 | Operar 72 h sem vazamento crescente de memória ou falhas não tratadas; validar rotação e retenção |
| RNF07 | Recuperação após queda abrupta do processo: banco íntegro, amostras perdidas identificadas, coleta retomada após serviço reiniciar |
| RNF08 | Reinício, suspensão e troca de rede não produzem falso incidente WAN por ausência de amostra |
| RNF09 | UI PT-BR, teclado, rótulos de unidade, contraste e estados vazios/erro visíveis |
| RNF10 | Falha de um coletor não desativa monitoramento independente |
| RNF11 | Limite de armazenamento e orçamento de rede aplicados, com aviso e rastreabilidade |
| RNF12 | 100% das hipóteses exibidas contêm regra/versionamento, evidência, cobertura e limitações |
| RNF13 | Sem administração remota ou captura de payload por padrão |
| RNF14 | Instalação, atualização e desinstalação limpa; preservação ou exclusão de dados mediante opção expressa |

As metas serão confirmadas ou ajustadas após benchmark inicial, não tratadas como desempenho entregue. A perda de dados em crash deve ser estimada pelo tamanho dos lotes e fila; o produto não pode prometer perda zero sem mecanismo adicional.

### 17.1 Observabilidade do próprio monitor

Heartbeat, versão, última coleta por adaptador, duração, falhas, timeout, profundidade da fila, descartes de coleta, latência do banco, uso de memória, crescimento da base, orçamento consumido, falhas IPC, atualizações e motivo de pausa. Tela Saúde do agente e log de suporte sanitizado. O monitor precisa demonstrar quando foi incapaz de medir, não apenas quando a rede parece ruim.

## 18. Estratégia de testes e critérios de aceite

Testes unitários de cálculos, regras e máquinas de estados; integração com SQLite, adaptadores Windows, IPC e exportadores; testes de contrato, E2E da UI, segurança e desempenho. Usar simulador para reproduzir históricos com relógio injetável e sondas fictícias. Experimentos de falha da rede apenas em ambiente de teste autorizado; não degradar a rede real sem autorização.

| ID | Cenário / critério observável |
| --- | --- |
| CA01 | Serviço inicia após boot, funciona com UI fechada e retoma após restart |
| CA02 | Dados RX/TX em Mbps correspondem aos deltas e timestamps; reset não gera tráfego negativo |
| CA03 | Amostra ausente aparece como lacuna, nunca zero; sono é evento próprio |
| CA04 | Gateway que bloqueia ICMP, mas Internet funcional: não declarar falha LAN |
| CA05 | Dois alvos independentes falham e TCP/HTTPS corroboram: incidente externo com incerteza de responsabilidade |
| CA06 | Apenas hop intermediário não responde e destino normal: nenhuma atribuição de falha a esse hop |
| CA07 | Simulação Steam com disco saturado gera hipótese local; não atribui ISP automaticamente |
| CA08 | Interface total sem atribuição Steam mostra fonte e limitação, não velocidade Steam medida |
| CA09 | Desempenho reduzido só em destino específico preserva hipóteses CDN, rota, aplicação; não escolhe arbitrariamente |
| CA10 | Speedtest em sessão de download é adiado ou exige confirmação; flag de interferência e orçamento constam |
| CA11 | Cancelamento e orçamento interrompem transferências; resultado parcial não é promovido a completo |
| CA12 | Três rodadas saudáveis encerram incidente corroborado; sem duplicar eventos a cada amostra |
| CA13 | Consultas de histórico preservam timestamps, resoluções, amostras e unidade; filtros corretos |
| CA14 | Exportação PDF/CSV/JSON contém metodologia, período, cobertura e manifesto válido |
| CA15 | Acesso de processo sem autorização ao IPC é rejeitado; bridge bloqueia origem não confiável |
| CA16 | SQL e argumentos maliciosos rejeitados; CSV não executa fórmulas de campos importados |
| CA17 | Banco chega ao limite: retenção funciona, alerta emitido, evidências prioritárias preservadas quando possível |
| CA18 | Crash durante lote e atualização: recuperação íntegra ou diagnóstico explícito, sem mascarar lacunas |
| CA19 | Remover permissão ETW/Steam logs não derruba serviço e mostra NOT_SUPPORTED/ERROR adequadamente |
| CA20 | Teste comparativo em duas máquinas registra identidades e períodos sem mesclar amostras |
| CA21 | Atualização incompatível de API é tratada sem enviar operação duplicada |
| CA22 | Cumpre metas RNF após teste de carga e 72 h de coleta; desvios documentados e aprovados |

### 18.1 Rastreabilidade mínima

RF01–RF05 → CA01–CA05, CA13, CA18; RF06 e RF10–RF11 → CA07–CA09, CA19; RF07 e RF12 → CA10–CA11; RF08 → CA05–CA09, CA12; RF09 e RF17 → CA14, CA16–CA18; RF13 → CA06 e CA09; RF14–RF16 → CA09–CA11, CA13, CA20; RF18–RF19 → novos testes de integração e autorização em P2. Segurança transversal → CA15–CA16, CA21. Todos RF → CA22.

## 19. Matriz de experimentos diagnósticos

| Experimento | Controle | Interpretação desejada |
| --- | --- | --- |
| Coleta ociosa por 15 min | Gateway e alvos externos, sem tráfego pesado | Baseline preliminar |
| Download Steam real por 15–30 min | Mesma rede, telemetria contínua, sem speedtest concorrente | Correlação das quedas com CPU, disco e sondas |
| Teste WAN fora do download | Destinos independentes; fluxo único/múltiplo em condições pareadas | Capacidade observada versus destino específico |
| Teste local iPerf3 | Outro host autorizado e conexão conhecida | Evidência de capacidade LAN |
| Repetir Steam em outro PC | Mesmo período aproximado, região, rede e configuração registrada | Distinguir dispositivo de infraestrutura compartilhada |
| Comparar região Steam | Mesmo PC e condições comparáveis, alterada manualmente | Evidência sobre caminho/CDN regional |
| Comparar conexão alternativa | Mesmo PC, condição de rede documentada | Indício de diferença entre acessos |
| Coleta 72 h | Sem speedtest agendado por padrão | Padrão de horário, falhas e qualidade do agente |

Experimentos devem registrar fatos e variáveis que não puderam ser controladas (jogo, tamanho, cache, carga, servidor, horário, Wi-Fi, VPN). Comparações A/B não são provas causais definitivas quando o destino ou a carga remota muda. Evitar baixar jogos apenas para repetir testes quando houver método controlado de transferência autorizado.

## 20. Instalação, operação, manutenção e distribuição

### 20.1 Instalação e configuração

- Instalador Windows assinado quando distribuído; verificar requisitos de Windows suportado, runtime .NET escolhido, WebView2 e arquitetura da máquina.

- Criar diretório de dados e ACL; registrar serviço com início automático e recuperação controlada.

- Wizard inicial solicita plano de download/upload, adaptador/rede, destinos autorizados, orçamento, retenção e opções de privacidade. Testes de banda permanecem desligados.

- Validar coletor, permissões, acesso ao banco e conectividade sem realizar teste de banda.

- UI de bandeja opcional; coleta inicia mesmo sem usuário logado quando o serviço tem acesso ao recurso. Metadados do perfil do usuário exigem sessão autorizada.

### 20.2 Atualização e recuperação

- Parar tarefas pesadas; criar backup consistente; aplicar migração versionada; iniciar e validar saúde.

- Falha: rollback de binários compatíveis e restauração planejada do banco quando necessário, com confirmação se houver risco de perda de dados.

- Desinstalação deve oferecer preservar histórico ou removê-lo explicitamente. Nunca remover arquivos Steam ou de sistema.

- Build reproduzível com versões fixas, análise estática, testes, inventário de licenças e assinatura do pacote.

- Diagnóstico de suporte com logs sanitizados. Não instalar drivers de captura de pacotes na versão inicial.

### 20.3 Evolução multiagente (P2)

O contrato de dados já possui device_id, collector_session_id, network_epoch_id e sequência. A evolução inclui coletor central autenticado, registro/pareamento de agentes, sincronização offline com idempotência, orçamento independente e desvio de relógio documentado. O servidor central correlaciona por períodos com tolerância de relógio, não pressupõe que todos os agentes observaram o mesmo instante.

```mermaid
flowchart LR
  A["Agente PC A"] -->|mTLS / lote autenticado| HUB["Coletor central autorizado"]
  B["Agente PC B"] -->|mTLS / lote autenticado| HUB
  C["Agente PC C"] -->|mTLS / lote autenticado| HUB
  HUB --> D["Persistência por dispositivo"]
  D --> E["Correlação temporal e dashboard"]
  F["Admin: pareamento, revogação"] --> HUB
```

## 21. Backlog técnico e sequência de execução após aprovação

Ainda não há estimativas em horas: dependem da disponibilidade de APIs no Windows e da escolha de endpoints autorizados. Cada fase termina por critérios objetivos.

| Fase | Entregáveis | Gate |
| --- | --- | --- |
| F0 — Fechar planejamento | Aprovar requisitos, ADRs, escopo, segurança, pendências | Aprovação explícita; sem código antes |
| F1 — Provas controladas | Testar APIs de interface, CPU/disco, processos, IPC/ACL, leitura Steam, fornecedores WAN | Capacidade/permissões documentadas |
| F2 — Fundação | Solução modular, serviço, SQLite, migrações, domínio e simulador | CA01–CA04, CA18, contratos |
| F3 — Coleta e UI | Sondas leves, TCP/HTTPS básico de corroboração, métricas, gráficos, histórico e saúde do agente | RF01–RF05, CA13, RNF01/02/05 |
| F4 — Diagnóstico e Steam | Sessões, fontes, regras, incidentes, evidências | CA05, CA07–CA09, CA12, CA19 |
| F5 — Testes de capacidade | Perfis WAN manual, cancelamento, orçamento e comparação | CA10–CA11 |
| F6 — Relatórios e entrega P0 | PDF/CSV/JSON, instalação, segurança e retenção | CA14–CA18, CA21–CA22 |
| F7 — P1 | DNS e fases avançadas TCP/HTTPS, rotas, iPerf3, baseline e dados por conexão sob autorização | CA06, CA20, gates de P1 |
| F8 — P2 | Pareamento multiagente e integração autorizada com modem | ADRs adicionais, segurança e E2E distribuído |

Dependências: F0 → F1 → F2 → F3; F4 e F5 dependem de F3; F6 depende de F4 e F5; F7 e F8 dependem de P0 validada. P0 deve responder à principal pergunta do usuário mesmo que coleta por processo e rotas avançadas tenham limitações.

Definição de pronto de cada incremento: requisito e critérios rastreados, testes verdes, resultados revisados, nenhuma falha crítica conhecida, documentação e configuração atualizadas, comportamento de falha validado, segurança revisada. Não declarar uma métrica ou integração funcional sem evidência prática.

## 22. Riscos técnicos, decisões abertas e bloqueio de implementação

| Risco | Tratamento |
| --- | --- |
| Steam não fornece API estável de download local | Adaptador tolerante + dados de interface + sessão manual + qualidade explícita |
| Estatísticas por processo exigem privilégios ou não cobrem UDP/QUIC | Prova técnica, opt-in e fallback sem atribuição falsa |
| Gateway ignora ICMP | Confirmar por alvos externos e estado de interface |
| Speedtest rápido e Steam lenta | Diferentes destinos/fluxos; experimentos pareados e controles |
| Teste do monitor interfere no download | Agendador, exclusão mútua e confirmação |
| Clock alterado / suspensão | Tempo monotônico, UTC, sessões e lacunas identificadas |
| Contadores/ETW sobrecarregam CPU | Medir, limitar escopo e frequência, coletor opcional |
| Dados crescem rapidamente | Linhas largas, agregação, retenção e teto |
| CDN muda endpoint; rota assimétrica/ECMP | Contexto e histórico; não inferir causa por hop isolado |
| Operadora exige metodologia específica | Exportar método e dados; adaptar critérios sem declarar prova legal |
| Teste externo não autorizado ou indisponível | Provedor substituível, validação de termos e fallback manual |

### 22.1 Confirmações antes de executar

- Aprovar Windows como alvo inicial e arquitetura local C# + serviço + SQLite + UI desktop.

- Confirmar versão do Windows e hardware do computador de referência, especialmente volume/disco da biblioteca Steam; não assumir SSD ou HDD.

- Confirmar velocidade contratada de upload e se 20 “megas” na Steam significa MB/s ou Mbps; alterar configuração de unidade apenas se o usuário desejar.

- Definir se a primeira entrega P0 será seguida por P1 no mesmo ciclo ou liberada em separado.

- Selecionar provedores/endpoints de teste com permissão adequada; validar custo/limites, protocolo e método; nenhum servidor foi escolhido como definitivo.

- Confirmar espaço em disco e orçamento de testes sugeridos. Aprovar coleta de metadados Steam e privilégios opcionais separadamente.

- Confirmar se haverá um segundo host disponível para o experimento LAN e, futuramente, P2.

**Gate F0:** somente após aprovação do usuário e tratamento destas decisões, iniciar provas técnicas controladas. Não implantar serviços, instalar pacotes, alterar a rede, executar downloads pesados ou coletar dados reais antes desse gate.

### 22.2 Resultado esperado da primeira versão

Ao ocorrer um download lento, o usuário seleciona o intervalo e visualiza a taxa observada e sua origem, CPU, disco, estado da interface, latência local/externa, perda e evidências disponíveis. O sistema declara a hipótese fundamentada ou inconclusiva, propõe teste complementar e permite gerar um relatório reproduzível. Esse é o critério de sucesso, não a promessa de identificar a causa com certeza absoluta.

## 23. Referências técnicas e verificações para implementação

- [Microsoft — Criar Windows Service com BackgroundService](https://learn.microsoft.com/en-us/dotnet/core/extensions/windows-service): hospedagem do agente residente.

- [Microsoft — GetIfEntry2](https://learn.microsoft.com/en-us/windows-hardware/drivers/network/getifentry2): consulta nativa de interface.

- [Microsoft — Get-NetAdapterStatistics](https://learn.microsoft.com/en-us/powershell/module/netadapter/get-netadapterstatistics): estatísticas disponíveis de adaptador.

- [Microsoft — Get-NetTCPConnection](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-nettcpconnection): propriedades e associação de conexões TCP.

- [Microsoft — GetPerTcpConnectionEStats](https://learn.microsoft.com/en-us/windows/win32/api/iphlpapi/nf-iphlpapi-getpertcpconnectionestats): candidato a estatísticas TCP por conexão, sujeito a disponibilidade e privilégios.

- [Microsoft — tracert](https://learn.microsoft.com/pt-br/windows-server/administration/windows-commands/tracert) e [pathping](https://learn.microsoft.com/pt-br/windows-server/administration/windows-commands/pathping): princípios dos testes de rota.

- [Steam — Lentidão com downloads e servidores de conteúdo](https://help.steampowered.com/pt-br/faqs/view/5AC5-8056-E88F-F3FF): unidades e região de download.

- [Steam — Download e instalação / região de conteúdo](https://help.steampowered.com/en/faqs/view/21f5-8d5d-0141-7a5e): problemas e variação regional.

- [Steam — Network + Wi-Fi troubleshooting](https://help.steampowered.com/en/faqs/view/3548-a9f4-02a3-940f): impacto do processamento e disco nas instalações.

- [SQLite — Write-Ahead Logging](https://sqlite.org/wal.html): referência para persistência e concorrência, a revisar durante a prova técnica.

As referências orientam as decisões de arquitetura; as metas, regras, limiares, políticas e fluxos neste documento são especificações propostas do projeto, não especificações contratuais dos fornecedores.
