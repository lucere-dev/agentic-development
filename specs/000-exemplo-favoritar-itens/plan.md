# Plan — Favoritar itens

> **EXEMPLO DE REFERÊNCIA.** O plan é onde a tecnologia aparece pela primeira vez. Este exemplo é stack-neutro: os nomes entre `<...>` são preenchidos com a stack real do projeto. Gate humano: este arquivo é aprovado pelo tech lead ANTES das tasks.

## Abordagem

Relação N:N entre usuário e item, exposta por três operações (favoritar, desfavoritar, listar) na camada de API existente, seguindo os padrões atuais do projeto (constitution: padrões existentes têm preferência).

## Modelo de dados

- Nova relação `favorito`: (usuario_id, item_id, criado_em), chave única composta (usuario_id, item_id) — garante FR-005 inclusive sob concorrência.
- FR-006 via integridade referencial (exclusão em cascata) **ou** filtro na listagem — decidir conforme padrão do projeto para exclusões; registrar a escolha no PR (não exige ADR: não é decisão estrutural).
- Migração de banco obrigatória (constitution).

## Contrato de API (padrão do projeto)

- `POST <base>/itens/{id}/favorito` → 204 | 404 (R2) | 409/422 no limite (R1) | 401 (FR-007)
- `DELETE <base>/itens/{id}/favorito` → 204 sempre que autenticado (R3) | 401
- `GET <base>/me/favoritos` → 200 lista paginada, ordem: mais recente primeiro (FR-003) | 401

## Componentes

1. Migração + modelo de dados
2. Caso de uso/serviço: favoritar (R1, R2, FR-005), desfavoritar (R3), listar (FR-003, FR-004)
3. Endpoints/controllers finos (sem lógica de negócio — constitution)
4. Autorização: usuário autenticado; escopo sempre o próprio usuário (FR-004)

## Estratégia de testes

- **Unit:** regras R1–R3, idempotência, ordenação
- **Integração:** endpoints com banco real (401/404/limite/paginação), concorrência de favoritar duplicado
- **Aceite (BDD):** cenários de `scenarios.feature`

## Riscos e decisões em aberto

- Volume alto de favoritos por usuário → paginação obrigatória desde a v1 (já no contrato).
- Nenhuma decisão estrutural nova → **sem ADR** nesta feature.
