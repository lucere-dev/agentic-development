# Documentação enxuta — design curto e plano

> **Para agentes executores:** use superpowers:executing-plans. A suíte é `bash scripts/validate-kit.sh`.

## Design (decidido pelo humano em 2026-12-01)

**Por quê.** O kit é um orquestrador do Spec Kit com o Superpowers, mais proteções (constitution, gates humanos, templates, validação no CI). A documentação cresceu em camadas: instalação de ferramentas em três arquivos, instalação num projeto em dois, exercícios em dois. Parte dela ficou velha depois do ADR-003 (por exemplo, a Fase B do SETUP, que monta um repositório-template).

**Decisões humanas:**
1. Excluir `SETUP.md`, `ADOPTION.md` e `ONBOARDING.md`. O essencial vai para o `README.md`; os prompts de adoção em projeto existente (brownfield) vão para o manual (`payload/docs/agentic-manual.md` §3.1 e §3.2).
2. Mover `ROADMAP.md` para `docs/roadmap.md`.
3. Excluir `docs/visao-geral.html`.

**O README passa a ser o único guia**, com as seções:
- `## O que é`: as 3 camadas, as 4 trilhas e o que é sempre humano.
- `## Requisitos`: acessos, ferramentas com o comando de validação de cada uma, e o que o projeto precisa ter.
- `## Instalar num projeto`: mesmo caminho para projeto novo e existente.
- `## Uso diário`: os comandos `/agentic:*` e a tabela de trilhas.
- `## Para o time`: proteção da `main`, como habilitar um dev, a migração dos projetos adotados antes do plugin e o roteiro de adoção (manual §15).
- `## Manter o kit`: `CLAUDE.md`, `docs/process/`, `docs/adr/` e `docs/roadmap.md`.

**Fica como está:** ADRs e documentos de `docs/process/` são registros históricos. Eles continuam citando os arquivos antigos.

**Decisões do agente:**
- A migração para o plugin vai para o README ("Para o time"), porque é um evento entre o kit e o projeto, não uma regra do processo.
- O exercício de habilitação vira um parágrafo no README: refazer a feature-exemplo com `/agentic:feature` num repositório de treino.

## Tarefas

### Task 1 — Testes (RED) no `validate-kit.sh`
- Na lista da raiz, trocar `SETUP.md ADOPTION.md ONBOARDING.md ROADMAP.md` por `docs/roadmap.md`. Acrescentar `absent` para `SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `ROADMAP.md` e `docs/visao-geral.html`.
- O README precisa ter as seis seções acima (título exato) e os comandos:
  - `adopt.sh`;
  - `specify init --here --integration claude`;
  - `claude plugin marketplace add lucere-dev/agentic-development`;
  - `claude plugin install agentic@agentic-development --scope project`.
- O README cita o check `validate-kit` numa linha que contenha `main`. Essa checagem substitui a do SETUP B3.
- O manual do payload precisa conter os prompts de adoção: `PROPOSTAS (não aplicadas)`, `OBSERVAÇÕES (não registradas)` e `characterization tests`.
- A checagem de nome curto (`/feature` sem prefixo) passa a olhar `README.md` e `payload/CLAUDE.md`. A da migração (`validate-structure.sh.kit`) passa a olhar o `README.md`. A do ONBOARDING sai.
- Rodar e confirmar o RED. Commit: `test(kit): docs enxutos`.

### Task 2 — Manual §3.1 e §3.2 (payload)
- §3.1 ganha "Criar a constitution num projeto existente":
  - a tabela de papéis (seed, `/speckit.constitution`, agente, humano);
  - o prompt do ADOPTION Passo 5, citando `templates/constitution-seed.md` do kit;
  - a validação `grep -E "AJUSTAR|PENDENTE"`.
- §3.2 recebe os prompts do ADOPTION 6.1 (overview) e 6.2 (ADRs), o 6.3 (characterization tests) e a calibragem (Passo 9).
- Toda citação a arquivo do kit escreve "do kit".
- Commit: `docs(manual): prompts de adocao em projeto existente`.

### Task 3 — README novo
- Reescrever com as seis seções, com conteúdo de ADOPTION Passos 1–2 e 7–8, SETUP B3 e E, e ONBOARDING Passo 5.
- A tabela de problemas comuns fica numa sub-seção curta de "Instalar num projeto".
- Commit: `docs(readme): guia unico do kit`.

### Task 4 — Remoções e movimentação
- `git mv ROADMAP.md docs/roadmap.md`, ajustando as referências internas a SETUP e ONBOARDING.
- `git rm SETUP.md ADOPTION.md ONBOARDING.md docs/visao-geral.html`.
- Commit: `docs(kit): remove SETUP, ADOPTION, ONBOARDING e visao-geral; roadmap em docs/`.

### Task 5 — Referências
- Atualizar as referências aos arquivos removidos:
  - `CLAUDE.md` do kit;
  - `scripts/adopt.sh` (cabeçalho e "Próximos passos": README em vez de ADOPTION);
  - `payload/scripts/validate-structure.sh` (mensagens: "README do kit");
  - `payload/.github/workflows/validate-structure.yml` (comentário);
  - `plugins/agentic/README.md`, se citar algum deles (mudança em `plugins/` exige aumentar a versão do plugin).
- Verificar: `grep -rnE "SETUP\.md|ADOPTION\.md|ONBOARDING\.md|ROADMAP\.md|visao-geral" --exclude-dir=.git . | grep -v "^./docs/"` → vazio.
- Commit: `docs: referencias aos guias consolidados`.

### Task 6 — Verificação, revisão e PR
- `validate-kit.sh` → 0 erros.
- Teste negativo: recriar `SETUP.md` → ERRO.
- Revisão independente: conferir que nada essencial se perdeu, comparando os arquivos removidos (`git show HEAD~N:ADOPTION.md`) com o README e o manual.
- Rascunho do PR. Abrir só com OK.
