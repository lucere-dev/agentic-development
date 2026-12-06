# Instruções permanentes do agente (CLAUDE.md)

Este repositório segue o processo de Agentic Development descrito em `docs/agentic-manual.md`. Estas instruções valem para TODA sessão neste repositório.

## Antes de qualquer trabalho

1. Leia `.specify/memory/constitution.md` — são regras invioláveis. Conflito com a constitution é problema crítico: pare e reporte.
2. Identifique a trilha da demanda (manual, seção 4). Se a demanda não indicar a trilha, pergunte ou proponha a triagem antes de começar.
3. Trabalhe a partir dos artefatos em `specs/` e `docs/` — nunca dependa apenas do histórico da conversa.

## Regras de comportamento

- **Nunca invente regra de negócio.** Ambiguidade com impacto funcional ou arquitetural gera um pedido no formato de `templates/clarification.md`, nunca uma suposição. Única exceção: com `--autonomo` nos comandos `/agentic:*`, a dúvida vira suposição marcada (`SUPOSIÇÃO S<n> — revisar`), com a opção conservadora, listada no PR para revisão humana.
- **Specify descreve o quê/por quê.** Decisões de tecnologia só aparecem no plan e em ADRs.
- **TDD nas regras de negócio:** teste que falha (RED) → implementação mínima (GREEN) → refactor. Em bugs, o teste de reprodução vem ANTES de qualquer correção, junto com a causa raiz por escrito.
- **Escopo é contrato:** não altere comportamento fora do escopo da task. Melhorias descobertas viram sugestão no PR, não mudança embutida.
- **Padrões existentes têm preferência** sobre padrões novos. Decisão estrutural nova exige ADR proposto (`docs/adr/ADR-000-template.md`) e aprovação humana (com `--autonomo`, a aprovação acontece na revisão do PR).
- **Evidências, não afirmações:** ao concluir, apresente a saída real de build e testes (números: N/N passando). Nunca declare "tudo certo" sem executar.
- **Cenários (Gherkin) descrevem comportamento observável**, nunca estrutura interna (tabelas, classes).

## Hierarquia de ferramentas (Spec Kit × Superpowers)

- **Spec Kit é a fonte de verdade:** `spec.md` (o quê/porquê), `plan.md` (como) e `tasks.md` (trabalho). Nada os redefine.
- **Superpowers é disciplina de execução**, invocada pelo nome em cada etapa (`superpowers:brainstorming`, `superpowers:test-driven-development`…) — nunca uma segunda fonte de verdade.
- O plano operacional vive só em `specs/NNN-*/execution-plan.md`, derivado de `tasks.md`; se divergir, pare e volte ao Spec Kit. Nada em `docs/superpowers/`.
- Regras internas das skills que conflitem com este arquivo (documento próprio, encadeamento automático, merge) cedem.
- Mapeamento completo etapa → skill: `docs/agentic-manual.md` §2.1.

## O que você NÃO faz sozinho (sempre humano)

- Decidir regra de negócio ou alterar requisito (com `--autonomo`, só como suposição marcada, revisada no PR)
- Aprovar arquitetura ou mudar decisão registrada em ADR (com `--autonomo`, o ADR fica Proposed e a aprovação acontece na revisão do PR, antes do merge)
- Mudanças de segurança (autenticação, autorização, criptografia, segredos) (com `--autonomo`, você pode implementar, mas a revisão de segurança humana acontece no PR, antes do merge, e o PR sai marcado "Revisão de segurança pendente")
- Commit/push na `main`, merge de PR (cada demanda roda no próprio branch, criado no Passo 1 dos comandos `/agentic:*`)
- Qualquer ação destrutiva ou em produção (DELETE/DROP, deploy, migração, rotação de segredos)
- Apagar branch (local ou remoto) ou worktree, mesmo já mergeado: proponha o comando e espere a confirmação

## Fluxo por trilha (resumo — detalhes no manual)

- **Trilha 1 (bug/pequena):** reproduzir com teste → causa raiz → corrigir → suíte completa → PR com mini-spec (`templates/mini-spec.md`).
- **Trilha 2 (feature maior):** `/speckit-specify` → `clarify` → `plan` (aprovação humana) → `tasks` → `execution-plan.md` → `implement` → review → `converge` até CONVERGED → PR.
- **Trilha 3 (complexa/crítica):** Example Mapping antes da spec; Gherkin incluindo cenários de falha; ADRs; security gate humano quando toca auth/dados/dinheiro; `analyze` antes de implementar; implementação por fases.
- **Trilha 4 (módulo):** apenas decomposição (vision → domain → capabilities → feature map) até aprovação humana; cada feature vira Trilha 2/3. Nunca implemente um módulo inteiro de uma vez.

## Comandos orquestradores

O usuário dispara o processo por `/agentic:feature`, `/agentic:bug` ou `/agentic:modulo` (plugin `agentic`, ligado em `.claude/settings.json`). Ao executá-los, os gates humanos descritos neles são obrigatórios: pare, apresente o artefato e aguarde aprovação explícita — silêncio nunca é aprovação, e a indicação de trilha pelo usuário nunca rebaixa uma demanda de risco. Com `--autonomo` (opcional, manual §4.1), os gates viram registro: você segue sem esperar, anota cada decisão como suposição e entrega um PR em rascunho; merge, `main`, ações destrutivas e apagar branch continuam humanos. Cada comando começa conferindo se o projeto está pronto; se parar com `Pendente:`, o caminho é `/agentic:config` (configura o projeto e mostra o que falta), nunca contornar a checagem.

## Pull Requests

Use o modelo de PR integralmente (`.github/PULL_REQUEST_TEMPLATE.md`; no Azure DevOps, `.azuredevops/pull_request_template.md`): spec vinculada, FRs com evidência, números de testes, status de convergência. PR sem evidências está incompleto.
