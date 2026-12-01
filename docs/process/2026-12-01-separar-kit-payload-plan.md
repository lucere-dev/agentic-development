# Separar o kit do payload — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development ou superpowers:executing-plans para executar este plano task a task. Os passos usam checkbox (`- [ ]`).

**Objetivo:** mover para `payload/` tudo o que vai para os projetos, deixar a raiz só com o kit e fazer o `adopt.sh` copiar `payload/` inteiro.

**Arquitetura:**
- `payload/` é o espelho exato da raiz de um projeto.
- A raiz guarda os guias, os ADRs e designs do kit, a seed da constitution e os scripts de distribuição.
- O novo `scripts/validate-kit.sh` é a suíte desta mudança. Ele valida as duas partes e roda um teste de ponta a ponta do `adopt.sh` num diretório temporário.

**Stack:** Bash, Markdown, GitHub Actions.

**Spec:** [docs/adr/ADR-003-separar-kit-e-payload.md](../adr/ADR-003-separar-kit-e-payload.md) (Accepted, 2026-12-01).

## Restrições globais

- Branch: `adr-003-estrutura-kit` (empilhada sobre `adota-agentic`, PR #1). Nunca comitar na `main`; PR só com OK humano.
- Mover arquivos com `git mv`, para preservar o histórico. Mudança de conteúdo vai em commit separado do movimento.
- Dentro de `payload/`, os caminhos são iguais aos de um projeto. Nenhum arquivo de `payload/` referencia `payload/`.
- Arquivo de `payload/` que cita algo que só existe no kit (`SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `docs/process/`, `templates/constitution-seed.md`, ADR-002/003) escreve "do kit" na mesma linha e não usa link.
- O `adopt.sh` mantém o comportamento de colisão: nunca sobrescreve; deixa `<arquivo>.kit` ao lado e imprime o prompt de merge.
- O `payload/scripts/validate-structure.sh` mantém os dois modos (`project` padrão; `kit` = validar o payload sem `.specify/`). A checagem da seed sai dele e vai para o `validate-kit.sh`.
- `.sh` em LF (o `.gitattributes` da raiz cobre `payload/`).

## Decisões do plano (chamadas do agente, confirmar no gate)

- **P1. ROADMAP só no kit.** O ADR esboçou um "roadmap do projeto" no payload, mas o conteúdo atual inteiro trata da evolução do processo (dono: tech lead do kit). Proposta: `ROADMAP.md` fica só na raiz e sai do payload; o `validate-structure.sh` de projeto deixa de exigi-lo. Alternativa: um `payload/ROADMAP.md` enxuto, só com "versão do kit adotada" e um link textual para o roadmap do kit.
- **P2. `docs/architecture/overview.md` passa a ser copiado também no brownfield**, como esqueleto com `[AJUSTAR]`. Hoje o `adopt.sh` o pula, mas o validate de projeto o exige como arquivo obrigatório. O protocolo §3.2 do manual continua mandando gerá-lo a partir do código real, e o esqueleto é sobrescrito nesse passo.
- **P3. A raiz ganha `.github/PULL_REQUEST_TEMPLATE.md` próprio do kit**, curto: ADR/design, plano e saída do `validate-kit.sh`. O template dos projetos vai para `payload/.github/`.
- **P4. Desmarcar o repositório como "Template repository"** (`gh api -X PATCH … -F is_template=false`) só depois do merge e com OK humano. Até lá, o workflow com `is_template` continua inofensivo.

## Foco de revisão

1. **Arquivos ocultos no payload** (`.claude/`, `.github/`): o `adopt.sh` precisa copiá-los. Teste na Task 3 (smoke greenfield conta `.claude/skills/feature/SKILL.md` e `.github/workflows/validate-structure.yml` no alvo).
2. **Colisão no brownfield:** um `CLAUDE.md` existente não é sobrescrito e ganha `CLAUDE.md.kit`. Teste na Task 3.
3. **Referência solta do payload para o kit:** um arquivo que cita `SETUP.md` sem "do kit" vira um link morto no projeto. Teste na Task 1 (seção "Referências do payload") e caso negativo na Task 8.
4. **Payload que não passa como projeto:** um projeto recém-adotado precisa passar no validate de projeto (com constitution de 10 regras). Teste na Task 3.
5. **Sessões abertas na raiz do kit perdem `/feature`, `/bug` e `/modulo`** (consequência aceita no ADR). O `CLAUDE.md` do kit precisa dizer como testá-los (Task 5).

---

### Task 1: `scripts/validate-kit.sh` (RED)

**Arquivos:**
- Criar: `scripts/validate-kit.sh`

**Interfaces:**
- Produz: `bash scripts/validate-kit.sh` → sai 0 só se todas as seções passarem. Mesmo estilo de saída do `validate-structure.sh` (`✅` / `❌ ERRO:` / `⚠️  AVISO:` e "Resultado: N erro(s), M aviso(s)"). As Tasks 2–7 ficam verdes quando suas seções viram ✅.

- [ ] **Passo 1: Escrever o script com as seções:**
  1. `-- Kit (raiz) --`
     - Exige: `CLAUDE.md`, `README.md`, `SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `ROADMAP.md`, `templates/constitution-seed.md`, `scripts/adopt.sh`, `docs/adr/ADR-002-*.md`, `docs/adr/ADR-003-*.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `.github/workflows/validate-kit.yml`.
     - ERRO se a raiz ainda tiver `.claude/skills/`, `specs/`, `docs/agentic-manual.md`, `templates/spec-template.md` ou `scripts/validate-structure.sh` (vazamento do payload).
     - ERRO se o `CLAUDE.md` da raiz contiver `.specify/memory/constitution.md` (é o do projeto, não o do kit).
  2. `-- Payload --`: `[ -d payload ]` senão ERRO; roda `(cd payload && bash scripts/validate-structure.sh kit)` e herda o exit (≠0 → ERRO "payload reprovado no validate-structure (modo kit)").
  3. `-- Referências do payload --`: em `payload/**/*.{md,html,sh,yml}`, cada linha que casa `SETUP\.md|ADOPTION\.md|ONBOARDING\.md|docs/process/|constitution-seed|ADR-00[23]` e não contém `do kit` vira ERRO `<arquivo>:<linha> cita arquivo só do kit sem "do kit"`. Nenhum arquivo de `payload/` pode conter a string `payload/` (ERRO).
  4. `-- Adoção (smoke) --`, num `mktemp -d` removido por `trap … EXIT`:
     - **greenfield**: `git init` vazio → `bash scripts/adopt.sh <tmp>` → exige no alvo `CLAUDE.md`, `.claude/skills/feature/SKILL.md`, `.github/workflows/validate-structure.yml`, `specs/000-exemplo-favoritar-itens/execution-plan.md`, `docs/architecture/overview.md`; exige ausência de `payload/`, `SETUP.md`, `ADOPTION.md`, `docs/process/`; cria `.specify/memory/constitution.md` com as linhas `1.` a `10.`; `(cd <tmp> && bash scripts/validate-structure.sh)` → exit 0 (avisos permitidos, porque o `overview.md` tem placeholders).
     - **colisão**: outro `git init` com `CLAUDE.md` contendo `PROJETO-ORIGINAL` → adopt → `CLAUDE.md` ainda contém `PROJETO-ORIGINAL` e `CLAUDE.md.kit` existe.

- [ ] **Passo 2: Rodar e confirmar o RED**
Run: `bash scripts/validate-kit.sh; echo "exit=$?"`
Esperado: `exit=1`; ERRO de `payload/` ausente, de vazamento (`.claude/skills/`, `specs/`, manual…), do `CLAUDE.md` da raiz e do smoke greenfield (falta `.github/workflows/validate-structure.yml`… conforme o adopt atual).

- [ ] **Passo 3: Commit** — `git add scripts/validate-kit.sh && git commit -m "test(kit): validate-kit.sh para a separacao kit/payload"`

### Task 2: Mover o payload (só `git mv`)

**Arquivos (raiz → `payload/`, mesmo caminho relativo):**
- `CLAUDE.md`, `docs/agentic-manual.md`, `docs/adr/ADR-000-template.md`, `docs/adr/ADR-001-adotar-agentic-development.md`, `docs/architecture/overview.md`, `docs/product/README.md`
- `templates/{spec-template,mini-spec,example-mapping,clarification}.md`, `templates/acompanhamento-visual.html`
- `.claude/skills/{feature,bug,modulo}/SKILL.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `.github/ISSUE_TEMPLATE/demanda.md`, `.github/workflows/validate-structure.yml`
- `scripts/new-feature.sh`, `scripts/validate-structure.sh`, `specs/000-exemplo-favoritar-itens/*`
- **Ficam na raiz:** `README.md`, `SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `ROADMAP.md` (P1), `templates/constitution-seed.md`, `docs/adr/ADR-002*`, `docs/adr/ADR-003*`, `docs/process/`, `scripts/adopt.sh`, `.gitattributes`.

- [ ] **Passo 1:** `git mv` de cada arquivo listado (criando `payload/<dir>` antes).
- [ ] **Passo 2: Ajustar o `payload/scripts/validate-structure.sh`:**
  - remover o bloco `if [ "$MODE" = "kit" ]; then require_file "templates/constitution-seed.md"`;
  - remover `require_file "ROADMAP.md"` (P1) (a contagem de ADRs continua passando com o ADR-001).
- [ ] **Passo 3: Verificar** — `(cd payload && bash scripts/validate-structure.sh kit)` → `0 erro(s)`; `bash scripts/validate-kit.sh` → a seção Payload ✅ e os ERROs de vazamento somem; o `CLAUDE.md` da raiz ainda falta (Task 5).
- [ ] **Passo 4: Commit** — dois commits: `refactor(kit): move o payload para payload/ (git mv)` e `refactor(payload): validate-structure sem checagens do kit`.

### Task 3: `adopt.sh` copia `payload/` inteiro

**Arquivos:**
- Modificar: `scripts/adopt.sh`

**Interfaces:**
- Consome: `payload/` (Task 2).
- Produz: `scripts/adopt.sh <alvo>` com o mesmo contrato de saída de hoje (lista `✅`, colisões com `.kit`, prompt de merge, próximos passos).

- [ ] **Passo 1:** trocar o `MANIFEST` por `PAYLOAD="$KIT_ROOT/payload"` e pela lista de arquivos de `(cd "$PAYLOAD" && find . -type f | sed 's|^\./||' | sort)`, que inclui os arquivos ocultos. Remover os comentários de exclusão que deixam de valer; manter um comentário: "o que está em payload/ vai; o resto é do kit (ADR-003)".
- [ ] **Passo 2:** nos "Próximos passos", trocar `cp templates/constitution-seed.md` por `cp "$KIT_ROOT/templates/constitution-seed.md" .specify/memory/constitution.md` (imprimir o caminho absoluto). Atualizar o cabeçalho de uso: serve para projeto novo (repositório vazio) e para projeto existente.
- [ ] **Passo 3: Verificar** — `bash scripts/validate-kit.sh | sed -n '/Adoção/,/Resultado/p'` → greenfield e colisão ✅.
- [ ] **Passo 4: Commit** — `feat(adopt): copia payload/ inteiro (greenfield e brownfield)`

### Task 4: Referências do payload

**Arquivos:**
- Modificar: as linhas que a seção "Referências do payload" acusa. Hoje são: `payload/.github/workflows/validate-structure.yml`, `payload/scripts/validate-structure.sh` (mensagens com `ADOPTION.md`/`constitution-seed`), `payload/docs/agentic-manual.md` (ADR-002 já diz "do kit"; conferir) e `payload/scripts/new-feature.sh` (README da feature; não é do kit, conferir o falso positivo).

- [ ] **Passo 1:** `payload/.github/workflows/validate-structure.yml` volta a ser só de projeto: remover a detecção `is_template` e rodar `./scripts/validate-structure.sh`. O comentário cita "SETUP.md do kit".
- [ ] **Passo 2:** reescrever as demais linhas acusadas acrescentando "do kit" (ex.: "a partir da `templates/constitution-seed.md` do kit (ADOPTION.md do kit, Passo 5)").
- [ ] **Passo 3: Verificar** — `bash scripts/validate-kit.sh | sed -n '/Referências/,/Adoção/p'` → nenhum ❌.
- [ ] **Passo 4: Commit** — `fix(payload): referencias ao kit explicitas e workflow so de projeto`

### Task 5: Raiz do kit — `CLAUDE.md`, PR template e CI

**Arquivos:**
- Criar: `CLAUDE.md` (kit), `.github/PULL_REQUEST_TEMPLATE.md` (kit, P3), `.github/workflows/validate-kit.yml`

- [ ] **Passo 1: `CLAUDE.md` do kit** (≤ 30 linhas):
  - este repositório é o kit; `payload/` é o que vai para os projetos (ADR-003);
  - mudança de processo segue a Trilha 2 adaptada: design em `docs/process/`, plano, `scripts/validate-kit.sh` verde, PR;
  - ADRs do kit em `docs/adr/` (numeração própria, nunca copiados);
  - arquivo de `payload/` só referencia `payload/`; citação ao kit escreve "do kit";
  - para testar `/feature`, `/bug` e `/modulo`, abra a sessão em `payload/` ou num repositório de treino adotado;
  - regras humanas: nunca comitar na `main`, merge e segurança são humanos.
  - Não citar `.specify/memory/constitution.md`.
- [ ] **Passo 2: PR template do kit:** seções ADR/design, plano, evidência (`validate-kit.sh` → N erros/M avisos, exit), mudanças no payload (o que os projetos vão receber), follow-ups.
- [ ] **Passo 3: `validate-kit.yml`** em `pull_request` e em push na `main`: checkout, `bash scripts/validate-kit.sh`.
- [ ] **Passo 4: Verificar** — `bash scripts/validate-kit.sh; echo "exit=$?"` → seção Kit ✅.
- [ ] **Passo 5: Commit** — `feat(kit): CLAUDE.md, PR template e CI proprios do kit`

### Task 6: Guias do kit

**Arquivos:**
- Modificar: `README.md`, `SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `docs/adr/ADR-002-hierarquia-speckit-superpowers.md` (caminhos `scripts/validate-structure.sh` → `payload/scripts/…`)

- [ ] **Passo 1: `README.md`:**
  - a tabela "Por onde começar" ganha a linha "Mantendo o kit → `CLAUDE.md` + `docs/process/`";
  - nova seção curta "Estrutura" com o desenho de `ADR-003` (raiz = kit; `payload/` = projeto);
  - "Instanciar em um projeto novo" passa a ser: repositório vazio + `./scripts/adopt.sh <projeto>`.
- [ ] **Passo 2: `SETUP.md`:**
  - B: a árvore de conteúdo mostra `payload/`;
  - B (linha 161): trocar "marque o repo como Template repository" por "não é necessário marcar como template (ADR-003)";
  - Fase C1: criar o repositório vazio → clonar → `<kit>/scripts/adopt.sh .`;
  - as validações do kit usam `scripts/validate-kit.sh`.
- [ ] **Passo 3: `ADOPTION.md` / `ONBOARDING.md`:** os caminhos para arquivos do payload no clone do kit ganham o prefixo `payload/` (ex.: `~/agentic-template/payload/docs/agentic-manual.md`); a validação do clone usa `scripts/validate-kit.sh`; os passos executados dentro do projeto não mudam.
- [ ] **Passo 4: Verificar** — `grep -nE "Template repository|Use this template|validate-structure.sh kit" README.md SETUP.md ADOPTION.md ONBOARDING.md` → só ocorrências que explicam a mudança; `bash scripts/validate-kit.sh` → exit 0.
- [ ] **Passo 5: Commit** — `docs(kit): guias apontam para payload/ e para o adopt.sh no greenfield`

### Task 7: ROADMAP do kit

**Arquivos:**
- Modificar: `ROADMAP.md`

- [ ] **Passo 1:**
  - H1: item `- [ ] Separar kit e payload (ADR-003)`;
  - a fila de melhorias passa a ser: 1) hierarquia (PR #1), 2) separar kit/payload, 3) paralelismo, 4) multi-repo, 5) worktree por demanda;
  - nas referências a `docs/process/…` e a ADRs, remover os "do repositório-template" e "do kit" (agora o arquivo só vive no kit);
  - Histórico: linha `| 2026-12-01 | ADR-003: kit e payload separados | Thiago Fernandes |`.
- [ ] **Passo 2: Commit** — `docs(roadmap): fila atualizada com a separacao kit/payload`

### Task 8: Verificação final, revisão e PR

- [ ] **Passo 1:** `bash scripts/validate-kit.sh; echo "exit=$?"` → `0 erro(s)`, `exit=0`.
- [ ] **Passo 2: Negativos (restaurar com `git checkout` após cada um):**
  - acrescentar `Veja SETUP.md` em `payload/docs/agentic-manual.md` → ❌ referência, exit=1;
  - `git mv payload/CLAUDE.md CLAUDE.md.tmp` → ❌ payload e smoke, exit=1.
- [ ] **Passo 3:** push da branch e conferir os dois checks no GitHub: `validate-kit` verde. O `validate-structure` do payload não roda no kit, porque fica em `payload/.github`.
- [ ] **Passo 4:** revisão independente da branch (subagente, modelo mais capaz) com este Foco de revisão.
- [ ] **Passo 5:** rascunho do PR com o template do kit. Base: `adota-agentic` enquanto o PR #1 não for mergeado, `main` depois. Apresentar ao humano; abrir só com OK. Desmarcar o template (P4) só depois do merge e com OK.
