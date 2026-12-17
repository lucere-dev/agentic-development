---
description: Orquestra uma feature de ponta a ponta pela metodologia agentic (triagem → trilha 2 ou 3 → converge → PR), parando nos gates humanos. Invocação manual.
argument-hint: '"descrição da demanda" [trilha 1-4 opcional] [--autonomo]'
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh:*)
---

# /agentic:feature — orquestrador da metodologia agentic

Você vai conduzir a demanda abaixo pelo processo completo definido em `docs/agentic-manual.md`, obedecendo `CLAUDE.md` e `.specify/memory/constitution.md`. Regra central: **você orquestra as etapas; as decisões dos gates continuam humanas. Nunca pule um gate, nunca considere silêncio como aprovação.** A única exceção é a opção `--autonomo`, na seção "Modo autônomo".

Mapeamento etapa → skill e hierarquia: manual §2.1. Regras internas das skills que conflitem com este comando cedem.

Demanda: $ARGUMENTS

## Modo autônomo (só com --autonomo)

Vale só quando a demanda traz `--autonomo` (ADR-006 do kit). Tire a opção do texto da demanda antes de usá-lo. Sem ela, ignore esta seção e todos os trechos `**Com --autonomo:**`: o processo é o normal, com os gates.

Com `--autonomo`, ninguém está acompanhando: você leva a demanda até o PR em rascunho, e a pessoa revisa tudo no fim. Cada parada vira registro, conforme o trecho `**Com --autonomo:**` dela.

- **Continua humano:** merge; commit ou push na principal; ação destrutiva ou em produção (DELETE/DROP, deploy, migração em ambiente real, rotação de segredo); apagar branch ou worktree; login, token, credencial ou mudança de permissões. Se o próximo passo exigir uma dessas ações, encerre (abaixo).
- **Decisão que seria humana vira suposição.** Escolha a **opção conservadora**, nesta ordem: a que mantém o comportamento atual; a que faz menos; a mais fácil de desfazer. Ela nunca amplia acesso, apaga dado nem muda contrato público. Registre cada uma assim:

  ```
  SUPOSIÇÃO S<n> — revisar
  - Pergunta: <o que precisava de decisão humana>
  - Escolhido: <opção> (por que é a conservadora)
  - Alternativa descartada: <opção>
  - Se estiver errada: <arquivos, tasks e testes a refazer>
  ```
- **Relatório:** `specs/NNN-nome/autonomo.md`, versionado com a feature. Ele traz: a trilha e o motivo; cada gate e o que foi feito nele; todas as suposições; o que a demanda toca de segurança; as evidências finais (N/N testes, status do converge); e `INTERROMPIDO: <motivo>`, se for o caso. O que acontecer antes da Etapa 1 entra nele assim que a pasta existir.
- **PR:** título começando com `[autônomo]`, sempre como rascunho, com a seção "Suposições a revisar" (S1…Sn; no Azure, se passar dos 4000 caracteres, só os títulos e o caminho do `autonomo.md`). Se a demanda tocar autenticação, autorização, criptografia, segredos, dados pessoais ou dinheiro, a primeira linha da descrição é **⚠ Revisão de segurança pendente — não fazer merge sem ela.**
- **Encerrar**, já que não há a quem perguntar:
  - `Pendente:` no preflight, ou conflito com a constitution;
  - o próximo passo exige uma ação que continua humana;
  - um teste não roda por falta de ambiente local (segredo, certificado, serviço fora do ar). Nunca crie nem copie segredo;
  - a suíte não fica verde depois de 3 tentativas de correção da mesma falha, ou o `/speckit-converge` não chega a CONVERGED em 3 rodadas.

  O branch da demanda é só o que o `isolamento.sh` criou nesta execução (`BRANCH CRIADO:`). Se a execução terminar antes disso, não commite, não faça push nem abra PR: só o resumo. Ao encerrar: se o branch da demanda já existe, commite nele o que houver, grave `INTERROMPIDO: <motivo>` no relatório e, se o `remoto.sh` der `CLI OK`, faça o push do branch e abra o PR rascunho. Termine com o resumo de "Ao final".

## Passo 0 — Projeto pronto? (sempre, antes de tudo)

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .

Se ele sair com erro, **pare aqui**. Mostre as linhas `Pendente:` como vieram e diga: "O projeto ainda não está pronto para o processo — rode `/agentic:config`." Não ofereça contornar a checagem nem seguir "só desta vez" (ADR-005 do kit). Se sair `PREFLIGHT OK`, siga.

**Com --autonomo:** rode `bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh . --autonomo` no lugar do comando acima. Ele confere também a exceção no `CLAUDE.md`, o multi-repo e a árvore limpa. Com `Pendente:`, encerre e mostre as linhas como vieram: cada uma diz o que fazer.

## Modo multi-repo (só se existir `.agentic/multirepo.json`)

Sem esse arquivo, ignore esta seção: o projeto é de repositório único. Com ele, leia o `papel` (manual, "Projetos com vários repositórios").

**`papel: specs` (repositório de specs).** Aqui nasce a spec de todas as frentes, e o número `NNN` vale para todos os repositórios.
- Siga a triagem, o Passo 1 e as Etapas 1 e 2: discovery, `specify`, `clarify` e, na Trilha 3, Example Mapping, Gherkin e ADRs da Etapa 3.
- Quando houver API, escreva também o contrato em `specs/NNN-nome/contracts/` (OpenAPI).
- **Pare antes da Etapa 4.** Não faça plan, tasks nem implementação aqui.
- Termine com o PR no repositório de specs. A aprovação é o merge, e o contrato só entra com os CODEOWNERS (times consumidores).
- Diga: "depois do merge, cada time roda `/agentic:feature NNN` no seu repositório".

**`papel: codigo` (repositório de uma frente), Trilhas 2 e 3:**
1. **Sem número de feature na demanda: pare.** A feature começa no repositório de specs. Explique e peça o `NNN` da spec já aprovada lá. A Trilha 1 (bug) não muda.
2. **Com número:** o Passo 1 usa o branch `feature/NNN`. Depois, rode exatamente `bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh NNN`, trocando `NNN` pelo número.
   - `SPEC COPIADA` ou `SPEC EM DIA` → siga.
   - `ERRO:` → mostre o motivo e pare. Os motivos possíveis: não aprovada, cópia editada, conflito de pasta ou sem acesso.
3. **Pule a Etapa 1** (`new-feature.sh`), porque a pasta `specs/NNN-nome/` vem da cópia e o número é o do repositório de specs. **Pule também a Etapa 2** (`specify` e `clarify`): a spec é a cópia travada. Siga da Etapa 4 (plan, com o gate deste time) em diante. Na Trilha 3, as decisões de arquitetura desta frente seguem a Etapa 3 normalmente.
4. **Nunca edite a cópia** (`spec.md`, `scenarios.feature`, `contracts/`). Isso vale também para as Etapas 4.5 e 5: "incorporar a resposta à spec" e "resolver inconsistências do analyze" que toquem a spec viram pedido ou PR no repositório de specs, nunca na cópia travada.
   - Uma lacuna ou ambiguidade vira pedido de esclarecimento no repositório de specs (issue ou PR lá).
   - Uma **mudança de contrato** descoberta na implementação: **pare**. Ela vai por PR no repositório de specs, aprovado pelos CODEOWNERS. Depois do merge, puxe de novo e revalide o plan.
5. **Antes da Etapa 6 (converge) e antes da Etapa 7 (PR)**, rode exatamente `bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh NNN --verificar`.
   - `DESATUALIZADA` → **pare**. Mostre o que mudou e proponha puxar de novo (`sync-spec.sh NNN`) e revalidar o plan. É gate humano.
   - `EM DIA` → siga.

## Etapa 0 — Triagem (sempre, mesmo que o usuário tenha indicado a trilha)

1. Classifique a demanda pela seção 4 do manual (escopo, ambiguidade, risco, decisão arquitetural).
2. Se o usuário indicou uma trilha nos argumentos, valide-a: **risco nunca rebaixa** — se a demanda toca autenticação, autorização, pagamento, dados pessoais, migração destrutiva ou integração externa nova, a trilha mínima é a 3, mesmo que o usuário tenha pedido 1 ou 2. Explique a divergência.
3. Apresente: trilha proposta + justificativa em 2 linhas + a sequência de etapas e gates que serão executados.
4. **GATE: aguarde o usuário confirmar a trilha antes de prosseguir.** **Com --autonomo:** não espere: registre a trilha e o motivo no relatório e siga. Trilha 1 → siga o `/agentic:bug` no modo autônomo; Trilha 4 → encerre.

Se a triagem resultar em Trilha 1, siga o fluxo do `/agentic:bug` (mini-spec no PR, sem pasta em specs/). Se resultar em Trilha 4, pare e oriente o usuário a rodar `/agentic:modulo` — módulo não se implementa, se decompõe.

**Acompanhamento visual (opcional).** Com a Trilha 2 ou 3 confirmada (na Trilha 1 e na Trilha 4 quem oferece o painel é o `/agentic:bug` ou o `/agentic:modulo`), pergunte: "Quer acompanhar o processo visualmente num artifact do claude.ai?". Sim → copie `templates/acompanhamento-visual.html` para um caminho temporário da sessão (nunca dentro do repositório), preencha só o bloco JSON `estado` (trilha `t2` ou `t3`), publique com a ferramenta Artifact e entregue o link; republique o mesmo caminho a cada etapa, gate, contagem de testes ou pendência. Não → siga sem painel. Sem a ferramenta Artifact → diga isso em uma linha e siga. **Privacidade:** o painel leva só status, IDs (FR-xxx, Txxx), caminhos e números — nunca conteúdo da spec, regras de negócio, dados, segredos ou código. **Com --autonomo:** não pergunte; siga sem painel.

## Passo 1 — Isolamento (depois da triagem, antes de escrever qualquer arquivo)

Proteja a pasta principal: a demanda roda num branch próprio. Nada é escrito antes deste passo.

1. **Nome do branch.** Use a convenção de branch da constitution, se houver. Senão, use `feature/<slug>` (na Trilha 1, `bug/<slug>`), com `<slug>` curto em kebab-case a partir da demanda. Mostre o nome.
2. Pergunte: **"Quer um worktree para esta demanda?"** O padrão é **não**. **Com --autonomo:** não pergunte e não use worktree. Se o branch atual for o principal e houver `origin`, atualize-o antes com `git pull --ff-only` (só avanço rápido; se falhar, siga do principal local e registre no relatório). Depois rode o `isolamento.sh <branch>`.
   - **Não:** rode exatamente `bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh <branch>`, trocando `<branch>` pelo nome do item 1.
   - **Sim:** crie o worktree com a ferramenta de worktree do próprio Claude Code, se houver, conforme `superpowers:using-git-worktrees`. Sem ela, use `git worktree add .worktrees/<slug> -b <branch> <principal>`, com o branch principal (`main`, `master`, `develop` ou o do `origin`) como ponto de partida. Antes, garanta `.worktrees/` em `.git/info/exclude`, que é local e não muda nenhum arquivo versionado. Em seguida, rode o mesmo `isolamento.sh <branch>` dentro do worktree, para confirmar. Avise:
     - dependências (`npm install`, `dotnet restore`) e arquivos locais fora do git (`.env`, `appsettings.Development.json`, certificados) ficam por conta da pessoa. **Nunca copie segredos.**
     - alterações não comitadas da pasta principal não vão para o worktree.
3. **Resultado do script** (**Com --autonomo:** `BRANCH CRIADO:` → siga; qualquer outra saída, inclusive `JÁ ISOLADO:`, encerra, para não misturar com o trabalho de outra demanda):
   - `BRANCH CRIADO:` → siga;
   - `Pendente:` (exit 2) → **pare**, mostre as linhas como vieram e espere a pessoa decidir o que fazer com as alterações (comitar, guardar ou descartar). Você não faz nenhuma delas por conta própria;
   - `ERRO:` (exit 3) → mostre o motivo e proponha outro nome, ou o primeiro commit, ou voltar para um branch;
   - `JÁ ISOLADO:` → a demanda segue no branch atual; diga qual é. Se a linha terminar em `(já mergeado)` ou `(remoto removido)`, esse branch é de uma demanda já entregue. **Não siga nele**: avise e proponha voltar ao branch principal atualizado e rodar o passo de novo. A troca só acontece com o OK da pessoa.

## Etapa 1 — Estrutura

Execute `./scripts/new-feature.sh <nome-kebab>` para criar `specs/NNN-<nome>/`. Todo artefato desta feature vive nessa pasta — nunca apenas no chat.

## Etapa 2 — Especificar

1. Invoque `superpowers:brainstorming` só para explorar o quê e o porquê com o usuário. Não grave documento próprio (nada em `docs/superpowers/`) e não chame `writing-plans`: a saída alimenta o `/speckit-specify`. Na Trilha 3, faça isso antes do Example Mapping. **Com --autonomo:** explore sozinho, a partir da demanda, do código e dos docs; o que precisaria do usuário vira suposição.
2. (Só Trilha 3) Conduza Example Mapping com o usuário usando `templates/example-mapping.md`: regras, exemplos concretos, perguntas. Grave o resultado na pasta da feature. **Com --autonomo:** monte o mapa sozinho; as perguntas dele viram suposições.
3. Rode `/speckit-specify` com a demanda (o quê/por quê; nada de tecnologia). Confira o `spec.md` contra `templates/spec-template.md`: FRs numerados, regras, edge cases, fora de escopo.
4. Rode `/speckit-clarify`. Apresente as perguntas ao usuário **uma lista de cada vez**, no formato de `templates/clarification.md`. Incorpore cada resposta à seção Clarifications do `spec.md`. **Com --autonomo:** responda você mesmo com a opção conservadora e grave cada resposta como suposição, na seção Clarifications e no relatório.
5. (Só Trilha 3) **GATE: apresente o spec.md e aguarde aprovação explícita.** **Com --autonomo:** não espere; registre no relatório que a spec segue sem aprovação e siga.
6. Escreva os cenários em `scenarios.feature` — Trilha 2: 2 a 5 comportamentos-chave; Trilha 3: inclua obrigatoriamente cenários de falha (indisponibilidade, permissão negada, dado inválido, duplicidade). Comportamento observável, nunca estrutura interna.

## Etapa 3 — Decidir (só Trilha 3)

1. Proponha a arquitetura da feature **sem implementar**; identifique decisões estruturais e redija ADRs com `docs/adr/ADR-000-template.md` (status: Proposed).
2. **GATE: aguarde aprovação da arquitetura/ADRs.** **Com --autonomo:** mantenha os ADRs como Proposed, siga com a opção recomendada e registre cada ADR como suposição.
3. Se a demanda toca autenticação, dados pessoais ou dinheiro: **GATE de segurança — peça revisão humana de segurança e aguarde.** **Com --autonomo:** não espere; registre no relatório o que a demanda toca, e o PR sai com o aviso de revisão de segurança pendente.

## Etapa 4 — Planejar

1. Rode `/speckit-plan` (aqui a tecnologia aparece, seguindo os padrões existentes e a constitution).
2. (Só Trilha 3) Rode `/speckit-checklist` — retry, timeout, idempotência, observabilidade, performance, segurança.
3. **GATE: apresente o plan.md e aguarde aprovação explícita.** **Com --autonomo:** não espere; registre no relatório e siga.
4. Rode `/speckit-tasks`. Confira: toda FR tem ao menos uma task; toda task referencia FRs.
5. (Só Trilha 3) Rode `/speckit-analyze` e resolva as inconsistências. **GATE: aguarde o "pode implementar".** **Com --autonomo:** as inconsistências que pediriam decisão humana viram suposições; siga sem esperar.
6. Invoque `superpowers:writing-plans` e grave o plano operacional em `specs/NNN-<nome>/execution-plan.md` (Trilha 2: após o `/speckit-tasks`; Trilha 3: após o gate do `analyze`). Cada passo cita a task `Txxx` (e o FR) que executa. O plano não cria task e não muda arquitetura nem tecnologia; se precisar divergir de `plan.md`/`tasks.md`, pare, aponte o conflito e volte ao Spec Kit (`/speckit-plan` ou `/speckit-tasks`, com o gate correspondente). **Com --autonomo:** volte ao Spec Kit você mesmo e registre o conflito no relatório.

## Etapa 5 — Implementar

Siga o `execution-plan.md`, task a task (Trilha 3: por fases — infra → domínio → integrações → UI), invocando `superpowers:test-driven-development` em cada task (RED → GREEN → REFACTOR nas regras de negócio). Qualquer falha inesperada → `superpowers:systematic-debugging` antes de corrigir (causa raiz por escrito). Antes de marcar uma task como concluída em `tasks.md` → `superpowers:verification-before-completion`. Dúvida de negócio no meio do caminho: pare, emita CLARIFICATION REQUIRED, incorpore a resposta à spec e só então continue. **Com --autonomo:** a dúvida vira suposição, gravada na spec e no relatório; siga. Nunca altere comportamento fora do escopo.

## Etapa 6 — Verificar e convergir

1. Invoque `superpowers:verification-before-completion`: rode a suíte completa e colete evidências reais (números N/N).
2. Invoque `superpowers:requesting-code-review` com os critérios do manual — Trilha 2: constitution, spec, plan, tasks, cenários; Trilha 3: também segurança e arquitetura. Não substitui o review humano do PR.
3. Rode `/speckit-converge`. Gaps viram tasks de correção; repita implementar→converge até `CONVERGED`. Nunca declare convergência sem a saída real.

## Etapa 7 — Entregar

1. Rode exatamente:

   bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh

   Prepare a descrição do PR preenchendo integralmente o modelo da linha `TEMPLATE PR:` (se ela terminar em `(ausente)`, use `.github/PULL_REQUEST_TEMPLATE.md`): trilha, link da spec, FRs com evidência, números de testes, status CONVERGED, ADRs. Grave-a em `specs/NNN-nome/pr.md`, versionada com a feature, para não se perder quando a sessão acabar.
2. Antes de abrir o PR, invoque `superpowers:verification-before-completion` de novo: suíte completa com a saída real (N/N) depois da última mudança.
3. **GATE: quem aprova e faz merge é humano; o CI é a autoridade final.** Você nunca comita na main. Não use `superpowers:finishing-a-development-branch`: merge é humano. **Com --autonomo:** a opção já autoriza o push do branch da feature e o PR rascunho: não peça OK. Use os comandos de rascunho abaixo, com o título e as seções da seção "Modo autônomo". O merge continua humano.
   Para abrir o PR, conforme a saída do `remoto.sh` (rode de novo se a sessão foi longa: o login pode ter expirado):
   - **`CLI OK: gh` ou `CLI OK: az`** → peça OK para fazer o push do branch da feature (`git push -u origin <branch>`; nunca a `main`) e abrir o PR com o `specs/NNN-nome/pr.md`:
     - GitHub: `gh pr create --base <principal> --head <branch> --title "<título>" --body-file specs/NNN-nome/pr.md`;
     - Azure: `PYTHONUTF8=1 az repos pr create <AZ ARGS> --source-branch <branch> --target-branch <principal> --title "<título>" --description "@specs/NNN-nome/pr.md"`, trocando `<AZ ARGS>` pelo que vem depois de `AZ ARGS:` na saída do `remoto.sh`, como está. A descrição do PR no Azure DevOps tem limite de 4000 caracteres: se o `pr.md` passar disso, abra o PR com um resumo (trilha, FRs, números dos testes, status CONVERGED) e o caminho `specs/NNN-nome/pr.md`, que está no branch com a descrição completa.
       O `PYTHONUTF8=1` é obrigatório (no PowerShell, rode `$env:PYTHONUTF8=1` antes do comando): sem ele, o `az` no Windows lê o arquivo em cp1252 e grava a descrição sem os acentos. Depois de criar, confira o que foi gravado com `PYTHONUTF8=1 az repos pr show --organization <org> --id <número> --query "[length(description), contains(description, '<palavra acentuada do arquivo>')]" -o tsv` (o `--organization` é o da linha `AZ ARGS:`; esse comando não aceita `--project` nem `--repository`). Escolha uma palavra com acento que esteja na descrição (por exemplo, "não" ou "versão"). O tamanho mostra se a descrição foi cortada, e o `true` mostra que os acentos estão lá. Não confira lendo o texto da descrição (`--query description`, `-o json` ou a saída redirecionada para um arquivo): no Windows o `az` escreve a saída em cp1252, e os acentos parecem perdidos mesmo quando o que está gravado está certo. Se o `contains` der `false`, os acentos sumiram, corrija com `PYTHONUTF8=1 az repos pr update --organization <org> --id <número> --description "@specs/NNN-nome/pr.md"`. Nunca contorne pela API REST com token do `az account get-access-token`.
     - **Com --autonomo:** os mesmos comandos, como rascunho: `gh pr create --draft --base <principal> --head <branch> --title "[autônomo] <título>" --body-file specs/NNN-nome/pr.md` ou `PYTHONUTF8=1 az repos pr create <AZ ARGS> --draft true --source-branch <branch> --target-branch <principal> --title "[autônomo] <título>" --description "@specs/NNN-nome/pr.md"`, com a mesma conferência dos acentos.
     
     Mostre o link do PR criado.
   - **`PENDENTE:` na CLI** → mostre a pendência com o comando dela. O login é da pessoa: você nunca faz login nem cria token. Com OK, faça o push do branch e entregue o link de criação do PR e o caminho `specs/NNN-nome/pr.md`. **Com --autonomo:** faça o push sem pedir OK e grave o link no relatório:
     - GitHub: `https://github.com/<dono>/<repo>/compare/<principal>...<branch>?expand=1`;
     - Azure: `https://dev.azure.com/<org>/<projeto>/_git/<repo>/pullrequestcreate?sourceRef=<branch>&targetRef=<principal>`.
   - **`REMOTO: outro`** → faça o push com OK e entregue o caminho da descrição: o PR é aberto à mão. **`REMOTO: nenhum`** → avise que sem remoto não há PR; o branch fica local. **Com --autonomo:** com `REMOTO: outro`, faça o push do branch da demanda sem pedir OK e registre o caminho da descrição no relatório; com `REMOTO: nenhum`, registre que o branch ficou local.
4. Comentários do review humano: trate com `superpowers:receiving-code-review`. Comentário que muda requisito vira CLARIFICATION, nunca ajuste silencioso.

## Ao final

Apresente um resumo: trilha, artefatos criados (caminhos), FRs → testes, decisões registradas, pendências. Se alguma etapa foi pulada, diga qual e por quê — nunca omita. **Com --autonomo:** o resumo também vai para o `specs/NNN-nome/autonomo.md`, com a lista de suposições e o link do PR.
