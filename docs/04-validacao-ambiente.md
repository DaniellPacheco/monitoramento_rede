# Validação do ambiente de desenvolvimento

**Data da validação:** 17/12/2026, horário de Brasília. **Status:** ambiente Windows validado para iniciar as provas técnicas do projeto.

Os testes foram realizados na sessão normal do usuário após a instalação das ferramentas e registraram resultados em relatórios JSON e logs temporários. O manifesto [ambiente-validado.json](ambiente-validado.json) contém apenas as versões e resultados necessários, sem nomes de usuário, IPs ou caminhos locais.

## Resultados

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| Windows e arquitetura | PASS | Windows 11 Pro, build 26300, AMD64 |
| SDK .NET, runtimes, templates Worker/WPF | PASS | SDK 10.0.405 e runtimes 10.0.16 |
| Git | PASS | `git --version` retornou 2.56.1.windows.2 com código zero |
| Node e npm | PASS | Node 24.24.0 x64 e npm 11.21.3 |
| C# e SQLite | PASS | Restore, build Release e consulta de valor 42 em banco em memória |
| Worker | PASS | Template criado, restaurado e compilado |
| Windows Services | PASS | Pacote 10.0.16; host construído em console, sem registro de serviço |
| WPF | PASS | Build Release com SDK WebView2 1.0.4402.50 |
| WebView2 | PASS | Runtime 159.0.4402.55; ambiente inicializado, navegação bem-sucedida e leitura do marcador HTML via JavaScript |
| Frontend | PASS | Restore de versões diretas exatas, lockfile, verificação TypeScript e build Vite com bundle JavaScript |

## Intercorrências e correções

1. O Windows PowerShell exigiu execução com política `RemoteSigned` somente no processo filho, sem alterar a política persistente.
2. O instalador inicialmente apresentou falso negativo do Git devido ao pipeline com `Select-Object -First 1` no PowerShell 5.1; o script foi corrigido para capturar toda a saída e o código de retorno. Git e .NET já haviam sido instalados corretamente.
3. O teste inicial WPF compilou, mas o teste de runtime retornou erro sem registrar a exceção. A validação isolada foi refeita com logs de inicialização e verificação do DOM, e passou. O teste do frontend passou na mesma execução independente.

## Escopo e limites

- A aprovação é do **ambiente de desenvolvimento**, não da aplicação, que ainda não foi implementada.
- Instalação de serviço real, ACL de named pipes, aquisição de métricas, dados Steam, testes de rede, ETW, relatórios finais e desempenho da aplicação continuam pendentes de prova técnica e desenvolvimento.
- A sessão isolada do Codex pode ter restrições de rede, acesso a NuGet e escrita em `.git` distintas do PowerShell normal do usuário. Isso pode exigir restauração ou publicação na sessão autorizada, mesmo com as ferramentas corretamente instaladas.
- O teste de interface usa HTML local em perfil WebView2 isolado. Não representa a integração completa entre serviço, IPC e UI.

## Reexecutar testes

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\preparar-ambiente-monitoramento.ps1 -CheckOnly
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\validar-interface-monitoramento.ps1
```

O segundo script não reinstala ferramentas. A janela WebView2 temporária fecha automaticamente. Se algum teste falhar, consultar o relatório e os logs indicados pelo script, sem tentar reinstalar tudo.
