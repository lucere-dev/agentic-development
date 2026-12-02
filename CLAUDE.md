# Instruções do agente — repositório do KIT de Agentic Development

Este repositório é o **kit**: o processo, os guias e os scripts que instalam o processo nos projetos. Não é um projeto com Spec Kit — aqui não existe `.specify/` nem constitution.

## Estrutura (ADR-003)

- **Raiz = kit:** `README.md` (guia único: requisitos, instalação, uso, time), `docs/adr/` (ADRs do kit), `docs/process/` (designs e planos das melhorias), `docs/roadmap.md`, `docs/mapa-agentic.html` (mapa visual do processo, para apresentar ao time), `scripts/validate-kit.sh`, `plugins/agentic/` e `.claude-plugin/` (ADR-004). Não crie outros guias na raiz: conteúdo para quem instala vai no README; conteúdo do processo vai no manual (`plugins/agentic/payload/docs/agentic-manual.md`).
- **`plugins/agentic/` = o plugin (ADR-005):** `skills/` (`/agentic:config`, `feature`, `bug`, `modulo`), `scripts/adopt.sh` (copia o payload), `scripts/preflight.sh` (checagem antes das trilhas), `templates/constitution-seed.md` e `payload/`. O dev só instala o plugin; quem mantém o kit é quem clona.
- **`plugins/agentic/payload/` = o que vai para cada projeto**, espelho exato da raiz de um projeto. O `adopt.sh` copia a pasta inteira.
- Arquivo do payload só referencia arquivos do payload. Se precisar citar algo que só existe no kit, escreva "do kit" na mesma linha e não use link.
- ADRs do kit têm numeração própria e nunca são copiados para os projetos.

## Como trabalhar numa melhoria do kit

1. Design em `docs/process/AAAA-MM-DD-<tema>-design.md` (ou ADR, se for decisão estrutural) → aprovação humana.
2. Plano em `docs/process/AAAA-MM-DD-<tema>-plan.md` → aprovação humana. Nada em `docs/superpowers/`.
3. Implementação com teste primeiro: a suíte é `bash scripts/validate-kit.sh` (que também roda o `validate-structure.sh kit` do payload e testes do `adopt.sh` e do `preflight.sh`). Mudança sem checagem que falhe antes não está testada.
4. Evidência real (N erros / M avisos, exit) e PR com `.github/PULL_REQUEST_TEMPLATE.md`.

## Testar os comandos do processo

`/agentic:config`, `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` vivem no plugin `plugins/agentic/` (ADR-004 e ADR-005), distribuído pelo marketplace `.claude-plugin/marketplace.json`. **Toda mudança em `plugins/agentic/` (inclusive no payload) aumenta a `version` do `plugin.json`** — senão os projetos não recebem; o `validate-kit.sh` cobra. Eles não carregam numa sessão aberta na raiz do kit. Para testá-los, use um repositório de treino configurado com `/agentic:config` (ou `plugins/agentic/scripts/adopt.sh`) — não abra sessões de trabalho dentro do payload (o `CLAUDE.md` de lá pressupõe um projeto com `.specify/`, e arquivos gerados ali sujam o kit).

## O que você NÃO faz sozinho (sempre humano)

- Aprovar design, plano ou ADR; mudar decisão registrada em ADR
- Mudanças de segurança (autenticação, autorização, criptografia, segredos, credenciais de CI)
- Commit/push na `main`, merge de PR, mudar configurações do repositório no GitHub
- Qualquer ação destrutiva
