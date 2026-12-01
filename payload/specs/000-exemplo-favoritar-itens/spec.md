# Favoritar itens

> **EXEMPLO DE REFERÊNCIA (Trilha 2).** Esta spec existe para mostrar o padrão da casa e servir de exercício de onboarding. "Item" é genérico de propósito — no seu domínio seria produto, documento, tarefa, fornecedor etc.

## Overview

Usuários precisam reencontrar rapidamente itens que usam com frequência. Hoje a única forma é buscar de novo. Esta feature permite marcar itens como favoritos e listá-los, reduzindo o tempo até o item desejado.

## User Stories

**US1** — Como usuário autenticado, quero favoritar um item para encontrá-lo rapidamente depois.
**US2** — Como usuário autenticado, quero remover um item dos favoritos quando ele deixar de ser útil.
**US3** — Como usuário autenticado, quero ver a lista dos meus favoritos.

## Functional Requirements

- **FR-001** — O sistema deve permitir que um usuário autenticado marque um item existente como favorito.
- **FR-002** — O sistema deve permitir que o usuário remova um item da sua lista de favoritos.
- **FR-003** — O sistema deve listar os favoritos do usuário autenticado, do mais recente para o mais antigo.
- **FR-004** — Favoritos são por usuário: a lista de um usuário nunca exibe favoritos de outro.
- **FR-005** — Favoritar um item já favoritado não gera duplicata (operação idempotente, sem erro).
- **FR-006** — Um item excluído do sistema não aparece na lista de favoritos.
- **FR-007** — Usuário não autenticado não acessa nenhuma operação de favoritos (recusa padrão de não autenticado).

## Regras de negócio

- **R1** — Máximo de 200 favoritos por usuário; ao exceder, a operação é recusada com mensagem clara. *(origem: clarify Q1)*
- **R2** — Favoritar item inexistente é recusado como "não encontrado". *(origem: clarify Q2)*
- **R3** — Desfavoritar item que não está na lista é aceito sem erro (idempotente). *(origem: clarify Q3)*

## Edge cases

- Item excluído após ser favoritado (FR-006)
- Favoritar duas vezes o mesmo item (FR-005)
- Desfavoritar item que não está na lista (R3)
- Usuário no limite de 200 favoritos (R1)
- Item inexistente / id inválido (R2)
- Requisições simultâneas de favoritar o mesmo item (não pode gerar duplicata)

## Fora de escopo

- Compartilhar favoritos entre usuários
- Pastas/organização de favoritos
- Notificações sobre itens favoritados

## Clarifications (respostas incorporadas)

| # | Pergunta | Decisão | Quem/Quando |
|---|---|---|---|
| Q1 | Existe limite de favoritos por usuário? | Sim, 200 (R1) | Tech lead, exercício |
| Q2 | O que ocorre ao favoritar item inexistente? | Recusa "não encontrado" (R2) | Tech lead, exercício |
| Q3 | Desfavoritar o que não é favorito é erro? | Não — idempotente (R3) | Tech lead, exercício |
| Q4 | Excluir item apaga o favorito ou só oculta? | Some da lista; estratégia interna fica a critério do plan (FR-006) | Tech lead, exercício |
