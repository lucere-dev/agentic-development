---
description: Configura o projeto aberto para o processo de Agentic Development (requisitos, arquivos, Spec Kit, constitution, brownfield) e mostra o que ainda falta. Pode rodar quantas vezes quiser; também migra projetos adotados antes do plugin. Invocação manual.
argument-hint: "(sem argumentos — roda na raiz do projeto)"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh:*)
---

# /config — configurar o projeto para o processo

Você vai deixar o repositório aberto (a pasta atual) pronto para `/agentic:feature`, `/agentic:bug` e `/agentic:modulo`. Regra central: **você automatiza o mecânico; as decisões continuam humanas.** Cada comando fora dos dois scripts do plugin roda só com a permissão da pessoa. Silêncio nunca é aprovação.

Esta skill é idempotente: numa segunda execução, pule o que já está feito e mostre só o que falta.

## Antes de começar

- Confirme que a pasta atual é a raiz do repositório do projeto: `git rev-parse --show-toplevel` igual à pasta atual (em worktree ou submódulo, o `.git` é um arquivo, não uma pasta). Se não for, pare e peça para abrir o `claude` na raiz do projeto.
- Os scripts do plugin (`adopt.sh`, `preflight.sh` e `isolamento.sh`) são pré-autorizados, mas a configuração de permissões da máquina pode pedir aprovação. Se a pessoa não aprovar, pare: sem os scripts não há como configurar o projeto.
- Proponha trabalhar no branch `adota-agentic` e, com o OK, rode exatamente:

  bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh adota-agentic

  - `BRANCH CRIADO:` → siga;
  - `JÁ ISOLADO: adota-agentic` → siga;
  - `JÁ ISOLADO:` em outro branch → diga qual é e pergunte se a adoção deve mesmo ir para ele. Se a linha terminar em `(já mergeado)` ou `(remoto removido)`, proponha voltar ao principal antes;
  - `Pendente:` → pare e espere a pessoa decidir o que fazer com as alterações não comitadas;
  - `ERRO:` → mostre o motivo; num repositório sem commits, peça o primeiro commit antes.

  Nunca comite na `main`.

## Passo 1 — Requisitos da máquina

Confira, pedindo permissão para rodar:
- `git --version`;
- `uv --version`;
- `specify --version`, que deve ser 1.4.5, a versão homologada. Não use o subcomando de checagem do próprio specify: ele sugere atualizar para fora da versão homologada.

Para o Superpowers, não rode nada: veja se a skill `superpowers:brainstorming` está na sua lista de skills disponíveis nesta sessão.

Para cada item faltando, mostre o comando de instalação e só rode com permissão:

| Falta | Comando |
|---|---|
| uv | `curl -LsSf https://astral.sh/uv/install.sh \| sh` (Windows: `irm https://astral.sh/uv/install.ps1 \| iex`) |
| Spec Kit | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@v1.4.5` (versão homologada do kit). Se `specify --version` mostrar outra versão, avise: os comandos `/speckit-*` e a pasta da feature foram conferidos na v1.4.5 |
| Superpowers | na sessão: `/plugin install superpowers@claude-plugins-official` e reiniciar o `claude` |

Sem `git`, `uv` ou `specify`, pare aqui e mostre a lista: os passos seguintes dependem deles.

**Remoto e CLI do PR.** Rode exatamente:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh

O script só lê. Ele diz onde o repositório está e confere a CLI que abre o PR:
- `REMOTO: github` → precisa do `gh` com login;
- `REMOTO: azure` → precisa do `az`, da extensão `azure-devops` e de acesso ao repositório;
- `REMOTO: outro` → PR e CI à mão;
- `REMOTO: nenhum` → avise que, sem remoto, não há PR nem CI.

Mostre cada linha `PENDENTE:` com o comando que ela traz. **Login e token são da pessoa: você nunca roda `gh auth login`, `az login`, `az devops login` nem cria token.** Isso não bloqueia a configuração (sem CLI, o PR é aberto pelo navegador). As pendências entram na tabela do Passo 6. As linhas `TEMPLATE PR:` e `CI:` são tratadas no Passo 2.

## Passo 2 — Arquivos do processo

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh .

O script nunca sobrescreve. Arquivos iguais aos do kit são ignorados, então rodar de novo não gera nada. Quando um arquivo existe e é diferente, o script deixa a versão do kit ao lado, como `<arquivo>.kit`, e separa as colisões em dois grupos:

- **SUBSTITUIR** (arquivos do kit: `docs/agentic-manual.md`, `scripts/`, a feature-exemplo e `templates/acompanhamento-visual.html`). Não se fundem: a versão do projeto é uma cópia antiga do kit. Para cada um:
  1. mostre o diff (`git diff --no-index <arquivo> <arquivo>.kit`);
  2. **liste as linhas que só existem na versão do projeto** (as que o diff remove) e dê um destino para cada uma. Substituir apaga essas linhas.
     - **Regra do projeto** (por exemplo, uma regra escrita dentro do manual): proponha levá-la para a constitution ou para o `CLAUDE.md`, que são do projeto, antes de substituir.
     - **Correção de um defeito do kit** (por exemplo, um script consertado no projeto): ela vira PR para o kit. Recomende não substituir até o kit ter a correção.
     - **Sobra de uma versão antiga do kit:** pode sair.
  3. peça OK explícito para substituir: é uma sobrescrita;
  4. com o OK, `mv <arquivo>.kit <arquivo>`.
- **FUNDIR** (arquivos do projeto: `CLAUDE.md`, `.claude/settings.json`, templates de documento (`templates/mini-spec.md`, `spec-template.md`, `example-mapping.md`, `clarification.md`), templates de PR e issue, workflow de CI, ADRs e docs de produto). Faça o merge de cada par seguindo **todas** as regras que o script imprimiu, entre "copie daqui" e "até aqui". Em resumo:
  - preserve todo o conteúdo do projeto;
  - acrescente o que falta;
  - em JSON, una as chaves;
  - no CI, só acrescente o job `validate-structure`;
  - conflito vira `<!-- CONFLITO: decidir -->`, que é uma decisão humana;
  - apague o `.kit` ao concluir;
  - não toque em nenhum outro arquivo.
  
  Exceção no `CLAUDE.md`: a seção **"Comandos orquestradores"** é do kit. Troque a do projeto pela do `CLAUDE.md.kit` em vez de juntar as duas.

Ao final, mostre o `git diff` e a lista de conflitos marcados.

**Marcador da adoção (`.agentic/adocao.json`).** Se o script imprimiu `execution-plan.md exigido a partir da spec NNN`, mostre o número e pergunte se alguma spec está **em andamento** (com `tasks.md`, sem `execution-plan.md`, ainda sem PR). Se houver, proponha baixar o número para o dela, para que ela também seja cobrada, e só edite o arquivo com o OK. No modo multi-repo, papel código, o `sync-spec.sh --legado --mover` (Passo 4.1) volta o marcador para `001`.

**Remoto Azure DevOps** (só se o Passo 1 deu `REMOTO: azure`). O kit traz o modelo de PR e o CI no formato do GitHub, que o Azure DevOps não lê. Cada item só com o OK da pessoa:
1. **Modelo de PR:** se a linha `TEMPLATE PR:` terminar em `(ausente)`, copie `.github/PULL_REQUEST_TEMPLATE.md` para `.azuredevops/pull_request_template.md`. O Azure Repos procura o modelo em `.azuredevops/`, `.vsts/`, `docs/` ou na raiz, nunca em `.github/`. O arquivo do `.github/` fica: não atrapalha.
2. **CI:** se vier `PENDENTE: CI`, use o modelo do plugin `${CLAUDE_PLUGIN_ROOT}/templates/ci/azure-pipelines-validate-structure.yml` (leia o arquivo):
   - sem `azure-pipelines.yml` na raiz: crie o arquivo com o conteúdo do modelo;
   - com o arquivo: acrescente só o job `validate_structure`, sem alterar os jobs existentes (mesma regra do merge do CI). Se a estrutura do arquivo (stages, templates) não deixar claro onde entra, mostre a proposta e espere a decisão.
3. **Avise o que é humano:** no Azure Repos, o gatilho `pr:` do YAML não vale. Para o check rodar no PR, uma pessoa cria o pipeline no Azure DevOps e o põe como **Build validation** na política da `main`. É configuração do repositório: você não faz.

Rode o `remoto.sh` de novo no fim e mostre as linhas `TEMPLATE PR:` e `CI:`.

## Passo 3 — Migração (projeto adotado antes do plugin)

Faça este passo só se existir `.claude/skills/feature`, `.claude/skills/bug` ou `.claude/skills/modulo`. O `scripts/validate-structure.sh` antigo exigia `.claude/skills` e quebraria o CI. Se no Passo 2 ele não foi substituído, confira antes de apagar se ele ainda exige essas pastas. Se exigir, apagar quebra o CI: mostre isso e espere a decisão.

Proponha apagar `.claude/skills/feature/`, `.claude/skills/bug/` e `.claude/skills/modulo/`: as cópias antigas conflitam com os comandos do plugin. Não toque nas outras pastas de `.claude/skills/`: as do Spec Kit (`speckit-*`) ficam. É uma ação destrutiva: liste o que será apagado e só apague com confirmação explícita.

## Passo 4 — Spec Kit

Sem `.specify/`, peça permissão e rode exatamente:

specify init --here --force --non-interactive --integration claude

- `--force` porque a pasta já tem os arquivos do processo; sem ele, o Spec Kit pergunta e trava sem terminal.
- `--non-interactive` porque não há menu para escolher.
- O `specify init` preserva o `CLAUDE.md` e as chaves do `.claude/settings.json`. Mesmo assim, confira com `git diff` e mostre à pessoa.

## Passo 4.1 — Modo multi-repo

Pergunte: **"Este projeto tem um repositório por frente (ex.: back, front, mobile)?"**
- **Não:** não grave nada (repositório único).
- **Sim:** pergunte o papel **deste** repositório.
  - **De specs:** grave `.agentic/multirepo.json` com `{ "papel": "specs" }`. No Passo 5:
    - **sem preset de stack**: a constitution é de produto (seed com as seções de IA, processo e API/contratos; você propõe o recorte, a pessoa aprova);
    - o overview descreve as frentes e os repositórios.
    
    Lembre que é configuração humana: CODEOWNERS com os times consumidores na pasta do contrato (ex.: `specs/*/contracts/ @time-front @time-mobile`) e proteção da `main`.
  - **De código:** pergunte a frente (`back`, `front`, `mobile`...) e a URL git do repositório de specs. Grave `.agentic/multirepo.json` com `{ "papel": "codigo", "frente": "<frente>", "specs_repo": "<url>", "specs_ref": "main" }`. Depois, rode exatamente:

    bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --testar

    `ACESSO OK` → siga. `ERRO:` → oriente a pedir acesso de leitura ao repositório de specs. Nunca peça nem grave token ou senha.

    **Specs antigas** (escritas aqui antes do modo multi-repo). Rode exatamente:

    bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --legado

    Com `NADA LEGADO`, siga. Com linhas `LEGADO:`, elas precisam sair de `specs/`: o CI barra spec sem origem, e os números conflitariam com os do repositório de specs. Antes de mover:
    1. mostre a lista;
    2. pergunte se alguma está em andamento, e se há **branches abertos** (ou PRs) que criam ou mexem em `specs/`. Se houver, **não comite o `.agentic/multirepo.json`** (ou remova-o) até esses merges: com ele, o CI barra essas specs. Depois dos merges, rode `--legado` de novo;
    3. avise que links antigos para essas pastas deixam de apontar.
    
    Só com o OK explícito, rode exatamente:

    bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --legado --mover

    O script move com `git mv` para `specs/legado/NNN-nome/` e não comita. Com `ERRO:` (alteração pendente, pasta vazia ou só com arquivos ignorados), nada foi movido: mostre o motivo e espere a pessoa. Se o `.specify/feature.json` apontava para uma spec movida, ele passa a apontar para o novo caminho.

## Passo 5 — Constitution e projeto existente

**Stack (antes da constitution).** O padrão da casa é .NET + Angular, e o plugin traz um preset para cada um:

| Preset | Constitution | Overview |
|---|---|---|
| .NET | `${CLAUDE_PLUGIN_ROOT}/templates/stacks/dotnet/constitution.md` | `${CLAUDE_PLUGIN_ROOT}/templates/stacks/dotnet/overview.md` |
| Angular | `${CLAUDE_PLUGIN_ROOT}/templates/stacks/angular/constitution.md` | `${CLAUDE_PLUGIN_ROOT}/templates/stacks/angular/overview.md` |

1. Detecte a stack com `find . -maxdepth 4`, sem entrar em `node_modules`, `bin`, `obj` e `.git`:
   - `*.sln`, `*.slnx` ou `*.csproj` em qualquer pasta até esse nível → .NET;
   - `angular.json` → Angular. Ele pode estar numa subpasta, ex.: `src/frontend/angular.json`. Anote essa pasta: é a "pasta do `angular.json`" do preset.
   - workspace Nx (`nx.json`, sem `angular.json`) → pergunte se é Angular.
2. Use só os presets da stack encontrada: repositório só de API → .NET; só de front → Angular; os dois → ambos.
3. Sem código (projeto novo), pergunte qual a stack, sugerindo .NET + Angular.
4. Mostre a stack detectada e peça confirmação. Fora de .NET/Angular, siga sem preset.

**Constitution.** Se `.specify/memory/constitution.md` não existe ou tem `[AJUSTAR`/`[PENDENTE`:
- Siga o manual, §3.1 ("Criar a constitution num projeto existente"), com uma diferença: a seed é `${CLAUDE_PLUGIN_ROOT}/templates/constitution-seed.md`. Leia esse arquivo e use-o no lugar do caminho citado no prompt do manual.
- **Só a seed é a base obrigatória** do prompt do manual ("entram como estão"). O preset **nunca** é colado na seed: ele vai como lista separada, depois do prompt, com a instrução do caso abaixo (novo ou existente).
- **Como as peças se encaixam:**
  - as regras de dependência do preset .NET (estrutura e dependências) preenchem a regra 5 da seed, em vez de entrarem duplicadas;
  - as linhas de "Identidade" do preset (versões, ORM e banco, pasta do Angular, estilo de componente) vão para a seção de identidade do projeto, não como regras numeradas;
  - as demais regras do preset entram numeradas em sequência depois das da seed.
- **Projeto novo com preset:** as regras do preset entram como estão (não há código para conferir). Ficam para definir com a pessoa, pergunta a pergunta, só os `[AJUSTAR]` que sobraram: os da identidade (versões, ORM e banco, estilo de componente, pasta do Angular) e os itens por projeto da seed (segredos, API, branch/commit, observabilidade).
- **Projeto novo sem preset:** defina os `[AJUSTAR]` com a pessoa, pergunta a pergunta.
- **Projeto existente com preset:** o preset é **lista de verificação, não imposição** (manual §3.1, "descreva, não melhore"). Para cada regra do preset, verifique no código:
  - o código segue → a regra entra, com a evidência (arquivo ou pasta);
  - o código diverge → a regra **não** entra: vai para "PROPOSTAS (não aplicadas)", com a divergência encontrada;
  - não dá para verificar → `[PENDENTE: <pergunta>]`.
  
  Nenhuma regra do preset entra sem evidência no código. Os `[AJUSTAR]` do preset (identidade) são preenchidos a partir do código, como os da seed.
- **Gate humano:** apresente a constitution com as evidências, os `[PENDENTE]` e as PROPOSTAS, e espere a revisão. Não siga sem aprovação.

**Overview (projeto novo com preset).** Se `docs/architecture/overview.md` ainda é o esqueleto genérico, substitua-o pelo overview do preset. Com os dois presets, junte num arquivo só, nesta ordem:
- título único, sem os comentários dos presets;
- estilo arquitetural;
- seções do backend e dados;
- seções do frontend;
- integração com a API e integrações externas;
- fluxos críticos uma vez só, no fim.

Os `[AJUSTAR]` são preenchidos com a pessoa.

**Projeto existente** (há código além do que o kit copiou). Siga o manual §3.2, nesta ordem e com revisão humana em cada etapa:
1. Overview (`docs/architecture/overview.md`), enquanto ele tiver `[AJUSTAR`. Com preset, use as seções do overview do preset como roteiro, mas descreva o que o código faz hoje. Escreva o estilo e os projetos reais. O preset não afirma nada: o que não tiver evidência fica fora.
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
| CLI do PR (`gh` ou `az` com login, conforme o `remoto.sh`) | feito / falta | humano (login) |
| CI no remoto (`validate-structure` no workflow ou no `azure-pipelines.yml`; no Azure, Build validation na `main`) | feito / falta | agente (arquivo) / humano (política) |
| `.agentic/adocao.json` (gravado pelo `adopt.sh`: o `execution-plan.md` é exigido a partir dessa spec) | comitado / falta | agente |

Quando o `preflight.sh` passar, os comandos `/agentic:*` estão liberados. Lembre os próximos passos humanos:
- revisar o `git diff`;
- comitar na branch de adoção;
- abrir o PR da adoção, revisado por outra pessoa;
- calibrar com 2–3 demandas pequenas (manual §3.2).

Merge é sempre humano.

**Limpeza (oferecida, nunca automática).** Rode exatamente:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh --limpeza

Se vier `NADA A LIMPAR`, não diga nada. Senão:
1. Mostre a lista e pergunte quais apagar: item a item, ou "todos da lista".
2. Só apague com confirmação explícita, nesta ordem: `git worktree remove <caminho>` (itens `WORKTREE:`) e depois `git branch -d <branch>`. Um `WORKTREE:` que diz "arquivos fora do git" tem arquivos locais (`.env`, certificados) que o `remove` apaga sem avisar. Mostre-os com `git -C <caminho> status --porcelain --ignored` e só remova esse worktree com uma confirmação específica para ele.
3. Itens `REMOTO REMOVIDO:` podem não estar contidos no principal (squash merge), e o `-d` recusa. Forçar com `git branch -D <branch>` exige uma **segunda confirmação**, dizendo que commits que não estiverem no principal se perdem.
4. Nunca apague o branch principal nem o branch atual.
