# ADOPTION — Aplicar Agentic Development num projeto existente

**Público:** quem vai conduzir a adoção num repositório que já existe (tech lead ou dev sênior do projeto).
**Resultado:** ao final, o projeto tem a estrutura agentic completa, validada por script e por CI, e os comandos `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` (plugin `agentic`) funcionando no Claude Code.
**Tempo estimado:** meio dia a 1 dia (a maior parte no protocolo brownfield, não nas ferramentas).

Este manual é **autocontido**: inclui a instalação das ferramentas do zero. Se sua máquina já passou pelo setup, pule direto para o Passo 3.

**Regra que guia a adoção inteira:** num projeto existente, o agente deve **imitar o projeto, não "modernizá-lo"**. A constitution codifica os padrões que o código já segue; mudanças de padrão são decisões humanas registradas em ADR — nunca efeito colateral de uma adoção.

---

## Visão geral

```
1. Pré-requisitos          → conta, acessos, estado do repo
2. Ferramentas na máquina  → Claude Code · uv · Spec Kit · Superpowers   (✅ validado a cada passo)
3. Obter o kit             → clonar o repositório-template
4. Branch + adopt.sh       → arquivos do processo entram SEM sobrescrever nada
5. Spec Kit no projeto     → specify init + plugin agentic + constitution (padrões que o código JÁ segue)
6. Protocolo brownfield    → overview do código real · ADRs de pé · characterization tests
7. CI e proteções          → job validate-structure + branch protection
8. Validação final + PR    → ESTRUTURA OK · PR de adoção revisado
9. Calibragem              → primeiras demandas Trilha 1/2 em área bem testada
```

---

## Passo 1 — Pré-requisitos

Antes de instalar qualquer coisa, confirme:

- [ ] **Conta Claude** Pro, Max, Team ou Enterprise (o plano gratuito não inclui Claude Code) — na empresa, use a conta corporativa
- [ ] **Acesso de escrita** ao repositório do projeto e permissão para criar branch
- [ ] **Git** instalado (`git --version`)
- [ ] **Python 3.11+** instalado (`python3 --version` / `python --version`) — pré-requisito do Spec Kit
- [ ] **CI existente identificado** (GitHub Actions, GitLab CI, Azure Pipelines…): você vai adicionar um job a ele no Passo 7. Se o projeto não tem CI, pare aqui e monte o mínimo primeiro (build + testes) — sem CI o processo perde a autoridade final de qualidade (manual, seção 3.3)
- [ ] **Estado dos testes conhecido**: rode a suíte atual e anote o resultado. Você precisa saber o que já estava quebrado *antes* da adoção

## Passo 2 — Ferramentas na máquina

> Comandos conferidos na documentação oficial (Claude Code, Spec Kit, Superpowers). Versões e flags mudam — em caso de erro, consulte a doc oficial antes de improvisar.

### 2.1 Claude Code (o agente)

```bash
# macOS / Linux / WSL
curl -fsSL https://claude.ai/install.sh | bash

# Windows PowerShell
irm https://claude.ai/install.ps1 | iex
```

Depois rode `claude` em qualquer pasta e faça login pelo navegador com a conta corporativa.

**✅ Valide:** `claude --version` imprime a versão; `claude doctor` sem erros.

### 2.2 uv (gerenciador de pacotes Python — instala o Spec Kit)

```bash
# macOS / Linux / WSL
curl -LsSf https://astral.sh/uv/install.sh | sh

# Windows PowerShell
irm https://astral.sh/uv/install.ps1 | iex
```

**✅ Valide:** `uv --version` responde (se `command not found`, rode `uv tool update-shell` ou reabra o terminal).

### 2.3 Spec Kit (a máquina de estados do processo)

```bash
uv tool install specify-cli
# ou, fixando a versão homologada pelo time (recomendado):
# uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@vX.Y.Z
```

**✅ Valide:** `specify self check` responde sem erro.

### 2.4 Superpowers (disciplina de execução do agente)

Dentro de uma sessão `claude`:

```
/plugin install superpowers@claude-plugins-official
```

**✅ Valide:** `/plugin` lista `superpowers` como instalado.

### 2.5 Checklist de saída do passo

- [ ] `claude --version` e `claude doctor` OK · login com conta corporativa
- [ ] `uv --version` OK
- [ ] `specify self check` OK
- [ ] `superpowers` listado no `/plugin`

## Passo 3 — Obter o kit

Clone o repositório-template para um diretório separado (ele é a origem dos arquivos; você não trabalha nele):

```bash
git clone <URL-DO-TEMPLATE> ~/agentic-template     # ex.: github.com/lucere-dev/agentic-development
```

**✅ Valide:** `~/agentic-template/scripts/validate-kit.sh` termina com `KIT OK`.

## Passo 4 — Branch de adoção + adopt.sh

No repositório do **projeto**:

```bash
cd <projeto-existente>
git checkout -b adota-agentic
~/agentic-template/scripts/adopt.sh .
```

O script copia os arquivos do processo (manual, templates, scripts, CI, feature-exemplo e o `.claude/settings.json` que liga o plugin `agentic` dos comandos) e **nunca sobrescreve**: para cada colisão (um `CLAUDE.md`, PR template ou workflow que já exista no projeto), ele preserva o arquivo do projeto, deixa a versão do kit ao lado com o sufixo **`.kit`** e imprime, no final, um **prompt pronto de merge assistido por IA** — você só abre o Claude Code na raiz do projeto (`claude`) e cola o prompt. O merge segue regras seguras embutidas no prompt: nada do projeto é removido, o conteúdo do kit é acrescentado, contradições ficam marcadas com `<!-- CONFLITO: decidir -->` para decisão humana, e os arquivos `.kit` são excluídos ao final. Revise o `git diff` e resolva os conflitos marcados antes de comitar.

`docs/architecture/overview.md` chega como **esqueleto** com `[AJUSTAR]` — em projeto existente ele é preenchido a partir do código real (Passo 6).

**✅ Valide:** arquivos copiados conforme a saída do script; após o merge assistido, nenhum arquivo `*.kit` restante (`git status` limpo de `.kit`) e nenhum `CONFLITO: decidir` pendente.

## Passo 5 — Spec Kit no projeto + Constitution

```bash
specify init --here --integration claude
```

O `specify init` só adiciona `.specify/` e os comandos `/speckit.*` — não toca no seu código.

Instale o plugin dos comandos do processo. O `.claude/settings.json` do projeto já declara o marketplace e liga o plugin com atualização automática, mas a declaração só vale numa pasta marcada como confiável; por isso registre o marketplace explicitamente (uma vez por máquina) e instale o plugin (uma vez por clone):

```bash
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development --scope project
```

**✅ Valide:** `claude plugin list` mostra `agentic`; numa sessão, `/agentic:feature` aparece; em `/plugin` → Marketplaces, `agentic-development` com atualização automática ligada.

Agora será criada a constitution do projeto. **Quem faz o quê neste passo** (para não haver confusão de papéis):

| Peça | Papel | O que ela NÃO faz |
|---|---|---|
| **Seed** (`constitution-seed.md`, no clone do template) | Baseline corporativo: regras de governança iguais em todos os projetos + esqueletos `[AJUSTAR]` por projeto. Consumida **uma vez**, aqui — não fica no projeto | Não é a constitution final; não se adapta sozinha ao projeto |
| **`/speckit.constitution`** | Redator do documento: cria `.specify/memory/constitution.md` no formato que o `analyze` e o `converge` consomem como restrição | **Não audita o projeto** — não varre código por conta própria nem garante completude |
| **O agente (Claude)** | Inspeciona o código porque **o prompt abaixo manda**, e rascunha as regras específicas com evidência | Não decide: padrão ruim vira PROPOSTA, dúvida vira PENDENTE |
| **Você** | Audita e decide: revisa linha a linha, responde pendências, aceita/rejeita propostas, comita | — |

Regra de ouro do brownfield: cada regra específica do projeto descreve um padrão que o código **já segue**; mudar um padrão não entra na constitution agora — vira ADR proposto depois da adoção. (A auditoria estrutural de verdade acontece no Passo 6; a auditoria contínua, no analyze/converge de cada demanda.)

Abra o Claude Code na raiz do projeto (`claude`) e rode `/speckit.constitution` colando como argumento o texto abaixo, inteiro (ajuste o caminho se você clonou o template em outro lugar):

> Use o arquivo `~/agentic-template/templates/constitution-seed.md` como a base da constitution: todas as regras já definidas nele são obrigatórias e entram como estão — não as remova, enfraqueça ou reescreva (adapte apenas a numeração/estrutura ao formato da constitution).
>
> Para os trechos marcados `[AJUSTAR: ...]`, complete a partir do que o código deste repositório REALMENTE faz hoje:
> 1. Antes de escrever, inspecione: stack e versões (arquivos de projeto/dependências), organização de camadas/módulos, como são feitas migrações de banco, padrão de erro e paginação da API, convenções de branch/commit no histórico do git, e o que existe de logging/observabilidade.
> 2. Escreva regras **objetivas e verificáveis** que descrevem esses padrões existentes; regra que não dá para verificar olhando o código não entra.
> 3. **Descreva, não melhore:** se identificar um padrão ruim ou ausente (ex.: não há migrações, segredos em config), NÃO invente a regra ideal — liste ao final, fora da constitution, em "PROPOSTAS (não aplicadas)" para eu decidir, com uma linha de justificativa cada.
> 4. Sem evidência suficiente para um trecho, não chute: marque `[PENDENTE: <pergunta específica>]` e me pergunte.
> 5. Ao final, mostre: cada regra específica do projeto com a evidência de onde veio (arquivo/pasta que a comprova), os `[PENDENTE]` e as PROPOSTAS.

Responda aos `[PENDENTE]`, decida as propostas (aceitas viram regra ou ADR; rejeitadas morrem) e **revise linha a linha antes de comitar** — a constitution é sua, o agente só rascunha. Confira em especial que as regras da seed sobreviveram inteiras à formatação do Spec Kit.

*Fallback sem Spec Kit:* `cp ~/agentic-template/templates/constitution-seed.md .specify/memory/constitution.md` e preencha os `[AJUSTAR]` com o mesmo método acima.

**✅ Valide:** `grep -E "AJUSTAR|PENDENTE" .specify/memory/constitution.md` não retorna nada, e as regras de casa da seed estão presentes no arquivo final.

## Passo 6 — Protocolo brownfield (o coração da adoção)

Três entregas, nesta ordem, todas com revisão humana:

**6.1 Overview da arquitetura real.** No `claude`, na raiz do projeto:

> Analise este repositório e escreva docs/architecture/overview.md descrevendo a arquitetura ATUAL: estilo arquitetural, módulos/componentes principais, banco e principais entidades, integrações externas e os 2–3 fluxos mais críticos. Descreva o que existe — não proponha melhorias nem aponte problemas.

Você revisa e corrige — este arquivo vira o mapa que o agente consulta em toda demanda.

**6.2 ADRs das decisões já de pé.** Registre as 3–5 decisões estruturais que sustentam o sistema hoje. O agente redige os rascunhos; você aprova — uma decisão com status `Accepted` vira lei para todos os agentes futuros, então o carimbo é humano. Isso é o que impede um agente, meses depois, de "sugerir microserviços" onde já se decidiu o contrário.

Com o overview do 6.1 já revisado e comitado, cole no Claude Code:

> Com base em `docs/architecture/overview.md` e no código deste repositório, identifique as 3 a 5 decisões arquiteturais ESTRUTURAIS que sustentam o sistema hoje (ex.: estilo arquitetural, banco e estratégia de migração, mecanismo de autenticação, comunicação entre módulos/serviços) e redija um ADR para cada uma em `docs/adr/`, usando o formato de `docs/adr/ADR-000-template.md` e numeração sequencial a partir do último ADR existente.
>
> Regras:
> 1. Registre apenas decisões **evidenciadas no código** — cite em cada ADR os arquivos/pastas que a comprovam. Nada de decisões que "provavelmente" foram tomadas.
> 2. São decisões **pré-existentes**: status `Proposed` (eu mudo para `Accepted` ao aprovar) e, no contexto, a nota "decisão pré-existente, registrada na adoção".
> 3. Descreva as consequências reais (positivas e negativas) da decisão como ela está — **sem propor melhorias nem alternativas "melhores"**; se identificar problemas, liste ao final, fora dos ADRs, em "OBSERVAÇÕES (não registradas)" para eu decidir.
> 4. Decisão é diferente de detalhe: estilo arquitetural entra; nome de classe ou biblioteca utilitária não.
> 5. Se não houver evidência clara de uma decisão (ex.: dois padrões convivendo no código), não escolha um: me pergunte qual registrar.
> 6. Não altere nenhum outro arquivo.
> 7. Ao final, liste os ADRs criados com um resumo de uma linha e a evidência de cada um.

Revise cada ADR, resolva as perguntas, decida as OBSERVAÇÕES e mude os aprovados para `Accepted` antes de comitar.

**6.3 Characterization tests.** Identifique as áreas onde o time pretende usar o agente primeiro e que **não têm cobertura de testes**. Antes de qualquer demanda nelas, crie testes que capturam o comportamento atual (mesmo comportamentos estranhos — o teste documenta o que É, não o que deveria ser). Sem isso, o agente não tem rede de proteção para mexer no legado.

**✅ Valide:** overview revisado e comitado · ADRs aprovados · lista de áreas sem cobertura registrada (com os characterization tests criados ou planejados como primeiras demandas Trilha 1).

## Passo 7 — CI e proteções

1. **Job de validação:** adicione ao pipeline existente um passo que roda `./scripts/validate-structure.sh` em todo PR (o kit traz `.github/workflows/validate-structure.yml` como referência para GitHub Actions; em GitLab/Azure, converta o passo — é só executar o script).
2. **Branch protection** na branch principal (se ainda não houver): proibido push direto, PR com ≥ 1 aprovação humana, status checks obrigatórios (build/testes + `validate-structure`).
3. **CODEOWNERS** (ou equivalente): constitution, `docs/adr/` e workflows de CI exigem aprovação do tech lead.

**✅ Valide:** um push direto na main falha; um PR de teste roda o job `validate-structure`.

## Passo 8 — Validação final + PR de adoção

```bash
./scripts/validate-structure.sh
```

Corrija até `ESTRUTURA OK` (o script aponta exatamente o que falta — constitution com placeholder, overview ausente, CLAUDE.md sem as referências do processo etc.). Então abra o **PR da adoção** com tudo: estrutura, constitution, overview, ADRs, CI. Este PR é revisado por outra pessoa do time — é a primeira prática do próprio processo.

## Passo 9 — Calibragem (primeiras demandas)

As **2–3 primeiras demandas** agentic neste repo devem ser Trilha 1 ou 2, em áreas bem cobertas por testes:

1. Comece com um `/agentic:bug` real pequeno — observe se o agente reproduz com teste antes de corrigir e se respeita os padrões do projeto.
2. Depois uma `/agentic:feature` Trilha 2 pequena — observe a triagem, o clarify e o converge.
3. Só depois disso libere Trilha 3 no repositório.

O que o agente errar nessas demandas é sinal de regra faltando na constitution ou contexto faltando no overview — corrija os artefatos, não apenas o resultado.

## Checklist de conclusão da adoção

- [ ] Ferramentas instaladas e validadas (Passo 2.5)
- [ ] Arquivos do kit no projeto, colisões mescladas (Passo 4)
- [ ] `.specify/` criado, plugin `agentic` instalado e constitution preenchida sem placeholders (Passo 5)
- [ ] Overview do código real + ADRs das decisões de pé + characterization tests (Passo 6)
- [ ] CI com `validate-structure` + branch protection (Passo 7)
- [ ] `ESTRUTURA OK` e PR de adoção aprovado (Passo 8)
- [ ] 2–3 demandas de calibragem concluídas (Passo 9)

## Migração para o plugin (projetos adotados antes do ADR-004)

Projetos adotados antes do plugin têm cópias dos três comandos em `.claude/skills/feature/`, `.claude/skills/bug/` e `.claude/skills/modulo/`, e um `scripts/validate-structure.sh` que exige essas cópias. Para migrar, numa branch:

1. Rode `<kit>/scripts/adopt.sh .` de novo. Quase tudo volta como `<arquivo>.kit` (o projeto já tem os arquivos).
2. **Substitua, sem fundir**, o script de validação: `mv scripts/validate-structure.sh.kit scripts/validate-structure.sh`. O antigo exige `.claude/skills/` e quebraria o CI no passo 5. Faça o mesmo com `.github/workflows/validate-structure.yml.kit` se o projeto usa o workflow do kit sem alterações; se o job foi incorporado a outro pipeline, mantenha o seu.
3. `.claude/settings.json`: se veio como `.kit`, una as chaves `extraKnownMarketplaces` e `enabledPlugins` ao arquivo existente, sem apagar nada. No `CLAUDE.md`, troque a seção "Comandos orquestradores" pela do `CLAUDE.md.kit` (ela passa a citar `/agentic:*`). Os demais `.kit`: prompt de merge que o `adopt.sh` imprime.
4. Apague `.claude/skills/feature/`, `.claude/skills/bug/` e `.claude/skills/modulo/` — só essas três; skills próprias do projeto ficam. Instale o plugin: `claude plugin marketplace add lucere-dev/agentic-development` e `claude plugin install agentic@agentic-development --scope project`.
5. `./scripts/validate-structure.sh` → `ESTRUTURA OK`, sem os avisos do plugin. Abra o PR da migração.

Depois disso, mudanças nos comandos chegam pelo plugin; o projeto só volta a rodar o `adopt.sh` quando o kit mudar manual, templates ou validação.

## Problemas comuns

| Sintoma | Causa provável | Ação |
|---|---|---|
| `claude`/`specify`: command not found | PATH não recarregado | Novo terminal; `uv tool update-shell` para o specify |
| `/agentic:*` não aparecem | Marketplace não registrado nesta máquina, ou plugin não instalado neste clone | `claude plugin marketplace add lucere-dev/agentic-development` e `claude plugin install agentic@agentic-development --scope project` |
| `/speckit.*` não aparecem | `specify init` fora da raiz ou sem `--integration claude` | Rode de novo na raiz do projeto |
| `validate-structure.sh` reprova com `[AJUSTAR` | Constitution/overview com placeholder | Preencher — é o esquecimento que o script existe para pegar |
| Agente propõe refatorações não pedidas | Constitution sem a regra de imitar padrões, ou overview genérico | Reforce a regra "padrões existentes têm preferência" e melhore o overview |
| Suíte quebra após demanda do agente | Área sem characterization tests | Volte ao Passo 6.3 antes de novas demandas na área |
