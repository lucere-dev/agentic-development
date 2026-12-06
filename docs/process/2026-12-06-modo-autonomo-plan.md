# Modo autônomo opcional (`--autonomo`) — plano

> **Para agentes executores:** superpowers:executing-plans (execução nativa). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:** com `--autonomo`, `/agentic:feature` e `/agentic:bug` levam uma demanda até o PR em rascunho sem parar nos gates; cada decisão humana vira suposição marcada, e a revisão (inclusive a de segurança) acontece no PR.

**Design:** [`docs/adr/ADR-006-modo-autonomo.md`](../adr/ADR-006-modo-autonomo.md), aceito em 2026-12-06.

## Restrições globais

- **Branch:** `modo-autonomo`, a partir da `main`. O PR abre como rascunho com o ADR e este plano e só fica pronto para merge depois da implementação e da evidência final (lição do PR #18).
- **Versão do plugin:** `1.8.1` → `1.9.0`, já na Task 1 (o `validate-kit.sh` cobra a versão em todo commit que muda `plugins/agentic/`).
- **Teste primeiro:** cada item tem checagem na seção nova `-- Modo autônomo (ADR-006) --` do `validate-kit.sh`, que falha antes da mudança.
- **Sem `--autonomo`, nada muda:** os textos dos gates atuais ficam como estão; a regra autônoma é acrescentada, nunca substitui.
- **bash 3.2** no `preflight.sh`: nada de `mapfile`, `${var,,}`, `grep -P`.
- **Marcador único nas skills:** a regra autônoma de cada parada começa com `**Com --autonomo:**`. É o que a suíte conta.

## Foco de revisão

1. **Projeto com `CLAUDE.md` antigo (sem a exceção) e plugin novo:** `--autonomo` precisa ser recusado, senão a skill e o `CLAUDE.md` se contradizem. Coberto pelo `preflight.sh --autonomo` (Task 1).
2. **Árvore suja, `JÁ ISOLADO` ou multi-repo:** recusa no início, antes de escrever qualquer arquivo (Tasks 1 e 2).
3. **Demanda de segurança:** segue até o fim, mas o PR leva o aviso de revisão pendente no topo e sai como rascunho (Task 2).
4. **Gate novo acrescentado depois:** a contagem de `GATE` × `**Com --autonomo:**` na skill `feature` quebra a suíte (Task 2).
5. **Execução interrompida:** commit no branch da demanda, `INTERROMPIDO:` no relatório, PR rascunho se houver CLI; nunca push na principal (Tasks 2 e 3).

---

### Task 1 — `preflight.sh --autonomo`

**Arquivos:** `plugins/agentic/scripts/preflight.sh`, `plugins/agentic/.claude-plugin/plugin.json`, `scripts/validate-kit.sh`.

**Interface:** `bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh . --autonomo`. Com a opção, além das checagens de hoje:
- `Pendente: --autonomo: CLAUDE.md sem a exceção do modo autônomo — rode /agentic:config` se o `CLAUDE.md` não contém `--autonomo`;
- `Pendente: --autonomo: não roda no modo multi-repo — rode sem --autonomo` se existe `.agentic/multirepo.json`;
- `Pendente: --autonomo: alterações não comitadas — commite ou guarde antes` se `git status --porcelain` não está vazio.

Sem a opção, a saída não muda. A linha final `→ rode /agentic:config` continua.

- [ ] **RED.** Na seção nova, num projeto completo (o `$GF` depois de `pfcheck "projeto completo passa"`, ou uma cópia dele com 1 commit):
  - sem `--autonomo` → `PREFLIGHT OK`, exit 0, mesmo com o `CLAUDE.md` antigo;
  - `--autonomo` com `CLAUDE.md` sem a exceção → exit 1 e `Pendente: --autonomo:.*CLAUDE.md`;
  - `--autonomo` com a exceção, árvore limpa → `PREFLIGHT OK`;
  - `--autonomo` com um arquivo modificado → `Pendente: --autonomo:.*não comitadas`;
  - `--autonomo` com `.agentic/multirepo.json` válido → `Pendente: --autonomo:.*multi-repo`.
- [ ] Rodar a suíte: os casos novos falham.
- [ ] Implementar no `preflight.sh`, depois das checagens de hoje. Versão `1.9.0` no `plugin.json`.
- [ ] Suíte verde; commit `feat(plugin): preflight --autonomo (ADR-006)`.

### Task 2 — skill `feature`

**Arquivos:** `plugins/agentic/skills/feature/SKILL.md`, `scripts/validate-kit.sh`.

- [ ] **RED.** Checagens:
  - número de linhas com `GATE` = número de linhas com `GATE` e `**Com --autonomo:**` (hoje 7 e 0);
  - `argument-hint` cita `--autonomo`;
  - Passo 0 manda rodar `preflight.sh . --autonomo` quando a demanda tem `--autonomo`;
  - existe a seção `## Modo autônomo (só com --autonomo)` e ela contém: `SUPOSIÇÃO S`, `autonomo.md`, `INTERROMPIDO`, `3 tentativas`, `Revisão de segurança pendente`, `[autônomo]`, `opção conservadora`;
  - abrir PR: `gh pr create --draft` e `PYTHONUTF8=1 az repos pr create` com `--draft true`;
  - o texto `aguarde aprovação explícita` continua lá (modo normal intacto).
- [ ] Rodar a suíte: falha.
- [ ] Implementar:
  - seção `## Modo autônomo (só com --autonomo)` logo depois de "Demanda: $ARGUMENTS". Ela traz: como ler a opção (tirar `--autonomo` da descrição), a opção conservadora, o formato da suposição, o relatório `specs/NNN-nome/autonomo.md`, o PR (título `[autônomo]`, rascunho, "Suposições a revisar", aviso de segurança), as condições de `INTERROMPIDO` e o que fazer ao encerrar. Texto do ADR, §"Cada gate", §"Formato", §"Relatório", §"O PR", §"Quando a execução termina";
  - a frase "Regra central" ganha a ressalva "exceto com `--autonomo` (seção abaixo)";
  - cada `GATE` ganha, na mesma linha, `**Com --autonomo:** <regra da tabela do ADR>`;
  - paradas que não são `GATE` também ganham a regra: pergunta do painel visual (não oferece), pergunta do worktree (não usa; `JÁ ISOLADO:` encerra), `Pendente:`/`ERRO:` do isolamento (encerra), brainstorming e Example Mapping (o agente responde sozinho e registra suposições), `/speckit-clarify` e a CLARIFICATION da Etapa 5 (suposição), Trilha 1 (segue o `/agentic:bug` no modo autônomo), Trilha 4 (encerra);
  - antes do isolamento: `git pull --ff-only` no principal quando houver `origin` (só avanço rápido, não destrói nada; se falhar, segue do principal local e registra);
  - "Ao final" passa a citar o `autonomo.md`.
- [ ] Suíte verde; commit `feat(plugin): /agentic:feature --autonomo (ADR-006)`.

### Task 3 — skill `bug`

**Arquivos:** `plugins/agentic/skills/bug/SKILL.md`, `scripts/validate-kit.sh`.

- [ ] **RED.** Checagens: `argument-hint` e Passo 0 com `--autonomo`; seção `## Modo autônomo (só com --autonomo)` com `Execução autônoma`, `INTERROMPIDO`, `3 tentativas`, `[autônomo]`; pelo menos 5 linhas com `**Com --autonomo:**` (checagem de trilha, pergunta do worktree, "não conseguir reproduzir", OK do push e PR, sinal de reclassificação); `gh pr create --draft` e `--draft true`.
- [ ] Rodar a suíte: falha.
- [ ] Implementar. Relatório na seção "Execução autônoma" da descrição do PR (arquivo em `<git-dir>/agentic/`). Checagem de trilha, não reproduzir e reclassificação **encerram** recomendando o próximo comando; não escalam sozinhos.
- [ ] Suíte verde; commit `feat(plugin): /agentic:bug --autonomo (ADR-006)`.

### Task 4 — payload e docs

**Arquivos:** `plugins/agentic/payload/CLAUDE.md`, `plugins/agentic/payload/docs/agentic-manual.md`, `README.md`, `docs/roadmap.md`, `scripts/validate-kit.sh`.

- [ ] **RED.** Checagens:
  - `CLAUDE.md` do payload: `--autonomo` na linha de "Nunca invente regra de negócio"; em "O que você NÃO faz sozinho", as linhas de arquitetura e de segurança com a ressalva (revisão no PR, antes do merge); em "Comandos orquestradores", a ressalva dos gates. As frases de hoje continuam lá;
  - manual: `### 4.1 Modo autônomo (opcional)`, com `SUPOSIÇÃO`, `rascunho`, `permissões` e a lista do que continua humano;
  - README, "Uso diário": `--autonomo` e o aviso de que deixar a sessão rodando exige um modo de permissão ligado pela pessoa.
- [ ] Rodar a suíte: falha.
- [ ] Implementar o texto. As quatro ressalvas do `CLAUDE.md` saem do ADR, §"O alcance da exceção". Linha no histórico do `docs/roadmap.md`.
- [ ] Suíte verde (inclui o `validate-structure.sh kit` do payload); `claude plugin validate plugins/agentic`; commit `docs: modo autônomo no manual, CLAUDE.md e README (ADR-006)`.

### Fechamento

- [ ] Testes negativos: tirar o `**Com --autonomo:**` de um `GATE` da `feature` e a ressalva de segurança do `CLAUDE.md` → a suíte acusa; desfazer.
- [ ] Revisão do branch inteiro por subagente (opus), com este plano, o ADR e o Foco de revisão. Achados críticos ou importantes: teste que falha → correção → suíte verde.
- [ ] Atualizar a descrição do PR com a evidência (N erros / M avisos, exit) e só então tirar do rascunho.
- [ ] Teste real fica para o piloto: um `/agentic:bug --autonomo` num projeto de treino ou no Financ, depois do merge e do `/agentic:config`.
