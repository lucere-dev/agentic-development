---
description: Configura o projeto aberto para o processo de Agentic Development (requisitos, arquivos, Spec Kit, constitution, brownfield) e mostra o que ainda falta. Pode rodar quantas vezes quiser; também migra projetos adotados antes do plugin. Invocação manual.
argument-hint: "(sem argumentos — roda na raiz do projeto)"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*)
---

# /config — configurar o projeto para o processo

Você vai deixar o repositório aberto (a pasta atual) pronto para `/agentic:feature`, `/agentic:bug` e `/agentic:modulo`. Regra central: **você automatiza o mecânico; as decisões continuam humanas.** Cada comando fora dos dois scripts do plugin roda só com a permissão da pessoa. Silêncio nunca é aprovação.

Esta skill é idempotente: numa segunda execução, pule o que já está feito e mostre só o que falta.

## Antes de começar

- Confirme que a pasta atual é a raiz do repositório do projeto (tem `.git/`). Se não for, pare e peça para abrir o `claude` na raiz do projeto.
- Avise que o Claude Code pode pedir aprovação para rodar os scripts do plugin (`adopt.sh` e `preflight.sh`). Se a pessoa não aprovar, pare: sem os scripts não há como configurar o projeto.
- Se a branch atual for `main` ou `master`, proponha criar `adota-agentic` (`git checkout -b adota-agentic`) e espere o OK. Nunca comite na `main`.

## Passo 1 — Requisitos da máquina

Confira, pedindo permissão para rodar:
- `git --version`;
- `uv --version`;
- `specify self check`.

Para o Superpowers, não rode nada: veja se a skill `superpowers:brainstorming` está na sua lista de skills disponíveis nesta sessão.

Para cada item faltando, mostre o comando de instalação e só rode com permissão:

| Falta | Comando |
|---|---|
| uv | `curl -LsSf https://astral.sh/uv/install.sh \| sh` (Windows: `irm https://astral.sh/uv/install.ps1 \| iex`) |
| Spec Kit | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@vX.Y.Z` (versão homologada pelo time; pergunte qual) |
| Superpowers | na sessão: `/plugin install superpowers@claude-plugins-official` e reiniciar o `claude` |

Sem `git`, `uv` ou `specify`, pare aqui e mostre a lista: os passos seguintes dependem deles.

## Passo 2 — Arquivos do processo

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh .

O script nunca sobrescreve. Arquivos iguais aos do kit são ignorados, então rodar de novo não gera nada. Quando um arquivo existe e é diferente, o script deixa a versão do kit ao lado, como `<arquivo>.kit`, e separa as colisões em dois grupos:

- **SUBSTITUIR** (arquivos do kit: `docs/agentic-manual.md`, `templates/`, `scripts/`, a feature-exemplo). Não se fundem: a versão do projeto é uma cópia antiga do kit. Para cada um:
  1. mostre o diff (`git diff --no-index <arquivo> <arquivo>.kit`);
  2. peça OK explícito para substituir: é uma sobrescrita;
  3. com o OK, `mv <arquivo>.kit <arquivo>`.
  
  Se a pessoa quiser manter uma alteração local, ela vira sugestão de PR para o kit, não merge aqui.
- **FUNDIR** (arquivos do projeto: `CLAUDE.md`, `.claude/settings.json`, templates de PR e issue, workflow de CI, ADRs e docs de produto). Faça o merge de cada par seguindo **todas** as regras que o script imprimiu, entre "copie daqui" e "até aqui". Em resumo:
  - preserve todo o conteúdo do projeto;
  - acrescente o que falta;
  - em JSON, una as chaves;
  - no CI, só acrescente o job `validate-structure`;
  - conflito vira `<!-- CONFLITO: decidir -->`, que é uma decisão humana;
  - apague o `.kit` ao concluir;
  - não toque em nenhum outro arquivo.
  
  Exceção no `CLAUDE.md`: a seção **"Comandos orquestradores"** é do kit. Troque a do projeto pela do `CLAUDE.md.kit` em vez de juntar as duas.

Ao final, mostre o `git diff` e a lista de conflitos marcados.

## Passo 3 — Migração (projeto adotado antes do plugin)

Faça este passo só se existir `.claude/skills/feature`, `.claude/skills/bug` ou `.claude/skills/modulo`. O Passo 2 já trocou o `scripts/validate-structure.sh` antigo (grupo SUBSTITUIR). Ele exigia `.claude/skills` e quebraria o CI.

Proponha apagar `.claude/skills/feature/`, `.claude/skills/bug/` e `.claude/skills/modulo/`: as cópias antigas conflitam com os comandos do plugin. Não toque nas outras pastas de `.claude/skills/`: as do Spec Kit (`speckit-*`) ficam. É uma ação destrutiva: liste o que será apagado e só apague com confirmação explícita.

## Passo 4 — Spec Kit

Sem `.specify/`, peça permissão e rode exatamente:

specify init --here --force --non-interactive --integration claude

- `--force` porque a pasta já tem os arquivos do processo; sem ele, o Spec Kit pergunta e trava sem terminal.
- `--non-interactive` porque não há menu para escolher.
- O `specify init` preserva o `CLAUDE.md` e as chaves do `.claude/settings.json`. Mesmo assim, confira com `git diff` e mostre à pessoa.

## Passo 5 — Constitution e projeto existente

**Constitution.** Se `.specify/memory/constitution.md` não existe ou tem `[AJUSTAR`/`[PENDENTE`:
- Siga o manual, §3.1 ("Criar a constitution num projeto existente"), com uma diferença: a seed é `${CLAUDE_PLUGIN_ROOT}/templates/constitution-seed.md`. Leia esse arquivo e use-o no lugar do caminho citado no prompt do manual.
- Em projeto novo, sem código para inspecionar, defina os `[AJUSTAR]` com a pessoa, pergunta a pergunta.
- **Gate humano:** apresente a constitution com as evidências, os `[PENDENTE]` e as PROPOSTAS, e espere a revisão. Não siga sem aprovação.

**Projeto existente** (há código além do que o kit copiou). Siga o manual §3.2, nesta ordem e com revisão humana em cada etapa:
1. Overview (`docs/architecture/overview.md`), enquanto ele tiver `[AJUSTAR`.
2. ADRs das decisões já de pé. **Gate humano:** cada ADR é aprovado pela pessoa.
3. Characterization tests nas áreas que o agente vai mexer primeiro.

**Registro da adoção.** Se `docs/adr/ADR-001-adotar-agentic-development.md` ainda tem `[AJUSTAR` em `Data:` ou `Decisores:`, pergunte a data da aprovação e os nomes de quem decidiu e preencha. Nunca invente nomes nem datas. Se a pessoa não souber agora, deixe como está: vira pendência na tabela final e aviso no `validate-structure.sh`.

Pergunte antes de começar cada etapa. A pessoa pode deixar uma para depois, e a etapa vira pendência.

## Passo 6 — Fechamento

Rode `./scripts/validate-structure.sh` (com permissão) e, em seguida, exatamente:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .

Termine com uma tabela de pendências:

| Item | Situação | Quem faz |
|---|---|---|
| requisitos · arquivos do processo · merge .kit · Spec Kit · constitution · ADR-001 (data e decisores) · overview · ADRs · characterization tests · validate-structure | feito / falta | agente / humano |

Quando o `preflight.sh` passar, os comandos `/agentic:*` estão liberados. Lembre os próximos passos humanos:
- revisar o `git diff`;
- comitar na branch de adoção;
- abrir o PR da adoção, revisado por outra pessoa;
- calibrar com 2–3 demandas pequenas (manual §3.2).

Merge é sempre humano.
