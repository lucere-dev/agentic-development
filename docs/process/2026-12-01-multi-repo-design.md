# Modo multi-repo — design

> Status: **proposta, aguardando aprovação humana.** Depois de aprovada, vem o plano (`docs/process/2026-12-01-multi-repo-plan.md`). 6ª melhoria do roadmap. Insumo: `docs/process/2026-12-01-multi-repo-decisoes.md`.

## Por quê

Projetos com um repositório por frente (ex.: `x.back`, `x.front`, `x.mobile`) hoje repetem discovery, spec e clarify em cada repositório. A spec diverge entre as frentes, e o contrato da API muda sem que os consumidores saibam. Às vezes uma pessoa toca todas as frentes; às vezes há um time por repositório.

## Decisões humanas

| # | Decisão | Data |
|---|---|---|
| D1 | Um **repositório de specs** do projeto é a fonte de verdade (spec, cenários, contrato da API). | 2026-12-01 |
| D2 | Cada repositório de código recebe uma **cópia da spec gerada por script e travada**, com origem e commit. `plan.md`, `tasks.md` e `execution-plan.md` ficam em cada repositório de código. | 2026-12-01 |
| D3 | O modo é **opcional, ativado por projeto**. Projeto de repositório único segue exatamente o fluxo atual. | 2026-12-01 |
| D4 | Mudança de contrato da API exige aprovação **também dos times consumidores**. | 2026-12-01 |
| D5 | Com o modo ativo, toda feature das **Trilhas 2 e 3 começa no repositório de specs**. A Trilha 1 (bug) continua no próprio repositório. | 2026-12-01 |
| D7 | **Cada time puxa** a spec no seu repositório; o repositório de specs não escreve nos repositórios de código. | 2026-12-01 |
| D8 | A aprovação de D4 é por **PR no repositório de specs com CODEOWNERS**: os times consumidores são donos da pasta do contrato. CODEOWNERS e proteção da `main` são configurados pelo humano. | 2026-12-01 |
| D9 | Abordagem A: **estender os comandos existentes** (`/agentic:config`, `/agentic:feature`, `preflight`, `validate-structure`) com um script novo de sincronização. Descartadas: B (comandos separados `/agentic:spec` e `/agentic:puxar`) e C (workflows do Spec Kit, que são o Horizonte 3). | 2026-12-01 |

## Design

### Configuração do projeto: `.agentic/multirepo.json`

Esse arquivo é gravado pelo `/agentic:config` e comitado. **Sem ele, o projeto é de repositório único (D3) e nada muda.**

```json
{ "papel": "specs" }
```
```json
{ "papel": "codigo", "frente": "front", "specs_repo": "https://github.com/org/x.specs.git", "specs_ref": "main" }
```

- `frente` é um nome curto (`back`, `front`, `mobile`). Ele aparece nas mensagens e no contrato.
- `specs_ref` é o branch do repositório de specs que vale como **aprovado**: o que está nele passou por PR. O padrão é `main`.

### Repositório de specs

- **Adoção:** o `/agentic:config` normal, com `papel: specs`. Recebe o payload (manual, templates, `CLAUDE.md`, CI).
  - **Sem preset de stack.** A constitution é de produto: a seed com as seções de IA, processo e API/contratos. As seções de código (arquitetura, banco, testes) ficam de fora; o agente propõe o recorte e o humano aprova.
  - O overview descreve as frentes e os repositórios do projeto.
- **`/agentic:feature` no repositório de specs** conduz triagem, isolamento, discovery, `specify`, `clarify` e, na Trilha 3, Example Mapping, Gherkin e ADRs. Quando há API, conduz também o **contrato** em `specs/NNN-nome/contracts/` (OpenAPI). Termina num PR no repositório de specs e **não** faz plan, tasks nem implementação.
  - A mensagem final diz aos times: "depois do merge, rodem `/agentic:feature NNN` nos seus repositórios".
- **Numeração:** o `NNN` nasce aqui e vale para todos os repositórios.
- **CODEOWNERS (D8):** o `/agentic:config` mostra a linha sugerida (`specs/*/contracts/ @time-front @time-mobile`) e lembra que configurar CODEOWNERS e a proteção da `main` é humano. O `validate-structure.sh` do repositório de specs **avisa** se o `CODEOWNERS` não tem regra para `contracts/`.

### Repositório de código: `plugins/agentic/scripts/sync-spec.sh`

Script do plugin, pré-autorizado no `allowed-tools`, como os outros.

**`sync-spec.sh <NNN>` — puxar a spec aprovada:**
1. Lê `.agentic/multirepo.json`. Sem ele, ou com `papel` diferente de `codigo`: `ERRO:`.
2. Mantém um espelho do repositório de specs em **`.git/agentic/specs.git`**. Esse espelho fica dentro do `.git`, então nunca é comitado, e é criado com `git clone --bare` e atualizado com `git fetch`, usando as credenciais git que o dev já tem. Falha de acesso: `ERRO:` com orientação ("peça acesso de leitura ao repositório de specs").
3. No `specs_ref`, acha a pasta `specs/NNN-*`.
   - Não existe: `ERRO: a feature NNN não está aprovada no repositório de specs (ainda não foi mergeada em <ref>)`.
4. Copia para `specs/NNN-nome/` no repositório de código: `spec.md` e, se existirem, `scenarios.feature` e `contracts/`. Cada arquivo copiado ganha no topo um cabeçalho de **cópia travada**:
   - repositório e commit de origem;
   - a instrução "não edite aqui: mude no repositório de specs e rode `/agentic:feature NNN` de novo".
5. Grava `specs/NNN-nome/.origem.json` com a URL, o ref, o commit e o sha256 de cada arquivo copiado (já com o cabeçalho).
6. Saídas:
   - `SPEC COPIADA: NNN-nome @ <commit curto>` → exit 0;
   - `SPEC EM DIA: NNN-nome @ <commit>`, quando nada mudou → exit 0;
   - `ERRO:` → exit 3.
- **Puxar de novo:** substitui a cópia só se ela estiver intacta, conferindo o hash de cada arquivo contra o `.origem.json`. Se alguém editou a cópia: `ERRO: cópia editada à mão: <arquivos>`. O `plan.md`, o `tasks.md` e o `execution-plan.md` nunca são tocados.
- **Conflito de número:** se o repositório de código já tem uma pasta `specs/NNN-outro-nome/` sem `.origem.json`: `ERRO:`.

**`sync-spec.sh <NNN> --verificar`** confere atraso e não copia nada:
- `EM DIA`, se a origem no `specs_ref` ainda é igual à cópia;
- `DESATUALIZADA: a spec NNN mudou na origem (<commit>)`, com a lista de arquivos alterados.

Sempre exit 0. A skill decide o que fazer.

### `/agentic:feature` (seção "Modo multi-repo")

Fica logo depois do Passo 0, só quando existe `.agentic/multirepo.json`:

- **`papel: specs`:** segue o fluxo do repositório de specs descrito acima.
- **`papel: codigo` em Trilha 2/3, sem número:** **para**, porque a feature começa no repositório de specs (D5), e explica como. Com o número:
  1. isolamento (Passo 1), com branch `feature/NNN-nome`;
  2. `sync-spec.sh NNN`;
  3. **não roda `specify` nem `clarify`**: a spec é a cópia;
  4. segue do plan em diante, com o gate de plan do próprio time.
- **Ambiguidade ou lacuna na spec**, descoberta no repositório de código: vira pedido de esclarecimento **no repositório de specs** (issue ou PR lá), nunca edição da cópia.
- **Mudança de contrato** descoberta na implementação: **para**. A mudança vai por PR no repositório de specs, aprovado pelos CODEOWNERS (D4/D8). Depois do merge, o time roda `sync-spec.sh NNN` de novo e revalida o plan.
- **Antes do `converge` e antes do PR:** `sync-spec.sh NNN --verificar`. Se vier `DESATUALIZADA`, **para** e propõe puxar de novo e revalidar o plan. É gate humano.
- **Trilha 1 (`/agentic:bug`):** sem mudança (D5). Se o bug revelar mudança de requisito ou de contrato, aplica-se a reclassificação de sempre: a demanda vira feature no repositório de specs.

### Checagens

- **`preflight.sh`**, com o modo ativo:
  - `.agentic/multirepo.json` válido;
  - `papel` é `specs` ou `codigo`;
  - se for `codigo`, `specs_repo` preenchido.
- **`validate-structure.sh` (CI, sem credencial entre repositórios):**
  - **Repositório de código:** toda pasta `specs/NNN-*/` com `.origem.json` tem os hashes conferidos. Diferença → `ERRO` (cópia editada). Pasta com `spec.md` sem `.origem.json` → `ERRO` (spec escrita fora do repositório de specs, contra D5).
  - **Repositório de specs:** `AVISO` se o `CODEOWNERS` não cobre `contracts/`.
  - **Sem o modo:** nada muda.
- **Atraso** em relação à origem é conferido pelo agente (`--verificar`), não pelo CI. Conferir no CI exigiria credencial entre repositórios, que é mudança de segurança.

### `/agentic:config`

Novo passo "Modo multi-repo", antes da constitution:
1. Pergunta se o projeto tem um repositório por frente.
   - Não → não grava nada.
   - Sim → pergunta o papel deste repositório e, se for de código, a frente e a URL do repositório de specs.
2. Grava `.agentic/multirepo.json` e testa o acesso, com `sync-spec.sh --testar`, que faz o clone ou fetch do espelho sem copiar nada.
3. No repositório de specs, constitution de produto, sem preset de stack, e o lembrete de CODEOWNERS.

### Documentação

- **Manual:** nova seção "Projetos com vários repositórios" (papéis, fluxo, cópia travada, contrato e CODEOWNERS, atraso) e uma linha na triagem.
- **README:** uma linha em "Instalar num projeto" e uma em "Uso diário".
- **README do plugin:** linha do `sync-spec.sh`.
- **Roadmap:** a 6ª melhoria vai para concluída.

### Validação (`validate-kit.sh`)

Smoke com um **repositório de specs local** (bare) e um repositório de código, sem rede:
- puxar copia os arquivos, o cabeçalho e o `.origem.json`;
- puxar de novo sem mudança dá `SPEC EM DIA`;
- novo commit na origem: `--verificar` dá `DESATUALIZADA`, e puxar atualiza;
- cópia editada à mão: puxar dá `ERRO` e o `validate-structure` dá `ERRO`;
- número inexistente na origem dá `ERRO`;
- conflito de pasta `NNN` dá `ERRO`;
- sem `.agentic/multirepo.json` dá `ERRO`;
- spec sem `.origem.json` num repositório de código dá `ERRO` no `validate-structure`;
- projeto sem o modo: o `validate-structure` passa como hoje.

Checagens estáticas: a seção "Modo multi-repo" no `feature`, o `allowed-tools` do `sync-spec.sh` e os textos-chave (`--verificar` antes do converge e do PR).

**Plugin:** `1.3.0` → `1.4.0`.

## A verificar no plano

- **Como o `/speckit.plan` acha a pasta da feature** na versão homologada do Spec Kit (no 1.0.1 instalado aqui: `.specify/feature.json` ou variável de ambiente; na pesquisa da 1.4.5: `SPECIFY_FEATURE_DIRECTORY`). O plano confirma isso antes de decidir se o `sync-spec.sh` grava o `.specify/feature.json`.
- **`sha256sum`** (Linux e Git Bash) e `shasum -a 256` (macOS): o script usa o que existir.

## Fora do escopo

- Sessão multi-repo com `--add-dir`: funciona, mas não é necessária nesse modelo de "cada time puxa".
- Tabela de status por frente no repositório de specs: exigiria que os repositórios de código escrevessem nele, contra D7.
- Conferir atraso no CI (credencial entre repositórios: decisão de segurança).
- Criar os repositórios, configurar CODEOWNERS e proteção da `main` (humano).
- Monorepo.

## Calls do agente (corrija se discordar)

- **Configuração em `.agentic/multirepo.json`**, uma pasta nova e explícita, em vez de dentro do `.specify/` (que é do Spec Kit) ou do `.claude/settings.json`.
- **"Aprovada" = mergeada no `specs_ref`** do repositório de specs. O PR com revisão (e CODEOWNERS no contrato) é o gate.
- **Espelho em `.git/agentic/specs.git`:** fica por repositório, nunca é comitado e dispensa clonar o repositório de specs na mão.
- **Copiados:** `spec.md`, `scenarios.feature` e `contracts/`. Clarifications e Example Mapping ficam só no repositório de specs.
- **Constitution do repositório de specs:** a seed sem as seções de código, com recorte proposto pelo agente e aprovado pelo humano.
- **Sem tabela de status por frente** (fora do escopo, acima).
