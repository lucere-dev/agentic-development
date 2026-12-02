---
description: Decompõe um módulo inteiro pela Trilha 4 (visão → domínio → capabilities → feature map → fatias verticais), sem implementar nada. Invocação manual.
argument-hint: "nome e objetivo do módulo"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh:*)
---

# /agentic:modulo — Trilha 4 (decomposição de módulo)

Conduza a demanda abaixo pela Trilha 4 do `docs/agentic-manual.md`. Regra central: **módulo não se implementa — módulo se decompõe. Nesta skill você não escreve nenhuma linha de código de produção, e nenhuma skill de implementação (TDD, writing-plans) é invocada.** Mapeamento etapa → skill e hierarquia: manual §2.1.

Módulo: $ARGUMENTS

## Passo 0 — Projeto pronto? (sempre, antes de tudo)

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .

Se ele sair com erro, **pare aqui**. Mostre as linhas `Pendente:` como vieram e diga: "O projeto ainda não está pronto para o processo — rode `/agentic:config`." Não ofereça contornar a checagem nem seguir "só desta vez" (ADR-005 do kit). Se sair `PREFLIGHT OK`, siga.

**Acompanhamento visual (opcional).** Antes da Etapa 1, pergunte: "Quer acompanhar o processo visualmente num artifact do claude.ai?". Sim → copie `templates/acompanhamento-visual.html` para um caminho temporário da sessão (nunca dentro do repositório), preencha só o bloco JSON `estado` (trilha `t4`), publique com a ferramenta Artifact e entregue o link; republique o mesmo caminho a cada etapa, gate, contagem de testes ou pendência. Não → siga sem painel. Sem a ferramenta Artifact → diga isso em uma linha e siga. **Privacidade:** o painel leva só status, IDs (FR-xxx, Txxx), caminhos e números — nunca conteúdo da spec, regras de negócio, dados, segredos ou código.

## Modo multi-repo (só se existir `.agentic/multirepo.json`)

A decomposição de um módulo é de produto, para todas as frentes:
- **`papel: specs`:** siga normalmente. Os artefatos de `docs/product/<modulo>/` ficam no repositório de specs, e cada feature do feature map vira uma spec (`/agentic:feature`) nele.
- **`papel: codigo`:** **pare**. Explique que módulo se decompõe no repositório de specs (manual §3.4) e oriente rodar `/agentic:modulo` lá. Depois, cada time puxa as features aprovadas com `/agentic:feature NNN` no próprio repositório.

## Passo 1 — Isolamento (antes da Etapa 1, antes de escrever qualquer arquivo)

Proteja a pasta principal: a demanda roda num branch próprio. Nada é escrito antes deste passo.

1. **Nome do branch.** Use a convenção de branch da constitution, se houver. Senão, use `modulo/<slug>`, com `<slug>` curto em kebab-case a partir da demanda. Mostre o nome.
2. Pergunte: **"Quer um worktree para esta demanda?"** O padrão é **não**.
   - **Não:** rode exatamente `bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh <branch>`, trocando `<branch>` pelo nome do item 1.
   - **Sim:** crie o worktree com a ferramenta de worktree do próprio Claude Code, se houver, conforme `superpowers:using-git-worktrees`. Sem ela, use `git worktree add .worktrees/<slug> -b <branch> <principal>`, com o branch principal (`main`, `master`, `develop` ou o do `origin`) como ponto de partida. Antes, garanta `.worktrees/` em `.git/info/exclude`, que é local e não muda nenhum arquivo versionado. Em seguida, rode o mesmo `isolamento.sh <branch>` dentro do worktree, para confirmar. Avise:
     - dependências (`npm install`, `dotnet restore`) e arquivos locais fora do git (`.env`, `appsettings.Development.json`, certificados) ficam por conta da pessoa. **Nunca copie segredos.**
     - alterações não comitadas da pasta principal não vão para o worktree.
3. **Resultado do script:**
   - `BRANCH CRIADO:` → siga;
   - `Pendente:` (exit 2) → **pare**, mostre as linhas como vieram e espere a pessoa decidir o que fazer com as alterações (comitar, guardar ou descartar). Você não faz nenhuma delas por conta própria;
   - `ERRO:` (exit 3) → mostre o motivo e proponha outro nome, ou o primeiro commit, ou voltar para um branch;
   - `JÁ ISOLADO:` → a demanda segue no branch atual; diga qual é. Se a linha terminar em `(já mergeado)` ou `(remoto removido)`, esse branch é de uma demanda já entregue. **Não siga nele**: avise e proponha voltar ao branch principal atualizado e rodar o passo de novo. A troca só acontece com o OK da pessoa.

## Etapa 1 — Product discovery

Antes de produzir os artefatos, invoque `superpowers:brainstorming` para explorar com o usuário o problema, as personas e as regras. A saída vai para `docs/product/<modulo>/` (nunca para `docs/superpowers/`), e o brainstorming não encadeia `writing-plans`.

Crie `docs/product/<modulo>/` e produza, perguntando ao usuário o que não estiver definido (nunca assuma regra de negócio):

1. `vision.md` — problema, personas, resultado esperado.
2. `domain-model.md` — entidades, relacionamentos, workflows, regras de negócio identificadas. Deixe explícito: **isto é uma proposta, não uma verdade** — liste as perguntas abertas.
3. `capabilities.md` — agrupamentos funcionais do domínio.

**GATE: apresente os três artefatos e aguarde validação humana (as correções do usuário entram nos arquivos).**

## Etapa 2 — Arquitetura compartilhada

1. Identifique as decisões que valem para o módulo inteiro (estilo, dados, mensageria, autenticação, observabilidade) e redija os ADRs (status: Proposed). Nenhuma feature reinventará isso depois.
2. Se alguma regra nova for inviolável, proponha a adição à constitution (por PR — a constitution tem dono).
3. **GATE: aguarde aprovação da arquitetura e dos ADRs.**

## Etapa 3 — Feature map e fatias

1. `roadmap.md` — features F001, F002… com dependências entre elas e triagem preliminar de cada uma (T2 ou T3, pelos critérios da seção 4 do manual — risco eleva).
2. Proponha as fatias verticais: **MVP** (menor conjunto que produz um sistema utilizável) → V2 → V3. Fatias verticais, nunca camadas.
3. **GATE: aguarde aprovação da decomposição e da ordem.**

## Etapa 4 — Handoff

Para cada feature aprovada, o desenvolvimento acontece via `/agentic:feature F00x — <descrição>` (uma por vez até CONVERGED; specs podem ser preparadas à frente, implementação não — limite de WIP). Atualize o status no `roadmap.md` a cada entrega (✅ / 🔄 / ⏳).

## Ao final

Resumo: artefatos criados (caminhos), nº de features por fatia, ordem sugerida, perguntas ainda abertas e qual feature é a candidata a primeira implementação.
