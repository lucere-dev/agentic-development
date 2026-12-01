# Execution plan — Favoritar itens

> **EXEMPLO DE REFERÊNCIA — derivado de `tasks.md`; não redefine plan nem tasks.** Gerado com `superpowers:writing-plans` (manual §2.1). Cada seção executa uma task existente; se algo aqui divergir de `plan.md`/`tasks.md`, o agente para e volta ao Spec Kit.

## Bloco 1 — persistência

**T001 (FR-005)** — migração da relação favorito
1. Teste de integração que tenta inserir (usuario_id, item_id) duplicado e espera violação de unicidade (RED).
2. Criar a migração com a chave única; rodar a suíte de integração (GREEN).

**T002 (FR-001)** — modelo/entidade de favorito
1. Teste unitário de construção válida da entidade; criar a entidade; rodar os unitários.

## Bloco 2 — casos de uso (TDD)

**T003 (FR-001, FR-005, R1, R2)** — Favoritar
1. Testes RED: limite de 200, item inexistente, favoritar duas vezes sem duplicar.
2. Implementação mínima até GREEN; refactor; rodar os unitários.

**T004 (FR-002, R3)** — Desfavoritar
1. Testes RED: desfavoritar existente e inexistente (idempotente); implementar; rodar os unitários.

**T005 (FR-003, FR-004)** — Listar favoritos
1. Testes RED: ordem, paginação, escopo por usuário; implementar; rodar os unitários.

## Bloco 3 — borda da aplicação

**T006 (FR-007)** — endpoints + autorização
1. Teste de API que espera 401 sem autenticação (RED); expor os endpoints; rodar os testes de API.

**T007 (FR-006)** — item excluído na listagem
1. Teste RED com item excluído após favoritado; implementar o comportamento da spec; rodar a suíte.

## Bloco 4 — verificação

**T008 (FR-001..007)** — integração: fluxos, códigos de erro e concorrência; rodar a suíte de integração.

**T009 (US1–US3)** — aceite a partir de `scenarios.feature`; rodar a suíte completa e registrar N/N (`superpowers:verification-before-completion`).
