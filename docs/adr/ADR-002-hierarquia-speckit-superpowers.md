# ADR-002: Spec Kit é a fonte de verdade e o Superpowers é a disciplina de execução, invocada pelo nome em cada etapa

Status: Proposed
Data: [AJUSTAR: data da aprovação]
Decisores: [AJUSTAR: nomes]

> ADR do kit (repositório-template). Não é copiado para os projetos pelo `adopt.sh` — eles numeram os próprios ADRs a partir do 002. A regra chega aos projetos pelo `docs/agentic-manual.md` §2.1 e pelo `CLAUDE.md`.

## Contexto

Os comandos `/feature`, `/bug` e `/modulo` descreviam TDD, debugging e revisão em texto, sem invocar as skills do plugin Superpowers; a disciplina dependia de o agente "lembrar" dela. Invocar as skills ao pé da letra, porém, traz o fluxo próprio do Superpowers (design doc e plano em `docs/superpowers/`, encadeamento automático `brainstorming` → `writing-plans`, `finishing-a-development-branch` oferecendo merge local), que criaria uma segunda fonte de verdade concorrendo com o Spec Kit e furaria gates humanos.

## Decisão

Adotar uma hierarquia explícita de ferramentas:

```
Spec Kit      → specify · clarify · plan · tasks · analyze · converge   (fonte de verdade: o quê e como)
   ↓
Superpowers   → brainstorming · writing-plans · TDD · debugging · verification · review   (disciplina de execução)
   ↓
Claude Code   → orquestração (/feature /bug /modulo) · execução · evidências
```

- `spec.md`, `plan.md` e `tasks.md` são os únicos donos do quê, do como e do trabalho.
- Os comandos invocam pelo nome a skill de cada etapa: `superpowers:brainstorming` (discovery, sem documento próprio), `superpowers:writing-plans` (plano operacional em `specs/NNN-*/execution-plan.md`, derivado de `tasks.md`), `superpowers:test-driven-development`, `superpowers:systematic-debugging`, `superpowers:verification-before-completion`, `superpowers:requesting-code-review` e `superpowers:receiving-code-review`.
- `superpowers:finishing-a-development-branch` não é usado: merge é humano.
- Regras internas das skills que conflitem com o processo (documento próprio, encadeamento automático, merge) cedem ao manual, ao `CLAUDE.md` e à constitution.
- A tabela canônica etapa → skill → onde entra → restrições está em `docs/agentic-manual.md` §2.1.
- O `scripts/validate-structure.sh` (hoje em `payload/scripts/`, ADR-003) verifica as citações (ERRO no modo kit, AVISO no modo projeto), plano operacional órfão (ERRO) e a existência de `docs/superpowers/` (AVISO).

## Consequências

Positivas: a disciplina de execução deixa de depender de memória do agente; há uma fonte de verdade única por feature; o plano operacional é rastreável a tasks e FRs; regressões nos comandos são detectadas no CI.

Negativas: se o plugin renomear ou remover skills, os três comandos e o manual precisam ser atualizados (mitigado pela validação, que acusa a citação ausente); mais um artefato por feature (`execution-plan.md`).

## Alternativas consideradas

- **Skills-ponte no repositório** (`.claude/skills/executar-task/`… envolvendo o Superpowers): isola mudanças do plugin, mas acrescenta indireção e risco de deriva silenciosa — rejeitada.
- **Citar as skills só nos comandos, sem manual:** rápida, mas deixa o manual desatualizado e a regra espalhada — rejeitada.
