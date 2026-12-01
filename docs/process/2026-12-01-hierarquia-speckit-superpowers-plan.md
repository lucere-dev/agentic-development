# Hierarquia Spec Kit × Superpowers — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development ou superpowers:executing-plans para executar este plano task a task. Os passos usam checkbox (`- [ ]`).

**Objetivo:** fazer `/feature`, `/bug` e `/modulo` invocarem pelo nome as skills do Superpowers, sob uma hierarquia explícita (Spec Kit → Superpowers → Claude Code), e fazer o CI detectar regressões.

**Arquitetura:** a regra canônica fica no manual (§2.1) e resumida no `CLAUDE.md`; os comandos citam as skills no passo certo; o `validate-structure.sh` funciona como suíte de testes desta mudança (ERRO no modo kit, AVISO no modo projeto).

**Stack:** Markdown, Bash (`scripts/validate-structure.sh`, `scripts/adopt.sh`).

**Spec:** [docs/process/2026-11-30-hierarquia-speckit-superpowers-design.md](2026-11-30-hierarquia-speckit-superpowers-design.md) (aprovado em 2026-12-01).

## Restrições globais

- Branch de trabalho: `adota-agentic`. Nunca comitar na `main`; PR só é aberto com OK humano.
- Nomes de skill sempre na forma completa `superpowers:<nome>`: `brainstorming`, `writing-plans`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review`, `receiving-code-review`, `finishing-a-development-branch` (este último só citado como "não usar").
- Título exato da seção do manual: `### 2.1 Hierarquia de ferramentas e mapeamento etapa → skill`.
- Título exato da seção do `CLAUDE.md`: `## Hierarquia de ferramentas (Spec Kit × Superpowers)`.
- Artefato novo: `specs/NNN-*/execution-plan.md`; cada passo cita uma task `T[0-9]{3}`.
- ADR-002 fica **só no kit**; manual e ROADMAP o citam como "ADR-002 do kit (repositório-template)", **sem** link relativo.
- Manual continua neutro: nomes de skill aparecem como "implementação de referência".
- Fora de escopo: subagentes, worktrees, modelo por etapa (melhoria seguinte, design §8.1), SETUP/ONBOARDING, PR template.
- Arquivos `.sh` em LF (já garantido por `.gitattributes`).

## Foco de revisão

1. **Projeto já adotado com arquivos antigos** — o script novo no modo projeto, com `CLAUDE.md`/comandos/manual sem as citações, deve dar AVISO e sair com 0. Teste na Task 10, passo 3.
2. **Arquivo de comando ausente** — a checagem de citação não pode quebrar nem duplicar erro; só checa se o arquivo existe (a ausência já é ERRO na seção "Arquivos base"). Coberto pelo guard `[ -f ]` da Task 1.
3. **Falso positivo por substring** — o `/bug` vai dizer "não usa `brainstorming`"; por isso a checagem procura o nome completo `superpowers:<nome>` e o `/bug` cita a exclusão sem esse prefixo. Coberto nas Tasks 1 e 6.
4. **Fonte paralela criada pelo próprio Superpowers** — o `brainstorming`/`writing-plans` usam `docs/superpowers/` por padrão; o script deve avisar. Teste na Task 10, passo 4.
5. **Plano operacional órfão** — `execution-plan.md` sem `tasks.md` é ERRO nos dois modos. Teste na Task 10, passo 4.

---

### Task 1: Checagens novas no `validate-structure.sh` (RED)

**Arquivos:**
- Modificar: `scripts/validate-structure.sh` (nova seção antes de `-- Specs --`; novas linhas dentro do loop de specs; aviso de `docs/superpowers/` antes de `-- Higiene --`)

**Interfaces:**
- Produz: as funções `lvl MSG` (err no kit, warn no projeto) e `require_cite ARQ SKILL...`; a seção `-- Integração Superpowers --`. As Tasks 2–8 ficam "verdes" quando suas linhas nesta seção viram ✅.

- [ ] **Passo 1: Adicionar as funções após `require_dir`**

```bash
lvl() { if [ "$MODE" = "kit" ]; then err "$1"; else warn "$1"; fi; }
require_cite() {
  f="$1"; shift
  [ -f "$f" ] || return 0   # ausência já é ERRO em "Arquivos base"
  for s in "$@"; do
    grep -q "superpowers:$s" "$f" && ok "$f cita superpowers:$s" \
      || lvl "$f não cita superpowers:$s"
  done
}
```

- [ ] **Passo 2: Adicionar a seção `-- Integração Superpowers --`** com:
  - `require_cite .claude/skills/feature/SKILL.md brainstorming writing-plans test-driven-development systematic-debugging verification-before-completion requesting-code-review`
  - `require_cite .claude/skills/bug/SKILL.md test-driven-development systematic-debugging verification-before-completion`
  - `require_cite .claude/skills/modulo/SKILL.md brainstorming`
  - `grep -q "Hierarquia de ferramentas" docs/agentic-manual.md` → `ok "manual tem a seção Hierarquia de ferramentas"` / `lvl "manual sem a seção Hierarquia de ferramentas"`
  - `grep -q "Hierarquia de ferramentas (Spec Kit × Superpowers)" CLAUDE.md` → `ok "CLAUDE.md define a Hierarquia de ferramentas"` / `lvl "CLAUDE.md não define a Hierarquia de ferramentas"`

- [ ] **Passo 3: No loop de `specs/`, após a checagem de `tasks.md` sem `plan.md`:**
  - `execution-plan.md` existe e `tasks.md` não → `err "$base: execution-plan.md sem tasks.md (plano órfão)"` (ERRO nos dois modos)
  - `execution-plan.md` existe e `grep -Eq "T[0-9]{3}"` falha → `warn "$base: execution-plan.md não referencia nenhuma task Txxx"`
  - `tasks.md` existe e `execution-plan.md` não → `warn "$base: tasks.md sem execution-plan.md"`

- [ ] **Passo 4: Antes de `-- Higiene --`:** `[ -d docs/superpowers ] && warn "docs/superpowers/ existe — possível segunda fonte de verdade (use specs/NNN-*/)"`

- [ ] **Passo 5: Rodar e confirmar o RED**

Run: `bash scripts/validate-structure.sh kit; echo "exit=$?"`
Esperado: `exit=1`, com ERRO para cada uma das 10 citações de skill, para o manual e para o `CLAUDE.md`, e AVISO `000-exemplo-favoritar-itens: tasks.md sem execution-plan.md`.

- [ ] **Passo 6: Commit**

```bash
git add scripts/validate-structure.sh
git commit -m "test(validate): checagens da hierarquia Spec Kit x Superpowers"
```

### Task 2: Manual — §2.1 e ajustes nas trilhas

**Arquivos:**
- Modificar: `docs/agentic-manual.md` (cabeçalho "Versão 1.0" → "Versão 1.1"; §2 lista de ferramentas; nova §2.1 após §2; §3 árvore; §6 fluxo + DoD; §7 fluxo + mermaid + DoD; Apêndice A)

**Interfaces:**
- Produz: o título exato `### 2.1 Hierarquia de ferramentas e mapeamento etapa → skill`, referenciado pelo `CLAUDE.md` (Task 3) e pelos comandos (Tasks 5–7).

- [ ] **Passo 1: §2, linha "Disciplina de execução do agente"** — acrescentar que a disciplina é invocada pelo nome em cada etapa e subordinada ao Spec Kit (ver §2.1).
- [ ] **Passo 2: Escrever a §2.1** com: diagrama das 3 camadas (design §5.1); dono de cada artefato (`spec.md`, `plan.md`, `tasks.md` = Spec Kit; `execution-plan.md` = derivado); a tabela etapa → skill → onde entra → restrições (design §5.2, incluindo a linha "não usar" do `finishing-a-development-branch` e a nota "Trilha 1 não usa brainstorming nem writing-plans"); a frase "regras internas das skills que conflitem com este processo (documento próprio, encadeamento automático, merge) cedem"; a referência "decisão registrada no ADR-002 do kit (repositório-template)".
- [ ] **Passo 3: §3** — na árvore, comentário em `specs/`: `# spec.md · plan.md · tasks.md · execution-plan.md`.
- [ ] **Passo 4: §6** — no fluxo, entre TASKS e IMPLEMENT: `EXEC PLAN → execution-plan.md derivado de tasks.md (writing-plans)`; antes de CONVERGE: `REVIEW → review do agente com critérios (requesting-code-review)`; no DoD: `- [ ] execution-plan.md derivado de tasks.md, sem divergência de plan/tasks`.
- [ ] **Passo 5: §7** — no fluxo texto e no mermaid, `EXEC PLAN` entre o gate do ANALYZE e IMPLEMENT; mesmo item no DoD (herdado da T2 — basta confirmar que "tudo da Trilha 2" cobre).
- [ ] **Passo 6: Apêndice A** — T2: `tasks → exec-plan → implement → review → converge`; T3: `analyze* → exec-plan → implement (fases, TDD) → review → converge`.
- [ ] **Passo 7: Verificar**

Run: `bash scripts/validate-structure.sh kit | grep -i "hierarquia"`
Esperado: `✅` para a seção do manual (a linha do `CLAUDE.md` ainda falha).

- [ ] **Passo 8: Commit** — `git commit -am "docs(manual): hierarquia de ferramentas e mapeamento etapa -> skill (v1.1)"`

### Task 3: `CLAUDE.md` — hierarquia

**Arquivos:**
- Modificar: `CLAUDE.md` (nova seção após "Regras de comportamento")

**Interfaces:**
- Consome: título da §2.1 (Task 2).

- [ ] **Passo 1: Escrever `## Hierarquia de ferramentas (Spec Kit × Superpowers)`** com até 6 linhas: Spec Kit é fonte de verdade (`spec.md`/`plan.md`/`tasks.md`); Superpowers é disciplina de execução invocada pelo nome em cada etapa, nunca segunda fonte de verdade; plano operacional só em `specs/NNN-*/execution-plan.md`, derivado de `tasks.md` (divergiu → volta ao Spec Kit); nada em `docs/superpowers/`; regras internas das skills que conflitem com este arquivo (documento próprio, encadeamento automático, merge) cedem; mapeamento completo no manual §2.1.
- [ ] **Passo 2: Verificar** — `bash scripts/validate-structure.sh kit | grep -E "CLAUDE|Hierarquia"` → nenhum `❌`.
- [ ] **Passo 3: Commit** — `git commit -am "docs(claude): regra de hierarquia Spec Kit x Superpowers"`

### Task 4: ADR-002 e exclusão no `adopt.sh`

**Arquivos:**
- Criar: `docs/adr/ADR-002-hierarquia-speckit-superpowers.md`
- Modificar: `scripts/adopt.sh` (comentário logo após o bloco de comentários sobre `constitution-seed`, antes de `COPIED=0`)

- [ ] **Passo 1: Escrever o ADR-002** no formato de `ADR-000-template.md`: `Status: Proposed`, `Data: [AJUSTAR]`, `Decisores: [AJUSTAR]`; Contexto = design §1; Decisão = §5.1 + resumo de §5.2 (aponta para manual §2.1); Consequências (positivas: disciplina garantida, fonte única; negativas: atualizar 3 comandos se o plugin mudar, mitigado pelo CI); Alternativas = B e C do design §4.
- [ ] **Passo 2: Comentário no `adopt.sh`**: o ADR-002 não vai para os projetos — eles numeram seus ADRs a partir do 002 (ADOPTION.md 6.2) e haveria colisão; a regra chega pelo manual §2.1 e pelo `CLAUDE.md`.
- [ ] **Passo 3: Verificar** — `bash scripts/validate-structure.sh kit | grep "ADR"` → `✅ 2 ADR(s) registrados`; `bash -n scripts/adopt.sh` sem saída.
- [ ] **Passo 4: Commit** — `git add docs/adr/ADR-002-hierarquia-speckit-superpowers.md scripts/adopt.sh && git commit -m "docs(adr): ADR-002 hierarquia Spec Kit x Superpowers (Proposed, so no kit)"`

### Task 5: `/feature` invoca as skills

**Arquivos:**
- Modificar: `.claude/skills/feature/SKILL.md`

**Interfaces:**
- Consome: manual §2.1 (Task 2) — uma linha no topo: "Mapeamento etapa → skill e hierarquia: manual §2.1. Regras internas das skills que conflitem com este comando cedem."

- [ ] **Passo 1: Etapa 2** — novo item 1: invoque `superpowers:brainstorming` só para o quê/porquê; não grava documento próprio nem chama `writing-plans`; a saída alimenta o `/speckit.specify` (T3: antes do Example Mapping). Renumerar os itens.
- [ ] **Passo 2: Etapa 4** — após `/speckit.tasks` (T2) / após o gate do `analyze` (T3): invoque `superpowers:writing-plans` e grave em `specs/NNN-*/execution-plan.md`; cada passo cita `Txxx`/FR; não cria task nem muda arquitetura; divergência → pare, aponte o conflito e volte ao Spec Kit (com o gate correspondente).
- [ ] **Passo 3: Etapa 5** — implemente seguindo o `execution-plan.md`, com `superpowers:test-driven-development` em cada task; qualquer falha inesperada → `superpowers:systematic-debugging` antes de corrigir; antes de marcar task concluída em `tasks.md` → `superpowers:verification-before-completion`.
- [ ] **Passo 4: Etapa 6** — item 1 usa `superpowers:verification-before-completion`; o review passa a valer para T2 e T3 via `superpowers:requesting-code-review` com os critérios do manual (T3 + segurança e arquitetura), antes do `/speckit.converge`.
- [ ] **Passo 5: Etapa 7** — comentários do review humano tratados com `superpowers:receiving-code-review` (comentário que muda requisito → CLARIFICATION); "não use `superpowers:finishing-a-development-branch`: merge é humano".
- [ ] **Passo 6: Verificar** — `bash scripts/validate-structure.sh kit | grep "feature/SKILL"` → 6 linhas `✅`, nenhuma `❌`.
- [ ] **Passo 7: Commit** — `git commit -am "feat(feature): invoca skills Superpowers por etapa"`

### Task 6: `/bug` invoca as skills

**Arquivos:**
- Modificar: `.claude/skills/bug/SKILL.md`

- [ ] **Passo 1:** linha de referência ao manual §2.1 (igual à Task 5).
- [ ] **Passo 2:** passo 1 (reproduzir/RED) e passo 3 (GREEN/refactor) → `superpowers:test-driven-development`; passo 2 (causa raiz) → `superpowers:systematic-debugging`; passo 4 (suíte) e antes do PR → `superpowers:verification-before-completion`.
- [ ] **Passo 3:** frase "Trilha 1 não usa brainstorming nem writing-plans — a mini-spec basta" **sem** o prefixo `superpowers:` (Foco de revisão 3).
- [ ] **Passo 4: Verificar** — `bash scripts/validate-structure.sh kit | grep "bug/SKILL"` → 3 `✅`.
- [ ] **Passo 5: Commit** — `git commit -am "feat(bug): invoca skills Superpowers por etapa"`

### Task 7: `/modulo` invoca o brainstorming

**Arquivos:**
- Modificar: `.claude/skills/modulo/SKILL.md`

- [ ] **Passo 1:** Etapa 1 — antes de produzir os artefatos, invoque `superpowers:brainstorming` para explorar problema, personas e regras com o usuário; saída vai para `docs/product/<modulo>/` (nunca `docs/superpowers/`); não encadeia `writing-plans`.
- [ ] **Passo 2:** reforçar na regra central: "nenhuma skill de implementação (TDD, writing-plans) é invocada nesta skill".
- [ ] **Passo 3: Verificar** — `bash scripts/validate-structure.sh kit | grep "modulo/SKILL"` → 1 `✅`.
- [ ] **Passo 4: Commit** — `git commit -am "feat(modulo): invoca brainstorming na discovery"`

### Task 8: `execution-plan.md` de exemplo

**Arquivos:**
- Criar: `specs/000-exemplo-favoritar-itens/execution-plan.md`
- Modificar: `scripts/adopt.sh` (`MANIFEST`: adicionar `"specs/000-exemplo-favoritar-itens/execution-plan.md"` após `tasks.md`)

- [ ] **Passo 1: Escrever o exemplo** (≤ 40 linhas): aviso "EXEMPLO DE REFERÊNCIA — derivado de tasks.md; não redefine plan nem tasks"; uma seção por task T001–T009 com 2–4 passos operacionais (arquivo/teste a criar, comando de verificação genérico), cada seção começando com `Txxx (FR-…)`; ordem: T001–T002, depois T003–T005, T006–T007, T008–T009.
- [ ] **Passo 2: Verificar** — `bash scripts/validate-structure.sh kit | grep "000-exemplo"` → sem o aviso "tasks.md sem execution-plan.md".
- [ ] **Passo 3: Commit** — `git add specs/000-exemplo-favoritar-itens/execution-plan.md scripts/adopt.sh && git commit -m "docs(exemplo): execution-plan.md derivado de tasks.md"`

### Task 9: ROADMAP

**Arquivos:**
- Modificar: `ROADMAP.md`

- [ ] **Passo 1:** H1 — novo item `- [ ] Integração explícita das skills Superpowers + hierarquia Spec Kit × Superpowers (ADR-002 do kit)` (marcar `[x]` só após o merge).
- [ ] **Passo 2:** H1 — novo item `- [ ] Paralelismo de baixo risco e modelo por etapa (revisor em subagente, revisões/buscas paralelas, ADR-003) — próxima melhoria`.
- [ ] **Passo 2b:** H1 — novo item `- [ ] Modo multi-repo opcional (repo de specs + cópia travada nos repos de código) — 3ª melhoria; decisões em docs/process/2026-12-01-multi-repo-decisoes.md`.
- [ ] **Passo 2c:** H1 — novo item `- [ ] Todo trabalho em worktree próprio por demanda (superpowers:using-git-worktrees); após a aprovação/merge do PR, oferecer a limpeza do worktree (sempre com confirmação humana) — 4ª melhoria`.
- [ ] **Passo 3:** H3 — linha: "Workflows preservam a hierarquia do ADR-002 do kit e as invocações de skill."
- [ ] **Passo 4:** H4 — no item de paralelização, citar `superpowers:subagent-driven-development` / `superpowers:dispatching-parallel-agents` e worktrees como implementação de referência.
- [ ] **Passo 5:** Histórico — linha `| 2026-12-01 | Hierarquia Spec Kit × Superpowers e skills invocadas por etapa | [nome] |`.
- [ ] **Passo 6: Commit** — `git commit -am "docs(roadmap): hierarquia Superpowers e proxima melhoria"`

### Task 9b: Acompanhamento visual opcional (pedido humano de 2026-12-01 — aguardando OK para entrar neste PR)

**Arquivos:**
- Já criado: `templates/acompanhamento-visual.html` (template com estado em JSON; prévia publicada)
- Modificar: `.claude/skills/feature/SKILL.md`, `.claude/skills/bug/SKILL.md`, `.claude/skills/modulo/SKILL.md`, `docs/agentic-manual.md` (§2.1, uma linha), `scripts/adopt.sh` (`MANIFEST`), `scripts/validate-structure.sh` (`require_file templates/acompanhamento-visual.html`)

- [ ] **Passo 1:** `/feature` Etapa 0, logo após a trilha confirmada (e `/bug`/`/modulo` no início): perguntar "Quer acompanhar o processo visualmente num artifact do claude.ai?". Sim → copiar o template para um caminho temporário da sessão (nunca no repo), preencher o JSON `estado`, publicar com a ferramenta Artifact e entregar o link; republicar o mesmo caminho a cada etapa, gate, contagem de testes ou pendência. Não → seguir sem painel. Sem ferramenta Artifact disponível → dizer isso em uma linha e seguir.
- [ ] **Passo 2:** regra de privacidade nos comandos e no manual: o painel leva só status, IDs (FR/Txxx), caminhos e números — nunca conteúdo da spec, regras, dados, segredos ou código.
- [ ] **Passo 3:** adicionar o template ao `MANIFEST` do `adopt.sh` e ao `require_file` do `validate-structure.sh`.
- [ ] **Passo 4: Verificar** — `bash scripts/validate-structure.sh kit` → `✅ templates/acompanhamento-visual.html`, 0 erros.
- [ ] **Passo 5: Commit** — `git commit -am "feat: acompanhamento visual opcional via artifact"`

### Task 10: Verificação final e PR (rascunho)

- [ ] **Passo 1: Kit verde**

Run: `bash scripts/validate-structure.sh kit; echo "exit=$?"`
Esperado: `0 erro(s), 0 aviso(s)`, `exit=0`.

- [ ] **Passo 2: Teste negativo (modo kit)** — trocar temporariamente `superpowers:systematic-debugging` por `systematic-debugging` em `.claude/skills/bug/SKILL.md`, rodar o comando do passo 1 → esperado `❌ ... não cita superpowers:systematic-debugging` e `exit=1`; restaurar com `git checkout .claude/skills/bug/SKILL.md` e rodar de novo → `exit=0`.

- [ ] **Passo 3: Projeto com arquivos antigos (modo projeto)** — num diretório temporário (scratchpad): `git worktree add <tmp> main`, copiar só o `scripts/validate-structure.sh` novo para lá, criar `.specify/memory/constitution.md` com 10 linhas `1.`…`10.`, rodar `bash scripts/validate-structure.sh` → esperado: as citações ausentes aparecem como `⚠️  AVISO` e nenhum `❌` vindo da seção "Integração Superpowers"; remover com `git worktree remove <tmp> --force`.

- [ ] **Passo 4: Órfão e fonte paralela** — no kit: criar `specs/999-tmp/spec.md` (com "FR-001") e `specs/999-tmp/execution-plan.md`, e `docs/superpowers/x.md`; rodar → esperado `❌ 999-tmp: execution-plan.md sem tasks.md (plano órfão)` e `⚠️ docs/superpowers/ existe`; apagar `specs/999-tmp` e `docs/superpowers` e rodar de novo → `exit=0`.

- [ ] **Passo 5: Rascunho do PR** — preencher `.github/PULL_REQUEST_TEMPLATE.md` com: trilha 2 (kit), spec = design + ADR-002, itens G1–G4 com evidência (saídas dos passos 1–4), fora de escopo (design §8 e §8.1). Apresentar ao humano; **abrir o PR só com OK explícito**.
