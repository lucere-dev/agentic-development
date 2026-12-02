# Modo multi-repo — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: superpowers:executing-plans (execução nativa). Passos com checkbox (`- [ ]`). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:** projetos com um repositório por frente escrevem a spec uma vez, no repositório de specs. Cada repositório de código puxa uma cópia travada da spec aprovada e segue do plan em diante.

**Arquitetura:**
- `.agentic/multirepo.json` liga o modo, gravado pelo `/agentic:config`.
- O novo `plugins/agentic/scripts/sync-spec.sh` puxa e confere a cópia, usando um espelho do repositório de specs em `<git-common-dir>/agentic/specs.git`.
- O `/agentic:feature` ganha a seção "Modo multi-repo".
- O `preflight.sh` e o `validate-structure.sh` passam a conferir a configuração e a integridade da cópia.

**Spec:** [2026-12-01-multi-repo-design.md](2026-12-01-multi-repo-design.md) (aprovado em 2026-12-01).

## Restrições globais

- **Branch:** `multi-repo`, a partir da `main`. Merge é humano.
- **Versão do plugin:** `1.3.0` → `1.4.0`.
- **Sem o `.agentic/multirepo.json`, nada muda (D3):** nenhum comportamento e nenhuma checagem novos.
- **Interface do `sync-spec.sh`:**

  | Chamada | Saída | Exit |
  |---|---|---|
  | `sync-spec.sh <NNN>` | `SPEC COPIADA: NNN-nome @ <commit7>` ou `SPEC EM DIA: NNN-nome @ <commit7>` | 0 |
  | `sync-spec.sh <NNN> --verificar` | `EM DIA` ou `DESATUALIZADA: a spec NNN mudou na origem (<commit7>): <arquivos>` | 0 |
  | `sync-spec.sh --testar` | `ACESSO OK: <url> @ <ref>` | 0 |
  | qualquer falha | `ERRO: ...` | 3 |

- **"Versão" da spec:** o commit da última mudança na pasta (`git log -1 --format=%H <ref> -- specs/NNN-nome`). `EM DIA` significa que esse commit é igual ao gravado no `.origem.json`.
- **Arquivos copiados:** `spec.md` (obrigatório), `scenarios.feature` e `contracts/**` (opcionais).
- **Cabeçalho de cópia travada:**
  - `.md` → `<!-- CÓPIA TRAVADA ... -->` na primeira linha;
  - `.feature`, `.yaml` e `.yml` → `# CÓPIA TRAVADA ...`;
  - outras extensões (ex.: `.json`) → sem cabeçalho, protegidas só pelo hash.
  
  O texto tem a origem (URL e commit) e a instrução "não edite aqui: mude no repositório de specs e rode `/agentic:feature NNN` de novo".
- **`.origem.json`:** escrito por `printf`, um campo por linha, com chaves `repo`, `ref`, `commit`, `pasta` e o bloco `arquivos` (uma linha `"<caminho relativo>": "<sha256>"` por arquivo). É lido por `grep`/`sed`, sem depender de Python no CI dos projetos.
- **Hash:** usa `sha256sum` se existir, senão `shasum -a 256`.
- **Spec Kit (verificado no 1.0.1):** a pasta da feature vem de `SPECIFY_FEATURE_DIRECTORY` ou de `.specify/feature.json` (`{"feature_directory":"specs/NNN-nome"}`). Se `.specify/` existir, o `sync-spec.sh` grava o `feature.json`.
- **Espelho:**
  - `git clone --bare -q <url> <dir>` na primeira vez;
  - depois, `git --git-dir=<dir> fetch -q <url> "+refs/heads/*:refs/heads/*"`.
  
  O `<dir>` é `$(git rev-parse --git-common-dir)/agentic/specs.git`, compartilhado entre worktrees.
- **Compatibilidade:** bash 3.2, `set -u`, sem `pipefail` em pipeline com git.
- **O script nunca toca** `plan.md`, `tasks.md` nem `execution-plan.md`, nem nada fora de `specs/NNN-nome/` e `.specify/feature.json`.
- **Comando nas skills:**
  - `bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh ...`, com o comando fixo;
  - `allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh:*)`.

## Foco de revisão

1. **Puxar de novo com a cópia editada à mão.** Nunca sobrescreve: dá `ERRO`. Teste na Task 1.
2. **A origem renomeou a pasta** (`007-a` → `007-b`), ou existe uma pasta local `007-*` sem `.origem.json`. Dá `ERRO` explícito, nunca duas pastas 007. Teste na Task 1.
3. **Rodar dentro de um worktree:** o espelho fica no `git-common-dir` e não é recriado por worktree. Teste na Task 1.
4. **URL com credencial embutida** (`https://token@...`). O script nunca imprime a URL com credencial; mascara o trecho `user:pass@`. Teste na Task 1.
5. **Repositório de código sem `.specify/`** (antes do `specify init`). A cópia funciona e o `feature.json` não é gravado. Teste na Task 1.

---

### Task 1 — Testes (RED) no `validate-kit.sh`

Nova seção `-- Multi-repo (smoke) --`, sem rede.

**Montagem:**
- um repositório `specs-src` com `specs/007-exportar/{spec.md,scenarios.feature,contracts/openapi.yaml}`, empurrado para um bare `specs.git`;
- um repositório de código `code` com o payload adotado e `.agentic/multirepo.json` (`papel: codigo`, `frente: front`, `specs_repo: <caminho do specs.git>`, `specs_ref: main`), mais um `.specify/` vazio.

**Casos:**

| Caso | Esperado |
|---|---|
| sem `.agentic/multirepo.json` | `ERRO` |
| `sync-spec.sh 007` | `SPEC COPIADA`. Os três arquivos existem, o `spec.md` começa com `<!-- CÓPIA TRAVADA`, o `.origem.json` tem o commit e `.specify/feature.json` tem `specs/007-exportar`. |
| de novo | `SPEC EM DIA` |
| `--testar` | `ACESSO OK` |
| `validate-structure.sh` no `code` com a cópia intacta | nenhuma linha de ERRO sobre a cópia |
| `spec.md` editado | `validate-structure` dá ERRO de cópia editada; `sync-spec.sh 007` dá `ERRO` com "editada" (restaurar depois) |
| novo commit em `spec.md` no `specs.git` | `--verificar` dá `DESATUALIZADA`; `sync` dá `SPEC COPIADA`; `--verificar` dá `EM DIA` |
| `sync-spec.sh 999` | `ERRO` "não está aprovada" |
| repositório `code2` com `specs/007-outro/spec.md` local | `sync-spec.sh 007` dá `ERRO` de conflito; `validate-structure` dá ERRO de spec sem `.origem.json` |
| worktree do `code` | `sync-spec.sh 007 --verificar` funciona e não cria `specs.git` dentro do worktree |
| `code3` sem `.specify/` | `SPEC COPIADA`, sem `.specify/feature.json` |
| `specs_repo` com `user:senha@` numa URL `file://` inválida | o `ERRO` não contém `senha` |
| repositório de specs (`papel: specs`) sem `CODEOWNERS` | `validate-structure` dá AVISO sobre `contracts/` |
| `preflight.sh` com `papel` inválido | `Pendente:` sobre o `multirepo.json` |

**Checagens estáticas:**
- o `feature` tem `## Modo multi-repo`, `allowed-tools` com `sync-spec.sh` e cita `--verificar`;
- o `config` cita `.agentic/multirepo.json` e `sync-spec.sh --testar`.

- [ ] Rodar e anotar N erros. Commit: `test(kit): modo multi-repo`.

### Task 2 — `sync-spec.sh`

- [ ] Criar `plugins/agentic/scripts/sync-spec.sh` (com `chmod +x` no git), seguindo as Restrições e o design.
- [ ] Ordem de checagens no `<NNN>`:
  1. configuração;
  2. espelho (clone ou fetch);
  3. pasta única `specs/NNN-*` no ref;
  4. conflito local;
  5. integridade da cópia existente;
  6. `EM DIA`, ou copiar e gravar `.origem.json` e `feature.json`.
- [ ] `plugin.json` → `1.4.0`. Suíte: os casos do script ficam verdes. Commit: `feat(plugin): sync-spec.sh`.

### Task 3 — Checagens do projeto

- [ ] **`preflight.sh`:** com `.agentic/multirepo.json` presente, `papel` é `specs` ou `codigo`, e `specs_repo` não é vazio quando o papel é `codigo`.
- [ ] **`plugins/agentic/payload/scripts/validate-structure.sh`**, nova seção `-- Multi-repo --`, só com o arquivo presente:
  - **código:** confere os hashes de cada `specs/*/.origem.json` (ERRO se diferem), e dá ERRO para `spec.md` sem `.origem.json`;
  - **specs:** AVISO se o `CODEOWNERS` (raiz, `.github/` ou `docs/`) não tem linha com `contracts/`.
- [ ] Suíte verde nesses casos. Commit: `feat: preflight e validate-structure do modo multi-repo`.

### Task 4 — Skills

- [ ] **`feature/SKILL.md`, "## Modo multi-repo"** logo após o Passo 0, com `allowed-tools` do `sync-spec.sh`:
  - **papel `specs`:** fluxo até a spec, os cenários e o contrato, terminando em PR, sem plan. A mensagem final orienta os times.
  - **papel `codigo`, Trilha 2/3:**
    - sem número → para (D5);
    - com número → Passo 1 com `feature/NNN-nome`, `sync-spec.sh NNN`, pula `specify` e `clarify`, plan com gate do time;
    - `--verificar` antes do `converge` e antes do PR (`DESATUALIZADA` → para, propõe puxar de novo e revalidar o plan, que é gate humano);
    - lacuna na spec → issue ou PR no repositório de specs;
    - mudança de contrato → para e vai por PR no repositório de specs com CODEOWNERS.
- [ ] **`config/SKILL.md`:**
  - passo "Modo multi-repo" antes da constitution: perguntas, gravação do `.agentic/multirepo.json` e `sync-spec.sh --testar`;
  - no repositório de specs: constitution de produto (seed sem as seções de código, com recorte aprovado pelo humano), sem preset de stack, e o lembrete de CODEOWNERS com a linha sugerida;
  - `allowed-tools` com `sync-spec.sh`.
- [ ] **`bug/SKILL.md`:** uma linha em "Sinal de reclassificação": no modo multi-repo, mudança de requisito ou de contrato vira feature no repositório de specs.
- [ ] Commit: `feat(plugin): modo multi-repo no /agentic:feature e no /agentic:config`.

### Task 5 — Documentação

- [ ] **Manual:**
  - nova seção "Projetos com vários repositórios": papéis, fluxo, cópia travada, contrato e CODEOWNERS, atraso, e Trilha 1;
  - uma linha na triagem (§4).
- [ ] **README:** uma linha em "Instalar num projeto" e uma em "Uso diário".
- [ ] **README do plugin:** linha do `sync-spec.sh`.
- [ ] **`docs/process/2026-12-01-multi-repo-decisoes.md`:** status "implementado no design `2026-12-01-multi-repo-design.md`" e fila corrigida (6ª).
- [ ] **Roadmap:** 6ª melhoria concluída, mais uma linha no histórico.
- [ ] Suíte verde. Commit: `docs: modo multi-repo`.

### Task 6 — Verificação e PR

- [ ] Suíte → `0 erro(s)`.
- [ ] **Testes negativos:**
  - tirar o `--verificar` do `feature` → ERRO;
  - fazer o `sync-spec.sh` sobrescrever a cópia editada → ERRO.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Revisão independente (subagente opus) contra o design e o Foco de revisão. Critical/Important: corrigir com RED→GREEN.
- [ ] Push no PR. Merge é humano.
