# Design — Hierarquia Spec Kit × Superpowers e integração explícita das skills

**Data:** 2026-11-30 · **Status:** aprovado (2026-12-01) · **Branch:** `adota-agentic`
**Natureza:** melhoria do próprio kit de processo (não é feature de produto — por isso não cria pasta em `specs/`; este documento + ADR-002 cumprem o papel de spec).

## 1. Intenção e porquê

Hoje `/feature`, `/bug` e `/modulo` descrevem TDD, debugging e revisão **em texto**, mas não invocam as skills do plugin Superpowers. Resultado: a disciplina depende de o agente "lembrar" dela. Queremos que cada etapa **invoque explicitamente** a skill correspondente.

Ao fazer isso surge um risco: o Superpowers tem seu próprio fluxo de descoberta e planejamento (`brainstorming` → design doc em `docs/superpowers/specs/` → `writing-plans` → plano em `docs/superpowers/plans/` → `finishing-a-development-branch`, que oferece merge local). Ligado ao pé da letra, isso cria **uma segunda fonte de verdade** concorrendo com o Spec Kit e fura gates humanos. Por isso a integração vem junto com uma **hierarquia** explícita.

## 2. Objetivos, não-objetivos, anti-objetivos

**Objetivos**
- G1. Cada etapa dos comandos que tem skill Superpowers correspondente a invoca pelo nome.
- G2. Hierarquia documentada e registrada em ADR: Spec Kit (o quê/como) → Superpowers (disciplina de execução) → Claude Code (orquestração, execução, evidências).
- G3. O plano operacional do Superpowers vive dentro da pasta da feature e é rastreável a tasks/FRs.
- G4. A validação de estrutura (CI) detecta regressões: comando que deixou de citar a skill, plano operacional órfão, árvore `docs/superpowers/` paralela.

**Não-objetivos**
- Subagentes (`subagent-driven-development`, `dispatching-parallel-agents`) e worktrees (`using-git-worktrees`) — pertencem ao Horizonte 4 do roadmap.
- Spec Kit Workflows (Horizonte 3).
- Mudar regra de negócio, gates humanos existentes ou as trilhas.
- Checar no CI se o plugin está instalado (o CI não roda Claude Code).

**Anti-objetivos (seria falha mesmo "funcionando")**
- Existir `docs/superpowers/specs|plans/` com conteúdo que diverge de `specs/NNN/`.
- O `writing-plans` criar tasks, mudar arquitetura ou tecnologia fora do `plan.md`/`tasks.md`.
- Uma skill do Superpowers encadear outra por regra interna e pular um gate do `/feature`.
- Qualquer caminho em que o agente faça merge.

## 3. Restrições

- `CLAUDE.md` e a constitution prevalecem sobre instruções internas das skills do Superpowers (o próprio Superpowers declara que instruções do usuário/CLAUDE.md têm precedência).
- Manual permanece stack/ferramenta-neutro: nomes de skills aparecem como "implementação de referência".
- Projetos já adotados não podem quebrar no CI por causa desta mudança (novas checagens sobre `specs/` existentes são **aviso**, não erro, exceto plano órfão).
- Superpowers instalado: v7.0.2 — nomes conferidos: `brainstorming`, `writing-plans`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review`, `receiving-code-review`, `finishing-a-development-branch`.

## 4. Abordagens consideradas

| Abordagem | Trade-off | Decisão |
|---|---|---|
| **A) Mapeamento central no manual + comandos invocam skills pelo nome + ADR-002** | Invocação explícita (o objetivo); regra num lugar só. Se o plugin mudar, atualizar 3 comandos (a validação acusa). | **Escolhida pelo humano** |
| B) Skills-ponte no repo (`.claude/skills/executar-task/`…) envolvendo o Superpowers | Isola mudanças do plugin; mais indireção e risco de deriva silenciosa | Rejeitada |
| C) Só nos comandos, sem manual | Rápida; manual desatualizado, regra espalhada | Rejeitada |

## 5. Decisões (o "como" decidido)

### 5.1 Hierarquia (vai para ADR-002, CLAUDE.md e manual)

```
Spec Kit      → specify · clarify · plan · tasks · analyze · converge   (fonte de verdade: o quê e como)
   ↓
Superpowers   → brainstorming · writing-plans · TDD · debugging · verification · review   (disciplina de execução)
   ↓
Claude Code   → orquestração (/feature /bug /modulo) · execução · evidências
```

- `spec.md`: o quê/porquê. `plan.md`: arquitetura, tecnologia, componentes, dados, estratégia técnica. `tasks.md`: unidades de trabalho e dependências. Estes são os únicos donos dessas informações.
- `execution-plan.md` (gerado por `writing-plans`): plano **operacional** de como executar as tasks existentes — passos, arquivos tocados, ordem de testes, comandos de verificação. **Deriva** de `tasks.md`; nunca o redefine.

### 5.2 Mapeamento etapa → skill (tabela canônica no manual)

| Etapa | Skill | Onde entra | Restrições (prevalecem sobre a skill) |
|---|---|---|---|
| Discovery | `superpowers:brainstorming` | `/feature` Etapa 2, antes do `/speckit.specify` (T2/T3; na T3 antes do Example Mapping) · `/modulo` Etapa 1 | Só o quê/porquê. **Não** grava design doc em `docs/superpowers/`; **não** invoca `writing-plans`. Saída: entrada do `/speckit.specify` (T2/T3) ou dos artefatos em `docs/product/<modulo>/` (T4). |
| Plano operacional | `superpowers:writing-plans` | `/feature` Etapa 4, após `tasks` (T2) ou após o `analyze` aprovado (T3) | Grava em `specs/NNN-*/execution-plan.md`. Cada passo cita `Txxx` (e FR). Não cria task, não muda arquitetura/tecnologia. Divergência → para, aponta o conflito, volta ao Spec Kit (`plan`/`tasks` + gate correspondente). |
| Implementação | `superpowers:test-driven-development` | `/feature` Etapa 5 (por task) · `/bug` passos 1 e 3 | RED → GREEN → REFACTOR nas regras de negócio. Status das tasks é marcado em `tasks.md`. |
| Investigação de falhas | `superpowers:systematic-debugging` | `/bug` passo 2 (causa raiz) · qualquer falha inesperada em `/feature` Etapas 5–6 | Causa raiz por escrito antes de corrigir. |
| Verificação | `superpowers:verification-before-completion` | Antes de marcar task como concluída, antes do `converge`, antes do PR (`/feature` e `/bug`) | Evidência real (N/N); nunca "tudo certo" sem executar. |
| Revisão | `superpowers:requesting-code-review` | `/feature` Etapa 6, antes do `/speckit.converge` (T2 e T3) | Critérios do manual (constitution, spec, plan, tasks, cenários; T3 + segurança e arquitetura). Não substitui review humano do PR. |
| Feedback de review | `superpowers:receiving-code-review` | Ao tratar comentários do review humano no PR | Comentário que muda requisito → CLARIFICATION, não ajuste silencioso. |
| Fechamento de branch | `superpowers:finishing-a-development-branch` | **Não usar** | Conflita com "merge é humano". Etapa 7 segue `.github/PULL_REQUEST_TEMPLATE.md`. |

Trilha 1 (`/bug`) **não** usa `brainstorming` nem `writing-plans` (mini-spec basta).

### 5.3 Arquivos alterados

1. **`CLAUDE.md`** — nova seção curta "Hierarquia de ferramentas": as 3 camadas; Spec Kit é fonte de verdade; Superpowers é disciplina, nunca segunda fonte; regras internas das skills que conflitem com este processo (documentos próprios, encadeamento automático, merge) cedem; mapeamento canônico no manual §2.1.
2. **`.claude/skills/feature/SKILL.md`** — invocações nas Etapas 2, 4, 5, 6 conforme 5.2; Etapa 4 ganha o passo `execution-plan.md`; Etapa 7 explicita "não usar `finishing-a-development-branch`"; linha de referência ao manual §2.1.
3. **`.claude/skills/bug/SKILL.md`** — `test-driven-development` (passos 1 e 3), `systematic-debugging` (passo 2), `verification-before-completion` (passos 4/6).
4. **`.claude/skills/modulo/SKILL.md`** — `brainstorming` na Etapa 1 com saída em `docs/product/<modulo>/`; reafirma que nenhuma skill de implementação é invocada.
5. **`docs/agentic-manual.md`** — §2: lista de ferramentas atualizada + nova **§2.1 Hierarquia de ferramentas e mapeamento etapa → skill** (tabela 5.2 + regras). §3: `execution-plan.md` na árvore de `specs/`. §6 e §7: passo "EXECUTION PLAN" nos fluxos e no DoD da T2/T3 ("`execution-plan.md` derivado de `tasks.md`, sem divergência"). Apêndice A: passo `exec-plan` nas trilhas 2 e 3. Versão do manual → 1.1.
6. **`docs/adr/ADR-002-hierarquia-speckit-superpowers.md`** — Status: Proposed; contexto, decisão (5.1 + 5.2 resumida), consequências, alternativas (B e C). Decisores/data `[AJUSTAR]`.
7. **`scripts/adopt.sh`** — **não** copia o ADR-002 (decisão humana): projetos já adotados numeram seus ADRs a partir do 002 (ADOPTION.md 6.2), e copiar geraria colisão. A regra chega aos projetos pelo manual §2.1 e pelo `CLAUDE.md`, que são copiados; o ADR-002 é registro da decisão do kit. Como manual e ROADMAP são copiados para os projetos, eles o citam como "ADR-002 do kit (repositório-template)", nunca como link relativo para `docs/adr/`, para não apontar para um ADR inexistente (ou para o ADR-002 do próprio projeto). Adicionar um comentário no `MANIFEST` explicando a exclusão. O `adopt.sh` inclui apenas o `execution-plan.md` de exemplo (item 9).
8. **`scripts/validate-structure.sh`** — nova seção "-- Integração Superpowers --". As checagens de citação (comandos, manual, `CLAUDE.md`) são **ERRO no modo kit e AVISO no modo projeto** — um projeto que recebeu o script novo mas ainda não fundiu os `.kit` (ou usa ferramenta equivalente) não pode quebrar no CI:
   - ERRO se `/feature` não cita: `brainstorming`, `writing-plans`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review`.
   - ERRO se `/bug` não cita: `test-driven-development`, `systematic-debugging`, `verification-before-completion`.
   - ERRO se `/modulo` não cita `brainstorming`.
   - ERRO se o manual não tem o título "Hierarquia de ferramentas"; ERRO se `CLAUDE.md` não cita "Superpowers".
   - Em `specs/`: ERRO se `execution-plan.md` existe sem `tasks.md`; AVISO se `execution-plan.md` não referencia nenhum `T[0-9]{3}`; AVISO se `tasks.md` existe sem `execution-plan.md`.
   - AVISO se existir `docs/superpowers/` (possível segunda fonte de verdade).
9. **`specs/000-exemplo-favoritar-itens/execution-plan.md`** — exemplo curto derivado do `tasks.md` existente, para o kit demonstrar o artefato e não gerar o aviso acima. Entra também no `MANIFEST` do `adopt.sh` (o exemplo já é copiado para os projetos).
10. **`ROADMAP.md`** — H1: item "Integração explícita Superpowers + hierarquia (ADR-002)" ✅ ao mergear; H3: nota "workflows devem preservar a hierarquia do ADR-002 e as invocações de skill"; H4: citar `subagent-driven-development`/`dispatching-parallel-agents` como implementação de referência dos subagentes; linha no Histórico.

### 5.4 Trilha deste trabalho

Trilha 2 adaptada ao kit: este design (aprovação humana) → plano de implementação → implementação → `validate-structure.sh kit` verde → PR com o template (spec vinculada = este documento + ADR-002). Sem código de produto, portanto sem TDD de regra de negócio; a evidência é a saída do `validate-structure.sh` (modo kit), incluindo um teste negativo (remover temporariamente uma citação de skill e ver o ERRO).

## 6. Decisões humanas registradas na conversa

- Abordagem A + ADR-002 (2026-11-30).
- ADR-002 fica só no kit; não é copiado para projetos (opção "a", 2026-11-30).
- Design aprovado sem mudanças; paralelismo e modelos por etapa viram a melhoria seguinte (§8.1) (2026-12-01).

## 6.1 Calls feitos pelo agente (revise)

- `execution-plan.md` **não** ganha gate humano próprio (é derivado; o gate continua no `plan.md` e, na T3, no `analyze`).
- `requesting-code-review` passa a valer também na T2 (hoje o manual só exige review do agente na T3).
- Sem template novo para `execution-plan.md`: as regras ficam no manual §2.1; o formato é o do `writing-plans`.
- Este design mora em `docs/process/` (e não em `docs/superpowers/specs/`, que é justamente a árvore paralela que queremos evitar).
- Checagens novas sobre `specs/` são aviso (não erro) para não quebrar projetos já adotados; a exceção é plano órfão (sem `tasks.md`).
- Checagens de citação de skills/hierarquia: ERRO só no modo kit; AVISO no modo projeto. O teste negativo da evidência roda no modo kit.

## 7. Deixado para quem implementa

- Redação exata das seções e das frases de invocação nos comandos (manter o tom e o tamanho atuais dos arquivos).
- Conteúdo do `execution-plan.md` de exemplo (curto; espelhar as tasks do exemplo).
- Formato das mensagens novas no `validate-structure.sh` (seguir `ok/warn/err` existentes).

## 8. Fora de escopo / sugestões futuras

- `SETUP.md` A4 / `ONBOARDING.md` 1.3: validar que o agente lista as skills usadas pelos comandos (sugestão para PR seguinte).
- `.github/PULL_REQUEST_TEMPLATE.md`: campo para link do `execution-plan.md` (avaliar após o piloto).

### 8.1 Próxima melhoria já decidida (humano, 2026-12-01)

**"Paralelismo de baixo risco e modelo por etapa"** — brainstorm próprio após o merge desta. Escopo combinado: revisor em subagente com contexto limpo e modelo forte; revisões paralelas por dimensão (spec/FRs, segurança, arquitetura); suíte + converge em paralelo; recon do código existente por agentes de busca; investigação paralela de falhas independentes no `/bug`; rascunho paralelo de ADRs no `/modulo`; modelo por etapa (proposta inicial: Opus em triagem/clarify/plan/ADR/review, Sonnet em implementação, Haiku em busca/evidências); ADR-003. **Implementação paralela em worktrees permanece no Horizonte 4.**

Fatos verificados na doc do Claude Code (code.claude.com/docs: skills, sub-agents, worktrees) para levar ao brainstorm:
- `.claude/agents/<nome>.md` aceita `model`, `effort`, `tools`/`disallowedTools`, `isolation: worktree`, `skills`, `permissionMode`.
- Skill aceita `model`, `effort`, `context: fork` + `agent:` (roda a skill num subagente sem o histórico da conversa).
- Até 20 subagentes simultâneos por padrão (`CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`); aninhamento até 3 níveis.
- Ordem de resolução do modelo: parâmetro da chamada → `model` do subagente → `CLAUDE_CODE_SUBAGENT_MODEL` → modelo da sessão. `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` anula os modelos por etapa.
- Worktree parte da branch padrão; para partir da branch atual: `{"worktree": {"baseRef": "head"}}`.
- **Não confirmado (testar):** precedência entre `model` da skill e do subagente em `agent:`; preload de skills de plugin (`superpowers:*`) via `skills:`.
- Regra a registrar: `permissionMode: bypassPermissions` nunca é usado (manual §10).
