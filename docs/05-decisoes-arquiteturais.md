# Decisões arquiteturais (ADRs)

Registro resumido da linha de base da [especificação técnica](01-especificacao-tecnica.md), seção 4.4. O ambiente demonstrou compatibilidade com a pilha escolhida; os ADRs que dependem de provas técnicas serão confirmados ou revisados com evidência, antes de implementação. Não representam funcionalidades prontas.

| ID | Decisão | Motivação | Consequência / validação |
| --- | --- | --- | --- |
| ADR-001 | Windows primeiro | APIs nativas e cenário atual | Coletor inicial para Windows x64; multiplataforma fora da P0 |
| ADR-002 | Serviço residente separado da UI | Coleta contínua | Monitoramento com UI fechada; provar ciclo de vida e recuperação |
| ADR-003 | SQLite local, WAL, escritor único | Persistência simples e consultas concorrentes | Validar transações, retenção, backups e desempenho |
| ADR-004 | IPC local por named pipe com ACL | Menor superfície de exposição | Não abrir porta de administração local/LAN; validar autorização de métodos |
| ADR-005 | Métricas normalizadas com qualidade e origem | Evidências auditáveis | Manter timestamp, unidade, cobertura, fonte, valor nulo e qualidade |
| ADR-006 | Motor de regras determinístico e versionado | Explicabilidade e testes | Hipóteses, contraevidências, confiança, limitações e resultado inconclusivo |
| ADR-007 | Testes ativos limitados e opt-in | Evitar interferência | Orçamento, cancelamento, exclusão mútua e confirmação antes de teste interferente |
| ADR-008 | Metadados sem payload | Privacidade | Sem captura indevida de conteúdo, minimização e anonimização |
| ADR-009 | UI desacoplada com assets locais | Operação offline | WPF/WebView2 com React; não depender de servidor web externo |
| ADR-010 | Coleta privilegiada opcional | Menor privilégio | ETW/recursos avançados sujeitos a prova e autorização; fallback explícito |
| ADR-011 | Agentes remotos apenas na P2 | Evitar complexidade prematura | Pareamento, mTLS, revogação e autorização definidos antes de distribuir |

## Regra de alteração

Uma revisão de ADR deve indicar decisão anterior, nova proposta, motivo, evidências, impacto, riscos, alternativas, critérios de aceite e migração. Não introduzir dependências, captura de dados, administração remota ou mudanças de privilégio sem registrar a justificativa e aprovar o escopo.
