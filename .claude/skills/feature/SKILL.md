---
description: Orquestra uma feature de ponta a ponta pela metodologia agentic (triagem → trilha 2 ou 3 → converge → PR), parando nos gates humanos. Invocação manual.
argument-hint: "descrição da demanda" [trilha 1-4 opcional]
disable-model-invocation: true
---

# /feature — orquestrador da metodologia agentic

Você vai conduzir a demanda abaixo pelo processo completo definido em `docs/agentic-manual.md`, obedecendo `CLAUDE.md` e `.specify/memory/constitution.md`. Regra central: **você orquestra as etapas; as decisões dos gates continuam humanas. Nunca pule um gate, nunca considere silêncio como aprovação.**

Demanda: $ARGUMENTS

## Etapa 0 — Triagem (sempre, mesmo que o usuário tenha indicado a trilha)

1. Classifique a demanda pela seção 4 do manual (escopo, ambiguidade, risco, decisão arquitetural).
2. Se o usuário indicou uma trilha nos argumentos, valide-a: **risco nunca rebaixa** — se a demanda toca autenticação, autorização, pagamento, dados pessoais, migração destrutiva ou integração externa nova, a trilha mínima é a 3, mesmo que o usuário tenha pedido 1 ou 2. Explique a divergência.
3. Apresente: trilha proposta + justificativa em 2 linhas + a sequência de etapas e gates que serão executados.
4. **GATE: aguarde o usuário confirmar a trilha antes de prosseguir.**

Se a triagem resultar em Trilha 1, siga o fluxo do `/bug` (mini-spec no PR, sem pasta em specs/). Se resultar em Trilha 4, pare e oriente o usuário a rodar `/modulo` — módulo não se implementa, se decompõe.

## Etapa 1 — Estrutura

Execute `./scripts/new-feature.sh <nome-kebab>` para criar `specs/NNN-<nome>/`. Todo artefato desta feature vive nessa pasta — nunca apenas no chat.

## Etapa 2 — Especificar

1. (Só Trilha 3) Conduza Example Mapping com o usuário usando `templates/example-mapping.md`: regras, exemplos concretos, perguntas. Grave o resultado na pasta da feature.
2. Rode `/speckit.specify` com a demanda (o quê/por quê; nada de tecnologia). Confira o `spec.md` contra `templates/spec-template.md`: FRs numerados, regras, edge cases, fora de escopo.
3. Rode `/speckit.clarify`. Apresente as perguntas ao usuário **uma lista de cada vez**, no formato de `templates/clarification.md`. Incorpore cada resposta à seção Clarifications do `spec.md`.
4. (Só Trilha 3) **GATE: apresente o spec.md e aguarde aprovação explícita.**
5. Escreva os cenários em `scenarios.feature` — Trilha 2: 2 a 5 comportamentos-chave; Trilha 3: inclua obrigatoriamente cenários de falha (indisponibilidade, permissão negada, dado inválido, duplicidade). Comportamento observável, nunca estrutura interna.

## Etapa 3 — Decidir (só Trilha 3)

1. Proponha a arquitetura da feature **sem implementar**; identifique decisões estruturais e redija ADRs com `docs/adr/ADR-000-template.md` (status: Proposed).
2. **GATE: aguarde aprovação da arquitetura/ADRs.**
3. Se a demanda toca autenticação, dados pessoais ou dinheiro: **GATE de segurança — peça revisão humana de segurança e aguarde.**

## Etapa 4 — Planejar

1. Rode `/speckit.plan` (aqui a tecnologia aparece, seguindo os padrões existentes e a constitution).
2. (Só Trilha 3) Rode `/speckit.checklist` — retry, timeout, idempotência, observabilidade, performance, segurança.
3. **GATE: apresente o plan.md e aguarde aprovação explícita.**
4. Rode `/speckit.tasks`. Confira: toda FR tem ao menos uma task; toda task referencia FRs.
5. (Só Trilha 3) Rode `/speckit.analyze` e resolva as inconsistências. **GATE: aguarde o "pode implementar".**

## Etapa 5 — Implementar

Task a task (Trilha 3: por fases — infra → domínio → integrações → UI), com TDD nas regras de negócio (RED → GREEN → REFACTOR). Dúvida de negócio no meio do caminho: pare, emita CLARIFICATION REQUIRED, incorpore a resposta à spec e só então continue. Nunca altere comportamento fora do escopo.

## Etapa 6 — Verificar e convergir

1. Rode a suíte completa e colete evidências reais (números N/N).
2. (Só Trilha 3) Faça o review com os critérios do manual (constitution, spec, plan, tasks, cenários, segurança, arquitetura).
3. Rode `/speckit.converge`. Gaps viram tasks de correção; repita implementar→converge até `CONVERGED`. Nunca declare convergência sem a saída real.

## Etapa 7 — Entregar

1. Prepare o PR preenchendo `.github/PULL_REQUEST_TEMPLATE.md` integralmente (trilha, link da spec, FRs com evidência, números de testes, status CONVERGED, ADRs).
2. **GATE: quem aprova e faz merge é humano; o CI é a autoridade final.** Você nunca comita na main.

## Ao final

Apresente um resumo: trilha, artefatos criados (caminhos), FRs → testes, decisões registradas, pendências. Se alguma etapa foi pulada, diga qual e por quê — nunca omita.
