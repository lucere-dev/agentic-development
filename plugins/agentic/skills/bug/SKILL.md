---
description: Conduz um bug ou ajuste pequeno pela Trilha 1 (reproduzir com teste → causa raiz → corrigir → evidências → PR). Invocação manual.
argument-hint: "descrição do bug + passos de reprodução [--autonomo]"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh:*)
---

# /agentic:bug — Trilha 1 (bug / feature pequena)

Conduza a demanda abaixo pela Trilha 1 do `docs/agentic-manual.md`, obedecendo `CLAUDE.md` e a constitution.

Mapeamento etapa → skill e hierarquia: manual §2.1. Regras internas das skills que conflitem com este comando cedem. A Trilha 1 não usa brainstorming nem writing-plans — a mini-spec basta.

Demanda: $ARGUMENTS

## Modo autônomo (só com --autonomo)

Vale só quando a demanda traz `--autonomo` (ADR-006 do kit), também quando o `/agentic:feature --autonomo` trouxe uma demanda de Trilha 1 para cá. Tire a opção do texto da demanda antes de usá-lo. Sem ela, ignore esta seção e todos os trechos `**Com --autonomo:**`: o processo é o normal.

Com `--autonomo`, ninguém está acompanhando: você leva o bug até o PR em rascunho, e a pessoa revisa tudo no fim. Cada parada vira registro, conforme o trecho `**Com --autonomo:**` dela.

- **Continua humano:** merge; commit ou push na principal; ação destrutiva ou em produção (DELETE/DROP, deploy, migração em ambiente real, rotação de segredo); apagar branch ou worktree; login, token, credencial ou mudança de permissões. Se o próximo passo exigir uma dessas ações, encerre (abaixo).
- **Decisão que seria humana vira suposição.** Escolha a **opção conservadora**, nesta ordem: a que mantém o comportamento atual; a que faz menos; a mais fácil de desfazer. Ela nunca amplia acesso, apaga dado nem muda contrato público. Registre cada uma assim:

  ```
  SUPOSIÇÃO S<n> — revisar
  - Pergunta: <o que precisava de decisão humana>
  - Escolhido: <opção> (por que é a conservadora)
  - Alternativa descartada: <opção>
  - Se estiver errada: <arquivos e testes a refazer>
  ```
- **Relatório:** a seção "Execução autônoma" da descrição do PR (o arquivo em `<git-dir>/agentic/`). Ela traz: cada parada e o que foi feito nela; todas as suposições; as evidências finais (N/N testes); e `INTERROMPIDO: <motivo>`, se for o caso.
- **PR:** título começando com `[autônomo]`, sempre como rascunho, com a seção "Suposições a revisar" (S1…Sn). Se a correção tocar autenticação, autorização, criptografia, segredos, dados pessoais ou dinheiro, a primeira linha da descrição é **⚠ Revisão de segurança pendente — não fazer merge sem ela.**
- **Encerrar**, já que não há a quem perguntar:
  - `Pendente:` no preflight, ou conflito com a constitution;
  - a demanda não é Trilha 1, o bug não se reproduz ou a investigação pede reclassificação (veja os trechos de cada um): você não troca de fluxo sozinho;
  - o próximo passo exige uma ação que continua humana;
  - um teste não roda por falta de ambiente local (segredo, certificado, serviço fora do ar). Nunca crie nem copie segredo;
  - a suíte não fica verde depois de 3 tentativas de correção da mesma falha.

  O branch da demanda é só o que o `isolamento.sh` criou nesta execução (`BRANCH CRIADO:`). Se a execução terminar antes disso, não commite, não faça push nem abra PR: só o resumo. Ao encerrar: se o branch da demanda já existe, commite nele o que houver, grave `INTERROMPIDO: <motivo>` e o próximo comando recomendado na descrição do PR e, se o `remoto.sh` der `CLI OK`, faça o push do branch e abra o PR rascunho. Termine com um resumo do que foi feito.

## Passo 0 — Projeto pronto? (sempre, antes de tudo)

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .

Se ele sair com erro, **pare aqui**. Mostre as linhas `Pendente:` como vieram e diga: "O projeto ainda não está pronto para o processo — rode `/agentic:config`." Não ofereça contornar a checagem nem seguir "só desta vez" (ADR-005 do kit). Se sair `PREFLIGHT OK`, siga.

**Com --autonomo:** rode `bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh . --autonomo` no lugar do comando acima. Ele confere também a exceção no `CLAUDE.md`, o multi-repo e a árvore limpa. Com `Pendente:`, encerre e mostre as linhas como vieram: cada uma diz o que fazer.

## Checagem de trilha (logo após o Passo 0)

Se a demanda tocar autenticação, autorização, pagamento, dados pessoais ou migração destrutiva, ou exigir decisão arquitetural, **pare**: isso não é Trilha 1. Diga por quê e oriente a rodar `/agentic:feature` (a triagem levará no mínimo à Trilha 3). **Com --autonomo:** encerre antes de criar o branch e recomende `/agentic:feature --autonomo`, com o motivo.

**Acompanhamento visual (opcional).** Passada a checagem de trilha, pergunte: "Quer acompanhar o processo visualmente num artifact do claude.ai?". Sim → copie `templates/acompanhamento-visual.html` para um caminho temporário da sessão (nunca dentro do repositório), preencha só o bloco JSON `estado` (trilha `t1`), publique com a ferramenta Artifact e entregue o link; republique o mesmo caminho a cada etapa, gate, contagem de testes ou pendência. Não → siga sem painel. Sem a ferramenta Artifact → diga isso em uma linha e siga. **Privacidade:** o painel leva só status, IDs (FR-xxx, Txxx), caminhos e números — nunca conteúdo da spec, regras de negócio, dados, segredos ou código. **Com --autonomo:** não pergunte; siga sem painel.

## Passo 1 — Isolamento (depois da checagem de trilha, antes de escrever qualquer arquivo)

Proteja a pasta principal: a demanda roda num branch próprio. Nada é escrito antes deste passo.

1. **Nome do branch.** Use a convenção de branch da constitution, se houver. Senão, use `bug/<slug>`, com `<slug>` curto em kebab-case a partir da demanda. Mostre o nome.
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

## Fluxo obrigatório

1. **Reproduza antes de corrigir.** Invoque `superpowers:test-driven-development` e escreva um teste automatizado que falhe demonstrando o problema (RED). Se não conseguir reproduzir, pare e pergunte — nunca corrija "no escuro". **Com --autonomo:** encerre, registrando o que tentou para reproduzir; nunca corrija sem o teste que falha.
2. **Causa raiz.** Invoque `superpowers:systematic-debugging`. Investigue e apresente a causa raiz por escrito antes de qualquer mudança. Proibido chutar correção ou tratar sintoma.
3. **Corrija** com a mudança mínima (GREEN) e refatore se necessário, ainda sob `superpowers:test-driven-development`.
4. **Suíte completa** — invoque `superpowers:verification-before-completion`, rode todos os testes e colete a saída real (N/N). Repita a verificação antes do PR.
5. **Escopo é contrato:** nenhuma mudança fora do escopo do bug. Melhorias descobertas viram sugestão no resumo, não código.
6. **PR pequeno** com a mini-spec de `templates/mini-spec.md` no corpo (o quê, por quê, critérios de aceite, fora de escopo, causa raiz) e as evidências. Aprovação e merge são humanos (não use `superpowers:finishing-a-development-branch`); CI é a autoridade final.
   1. Grave a descrição em `<git-dir>/agentic/pr-<branch>.md`, onde `<git-dir>` é a saída de `git rev-parse --git-dir` (num worktree, o `.git` é um arquivo; essa pasta existe) e o `/` do nome do branch vira `-`. Crie a pasta `agentic`. A descrição fica dentro da pasta do git: nunca é comitada e não se perde quando a sessão acaba.
   2. Rode exatamente:

      bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh

   3. Siga **Abrir o PR**, abaixo.

## Abrir o PR

Use o modelo de PR da linha `TEMPLATE PR:` do `remoto.sh`. Se ela terminar em `(ausente)`, use `.github/PULL_REQUEST_TEMPLATE.md`. Depois, conforme a saída:
- **`CLI OK: gh` ou `CLI OK: az`** → peça OK para fazer o push do branch da demanda (`git push -u origin <branch>`; nunca a `main`) e abrir o PR com a descrição do arquivo. **Com --autonomo:** a opção já autoriza o push do branch da demanda e o PR rascunho: não peça OK e use os comandos de rascunho abaixo:
  - GitHub: `gh pr create --base <principal> --head <branch> --title "<título>" --body-file <arquivo>`;
  - Azure: `PYTHONUTF8=1 az repos pr create <AZ ARGS> --source-branch <branch> --target-branch <principal> --title "<título>" --description "@<arquivo>"`, trocando `<AZ ARGS>` pelo que vem depois de `AZ ARGS:` na saída do `remoto.sh`, como está. A descrição do PR no Azure DevOps tem limite de 4000 caracteres: se o arquivo passar disso, abra o PR com a mini-spec e os números das evidências e deixe o restante para um comentário no PR.
    O `PYTHONUTF8=1` é obrigatório (no PowerShell, rode `$env:PYTHONUTF8=1` antes do comando): sem ele, o `az` no Windows lê o arquivo em cp1252 e grava a descrição sem os acentos. Depois de criar, confira o que foi gravado com `PYTHONUTF8=1 az repos pr show --organization <org> --id <número> --query "[length(description), contains(description, '<palavra acentuada do arquivo>')]" -o tsv` (o `--organization` é o da linha `AZ ARGS:`; esse comando não aceita `--project` nem `--repository`). Escolha uma palavra com acento que esteja na descrição (por exemplo, "não" ou "versão"). O tamanho mostra se a descrição foi cortada, e o `true` mostra que os acentos estão lá. Não confira lendo o texto da descrição (`--query description`, `-o json` ou a saída redirecionada para um arquivo): no Windows o `az` escreve a saída em cp1252, e os acentos parecem perdidos mesmo quando o que está gravado está certo. Se o `contains` der `false`, os acentos sumiram, corrija com `PYTHONUTF8=1 az repos pr update --organization <org> --id <número> --description "@<arquivo>"`. Nunca contorne pela API REST com token do `az account get-access-token`.
  - **Com --autonomo:** os mesmos comandos, como rascunho: `gh pr create --draft --base <principal> --head <branch> --title "[autônomo] <título>" --body-file <arquivo>` ou `PYTHONUTF8=1 az repos pr create <AZ ARGS> --draft true --source-branch <branch> --target-branch <principal> --title "[autônomo] <título>" --description "@<arquivo>"`, com a mesma conferência dos acentos.
  
  Mostre o link do PR criado.
- **`PENDENTE:` na CLI** → mostre a pendência com o comando dela. O login é da pessoa: você nunca faz login nem cria token. Com OK, faça o push do branch e entregue o link de criação do PR e o caminho do arquivo da descrição. **Com --autonomo:** faça o push sem pedir OK e termine com o link e o caminho:
  - GitHub: `https://github.com/<dono>/<repo>/compare/<principal>...<branch>?expand=1`;
  - Azure: `https://dev.azure.com/<org>/<projeto>/_git/<repo>/pullrequestcreate?sourceRef=<branch>&targetRef=<principal>`.
- **`REMOTO: outro`** → faça o push com OK e entregue o caminho do arquivo da descrição: o PR é aberto à mão. **`REMOTO: nenhum`** → avise que sem remoto não há PR; o branch fica local. **Com --autonomo:** com `REMOTO: outro`, faça o push do branch da demanda sem pedir OK e registre o caminho da descrição no relatório; com `REMOTO: nenhum`, registre que o branch ficou local.

O merge é sempre humano.

## Sinal de reclassificação

Se durante a investigação a causa raiz revelar requisito errado/ausente, ou o trabalho passar de ~1 dia: pare, explique e recomende reclassificar via `/agentic:feature` (a spec precisa mudar — Trilha 2). **Com --autonomo:** encerre e recomende `/agentic:feature --autonomo`, com o motivo; não reclassifique sozinho. No modo multi-repo (`.agentic/multirepo.json` com `papel: codigo`), mudança de requisito ou de contrato vira feature **no repositório de specs**, nunca edição da cópia travada em `specs/`.
