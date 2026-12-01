# Isolamento por demanda (branch sempre, worktree opcional) — design

> Status: **aprovado pelo humano em 2026-12-01.** Plano (`docs/process/2026-12-01-isolamento-por-demanda-plan.md`). 7ª melhoria do roadmap.

## Por quê

Proteger a pasta principal do projeto enquanto o agente trabalha. Hoje as trilhas só proíbem comitar na `main`. Elas não dizem em que branch trabalhar, então o agente mexe na pasta e no branch que estiverem abertos. No Spec Kit 1.0.1, o `/speckit.specify` não cria branch: isso depende de uma extensão de git opcional, que não vem instalada. Quem garante o isolamento passa a ser o processo.

## Decisões humanas (2026-12-01)

1. O objetivo é proteger a pasta principal. Trabalhar em várias demandas ao mesmo tempo não é objetivo.
2. Um **branch por demanda, sempre**. O **worktree é opcional**, só quando a pessoa pede.
3. Abordagem A: um passo de isolamento nas trilhas, com um script do plugin. Rejeitadas:
   - B, um hook que bloqueia a `main`: valeria para qualquer sessão, em qualquer projeto com o plugin instalado;
   - C, só instrução escrita: o comportamento não seria determinístico nem testável.
4. A limpeza de branches e worktrees mergeados é oferecida, mas **sempre com confirmação**, porque é uma ação destrutiva.

## Design

### Script `plugins/agentic/scripts/isolamento.sh`

Pré-autorizado no `allowed-tools`, como o `preflight.sh`. Roda na raiz do projeto.

**`isolamento.sh <branch>`** prepara o trabalho da demanda:

| Situação | Saída | Exit |
|---|---|---|
| Não é repositório git | `Pendente: não é um repositório git` | 1 |
| Alterações não comitadas (`git status --porcelain`) | `Pendente: alterações não comitadas: <até 10 arquivos>`. A skill para e a pessoa decide: comitar, guardar (stash) ou descartar. O script nunca faz isso sozinho. | 2 |
| Já num branch que não é o principal | `JÁ ISOLADO: <branch atual>`. A demanda continua no branch atual. | 0 |
| Num worktree (o `git-dir` é diferente do `git-common-dir`, e não é submódulo) | `JÁ ISOLADO: worktree <caminho> (<branch>)` | 0 |
| No branch principal (`main`, `master` ou o `HEAD` do `origin`) | cria e troca para `<branch>` e imprime `BRANCH CRIADO: <branch>` | 0 |
| `<branch>` inválido (`git check-ref-format --branch`) ou já existente | `ERRO: ...` | 3 |

**`isolamento.sh --limpeza`** só lista o que pode ser apagado e **nunca apaga nada**:
- `MERGEADO: <branch>` para branch local já contido no principal (`git branch --merged`), sem contar o principal nem o atual;
- `REMOTO REMOVIDO: <branch>` para branch cujo remoto sumiu (`[gone]`, o caso típico de squash merge no GitHub). Aqui é provável que já tenha sido mergeado, mas não é certo;
- `WORKTREE: <caminho> (<branch>)` para worktree cujo branch aparece numa das listas acima;
- `NADA A LIMPAR` quando não há nada.

### Nas trilhas: novo "Passo 1 — Isolamento"

Fica depois do Passo 0 (checagem de pronto) e **antes da primeira escrita de arquivo**:
- `/agentic:feature`: depois do gate de triagem;
- `/agentic:bug`: depois da checagem de trilha;
- `/agentic:modulo`: antes da Etapa 1.

O passo segue esta ordem:
1. **Nome do branch.** Usa a convenção de branch da constitution do projeto, se houver. Senão, usa `feature/<slug>`, `bug/<slug>` ou `modulo/<slug>`, com `<slug>` curto em kebab-case a partir da demanda. O agente mostra o nome.
2. **Pergunta: "Quer um worktree para esta demanda?"** O padrão é não.
   - **Não:** roda `isolamento.sh <branch>`.
   - **Sim:** cria o worktree com a ferramenta própria de worktree do Claude Code, se houver, conforme `superpowers:using-git-worktrees`. Senão, usa `git worktree add .worktrees/<slug> -b <branch>`, depois de garantir `.worktrees/` no `.gitignore`. Depois roda `isolamento.sh <branch>` dentro do worktree, para confirmar.
     - Avisa que dependências (`npm install`, `dotnet restore`) e arquivos locais fora do git (`.env`, `appsettings.Development.json`, certificados) ficam por conta da pessoa.
     - **Nunca copia segredos sozinho.**
     - Alterações não comitadas na pasta principal não impedem o worktree, porque ele parte do último commit. O agente só avisa que elas não vão junto.
3. **Resultado do script:**
   - exit 2 → para e mostra as linhas `Pendente:`;
   - exit 3 → propõe outro nome;
   - `JÁ ISOLADO` → segue no branch atual e diz qual é.

### Limpeza (oferecida, nunca automática)

- **`/agentic:config`, Passo 6:** roda `isolamento.sh --limpeza` e, se houver itens, mostra a lista e pergunta quais apagar.
  - Só apaga com confirmação explícita, item a item ou "todos da lista".
  - Comandos: `git worktree remove <caminho>`, depois `git branch -d <branch>`. O `-D` (forçar) só com uma segunda confirmação, para os itens `REMOTO REMOVIDO`.
- **Início das trilhas:** se o Passo 1 encontrar `JÁ ISOLADO` num branch que aparece como `MERGEADO`, o agente avisa que esse branch já foi mergeado e propõe começar a demanda nova a partir do principal atualizado. A troca só acontece com o OK da pessoa.

### `/agentic:config`

O branch de adoção (`adota-agentic`) passa a ser criado pelo mesmo `isolamento.sh adota-agentic`, com a mesma regra de alterações pendentes.

### Documentação

- **Manual:**
  - §2.1 ganha a linha `superpowers:using-git-worktrees` (opcional, Passo 1);
  - §11 ganha a regra "uma demanda = um branch".
- **README:** uma linha em "Uso diário".
- **`CLAUDE.md` do payload:** a regra de não comitar na `main` cita o Passo 1.
- **Roadmap:** a 7ª melhoria vai para o histórico.

### Validação (`validate-kit.sh`)

Smoke num repositório temporário, com um teste para cada linha da tabela do script, mais:
- `--limpeza` lista um branch mergeado e não apaga nada (o branch continua existindo);
- as três trilhas e o `/agentic:config` têm `allowed-tools` para `isolamento.sh`, e o texto do Passo 1 cita a pergunta do worktree;
- o script não contém `branch -D`, `branch -d`, `worktree remove` nem `stash`.

**Plugin:** `1.2.0` → `1.3.0`.

## Fora do escopo

- Várias demandas em paralelo como padrão.
- Instalação automática de dependências no worktree.
- Cópia de arquivos locais ou segredos.
- Hook de bloqueio da `main`.

## Calls do agente (corrija se discordar)

- **Prefixos `feature/`, `bug/` e `modulo/`** quando a constitution não define convenção.
- **"Já num branch que não é o principal" é sempre o mesmo trabalho** (`JÁ ISOLADO`): o script não tenta adivinhar se o branch é de outra demanda. Se a pessoa estiver num branch antigo, o aviso de "já mergeado" cobre o caso mais comum.
- **Alterações não comitadas param o comando.** Assim, o trabalho em andamento nunca vai para a demanda errada.
- **O worktree fica em `.worktrees/`** (padrão do Superpowers) quando não há ferramenta própria do Claude Code.

## Ajustes da revisão independente (na implementação, PR #9)

- **Branches protegidos** (nunca recebem trabalho de demanda direto): `main`, `master`, `develop`, o `HEAD` do `origin` e o `init.defaultBranch`. Antes, só o branch principal "detectado" era protegido, então trabalhar direto num `develop` sem `origin` passava como `JÁ ISOLADO`.
- **Branch "mergeado":** já não tem commits fora do branch principal **e** não está na ponta dele. Assim, um branch recém-criado, ainda sem commits próprios, não aparece na limpeza.
- **`JÁ ISOLADO` avisa** com `(já mergeado)` ou `(remoto removido)`, e a skill não segue num branch de demanda já entregue. Antes, o aviso dependia do `--limpeza`, que nunca lista o branch atual.
- **A limpeza sinaliza worktree com arquivos fora do git** (`.env`, certificados). Remover um worktree desses pede uma confirmação específica, porque o `git worktree remove` apaga esses arquivos sem avisar.
- **O worktree parte do branch principal.** O `.worktrees/` vai para o `.git/info/exclude`, não para o `.gitignore`, para nada versionado ser alterado antes do isolamento.
- **Compatibilidade:** `git symbolic-ref` e `git for-each-ref` no lugar de `branch --show-current`/`--format` (git >= 2.7).
