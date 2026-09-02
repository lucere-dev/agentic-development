# Tasks — Favoritar itens

> **EXEMPLO DE REFERÊNCIA.** Toda task referencia os FRs que cobre — é assim que o converge e o PR fecham a rastreabilidade.

| ID | Task | Cobre | Status |
|---|---|---|---|
| T001 | Migração de banco: relação favorito com chave única (usuario_id, item_id) | FR-005 | ⏳ |
| T002 | Modelo/entidade de favorito | FR-001 | ⏳ |
| T003 | Caso de uso Favoritar (limite 200, item inexistente, idempotência) — com TDD | FR-001, FR-005, R1, R2 | ⏳ |
| T004 | Caso de uso Desfavoritar (idempotente) — com TDD | FR-002, R3 | ⏳ |
| T005 | Caso de uso Listar favoritos (ordem, paginação, escopo por usuário) — com TDD | FR-003, FR-004 | ⏳ |
| T006 | Endpoints + autorização (401 para não autenticado) | FR-007 | ⏳ |
| T007 | Comportamento de item excluído na listagem | FR-006 | ⏳ |
| T008 | Testes de integração (fluxos, códigos de erro, concorrência) | FR-001..007 | ⏳ |
| T009 | Testes de aceite a partir de scenarios.feature | US1–US3 | ⏳ |

**Checagem de cobertura (feita no analyze):** todo FR-00x aparece em ao menos uma task ✅
