# Isolamento por demanda — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: superpowers:executing-plans (execução nativa). Passos com checkbox (`- [ ]`). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:** toda demanda das trilhas roda num branch próprio, criado por um script determinístico. O worktree é opcional. Branches e worktrees mergeados são listados para limpeza, que só acontece com confirmação humana.

**Arquitetura:**
- Novo `plugins/agentic/scripts/isolamento.sh`, pré-autorizado no `allowed-tools`, com dois modos: `<branch>` e `--limpeza`.
- Novo "Passo 1 — Isolamento" em `feature`, `bug` e `modulo`.
- O `config` usa o mesmo script para o branch de adoção e para a limpeza no Passo 6.

**Spec:** [2026-12-01-isolamento-por-demanda-design.md](2026-12-01-isolamento-por-demanda-design.md) (aprovado em 2026-12-01).

## Restrições globais

- **Branch:** `isolamento-por-demanda`, a partir da `main`. Merge é humano.
- **Versão do plugin:** `1.2.0` → `1.3.0`.
- **Saídas e exits do script:** exatamente a tabela do design.
  - `Pendente:` → exit 1 (sem git) ou exit 2 (alterações não comitadas);
  - `JÁ ISOLADO:` ou `BRANCH CRIADO:` → exit 0;
  - `ERRO:` → exit 3;
  - `--limpeza`: linhas `MERGEADO:`, `REMOTO REMOVIDO:`, `WORKTREE:` ou `NADA A LIMPAR`, sempre exit 0.
- **O script nunca apaga nem descarta nada.** Proibido no script: `branch -d`, `branch -D`, `worktree remove`, `stash`, `reset`, `checkout --`, `clean`.
- **Branch principal:**
  - o `HEAD` do `origin` (`git symbolic-ref refs/remotes/origin/HEAD`), se existir;
  - senão `main`, se existir;
  - senão `master`.
- **Compatibilidade:** bash 3.2 (macOS), com `set -u` e sem `mapfile`. Nada de `pipefail` em pipeline com git que possa falhar (lição do PR #6).
- **Comando nas skills:**
  - `bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh <branch>` e `bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh --limpeza`;
  - sem `$(...)` nem aspas no caminho;
  - `allowed-tools` com `Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh:*)`.

## Foco de revisão

1. **Repositório sem commits** (projeto novo recém-criado). `git status` e `rev-parse` se comportam diferente, e criar branch sem `HEAD` falha. Esperado: `ERRO:` claro pedindo o primeiro commit (exit 3). Teste na Task 1.
2. **Repositório sem `origin`** (`origin/HEAD` ausente). Cai em `main`/`master`. Teste na Task 1.
3. **`HEAD` destacado na pasta principal** (detached, fora de worktree). Não é o branch principal nem um branch de demanda. Esperado: `ERRO:` pedindo para voltar a um branch (exit 3). Teste na Task 1.
4. **Squash merge** (branch não contido no principal, mas com o remoto removido). Aparece como `REMOTO REMOVIDO`, não como `MERGEADO`. Teste na Task 1, com um remoto local.
5. **Arquivos ignorados pelo `.gitignore`** (`node_modules`, `bin`/`obj`) não contam como alterações não comitadas. Teste na Task 1.

---

### Task 1 — Testes (RED) no `validate-kit.sh`

Nova seção `-- Isolamento (smoke) --`. Cada caso roda num repositório temporário próprio, com 1 commit inicial, salvo indicação.

**Casos do `isolamento.sh <branch>`:**

| Situação | Esperado |
|---|---|
| pasta sem git | exit 1, `Pendente:` |
| na `main`, limpo | exit 0, `BRANCH CRIADO: feature/x`, branch atual `feature/x` |
| arquivo modificado | exit 2, `Pendente:` citando o arquivo; branch atual continua `main` |
| arquivo ignorado novo (`.gitignore` com `node_modules/`) | não conta: exit 0 |
| já em `feature/x`, `isolamento.sh feature/y` | exit 0, `JÁ ISOLADO: feature/x`; não cria `feature/y` |
| dentro de um worktree (`git worktree add`) | exit 0, `JÁ ISOLADO: worktree` |
| nome inválido (`a..b`) | exit 3, `ERRO:` |
| branch já existente | exit 3, `ERRO:` |
| repositório sem commits | exit 3, `ERRO:` |
| `HEAD` destacado | exit 3, `ERRO:` |
| repositório com `master` e sem `main` nem `origin` | cria o branch normalmente |

**Casos do `--limpeza`:**
- branch mergeado no principal → `MERGEADO: <branch>`, e o branch continua existindo depois;
- remoto local (`git clone`) com um branch empurrado e depois apagado no remoto (`git fetch --prune`) → `REMOTO REMOVIDO: <branch>`;
- sem nada a limpar → `NADA A LIMPAR`.

**Checagens estáticas:**
- o script não contém os comandos proibidos;
- `feature`, `bug`, `modulo` e `config` têm `allowed-tools` com `isolamento.sh`;
- as três trilhas têm `## Passo 1 — Isolamento` e a pergunta "Quer um worktree para esta demanda?";
- o `config` cita `isolamento.sh --limpeza` e `isolamento.sh adota-agentic`.

- [ ] Rodar e anotar N erros. Commit: `test(kit): isolamento por demanda`.

### Task 2 — `isolamento.sh`

- [ ] Criar `plugins/agentic/scripts/isolamento.sh` (com `git update-index --chmod=+x`), seguindo a tabela do design e as Restrições.
  - Detecção de worktree: `git rev-parse --git-dir` ≠ `--git-common-dir`, e `--show-superproject-working-tree` vazio.
  - `[gone]`: `git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads`.
- [ ] `plugin.json` → `1.3.0`. Suíte: os casos do script ficam verdes. Commit: `feat(plugin): isolamento.sh`.

### Task 3 — Skills

- [ ] **"Passo 1 — Isolamento" nas três trilhas**, no ponto que o design define:
  - nome do branch (convenção da constitution, ou `feature/`, `bug/` ou `modulo/` + slug);
  - pergunta do worktree, com o padrão "não";
  - ramo "sim": ferramenta de worktree do Claude Code, ou `.worktrees/` no `.gitignore`, mais os avisos de dependências e de segredos;
  - tratamento dos exits 2 e 3 e de `JÁ ISOLADO`;
  - aviso de branch já mergeado, com base no `--limpeza`.
- [ ] Todo passo destrutivo pede confirmação explícita.
- [ ] **`config`:**
  - "Antes de começar" usa `isolamento.sh adota-agentic`;
  - o Passo 6 roda `--limpeza` e conduz a limpeza com confirmação, item a item ou "todos";
  - `-D` só com uma segunda confirmação.
- [ ] Suíte verde nas checagens estáticas. Commit: `feat(plugin): passo de isolamento nas trilhas e limpeza no /agentic:config`.

### Task 4 — Documentação

- [ ] **Manual:**
  - §2.1 ganha a linha `superpowers:using-git-worktrees` (opcional, Passo 1);
  - §11 ganha "uma demanda = um branch; worktree opcional; limpeza com confirmação".
- [ ] **README, "Uso diário":** uma linha sobre o branch por demanda e o worktree opcional.
- [ ] **`CLAUDE.md` do payload:** cita o Passo 1 na regra de não comitar na `main`.
- [ ] **README do plugin:** linha `scripts/isolamento.sh` na tabela.
- [ ] **Roadmap:**
  - marcar como concluídas a 1ª a 4ª melhorias e a 7ª (com o PR);
  - linha no histórico.
- [ ] Suíte verde. Commit: `docs: isolamento por demanda`.

### Task 5 — Verificação e PR

- [ ] Suíte → `0 erro(s)`.
- [ ] **Testes negativos:**
  - pôr `git branch -D` no script → ERRO;
  - tirar o Passo 1 do `/agentic:bug` → ERRO.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Revisão independente (subagente opus) contra o design e o Foco de revisão. Critical/Important: corrigir com RED→GREEN.
- [ ] Push no PR. Merge é humano.
