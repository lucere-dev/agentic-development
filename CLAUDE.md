# Instruções do agente — repositório do KIT de Agentic Development

Este repositório é o **kit**: o processo, os guias e os scripts que instalam o processo nos projetos. Não é um projeto com Spec Kit — aqui não existe `.specify/` nem constitution.

## Estrutura (ADR-003)

- **Raiz = kit:** `README.md` (guia único: requisitos, instalação, uso, time), `docs/adr/` (ADRs do kit), `docs/process/` (designs e planos das melhorias), `docs/roadmap.md`, `templates/constitution-seed.md`, `scripts/adopt.sh`, `scripts/validate-kit.sh`, `plugins/agentic/` e `.claude-plugin/` (ADR-004). Não crie outros guias na raiz: conteúdo para quem instala vai no README; conteúdo do processo vai no manual (`payload/docs/agentic-manual.md`).
- **`payload/` = o que vai para cada projeto**, espelho exato da raiz de um projeto. O `adopt.sh` copia a pasta inteira.
- Arquivo de `payload/` só referencia arquivos de `payload/`. Se precisar citar algo que só existe no kit, escreva "do kit" na mesma linha e não use link.
- ADRs do kit têm numeração própria e nunca são copiados para os projetos.

## Como trabalhar numa melhoria do kit

1. Design em `docs/process/AAAA-MM-DD-<tema>-design.md` (ou ADR, se for decisão estrutural) → aprovação humana.
2. Plano em `docs/process/AAAA-MM-DD-<tema>-plan.md` → aprovação humana. Nada em `docs/superpowers/`.
3. Implementação com teste primeiro: a suíte é `bash scripts/validate-kit.sh` (que também roda `payload/scripts/validate-structure.sh kit` e um teste do `adopt.sh`). Mudança sem checagem que falhe antes não está testada.
4. Evidência real (N erros / M avisos, exit) e PR com `.github/PULL_REQUEST_TEMPLATE.md`.

## Testar os comandos do processo

`/feature`, `/bug` e `/modulo` vivem no plugin `plugins/agentic/` (ADR-004), distribuído pelo marketplace `.claude-plugin/marketplace.json`. **Toda mudança em `plugins/agentic/` aumenta a `version` do `plugin.json`** — senão os projetos não recebem; o `validate-kit.sh` cobra. Eles não carregam numa sessão aberta na raiz do kit. Para testá-los, use um repositório de treino instalado com `./scripts/adopt.sh` — não abra sessões de trabalho dentro de `payload/` (o `CLAUDE.md` de lá pressupõe um projeto com `.specify/`, e arquivos gerados ali sujam o kit).

## O que você NÃO faz sozinho (sempre humano)

- Aprovar design, plano ou ADR; mudar decisão registrada em ADR
- Mudanças de segurança (autenticação, autorização, criptografia, segredos, credenciais de CI)
- Commit/push na `main`, merge de PR, mudar configurações do repositório no GitHub
- Qualquer ação destrutiva
