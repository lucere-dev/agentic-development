# Faxina antes da 5ª melhoria — design curto e plano

> **Para agentes executores:** superpowers:executing-plans (execução nativa). Suíte: `bash scripts/validate-kit.sh`.

## Design (aprovado pelo humano em 2026-12-01)

**Por quê.** Fechar tudo o que o kit consegue fechar sozinho antes da 5ª melhoria (paralelismo e modelo por etapa) e dos horizontes seguintes. O maior item: o kit chama os comandos do Spec Kit com ponto (`/speckit.specify`), mas o Spec Kit atual instala skills `.claude/skills/speckit-<nome>/`, que se chamam com hífen (`/speckit-specify`). Isso foi verificado no 1.0.1 instalado na máquina do agente.

**Decisões humanas:**
1. Versão homologada do Spec Kit: **v1.4.5**.
2. Aprovada a lista abaixo, incluindo a regra do `/agentic:modulo` no modo multi-repo.

| # | Item | Decisão |
|---|---|---|
| 1 | Nomes do Spec Kit | Todo `/speckit.X` vira `/speckit-X`, em skills, payload (manual, `CLAUDE.md`, templates), README e `adopt.sh`. O `validate-kit.sh` dá ERRO se aparecer `/speckit.` fora de `docs/` (histórico). O README fixa `@v1.4.5`. |
| 2 | bash do macOS | O CI do kit (`validate-kit.yml`) roda numa matriz `ubuntu-latest` + `macos-latest` (bash 3.2 do sistema). |
| 3 | `adopt.sh` com caminhos com acento | `git -c core.quotepath=off ls-files`. |
| 4 | `.git` como arquivo | O `adopt.sh` avisa "não é repositório git" usando `git -C <alvo> rev-parse --show-toplevel`. O `/agentic:config` confere a raiz do mesmo jeito. |
| 5 | `.specify/feature.json` | O `sync-spec.sh` troca só a chave `feature_directory`. As outras chaves ficam como estão; se o arquivo não existir, ele é criado com a chave. |
| 6 | `/agentic:modulo` no modo multi-repo | Num repositório de specs, segue normal: a decomposição é de produto. Num repositório de código (`papel: codigo`), **para** e orienta rodar no repositório de specs. |
| 7 | Pendências menores antigas | Remover `require_cite` (código morto do `validate-structure.sh`). A checagem de nome curto passa a cobrir o manual do payload. A checagem de versão do plugin exige versão **maior** que a da base. O `validate-kit.sh` confere `owner.name` do `marketplace.json`. |
| 8 | Roteiro do teste interativo | `docs/process/2026-12-01-roteiro-teste-interativo.md`: passo a passo com repositório de specs + back .NET + front Angular, cobrindo as quatro entregas (`/agentic:config`, template de stack, isolamento e multi-repo), o "segundo dev" e o que anotar. |

**Fora do escopo:** marcos de uso do Horizonte 1, configuração do GitHub (check obrigatório, CODEOWNERS) e a 5ª melhoria.

## Restrições globais

- **Branch:** `faxina`, a partir da `main`. Merge é humano.
- **Versão do plugin:** `1.4.0` → `1.5.0`.
- **Teste primeiro:** cada item com checagem no `validate-kit.sh` falha antes da mudança.
- **Spec Kit v1.4.5:** antes de trocar os nomes, conferir numa pasta temporária, sem instalar nada globalmente:
  - `uvx --from git+https://github.com/github/spec-kit.git@v1.4.5 specify init --here --force --non-interactive --integration claude`;
  - as skills devem estar em `.claude/skills/speckit-*`;
  - a pasta da feature deve vir de `.specify/feature.json` ou `SPECIFY_FEATURE_DIRECTORY`.

  Se a v1.4.5 divergir, parar e reportar.

## Foco de revisão

1. **Nenhum `/speckit.` sobrando** em texto que vai para o projeto ou para o plugin. Inclui crase, tabela e o `speckit.constitution` dentro de prompts.
2. **A matriz macOS** não pode depender de GNU (`sed -i`, `mktemp` com sufixo, `readlink -f`, `grep -P`, `\t` no sed). Se o CI do macOS falhar, a causa é corrigida no script, não removendo o macOS da matriz.
3. **Versão "maior"** compara semver por números (`1.10.0` > `1.9.0`), não como texto.
4. **`feature.json` com outras chaves:** elas são preservadas.

---

### Task 1 — Conferir a v1.4.5 e testes (RED)

- [ ] Conferir a v1.4.5 como descrito nas Restrições e anotar o resultado no PR.
- [ ] **Novas checagens no `validate-kit.sh`:**
  - nenhum `/speckit\.` em `plugins/`, `README.md` e `CLAUDE.md`;
  - README com `spec-kit.git@v1.4.5`;
  - `validate-kit.yml` com `macos-latest`;
  - smoke do `adopt.sh` copiando um arquivo do payload com acento (criado temporariamente no payload e removido no trap, como o JUNK);
  - smoke do `adopt.sh` num alvo cujo `.git` é arquivo (um worktree) sem o aviso "não parece ser um repositório git";
  - smoke do `sync-spec.sh` com um `.specify/feature.json` que tem outra chave, preservada;
  - o `modulo` cita o modo multi-repo e manda parar em `papel: codigo`;
  - `validate-structure.sh` sem `require_cite`;
  - a checagem de nome curto cobre o manual;
  - a checagem de versão do plugin recusa versão menor (teste da função de comparação com `1.10.0`/`1.9.0` e `1.4.0`/`1.5.0`);
  - `marketplace.json` com `owner.name`.
- [ ] Rodar, anotar N erros e comitar: `test(kit): faxina`.

### Task 2 — Spec Kit com hífen e versão fixada

- [ ] Trocar `/speckit.X` → `/speckit-X` em `plugins/` (skills, payload, README do plugin), `README.md`, `CLAUDE.md` e `adopt.sh`.
- [ ] README: `@vX.Y.Z` → `@v1.4.5`, e "versão homologada: v1.4.5".
- [ ] Commit: `fix: comandos do Spec Kit com hifen; versao homologada v1.4.5`.

### Task 3 — Scripts

- [ ] **`adopt.sh`:** `core.quotepath=off` e aviso de "não é repositório git" via `rev-parse`.
- [ ] **`sync-spec.sh`:** atualizar só a chave `feature_directory` do `feature.json`.
- [ ] **`validate-structure.sh`:** remover `require_cite`.
- [ ] **`validate-kit.sh`:**
  - função de comparação de versão por números;
  - checagem de nome curto no manual;
  - `owner.name`.
- [ ] Commit: `fix: adopt, sync-spec e checagens do kit`.

### Task 4 — Skills e CI

- [ ] **`modulo/SKILL.md`:** seção curta "Modo multi-repo", com a regra do item 6.
- [ ] **`config/SKILL.md`:** raiz do repositório via `git rev-parse --show-toplevel`.
- [ ] **`validate-kit.yml`:** `strategy.matrix.os: [ubuntu-latest, macos-latest]`.
- [ ] `plugin.json` → `1.5.0`. Commit: `feat: modulo no modo multi-repo; CI do kit tambem no macOS`.

### Task 5 — Roteiro e docs

- [ ] **Roteiro do teste interativo** (item 8).
- [ ] **Roadmap:** linha no histórico.
- [ ] **Manual §3.4:** uma linha sobre a Trilha 4.
- [ ] Commit: `docs: roteiro do teste interativo`.

### Task 6 — Verificação e PR

- [ ] Suíte → `0 erro(s)`.
- [ ] **Testes negativos:**
  - um `/speckit.plan` de volta numa skill → ERRO;
  - versão do plugin menor que a base → ERRO.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Push. **O CI precisa passar no macOS.** Se falhar, a causa é corrigida no script, com teste.
- [ ] Revisão independente (subagente opus). Critical/Important: corrigir com RED→GREEN.
- [ ] Atualizar o PR. Merge é humano.
