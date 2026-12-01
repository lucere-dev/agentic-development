# Multi-repo (projeto com vários repositórios) — decisões já tomadas

**Status:** insumo para brainstorm · **Fila:** 3ª melhoria (depois de "hierarquia Spec Kit × Superpowers" e de "paralelismo de baixo risco e modelo por etapa")
**Data:** 2026-12-01

> Este arquivo registra o que o humano já decidiu na conversa, para o brainstorm/design desta melhoria não depender do histórico do chat. Não é o design.

## Problema

Projetos com repositórios separados por frente (ex.: projeto X com `x.back`, `x.front`, `x.mobile`) obrigam a repetir o processo (discovery, spec, clarify) em cada repositório. Às vezes a mesma pessoa toca todas as frentes; às vezes há um dev ou um time por repositório.

## Decisões humanas

| # | Decisão | Data |
|---|---|---|
| D1 | Abordagem B: um **repositório de specs** do projeto é a fonte de verdade (spec, cenários, contrato da API). Descartados: repo "dono" (A), monorepo (C), cópia manual. | 2026-12-01 |
| D2 | "Jeito 1": cada repo de código recebe uma **cópia da spec gerada por script e travada** (somente leitura, registra origem e commit); `plan.md`, `tasks.md` e `execution-plan.md` ficam em cada repo de código. Descartado: tudo no repo de specs com `back/` e `front/`. | 2026-12-01 |
| D3 | O modo multi-repo é **opcional e ativado por projeto**. Projeto de repositório único segue exatamente o fluxo atual. | 2026-12-01 |
| D4 | Mudança de contrato da API exige aprovação **também dos times consumidores** (ex.: front e mobile quando o back muda a API). | 2026-12-01 |
| D5 | Num projeto com o modo ativo, **toda feature das Trilhas 2 e 3 começa no repo de specs**, mesmo que toque um só repositório. Trilha 1 (bug) continua no próprio repositório. | 2026-12-01 |
| D6 | Entra como **3ª melhoria da fila**. | 2026-12-01 |

## Fatos verificados (pesquisa de 2026-12-01)

- Spec Kit (v1.4.5): a pasta da feature vem de `SPECIFY_FEATURE_DIRECTORY` ou `.specify/feature.json`; `spec.md`, `plan.md` e `tasks.md` saem **da mesma pasta** — não há suporte nativo a spec num repo e plan em outro. Fonte: github.com/github/spec-kit (`scripts/bash/common.sh`, CHANGELOG).
- Guia oficial `docs/how-to/contract-driven-development.md`: contrato com dono único; outros repos usam artefato versionado e fixado ou cópia sincronizada somente leitura com origem e commit. Guia `docs/how-to/monorepo.md`: um `.specify/` por subprojeto, sem herança de constitution.
- Symlinks no Windows exigem Developer Mode/admin; submodules tendem a ficar desatualizados — evitados.
- Extensão da comunidade "multi-repo" (speckit-multirepo) põe plan/tasks no repo central — oposto de D2; não adotar.
- Claude Code: `--add-dir`, `/add-dir` e `additionalDirectories` permitem uma sessão em vários repos; skills/commands/agents dos diretórios adicionados carregam; `CLAUDE.md` deles só com `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1`. Fonte: code.claude.com/docs (permissions, skills, memory).

## Propostas do agente ainda não confirmadas (levar ao brainstorm)

- Dois jeitos de trabalhar: sessão de um repositório só (times separados, a partir da cópia) e sessão multi-repo (aberta no repo de specs com `--add-dir` nos repos de código).
- Numeração única de feature nos repos (007 é 007 em todos).
- Sincronização após a spec aprovada; mudança de spec no meio → altera no repo de specs, sincroniza de novo, revalida os plans.
- CI de cada repo de código verifica só a **integridade** da cópia (hash). Verificar **atraso** em relação à origem exige credencial cross-repo no CI → mudança de segurança, decisão humana; proposta: o agente verifica atraso no converge e antes do PR.
- Gate de plan por repositório (cada time aprova o seu; mesma pessoa pode aprovar junto).
- Status da feature por repositório no repo de specs (✅ / 🔄 / ⏳).
- Contrato em OpenAPI (padrão sugerido).
- Repo de specs com constitution própria (regras de produto e de IA); repos de código mantêm a da stack.
- Mecânica do gate de mudança de contrato (D4): como registrar a aprovação dos consumidores.
