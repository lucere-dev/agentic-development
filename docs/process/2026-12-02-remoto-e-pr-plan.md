# Remoto, CLI do PR e CI fora do GitHub — plano

> **Para agentes executores:** superpowers:executing-plans (execução nativa). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:** o `/agentic:config` e as linhas reconhecem o remoto (GitHub, Azure DevOps, outro ou nenhum), conferem a CLI do PR, abrem o PR com ela e põem o `validate-structure` no CI do Azure.

**Design:** [`docs/process/2026-12-02-remoto-e-pr-design.md`](2026-12-02-remoto-e-pr-design.md), aprovado em 2026-12-02.

## Restrições globais

- **Branch:** `remoto-e-pr`, a partir da `main`. Merge é humano.
- **Versão do plugin:** `1.6.0` → `1.7.0`.
- **Teste primeiro:** cada item tem checagem no `validate-kit.sh` que falha antes da mudança.
- **bash 3.2:** sem `mapfile`, `${var,,}`, `sed -i`, `grep -P` nem `readlink -f`.
- **Nenhuma credencial na saída.** O agente nunca faz login nem cria token.
- **Skills:** comando fixo no `allowed-tools` (`Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh:*)`), sem `$(...)` no corpo.

## Foco de revisão

1. **Os cinco formatos de URL do Azure:** com e sem projeto, com usuário e com token embutido, `visualstudio.com` e SSH v3.
2. **Token embutido na URL** (`https://usuario:segredo@...`) não aparece em nenhuma linha, nem em erro.
3. **O teste não alcança o `gh` e o `az` reais da máquina:** o PATH do teste só tem o diretório dos falsos e o do `git`/coreutils, e o próprio teste confere isso.
4. **Remoto `outro` e `nenhum`** nunca dão erro de script; só informam.
5. **`azure-pipelines.yml` existente** recebe só o job novo: os jobs atuais ficam intactos (regra 4 do merge).

---

### Task 1 — Testes (RED)

**Arquivo:** `scripts/validate-kit.sh`, seção nova `-- Remoto e PR --`.

- [ ] **Falsos:** um diretório temporário com `gh` e `az` falsos (scripts bash) controlados por variáveis:
  - `FAKE_GH_LOGIN=1|0` → `gh auth status` sai 0 ou 1;
  - `FAKE_AZ_EXT=1|0` → `az extension show --name azure-devops`;
  - `FAKE_AZ_ACESSO=1|0` → `az repos show ...`.

  Cada falso grava os argumentos recebidos num log, para conferir organização, projeto e repositório.
- [ ] **PATH do teste:** `"$FALSOS:$(dirname "$(command -v git)"):/usr/bin:/bin"`. Primeiro, conferir que nesse PATH o `gh` e o `az` resolvem para os falsos. Para "não instalado", usar um diretório de falsos sem o binário.
- [ ] **Casos do `remoto.sh`.** Cada um num repositório temporário com `git remote add origin <url>`, conferindo as linhas e o exit:

  | URL | Espera |
  |---|---|
  | `https://github.com/dono/repo.git` com login | `REMOTO: github github.com/dono/repo`, `CLI OK: gh`, exit 0 (com o CI presente) |
  | `git@github.com:dono/repo.git` sem login | `PENDENTE: gh sem login → gh auth login`, exit 1 |
  | GitHub sem o `gh` | `PENDENTE: gh não instalado` |
  | `https://dev.azure.com/org/proj/_git/repo` | `REMOTO: azure org/proj/repo`; o log do falso tem `--organization https://dev.azure.com/org --project proj --repository repo` |
  | `https://org@dev.azure.com/org/proj/_git/repo` | `REMOTO: azure org/proj/repo` |
  | `https://dev.azure.com/org/_git/repo` | `REMOTO: azure org/repo/repo` (projeto = repositório) |
  | `https://org.visualstudio.com/proj/_git/repo` | `REMOTO: azure org/proj/repo` |
  | `git@ssh.dev.azure.com:v3/org/proj/repo` | `REMOTO: azure org/proj/repo` |
  | Azure sem a extensão | `PENDENTE: ... → az extension add --name azure-devops` |
  | Azure sem acesso | `PENDENTE: az sem acesso a org/proj/repo → az login (ou az devops login com um PAT)` |
  | `https://usuario:SEGREDO123@dev.azure.com/org/proj/_git/repo` | nenhuma linha contém `SEGREDO123` |
  | `https://gitlab.com/g/r.git` | `REMOTO: outro gitlab.com`, sem erro de script |
  | sem `origin` | `REMOTO: nenhum` |

- [ ] **Casos de CI e modelo de PR:**
  - GitHub sem `.github/workflows/validate-structure.yml` → `PENDENTE: CI`;
  - Azure com `azure-pipelines.yml` que cita `validate-structure.sh` → `CI: ok azure-pipelines.yml`;
  - Azure sem o arquivo → `PENDENTE: CI`;
  - `TEMPLATE PR:` com `.github/PULL_REQUEST_TEMPLATE.md` (GitHub) ou `.azuredevops/pull_request_template.md` (Azure).
- [ ] **Estático:**
  - `plugins/agentic/scripts/remoto.sh` existe, com bit de execução;
  - `plugins/agentic/templates/ci/azure-pipelines-validate-structure.yml` existe e cita `scripts/validate-structure.sh`;
  - `config`, `feature` e `bug` têm `remoto.sh` no `allowed-tools` e no corpo, com o comando exato;
  - `feature` cita `specs/NNN-nome/pr.md` e `pr create`;
  - `bug` cita `.git/agentic/pr-` e `pr create`;
  - `config` cita `.azuredevops/pull_request_template.md`, `build validation` e o modelo do pipeline.
- [ ] **`validate-structure.sh`:** num projeto de teste só com `.azuredevops/pull_request_template.md`, não dá ERRO. Hoje dá.
- [ ] Rodar, anotar N erros e comitar: `test(kit): remoto, CLI do PR e CI no Azure`.

### Task 2 — `remoto.sh` e o modelo do pipeline

- [ ] `plugins/agentic/scripts/remoto.sh` conforme o design. Interface:
  - **Entrada:** `bash remoto.sh` na raiz do projeto.
  - **Saída:** as linhas do design, terminando em `REMOTO OK` (exit 0) ou `N pendência(s)` (exit 1). Erro de uso: exit 2.
  - **URL:** tirar `usuario[:senha]@` antes de qualquer `echo`. Reconhecer com `case` e `sed`, sem regex do bash 3.2 com grupos.
- [ ] `plugins/agentic/templates/ci/azure-pipelines-validate-structure.yml`:
  - um job `validate_structure` em `ubuntu-latest` que roda `chmod +x scripts/validate-structure.sh && ./scripts/validate-structure.sh`;
  - comentário: no Azure Repos, o `pr:` não vale; o check entra por *build validation* na política da `main`, configurada por pessoa.
- [ ] `git update-index --chmod=+x`. Commit: `feat: remoto.sh reconhece o remoto e confere a CLI do PR`.

### Task 3 — Skills e payload

- [ ] **`config/SKILL.md`:**
  - `allowed-tools` + Passo 1 (rodar `remoto.sh`, mostrar pendências e comandos; sem remoto, avisar que não há PR nem CI);
  - Passo 2: bloco "Remoto Azure" (modelo de PR em `.azuredevops/`; criar ou completar o `azure-pipelines.yml` a partir do modelo; avisar da *build validation*, que é humana);
  - Passo 6: linhas "CLI do PR" e "CI no remoto" na tabela.
- [ ] **`feature/SKILL.md`, Etapa 7, e `bug/SKILL.md`, passo 6:** os 5 passos do design (arquivo da descrição, `remoto.sh`, push do branch e `gh pr create` / `az repos pr create` com OK, link sem CLI, merge humano).
- [ ] **`payload/scripts/validate-structure.sh`:** aceitar um dos dois modelos de PR.
- [ ] **Manual (payload):** uma linha na seção de PR/CI sobre Azure DevOps (modelo em `.azuredevops/`, pipeline e *build validation*).
- [ ] **README do kit,** "Requisitos": `gh` ou `az` + extensão `azure-devops` para abrir PR pela linha de comando (opcional).
- [ ] `plugin.json` → `1.7.0`. Commit: `feat: config e linhas abrem o PR pela CLI do remoto; CI no Azure`.

### Task 4 — Roadmap e verificação

- [ ] **Roadmap:** linha no histórico.
- [ ] **Suíte:** `0 erro(s)`.
- [ ] **Testes negativos:**
  - tirar a remoção de credencial do `remoto.sh` → ERRO do caso com `SEGREDO123`;
  - tirar o `remoto.sh` do `allowed-tools` do `bug` → ERRO.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Push. **O CI precisa passar no Linux e no macOS.**
- [ ] Revisão independente (subagente opus). Critical/Important: corrigir com RED→GREEN.
- [ ] Atualizar o PR. Merge é humano.
- [ ] **Depois do merge (humano):** rodar `/agentic:config` de novo no Financ e conferir as linhas novas. Entra como teste real no ADR-005 ou no relatório do piloto.
