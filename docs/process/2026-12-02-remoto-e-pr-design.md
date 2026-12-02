# Remoto, CLI do PR e CI fora do GitHub — design

> Status: **aprovado pelo humano em 2026-12-02**. Plano: `docs/process/2026-12-02-remoto-e-pr-plan.md`.

## Por quê

No piloto, no Financ, em 2026-12-02, o `/agentic:config` correu bem até o fim, mas:

1. **PR.** O commit e o push foram feitos, mas o PR não abriu: o remoto é Azure DevOps e o `az` não estava logado. A descrição pronta ficou só num arquivo temporário da sessão.
2. **CI (K1).** O kit só traz o workflow do GitHub Actions. O repositório no Azure DevOps ficou sem checagem nenhuma no PR. O aviso só apareceu no fim, por iniciativa do agente.

Os outros repositórios do piloto (Project, Project.Web.Client e MLPro-ConectorMPP) também estão no Azure DevOps.

Hoje nenhuma skill diz com que ferramenta abrir o PR. O `/agentic:feature` (Etapa 7) e o `/agentic:bug` (passo 6) mandam "preparar o PR", e cada sessão improvisa.

## Decisões humanas (2026-12-02)

1. **CLI ausente ou sem login não bloqueia as linhas.** Vira pendência visível no `/agentic:config`, e o PR pode ser aberto pelo navegador. O `preflight.sh` não muda.
2. **O K1 (CI no Azure) entra nesta melhoria**, porque usa a mesma detecção do remoto.
3. **"Vale também para o git" = GitHub:** o `gh` instalado e logado.

## Como fica

### `remoto.sh` (script novo do plugin)

`bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh` roda na raiz do projeto e só lê. Ele lê `git remote get-url origin` e imprime uma linha por resultado:

| Linha | Quando |
|---|---|
| `REMOTO: github <host>/<dono>/<repo>` | `github.com`, por HTTPS ou SSH |
| `REMOTO: azure <org>/<projeto>/<repo>` | `dev.azure.com/<org>/<projeto>/_git/<repo>`, `<org>@dev.azure.com/...`, `<org>.visualstudio.com/<projeto>/_git/<repo>` e SSH `ssh.dev.azure.com:v3/<org>/<projeto>/<repo>`. Sem o segmento do projeto (`dev.azure.com/<org>/_git/<repo>`, como no Financ), o projeto é o nome do repositório. |
| `REMOTO: outro <host>` | GitLab, Bitbucket, GitHub Enterprise e outros: o PR é aberto à mão |
| `REMOTO: nenhum` | sem `origin` |
| `AZ ARGS: --organization ... --project "..." --repository "..."` | Azure: os argumentos do `az`, com `%20` decodificado (revisão do PR #14) |
| `CLI OK: gh` / `CLI OK: az` | instalado, com a extensão (no az) e com acesso |
| `PENDENTE: ... → <comando>` | um por problema, com o comando que resolve |
| `TEMPLATE PR: <caminho>` | onde o PR busca o modelo: `.github/PULL_REQUEST_TEMPLATE.md` (GitHub) ou `.azuredevops/pull_request_template.md` (Azure) |
| `CI: ok <arquivo>` / `PENDENTE: CI ...` | se o `validate-structure` está no CI do remoto |

Credenciais embutidas na URL (`usuario:token@`) nunca aparecem na saída. A saída termina com `REMOTO OK` (exit 0) ou com a contagem de pendências (exit 1). O exit 1 não bloqueia nada: é só para a skill saber que há o que mostrar.

**Checagens:**
- **GitHub:**
  - `gh` no PATH, senão `PENDENTE: gh não instalado → https://cli.github.com`;
  - `gh auth status --hostname github.com`, senão `PENDENTE: gh sem login → gh auth login`.
- **Azure:**
  - `az` no PATH, senão `PENDENTE: az não instalado → https://aka.ms/installazurecli`;
  - `az extension show --name azure-devops`, senão `→ az extension add --name azure-devops`;
  - acesso: `az repos show --repository <repo> --project <projeto> --organization https://dev.azure.com/<org> -o none`, senão `PENDENTE: az sem acesso a <org>/<projeto>/<repo> → az login (ou az devops login com um PAT)`.

  A checagem de acesso é uma leitura na rede. É a única que cobre os três jeitos de login do Azure DevOps: `az login`, `az devops login` e a variável `AZURE_DEVOPS_EXT_PAT`.
- **CI:**
  - GitHub: `.github/workflows/validate-structure.yml` existe;
  - Azure: algum `azure-pipelines*.yml` na raiz cita `validate-structure.sh`.

O agente **nunca faz login nem cria token**: credencial é humana. Ele mostra o comando, e a pessoa roda.

### `/agentic:config`

- **Passo 1 (requisitos):** roda `remoto.sh` e mostra as pendências com os comandos. Com `REMOTO: nenhum`, avisa que sem remoto não há PR nem CI.
- **Passo 2 (arquivos), só se `REMOTO: azure` e com o OK da pessoa:**
  - copia `.github/PULL_REQUEST_TEMPLATE.md` para `.azuredevops/pull_request_template.md`. O Azure Repos lê o modelo em `.azuredevops/`, `.vsts/`, `docs/` ou na raiz, nunca em `.github/`.
  - **CI:**
    - sem `azure-pipelines.yml`: cria a partir do modelo novo `templates/ci/azure-pipelines-validate-structure.yml` do plugin;
    - com o arquivo: acrescenta só o job `validate-structure`, sem tocar nos jobs existentes (mesma regra 4 do merge).
  - **Avisa o que é humano:** no Azure Repos, o gatilho `pr:` do YAML não vale. Para o check rodar no PR, alguém cria o pipeline no Azure DevOps e o põe como *build validation* na política da `main`. Isso é configuração do repositório, que é humana.
- **Passo 6 (fechamento):** a tabela de pendências ganha as linhas "CLI do PR" e "CI no remoto".

### `/agentic:feature` (Etapa 7) e `/agentic:bug` (passo 6)

1. Grava a descrição do PR num arquivo que sobrevive à sessão:
   - Trilhas 2 e 3: `specs/NNN-nome/pr.md`, versionado com a feature;
   - Trilha 1: `<git-dir>/agentic/pr-<branch>.md` (`git rev-parse --git-dir`, que vale também em worktree), nunca comitado.
2. Roda `remoto.sh` de novo, porque o login pode ter expirado.
3. Com `CLI OK` e o OK da pessoa: faz o push do branch (nunca da `main`) e abre o PR:
   - `gh pr create --base <principal> --body-file <arquivo>`;
   - `az repos pr create --organization ... --project ... --repository ... --source-branch <branch> --target-branch <principal> --description` com o conteúdo do arquivo.
4. Sem CLI: mostra o link de criação do PR e o caminho do arquivo da descrição.
   - GitHub: `https://github.com/<dono>/<repo>/compare/<principal>...<branch>?expand=1`;
   - Azure: `https://dev.azure.com/<org>/<projeto>/_git/<repo>/pullrequestcreate?sourceRef=<branch>&targetRef=<principal>`.
5. Merge continua humano.

### `validate-structure.sh` (payload)

Aceita o modelo de PR em `.github/PULL_REQUEST_TEMPLATE.md` **ou** em `.azuredevops/pull_request_template.md`. Hoje exige só o primeiro.

### Plugin

`1.6.0` → `1.7.0`. Os comandos novos chegam pela atualização do plugin. Num projeto já adotado, o modelo de PR e o pipeline do Azure só entram quando alguém roda `/agentic:config` de novo.

## Abordagens consideradas

- **A (escolhida): um script de detecção (`remoto.sh`) usado pelo config e pelas linhas.** Um lugar só para reconhecer as URLs, testável com `gh` e `az` falsos no `validate-kit.sh`.
- **B: instruções em texto nas skills**, com o agente decidindo os comandos. Descartada: é o improviso que falhou no Financ, e não dá para testar.
- **C: o `adopt.sh` trocar os arquivos do GitHub pelos do Azure.** Descartada: o `adopt.sh` passaria a depender do remoto e, ao rodar de novo, recriaria os arquivos do `.github/`. Ficam os dois: o do GitHub não atrapalha no Azure.

## Fora do escopo

- **K2** (lugar durável para as PROPOSTAS da constitution) e a regra 15 da seed com código existente: ficam para depois do piloto.
- **GitLab e GitHub Enterprise:** só `REMOTO: outro`, com PR à mão.
- **Configurar branch policy ou o pipeline no Azure DevOps:** é configuração de repositório, humana.

## Foco de revisão

1. **URLs do Azure:** os cinco formatos, inclusive sem o projeto e com usuário embutido.
2. **Nenhuma credencial na saída**, nem em mensagem de erro.
3. **bash 3.2 (macOS)**, sem GNU.
4. **Teste sem o `gh` e o `az` reais da máquina:** o PATH do teste não pode alcançá-los.
