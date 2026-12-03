# Templates fundidos e specs antigas sem execution-plan (K6 e K7) — plano

> **Para agentes executores:** superpowers:executing-plans (execução nativa). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:**
- Templates de documento do projeto passam a ser fundidos, e o config lista o que se perderia antes de substituir o manual e os scripts (K6).
- O `execution-plan.md` só é exigido a partir da spec registrada em `.agentic/adocao.json` (K7).

**Design:** [`docs/process/2026-12-02-templates-e-specs-antigas-design.md`](2026-12-02-templates-e-specs-antigas-design.md), aprovado em 2026-12-02.

## Restrições globais

- **Branch:** `templates-e-specs-antigas`, a partir da `main`. Merge é humano.
- **Versão do plugin:** `1.7.2` → `1.8.0`.
- **Teste primeiro:** cada item tem checagem no `validate-kit.sh` que falha antes da mudança.
- **bash 3.2:** nada de `mapfile`, `${var,,}`, `sed -i` em script distribuído ou `grep -P`.
- **Números de spec em decimal:** `10#` em toda conta e comparação (K5).

## Foco de revisão

1. **Specs `008`, `009` e `052`:** o cálculo do marcador e a comparação no `validate-structure` funcionam em decimal.
2. **`specs/000-*` e `specs/legado/`** ficam fora do cálculo do marcador.
3. **Re-execução do `adopt.sh`:** não reescreve o marcador nem cria `.kit` para ele.
4. **Template fundido idêntico ao do kit** continua sem `.kit`.
5. **`templates/acompanhamento-visual.html`** continua em SUBSTITUIR.

---

### Task 1 — Testes (RED)

**Arquivo:** `scripts/validate-kit.sh`, seção nova `-- Templates fundidos e specs antigas (K6/K7) --`.

- [ ] **K6, `adopt.sh` num brownfield.** Crie o projeto com:
  - `templates/mini-spec.md` contendo a linha `**Nota de versão:** X`;
  - `templates/acompanhamento-visual.html` diferente da versão do kit;
  - `scripts/new-feature.sh` diferente da versão do kit.

  Depois de rodar o `adopt.sh`:
  - `templates/mini-spec.md` aparece no prompt de merge (entre "copie daqui" e "até aqui") e não em SUBSTITUIR;
  - `templates/acompanhamento-visual.html` e `scripts/new-feature.sh` aparecem em SUBSTITUIR e não no merge;
  - o `templates/mini-spec.md` do projeto mantém a linha `Nota de versão`, e existe o `templates/mini-spec.md.kit`.
- [ ] **K6, `config/SKILL.md`.** O grupo SUBSTITUIR manda:
  - listar as linhas que só existem na versão do projeto (cita `git diff --no-index`);
  - dar um destino para cada uma: constitution ou `CLAUDE.md`, PR para o kit, ou sair.

  A lista do grupo FUNDIR cita os templates de documento.
- [ ] **K7, `adopt.sh` e o marcador:**

  | Projeto | `.agentic/adocao.json` esperado |
  |---|---|
  | `specs/008-a` e `specs/052-b` | `"execution_plan_desde": "053"` |
  | só `specs/009-a` | `"010"` |
  | só `specs/000-exemplo-*` e `specs/legado/070-x` | `"001"` |
  | marcador já existente com `"040"` | continua `"040"`, sem `.kit` |

  A saída do `adopt.sh` cita `execution-plan.md exigido a partir da spec`.
- [ ] **K7, `validate-structure.sh`.** Projeto com o marcador `"010"`, `specs/008-a/tasks.md` e `specs/010-b/tasks.md`, sem `execution-plan.md`:
  - não há aviso para `008-a`;
  - há aviso para `010-b`.

  Sem o marcador, com 3 specs nessa situação: **uma** linha de AVISO com `3 spec(s)` e `/agentic:config`, e nenhuma linha por spec.
- [ ] **Estático:**
  - manual §3 e README citam `.agentic/adocao.json`;
  - o manual explica o que é substituído e o que é fundido.
- [ ] Rodar, anotar N erros e comitar: `test(kit): templates fundidos e specs antigas (K6/K7)`.

### Task 2 — `adopt.sh`

- [ ] **`kit_owned`:** `docs/agentic-manual.md`, `templates/acompanhamento-visual.html`, `scripts/*` e `specs/000-exemplo-favoritar-itens/*`. Os outros `templates/*` vão para FUNDIR.
- [ ] **Marcador.** Depois da cópia, se `$TARGET/.agentic/adocao.json` não existir:
  - calcule o maior `NNN` entre as pastas `specs/[0-9][0-9][0-9]-*`, ignorando `000-*`; o `find` com `-maxdepth 1` já deixa o `legado/` de fora;
  - grave `{ "execution_plan_desde": "%03d" }` com `10#máximo + 1` (sem spec, `001`);
  - imprima `execution-plan.md exigido a partir da spec NNN (.agentic/adocao.json)`.

  Se o marcador existir, não toque nele.
- [ ] **Próximos passos impressos no fim:** a linha do marcador.
- [ ] Commit: `feat: adopt funde templates e registra a adocao (K6/K7)`.

### Task 3 — `validate-structure.sh` (payload)

- [ ] Leia `execution_plan_desde` de `.agentic/adocao.json`, com `sed`, como no `multirepo.json`.
- [ ] **Com o marcador:** só avise `tasks.md sem execution-plan.md` quando `10#NNN >= 10#desde`.
- [ ] **Sem o marcador:** acumule as specs e, no fim da seção, emita um único `warn`:

  > `N spec(s) com tasks.md sem execution-plan.md: 003, 004, … (rode /agentic:config para registrar as anteriores à adoção)`

  Se a lista for longa, mostre no máximo 10 números e `…`.
- [ ] Commit: `feat: validate-structure so cobra execution-plan a partir da adocao (K7)`.

### Task 4 — Skills, manual e README

- [ ] **`config/SKILL.md`, Passo 2:**
  - SUBSTITUIR: a lista de linhas que só existem no projeto e o destino de cada uma (design, K6), antes do OK;
  - FUNDIR: cita os templates de documento;
  - a lista de arquivos do kit passa a ser `docs/agentic-manual.md`, `scripts/`, a feature-exemplo e `templates/acompanhamento-visual.html`.
- [ ] **`config/SKILL.md`, Passo 6:** a linha `.agentic/adocao.json` na tabela.
- [ ] **Manual §3 (payload):** um parágrafo "O que é do kit e o que é do projeto" com o marcador.
- [ ] **README, "Manter o kit":** uma linha sobre o marcador.
- [ ] **Roadmap:** linha no histórico. `plugin.json` → `1.8.0`.
- [ ] Commit: `feat: config lista o que se perde antes de substituir; docs (K6/K7)`.

### Task 5 — Verificação e PR

- [ ] Suíte → `0 erro(s)`.
- [ ] **Testes negativos:**
  - tirar o `10#` da comparação no `validate-structure` → ERRO no caso `008`/`010`;
  - devolver `templates/*` ao `kit_owned` → ERRO no caso da mini-spec.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Push. O CI precisa passar no Linux e no macOS.
- [ ] Revisão independente (subagente opus). Critical/Important: corrigir com RED→GREEN.
- [ ] Atualizar o PR. Merge é humano.
- [ ] **Depois do merge (humano):** no Project, rodar `/agentic:config` na 1.8.0. Os 49 avisos devem sumir (marcador `053`), e a linha da mini-spec deve ser preservada.
