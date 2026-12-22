# Manual de Agentic Development

**Versão 1.1 · Stack-neutro · Para uso do time**

Este manual define como usamos agentes de IA no processo de engenharia — não apenas para gerar código, mas para conduzir o ciclo completo: especificar, planejar, implementar, testar, revisar e convergir. Ele é independente de linguagem, framework e nuvem. Onde citamos ferramentas (Spec Kit, Superpowers, MCP), trate-as como *implementações de referência* de cada etapa: o processo vale mesmo que a ferramenta mude.

---

## 1. Princípios (leia isto antes de tudo)

1. **Não peça código primeiro.** Entenda → especifique → defina comportamento → planeje → quebre em tarefas → implemente → teste → revise → convirja → PR.
2. **Rastreabilidade é o produto do processo.** Cada mudança deve permitir seguir a linha: intenção → requisito → comportamento (cenário) → decisão (ADR) → tarefa → código → teste → PR.
3. **O agente decide *como* implementar. O humano decide *o que* o negócio quer**, decisões arquiteturais relevantes, mudanças de segurança e qualquer ação destrutiva ou irreversível.
4. **A memória do projeto vive em arquivos versionados**, nunca no histórico da conversa. Constitution, specs, ADRs, cenários e testes sobrevivem; o chat evapora.
5. **O CI é o juiz final.** O agente apresenta evidências (saída real de build/testes/análises), mas nenhuma afirmação do agente substitui a verificação independente do pipeline.
6. **Risco define o rigor, não o tamanho.** Uma mudança de 3 linhas em autenticação segue a trilha pesada; um CRUD de 500 linhas em área de baixo risco pode seguir a trilha média.
7. **O processo deve caber na demanda.** Usar a trilha completa para um bug trivial é teatro de processo; pular gates numa feature crítica é negligência. A triagem (seção 4) existe para isso.

---

## 2. Vocabulário e camadas

| Pergunta | Camada | Artefato |
|---|---|---|
| Por que estamos fazendo isso? | Discovery | Notas de discovery / Example Mapping |
| O que o sistema deve fazer? | Specification | `spec.md` (requisitos FR-xxx, user stories, edge cases) |
| Como sabemos que está correto? | Acceptance | Cenários Gherkin / critérios de aceite |
| Como vamos construir? | Plan | `plan.md` |
| Quais decisões foram tomadas? | Architecture | ADRs em `docs/adr/` |
| Que trabalho precisa ser feito? | Tasks | `tasks.md` (T001, T002…) |
| Como o agente deve trabalhar? | Execução | Disciplina de execução (TDD, debugging sistemático, subagentes, review) |
| Como o agente acessa o mundo? | Ferramentas | Conectores/MCP com permissões controladas |
| O código está correto? | Verificação | Testes + CI |
| O código corresponde ao pedido? | Convergência | Relatório de converge (gaps: missing / partial / contradicts / unrequested) |

**Ferramentas de referência** (troque pelas equivalentes do seu ecossistema):

- **Orquestração de especificação**: Spec Kit (`/speckit-constitution`, `specify`, `clarify`, `plan`, `checklist`, `tasks`, `analyze`, `implement`, `converge`).
- **Disciplina de execução do agente**: Superpowers ou equivalente (brainstorming, TDD Red→Green→Refactor, debugging por causa raiz, subagentes, code review). A disciplina é invocada **pelo nome** em cada etapa e fica subordinada ao Spec Kit (ver §2.1).
- **Acesso a contexto/ferramentas**: MCP ou conectores nativos do agente, sempre com política de permissões (seção 10).

### 2.1 Hierarquia de ferramentas e mapeamento etapa → skill

As ferramentas têm papéis diferentes e uma ordem de autoridade. Quem está acima manda; quem está abaixo executa dentro do que foi decidido:

```
Spec Kit      → specify · clarify · plan · tasks · analyze · converge   (fonte de verdade: o quê e como)
   ↓
Superpowers   → brainstorming · writing-plans · TDD · debugging · verification · review   (disciplina de execução)
   ↓
Claude Code   → orquestração (plugin agentic: /agentic:config /agentic:feature /agentic:bug /agentic:modulo) · execução · evidências
```

**Dono de cada artefato:**

- `spec.md` (o quê/porquê), `plan.md` (arquitetura, tecnologia, componentes, dados, estratégia técnica) e `tasks.md` (unidades de trabalho e dependências) pertencem ao **Spec Kit** — são os únicos donos dessas informações.
- `execution-plan.md` é **derivado**: o plano operacional de como executar as tasks existentes (passos, arquivos tocados, ordem de testes, comandos de verificação). Deriva de `tasks.md` e nunca o redefine. Se divergir, o agente para, aponta o conflito e volta ao Spec Kit.

**Mapeamento etapa → skill** (nomes do Superpowers como implementação de referência; com outra ferramenta, use a equivalente):

| Etapa | Skill | Onde entra | Restrições (prevalecem sobre a skill) |
|---|---|---|---|
| Discovery | `superpowers:brainstorming` | `/agentic:feature` Etapa 2, antes do `/speckit-specify` (na Trilha 3, antes do Example Mapping) · `/agentic:modulo` Etapa 1 | Só o quê/porquê. Não grava documento próprio (nada em `docs/superpowers/`) e não encadeia `writing-plans`. A saída alimenta o `/speckit-specify` (T2/T3) ou os artefatos de `docs/product/<modulo>/` (T4). |
| Plano operacional | `superpowers:writing-plans` | `/agentic:feature` Etapa 4, após `tasks` (T2) ou após o `analyze` aprovado (T3) | Grava em `specs/NNN-*/execution-plan.md`; cada passo cita `Txxx` (e FR). Não cria task, não muda arquitetura nem tecnologia. Divergência → para e volta ao Spec Kit (`plan`/`tasks` + gate correspondente). |
| Implementação | `superpowers:test-driven-development` | `/agentic:feature` Etapa 5 (por task) · `/agentic:bug` passos 1 e 3 | RED → GREEN → REFACTOR nas regras de negócio. O status das tasks é marcado em `tasks.md`. |
| Investigação de falhas | `superpowers:systematic-debugging` | `/agentic:bug` passo 2 (causa raiz) · qualquer falha inesperada em `/agentic:feature` Etapas 5–6 | Causa raiz por escrito antes de corrigir. |
| Verificação | `superpowers:verification-before-completion` | Antes de marcar task como concluída, antes do `converge` e antes do PR (`/agentic:feature` e `/agentic:bug`) | Evidência real (N/N); nunca "tudo certo" sem executar. |
| Revisão | `superpowers:requesting-code-review` | `/agentic:feature` Etapa 6, antes do `/speckit-converge` (T2 e T3) | Critérios deste manual (constitution, spec, plan, tasks, cenários; na T3 também segurança e arquitetura). Não substitui o review humano do PR. |
| Feedback de review | `superpowers:receiving-code-review` | Ao tratar comentários do review humano no PR | Comentário que muda requisito → CLARIFICATION, nunca ajuste silencioso. |
| Isolamento (opcional) | `superpowers:using-git-worktrees` | Passo 1 de `/agentic:feature`, `/agentic:bug` e `/agentic:modulo`, só quando a pessoa pede worktree | O branch da demanda é sempre criado; o worktree é opcional. Dependências e arquivos locais ficam com a pessoa; segredos nunca são copiados. |
| Fechamento de branch | `superpowers:finishing-a-development-branch` | **Não usar** | Conflita com "merge é humano". O fechamento segue `.github/PULL_REQUEST_TEMPLATE.md`. |

A Trilha 1 (`/agentic:bug`) não usa brainstorming nem writing-plans: a mini-spec basta.

**Acompanhamento visual (opcional):** após a aprovação da trilha, os comandos oferecem um painel num artifact do claude.ai a partir de `templates/acompanhamento-visual.html`. O artifact fica fora do repositório, por isso leva só status, IDs (FR-xxx, Txxx), caminhos e números — nunca conteúdo da spec, regras de negócio, dados, segredos ou código.

**Regras internas das skills que conflitem com este processo** (documento próprio, encadeamento automático de skills, merge) **cedem** a este manual, ao `CLAUDE.md` e à constitution. Decisão registrada no ADR-002 do kit (repositório-template).

---

## 3. Fundação do repositório (setup único)

Antes da primeira demanda agentic, o repositório precisa de "memória de engenharia":

```
repo/
├── .specify/                  # ou equivalente da sua ferramenta
│   └── memory/constitution.md
├── specs/                     # uma pasta por feature: spec.md · plan.md · tasks.md · execution-plan.md
├── docs/
│   ├── architecture/overview.md
│   ├── adr/
│   └── product/               # visão de produto (usado na Trilha 4)
├── src/
├── tests/                     # unit / integration / acceptance (BDD)
└── ci/                        # pipeline: build, testes, lint, SAST, dependency scan
```

**O que é do kit e o que é do projeto.** O `/agentic:config` copia os arquivos do processo e, quando o projeto já tem uma versão diferente, separa dois grupos:
- **Do kit, substituídos com o OK humano:** este manual, os `scripts/`, a feature-exemplo `specs/000-*` e o painel `templates/acompanhamento-visual.html`. Antes de substituir, o config lista as linhas que só existem no projeto. Uma regra do projeto escrita aqui vai para a constitution ou para o `CLAUDE.md`; uma correção de defeito vira PR para o kit.
- **Do projeto, fundidos:** `CLAUDE.md`, `.claude/settings.json`, os templates de documento (`mini-spec`, `spec-template`, `example-mapping`, `clarification`), os modelos de PR e issue, o CI, os ADRs e os docs de produto. O projeto pode acrescentar campos e regras: eles ficam.

O `.agentic/adocao.json` registra a partir de qual spec o processo vale (`execution_plan_desde`): dali em diante, o `execution-plan.md` é exigido. As specs anteriores não são cobradas pelo `execution-plan.md` nem pelo `spec.md` com requisitos FR, porque muitas são pastas de antes do processo (mini-specs, revisões). O `validate-structure` mostra quantas são numa linha só. O `adopt.sh` grava o arquivo uma vez, e ele é versionado com o projeto. Uma spec que estava em andamento na adoção também fica dispensada: o `/agentic:config` pergunta por ela e, com o OK, ajusta o número. No modo multi-repo, papel código, o `--legado --mover` volta o número para `001`.

Template fundido preserva tudo o que o projeto tem, inclusive campos que o kit renomeou ou tirou. Revise no merge o que ficou obsoleto.

### 3.1 Constitution

A constitution é o conjunto de regras invioláveis do projeto, usada como restrição em todas as fases. Regras devem ser **objetivas e verificáveis**:

- ❌ "O código deve ser elegante." / "Sempre use SOLID."
- ✅ "Controllers não contêm lógica de negócio."
- ✅ "Mudanças de banco exigem migration."
- ✅ "Segredos nunca entram no controle de versão."
- ✅ "O agente não inventa regras de negócio: ambiguidade gera pergunta, não suposição."
- ✅ "Decisões arquiteturais relevantes são registradas como ADR."
- ✅ "Padrões existentes do projeto têm preferência sobre padrões novos."

Organize por temas: Arquitetura, Segurança, Padrões de código, API, Banco de dados, Testes, Observabilidade, Performance, Uso de IA, Git. Comece pequeno (10–15 regras) e evolua por PR — a constitution tem dono (seção 11) e histórico.

**Criar a constitution num projeto existente.** O `/agentic:config` conduz este passo e o da seção 3.2. Depois do `specify init`, quem faz o quê:

| Peça | Papel | O que ela NÃO faz |
|---|---|---|
| Seed (`constitution-seed.md` do plugin agentic, do kit) | Regras do processo, iguais em todos os projetos, + trechos `[AJUSTAR]` que cada projeto define (segredos, API, branch/commit, observabilidade). Usada uma vez, aqui | Não é a constitution final |
| `/speckit-constitution` | Cria `.specify/memory/constitution.md` no formato que o `analyze` e o `converge` usam | Não audita o projeto |
| O agente | Inspeciona o código porque o prompt manda, e rascunha as regras com evidência | Não decide: padrão ruim vira proposta, dúvida vira pendência |
| Você | Revisa linha a linha, responde pendências, decide propostas, comita | — |

Em projeto .NET ou Angular, o `/agentic:config` usa também o template da stack (do kit): em projeto novo, ele é o ponto de partida; em projeto existente, é lista de verificação — o que o código segue vira regra, o que diverge vira proposta.

Regra de ouro: cada regra específica do projeto descreve um padrão que o código **já segue**. Mudar um padrão não entra na constitution agora — vira ADR proposto depois.

Rode `/speckit-constitution` com este texto (o `/agentic:config` troca o caminho pelo da seed dentro do plugin):

> Use o arquivo `constitution-seed.md` do plugin agentic (do kit) como a base da constitution: todas as regras já definidas nele são obrigatórias e entram como estão — não as remova, enfraqueça ou reescreva (adapte apenas a numeração/estrutura ao formato da constitution).
>
> Para os trechos marcados `[AJUSTAR: ...]`, complete a partir do que o código deste repositório REALMENTE faz hoje:
> 1. Antes de escrever, inspecione: stack e versões, organização de camadas/módulos, migrações de banco, padrão de erro e paginação da API, convenções de branch/commit no histórico do git, e logging/observabilidade.
> 2. Escreva regras **objetivas e verificáveis** que descrevem esses padrões existentes; regra que não dá para verificar olhando o código não entra.
> 3. **Descreva, não melhore:** se identificar um padrão ruim ou ausente, NÃO invente a regra ideal — liste ao final, fora da constitution, em "PROPOSTAS (não aplicadas)" para eu decidir, com uma linha de justificativa cada.
> 4. Sem evidência suficiente para um trecho, não chute: marque `[PENDENTE: <pergunta específica>]` e me pergunte.
> 5. Ao final, mostre cada regra específica com a evidência (arquivo/pasta), os `[PENDENTE]` e as PROPOSTAS.

Responda aos `[PENDENTE]`, decida as propostas e confira que as regras da seed sobreviveram inteiras. Pronto quando `grep -E "\[AJUSTAR|\[PENDENTE" .specify/memory/constitution.md` não retorna nada.

### 3.2 Repositório legado (brownfield)

Não tente documentar tudo. Antes da primeira feature agentic num sistema existente, três entregas, nesta ordem, todas com revisão humana:

**1. Overview da arquitetura real.** Peça ao agente:

> Analise este repositório e escreva docs/architecture/overview.md descrevendo a arquitetura ATUAL: estilo arquitetural, módulos/componentes principais, banco e principais entidades, integrações externas e os 2–3 fluxos mais críticos. Descreva o que existe — não proponha melhorias nem aponte problemas.

Você revisa e corrige: esse arquivo é o mapa que o agente consulta em toda demanda.

**2. ADRs das decisões já de pé.** Com o overview revisado e comitado:

> Com base em `docs/architecture/overview.md` e no código deste repositório, identifique as 3 a 5 decisões arquiteturais ESTRUTURAIS que sustentam o sistema hoje (ex.: estilo arquitetural, banco e estratégia de migração, mecanismo de autenticação, comunicação entre módulos) e redija um ADR para cada uma em `docs/adr/`, no formato de `docs/adr/ADR-000-template.md`, numerando a partir do último ADR existente.
> 1. Registre apenas decisões **evidenciadas no código** — cite os arquivos/pastas que a comprovam.
> 2. São decisões pré-existentes: status `Proposed` (eu mudo para `Accepted` ao aprovar) e, no contexto, "decisão pré-existente, registrada na adoção".
> 3. Descreva as consequências reais, **sem propor melhorias**; problemas vão ao final, fora dos ADRs, em "OBSERVAÇÕES (não registradas)".
> 4. Decisão é diferente de detalhe: estilo arquitetural entra; nome de classe não.
> 5. Sem evidência clara (dois padrões convivendo), não escolha: me pergunte.
> 6. Não altere nenhum outro arquivo. Ao final, liste os ADRs com uma linha de resumo e a evidência.

Uma decisão `Accepted` vira lei para os agentes seguintes — é o que impede um agente de "sugerir microserviços" onde já se decidiu o contrário. O carimbo é humano.

**3. Characterization tests.** Nas áreas onde o agente vai mexer primeiro e que **não têm testes**, crie characterization tests (testes que capturam o comportamento atual, mesmo o estranho) antes de permitir mudanças.

**Calibragem.** As 2–3 primeiras demandas no repositório são Trilha 1 ou 2, em áreas bem testadas: primeiro um `/agentic:bug` pequeno (o agente reproduz com teste antes de corrigir?), depois um `/agentic:feature` Trilha 2 pequeno (triagem, clarify, converge). Só então libere a Trilha 3. O que o agente errar aqui é regra faltando na constitution ou contexto faltando no overview — corrija os artefatos, não só o resultado.

### 3.3 CI mínimo

Build → testes unitários → testes de integração → testes de aceitação → análise estática → security/dependency scan → (opcional) checagem de arquitetura. Sem CI funcionando, o modelo inteiro perde a autoridade final de qualidade — monte isso primeiro.

**Azure DevOps.** O modelo de PR fica em `.azuredevops/pull_request_template.md`; o Azure Repos não lê o `.github/`. O `validate-structure.sh` roda no `azure-pipelines.yml`. Como o gatilho `pr:` do YAML não vale no Azure Repos, o check só roda no PR quando uma pessoa põe o pipeline como *Build validation* na política da `main`. O `/agentic:config` reconhece o remoto e prepara os dois arquivos; abrir o PR pela linha de comando exige o `gh` (GitHub) ou o `az` com a extensão `azure-devops` (Azure DevOps), com login feito pela pessoa.

### 3.4 Projetos com vários repositórios (modo multi-repo, opcional)

Quando o projeto tem um repositório por frente (ex.: `x.back`, `x.front`, `x.mobile`), a spec é escrita **uma vez**, num **repositório de specs**, e cada frente trabalha a partir de uma cópia travada dela. O modo é ligado pelo `/agentic:config` (arquivo `.agentic/multirepo.json`). Sem o arquivo, nada disto vale.

| Repositório | Papel | O que acontece nele |
|---|---|---|
| De specs (`papel: specs`) | Fonte de verdade | Discovery, spec, clarify, cenários e **contrato da API** (`specs/NNN-nome/contracts/`, OpenAPI). O número `NNN` nasce aqui e vale para todos. Aprovação = merge do PR. Constitution de produto, sem preset de stack. |
| De código (`papel: codigo`) | Uma frente | `/agentic:feature NNN` puxa a cópia travada da spec aprovada para `specs/NNN-nome/` e segue do plan em diante, com o gate de plan do próprio time. |

**Regras:**
1. **Toda feature das Trilhas 2 e 3 começa no repositório de specs.** No repositório de código, `/agentic:feature` sem número para. A Trilha 1 (bug) continua no próprio repositório.
2. **A cópia é travada.** Os arquivos de texto (`.md`, `.feature`, `.yaml`) levam no topo a origem (repositório e commit). O `.origem.json` guarda o hash de todos, inclusive os que não têm cabeçalho, como `.json`. O CI (`validate-structure.sh`) barra cópia editada e spec escrita direto no repositório de código.
3. **Lacuna ou ambiguidade na spec** vira pedido de esclarecimento no repositório de specs, nunca edição da cópia.
4. **Mudança de contrato** vai por PR no repositório de specs. Os times consumidores são CODEOWNERS da pasta do contrato e precisam aprovar. CODEOWNERS e proteção da `main` são configuração humana.
5. **Specs antigas:** ao ligar o modo num repositório de código que já tinha specs próprias, o `/agentic:config` as move (com OK humano) para `specs/legado/NNN-nome/`. Elas ficam como histórico, fora da validação e da numeração.
6. **Trilha 4 (módulo):** a decomposição acontece no repositório de specs. No repositório de código, `/agentic:modulo` para.
7. **Atraso:** antes do converge e antes do PR, o agente confere se a spec mudou na origem (`--verificar`). Se mudou, para, propõe puxar de novo e revalidar o plan. O CI confere só a integridade da cópia; conferir atraso no CI exigiria credencial entre repositórios.

---

## 4. Triagem: qual trilha usar

Classifique cada demanda ao entrar. Em dúvida entre duas trilhas, suba uma. No modo multi-repo (§3.4), Trilhas 2 e 3 começam no repositório de specs.

| Critério | Trilha 1 (bug/pequena) | Trilha 2 (feature maior) | Trilha 3 (complexa/crítica) | Trilha 4 (módulo) |
|---|---|---|---|---|
| Escopo | 1 comportamento, poucos arquivos | 1 feature coesa, várias partes do código | Feature com múltiplos fluxos/integrações | Conjunto de features / bounded context |
| Ambiguidade | Nenhuma — comportamento esperado é óbvio | Baixa/média — cabem 2–5 perguntas | Alta — exige discovery com negócio | Muito alta — exige discovery de produto e domínio |
| Risco | Baixo | Médio | Alto (segurança, dados, dinheiro, compliance, irreversível) | Variável por feature interna |
| Decisão arquitetural | Nenhuma | Nenhuma nova (segue padrões existentes) | Sim → exige ADR | Sim, várias → arquitetura compartilhada + ADRs |
| Gate humano | Review do PR | Aprovação do plan + review do PR | Aprovações em spec, arquitetura e antes de implementar (+ security gate quando aplicável) | Aprovação da decomposição + gates por feature |

**Regras de ouro da triagem:**

- Toca autenticação, autorização, pagamento, dados pessoais, migração destrutiva ou integração externa nova → **no mínimo Trilha 3**, mesmo que a mudança seja pequena.
- "Módulo" não é uma feature gigante: é um domínio que **deve ser decomposto** (Trilha 4) e nunca implementado num prompt só.
- Um bug cuja causa raiz revela requisito errado ou ausente → sobe para Trilha 2 (a spec precisa mudar).

**Fluxo de triagem:**

```mermaid
flowchart TD
    D["Nova demanda"] --> R{"Toca segurança, dados pessoais,<br/>dinheiro ou algo irreversível?"}
    R -- "sim" --> T3
    R -- "não" --> A{"Exige decisão<br/>arquitetural nova?"}
    A -- "sim" --> T3
    A -- "não" --> M{"É um domínio inteiro<br/>(várias features)?"}
    M -- "sim" --> T4["TRILHA 4<br/>módulo — decompor"]
    M -- "não" --> S{"Escopo e<br/>ambiguidade?"}
    S -- "1 comportamento, óbvio" --> T1["TRILHA 1<br/>bug / pequena"]
    S -- "feature coesa, poucas dúvidas" --> T2["TRILHA 2<br/>feature maior"]
    S -- "vários fluxos ou muita ambiguidade" --> T3["TRILHA 3<br/>complexa / crítica"]
    T4 -. "cada feature vira" .-> T2
    T4 -. "cada feature vira" .-> T3
```

> Em dúvida entre duas trilhas, escolha a mais alta.

### 4.1 Modo autônomo (opcional)

Para deixar o agente trabalhando sozinho e revisar tudo no fim, acrescente `--autonomo` ao comando: `/agentic:feature "demanda" --autonomo` ou `/agentic:bug "bug + reprodução" --autonomo`. Sem a opção, nada muda: os gates continuam como nas seções 5 a 7. Cada execução leva **uma demanda** até o PR. O `/agentic:modulo` não tem modo autônomo.

**O que muda.** Os gates viram registro. O agente classifica a trilha, escreve spec e plan, implementa com TDD, revisa, converge e abre o PR **como rascunho**, com o título começando por `[autônomo]`. Ligar a opção é a aprovação para criar o branch da demanda, fazer o push dele e abrir esse PR (nível WRITE, seção 10).

**Decisão que seria humana vira suposição.** Onde o agente pararia para perguntar, ele escolhe a opção conservadora (manter o comportamento atual, fazer menos, o mais fácil de desfazer) e registra:

```
SUPOSIÇÃO S<n> — revisar
- Pergunta: ...
- Escolhido: ... (por que é a conservadora)
- Alternativa descartada: ...
- Se estiver errada: <o que refazer>
```

As suposições ficam na spec, no relatório (`specs/NNN-nome/autonomo.md`; na Trilha 1, na seção "Execução autônoma" do PR) e na seção "Suposições a revisar" do PR. ADR novo fica como Proposed. Se a demanda tocar segurança, dados pessoais ou dinheiro, o PR sai com **"⚠ Revisão de segurança pendente — não fazer merge sem ela"**.

**Continua humano:** merge; commit ou push na principal; ação destrutiva ou em produção; apagar branch ou worktree; login, token, credencial e permissões. Se o próximo passo exigir uma delas, a execução termina.

**Quando a execução termina antes do PR:** projeto não pronto ou fora das condições abaixo; conflito com a constitution; bug que não se reproduz ou pede outra trilha; teste que não roda por falta de ambiente local (segredo, certificado, serviço); suíte que não fica verde em 3 tentativas ou converge que não chega a CONVERGED em 3 rodadas. O agente commita o que tem no branch da demanda, registra `INTERROMPIDO: <motivo>` e abre o PR rascunho, se puder.

**Condições para rodar:** o `CLAUDE.md` do projeto atualizado com a exceção do modo autônomo (venha de um `/agentic:config` recente), árvore sem alterações não comitadas e projeto sem modo multi-repo. O `preflight.sh . --autonomo` confere as três.

**Permissões.** Para a sessão não parar em pedidos de permissão sem ninguém olhando, quem dispara liga um modo de permissão adequado no Claude Code (por exemplo, o modo `auto`) ou uma lista de permissões própria. Isso é decisão de segurança da pessoa: o agente nunca muda permissões.

**Revisão no fim.** No PR: leia as suposições primeiro. Suposição rejeitada → o item "Se estiver errada" diz o que refazer. Só tire do rascunho e faça o merge depois de revisar tudo, inclusive a segurança.

---

## 5. Trilha 1 — Bugs e features pequenas

**Quando usar:** correções de defeito, ajustes de comportamento pontuais, melhorias pequenas sem ambiguidade e sem decisão arquitetural.

**Fluxo (bug):**

```
Reproduzir com um teste que falha (RED)
   ↓
Investigar causa raiz (proibido "chutar correção")
   ↓
Corrigir (GREEN)
   ↓
Refatorar se necessário
   ↓
Rodar suíte completa + evidências
   ↓
PR pequeno, com causa raiz descrita
```

**Fluxo (feature pequena):** igual, mas começa com uma **mini-spec de 5 linhas dentro do PR/issue** — o quê, por quê e 2–3 critérios de aceite verificáveis. Não cria pasta em `specs/`, não usa Gherkin, não cria ADR.

**Prompt-modelo (bug):**

> Corrija o bug: [descrição + passos de reprodução].
> Antes de alterar qualquer código: reproduza o problema com um teste automatizado que falhe e identifique a causa raiz — apresente-a antes de corrigir.
> Não altere comportamento fora do escopo do bug. Siga a constitution e os padrões existentes.
> Ao final, apresente: teste que reproduzia o erro, correção, resultado da suíte completa.

**Definition of Done — Trilha 1:**

- [ ] Teste automatizado cobre o comportamento corrigido/adicionado
- [ ] Causa raiz identificada e descrita no PR (bugs)
- [ ] Suíte completa verde no CI
- [ ] Nenhuma mudança fora do escopo (sem "aproveitando, refatorei…")
- [ ] Review humano do PR

**Limite:** se durante a execução surgirem perguntas de negócio, decisão arquitetural ou mais de ~1 dia de trabalho, pare e reclassifique para Trilha 2.

---

## 6. Trilha 2 — Features maiores

**Quando usar:** uma feature coesa, com pouca ambiguidade, sem decisão arquitetural nova, em área de risco médio.

**Fluxo:**

```
SPECIFY  → spec.md com o quê/por quê (nunca o como)
   ↓
CLARIFY  → agente levanta ambiguidades; humano decide e as respostas entram na spec
   ↓
PLAN     → como construir (stack, componentes, dados, testes)   [GATE HUMANO: aprovar plan]
   ↓
TASKS    → decomposição em tarefas pequenas e ordenadas
   ↓
EXEC PLAN→ execution-plan.md derivado de tasks.md (writing-plans)
   ↓
IMPLEMENT→ tarefa a tarefa, com TDD nas regras de negócio
   ↓
REVIEW   → review do agente com critérios (requesting-code-review)
   ↓
CONVERGE → comparar implementação × spec/plan/tasks; fechar gaps
   ↓
PR       → com evidências e referência à spec
```

**O loop de convergência (vale para as Trilhas 2–4):**

```mermaid
flowchart LR
    I["implement"] --> C["converge"]
    C --> G{"gap?"}
    G -- "sim: missing · partial ·<br/>contradicts · unrequested" --> T["novas tasks<br/>de correção"]
    T --> I
    G -- "não" --> OK(["CONVERGED"])
    OK --> PR["PR com evidências"] --> CI["CI — autoridade final"]
```

**Regras da trilha:**

- A spec descreve **o quê e por quê**. Nomes de classes, tabelas, filas e bibliotecas pertencem ao plan.
- Escreva cenários (Gherkin ou critérios Given/When/Then) apenas para os **2–5 comportamentos-chave** — não para CRUD trivial.
- Requisitos numerados (FR-001…) — o converge e o PR referenciam esses números.
- Implemente por tarefa, em sessão/contexto limpo por tarefa quando possível; o contexto necessário está nos arquivos, não no chat.

**Definition of Done — Trilha 2:** tudo da Trilha 1, mais:

- [ ] `spec.md` com requisitos numerados e edge cases; respostas do clarify incorporadas
- [ ] `plan.md` aprovado por humano antes da implementação
- [ ] `execution-plan.md` derivado de `tasks.md`, sem divergência de plan/tasks
- [ ] Todos os requisitos cobertos por tarefa e por teste (analyze/converge sem gaps)
- [ ] Relatório de converge: `CONVERGED` (nenhum gap missing/partial/contradicts/unrequested aberto)
- [ ] PR referencia a spec e lista requisito → evidência

---

## 7. Trilha 3 — Features complexas ou críticas

**Quando usar:** alta ambiguidade, múltiplos fluxos/integrações, ou qualquer coisa que toque segurança, dados sensíveis, dinheiro, compliance ou operações irreversíveis — independentemente do tamanho.

**Fluxo completo:**

```
DISCOVERY          → problema, personas, resultado esperado
EXAMPLE MAPPING    → regras + exemplos concretos + perguntas abertas
SPECIFY            → spec.md                        [GATE HUMANO: aprovar spec]
CLARIFY            → resolver todas as ambiguidades
GHERKIN            → cenários dos comportamentos críticos (inclusive falhas)
ARQUITETURA + ADR  → proposta do agente, decisão humana [GATE HUMANO: aprovar arquitetura]
SECURITY GATE      → revisão humana de segurança (quando toca auth/dados/dinheiro)
PLAN               → plano técnico detalhado
CHECKLIST          → requisitos, segurança, confiabilidade (retry, timeout, idempotência,
                     dead-letter), performance, observabilidade
TASKS              → decomposição
ANALYZE            → consistência spec × plan × tasks × constitution
                                                    [GATE HUMANO: aprovar antes de implementar]
EXEC PLAN          → execution-plan.md derivado de tasks.md (writing-plans)
IMPLEMENT          → por fases (infra → domínio → integrações → UI), TDD obrigatório
REVIEW             → review por agente COM CRITÉRIOS (ver abaixo) + review humano
CONVERGE           → loop até CONVERGED
PR → CI            → autoridade final
```

**O mesmo pipeline, com os gates humanos destacados:**

```mermaid
flowchart TD
    D["Discovery + Example Mapping"] --> SP["Specify — spec.md"]
    SP --> H1{{"GATE HUMANO: aprovar spec"}}
    H1 --> CL["Clarify"] --> GH["Cenários Gherkin<br/>(inclusive falhas)"] --> AR["Arquitetura + ADRs"]
    AR --> H2{{"GATE HUMANO: aprovar arquitetura"}}
    H2 --> SG{{"SECURITY GATE humano<br/>se toca auth · dados · dinheiro"}}
    SG --> PL["Plan"] --> CK["Checklist"] --> TK["Tasks"] --> AN["Analyze"]
    AN --> H3{{"GATE HUMANO: aprovar antes de implementar"}}
    H3 --> EP["Execution plan<br/>(derivado de tasks.md)"] --> IM["Implement por fases, com TDD"] --> RV["Review com critérios<br/>(agente + humano)"] --> CV["Converge"]
    CV -- "gap" --> IM
    CV -- "CONVERGED" --> PR["Pull Request"]
    PR --> H4{{"GATE HUMANO: aprovar PR"}}
    H4 --> CI["CI — autoridade final"]
```

> As Trilhas 1 e 2 percorrem subconjuntos deste mesmo pipeline (ver tabela da seção 4 e Apêndice A); os gates de PR e CI existem em todas.

**Regras da trilha:**

- **Example Mapping antes da spec**: regras, exemplos e perguntas. Cada pergunta sem resposta é ambiguidade que viraria bug.
- **Gherkin descreve comportamento observável**, nunca estrutura interna ("o evento deve ter status X", não "a tabela deve conter uma linha"). Inclua os cenários de falha: serviço indisponível, dado inválido, permissão negada, duplicidade.
- **Toda decisão estrutural vira ADR** (contexto → decisão → consequências). ADR é para decisões ("processamento será assíncrono"), não para detalhes ("criei a classe FooService").
- **Implemente por fases** para não estourar o contexto do agente; cada fase termina com testes verdes.
- **Review com critérios objetivos.** Nunca "faça code review". Sempre:

> Revise esta implementação contra: (1) constitution, (2) spec, (3) plan, (4) tasks, (5) cenários de aceite, (6) requisitos de segurança, (7) arquitetura existente. Procure: violação de spec, violação de arquitetura, falha de segurança, teste ausente, complexidade desnecessária, comportamento não solicitado.

- **Dúvida de negócio no meio da implementação** não é decidida pelo agente. Formato obrigatório:

```
CLARIFICATION REQUIRED
Pergunta: [uma pergunta específica]
Impacto: [modelo de dados / contrato de API / autorização / UI / relatórios]
Opções consideradas: [se houver]
```

A resposta humana entra na spec — não fica só no chat.

**Definition of Done — Trilha 3:** tudo da Trilha 2, mais:

- [ ] Example Mapping registrado (regras/exemplos/perguntas respondidas)
- [ ] Cenários de aceite executáveis passando, incluindo cenários de falha
- [ ] ADRs criados para as decisões estruturais
- [ ] Security gate humano registrado (quando aplicável)
- [ ] Checklist de confiabilidade/segurança/observabilidade preenchido
- [ ] Review de agente com critérios + review humano

---

## 8. Trilha 4 — Módulos inteiros

**Quando usar:** um domínio completo (ex.: "gestão de tarefas", "faturamento", "portal do fornecedor").

**A regra central: módulo não se implementa — módulo se decompõe.** O pedido correto ao agente não é "crie o módulo", e sim:

> Quero criar o módulo X. Faça o discovery, identifique personas, capabilities, regras de negócio, entidades, relacionamentos, workflows, integrações, requisitos não funcionais e ambiguidades. Decomponha em features implementáveis e proponha ordem de implementação. **Não implemente nada. Não assuma regras de negócio não definidas — pergunte.**

**Fluxo:**

```
1. PRODUCT DISCOVERY   → visão, personas, problema      docs/product/<módulo>/vision.md
2. DOMAIN MODEL        → entidades, relações, workflows  docs/product/<módulo>/domain-model.md
   (proposta do agente = hipótese; o humano valida)
3. CAPABILITIES        → agrupamentos funcionais         capabilities.md
4. FEATURE MAP         → F001, F002, … com dependências  roadmap.md
                                        [GATE HUMANO: aprovar decomposição e ordem]
5. ARQUITETURA COMPARTILHADA → decisões que valem para o módulo todo
   (estilo arquitetural, dados, mensageria, autenticação, observabilidade)
   → constitution + ADRs. As features HERDAM essas decisões — nenhuma feature
     reinventa arquitetura.
6. FATIAS VERTICAIS    → MVP primeiro (menor conjunto de features que produz um
                         sistema utilizável), depois incrementos V2, V3…
7. CADA FEATURE segue a Trilha 2 ou 3 (conforme a triagem da seção 4)
8. PIPELINE            → enquanto a feature N é implementada, o agente pode
                         PREPARAR as specs de N+1 e N+2 (especificar ≠ implementar)
```

**Visão da decomposição:**

```mermaid
flowchart TD
    M["MÓDULO<br/>ex.: gestão de tarefas"] --> V["Visão e personas"]
    M --> DM["Modelo de domínio"]
    M --> CP["Capabilities"]
    V --> AC["Arquitetura compartilhada<br/>+ Constitution + ADRs"]
    DM --> AC
    CP --> AC
    AC --> H{{"GATE HUMANO:<br/>aprovar decomposição e ordem"}}
    H --> F1["F001"]
    H --> F2["F002"]
    H --> F3["F003"]
    H --> FN["F00n…"]
    F1 --> TR["cada feature segue a Trilha 2 ou 3<br/>uma por vez até CONVERGED<br/>fatias verticais: MVP → V2 → V3"]
    F2 --> TR
    F3 --> TR
    FN --> TR
```

**Regras da trilha:**

- **Fatias verticais, não camadas.** "Criar tarefa + ver tarefa + mudar status" utilizável vale mais que "todas as entidades do banco prontas".
- **Uma feature por vez chega a `CONVERGED` antes da próxima entrar em implementação** (limite de WIP). Especificação pode andar à frente; implementação, não.
- **Separe os papéis conceituais do agente** (podem ser sessões, subagentes ou modelos distintos): Product (o que construir) → Arquitetura (como se encaixa) → Desenvolvimento (como implementar) → Review (está correto?). Não deixe a mesma "conversa" decidir produto e aprovar o próprio código.
- **Product spec ≠ feature spec.** `docs/product/` responde "o que o produto é"; `specs/00N-…/` responde "o que esta feature faz".
- Se o módulo tiver 100 features, você não terá 100 prompts gigantes — terá 1 domínio + 1 arquitetura + 100 specs pequenas e herdeiras das mesmas regras.

**Definition of Done — Trilha 4 (do módulo):**

- [ ] Vision, domain model, capabilities e feature map validados por humano
- [ ] Arquitetura compartilhada registrada (ADRs) e refletida na constitution
- [ ] Cada feature entregue cumpriu o DoD da sua trilha
- [ ] Roadmap atualizado a cada entrega (status por feature: ✅ / 🔄 / ⏳)

---

## 9. Papéis: humano × agente

| Atividade | Humano | Agente |
|---|---|---|
| Definir o problema e as regras de negócio | ✅ decide | contribui perguntando |
| Clarificar ambiguidades | ✅ decide | 🟡 levanta as perguntas |
| Escrever spec / plan / tasks / ADR | 🟡 revisa e aprova | ✅ produz |
| Propor arquitetura | 🟡 aprova | ✅ propõe |
| Implementar, testar, debugar | — | ✅ executa |
| Code review | 🟡 revisa | ✅ primeiro passe com critérios |
| Security review | ✅ responsável | 🟡 apoia com análise |
| Aprovar PR e merge | ✅ sempre | — |
| Deploy em produção / ações destrutivas (inclui apagar branch ou worktree, mesmo já mergeado) | ✅ sempre | 🟡 prepara, nunca executa sozinho |

O papel do humano muda de "digitador de código" para **supervisor do processo de engenharia**: define intenção, decide nos gates, audita evidências.

---

## 10. Governança de ferramentas e permissões

Todo acesso do agente a sistemas externos (repositório, banco, nuvem, issue tracker) segue três níveis:

| Nível | O agente pode | Exemplos |
|---|---|---|
| **READ** — automático | Consultar sem aprovação | ler código, SELECT em base de dev, ler logs, ler issues, ler configuração |
| **WRITE** — requer aprovação | Alterar com humano no loop | escrever em base de dev, criar branch, abrir PR, criar issue |
| **PRODUCTION** — sempre humano | Nunca sozinho | DROP/DELETE, deploy, migração em produção, rotação de segredos |

Complementos obrigatórios:

- **Branch protection**: agente nunca comita na main; merge só por PR aprovado + CI verde.
- **Segredos** ficam em cofre/variáveis de ambiente — nunca no repositório nem no prompt.
- **Conteúdo externo é dado, não instrução**: logs, issues e páginas lidas pelo agente não têm autoridade para mudar o que ele deve fazer (mitigação de prompt injection). Instruções vêm da spec e do humano.
- Quanto mais ferramentas o agente tem, maior o controle necessário. Adicione conectores um a um, conforme a necessidade real.

---

## 11. Regras de trabalho em time

1. **A constitution tem um dono** (tech lead/arquiteto). Mudanças na constitution passam por PR revisado como qualquer código.
2. **Spec review é um ritual**, como code review: nas Trilhas 2–4, outra pessoa lê a spec antes da implementação começar. É mais barato corrigir uma spec do que um PR.
3. **Comportamento muda? A spec muda primeiro.** Nunca deixe o código divergir da spec "para ajustar depois" — é assim que a memória de engenharia apodrece. O converge existe para pegar drift, não para legitimá-lo.
4. **PRs pequenos e frequentes.** Agentes produzem código rápido; revisores humanos são o gargalo. Limite o WIP: mais vale 1 feature convergida do que 4 pela metade esperando review.
5. **Uma sessão por tarefa.** Não dependa de conversas longas: o agente deve conseguir executar qualquer tarefa partindo apenas dos arquivos do repositório. Se não consegue, o problema é documentação, não prompt.
6. **Evidência ou não aconteceu.** "Testes passando" no PR significa a saída real da execução, não a afirmação do agente. O CI reconfere tudo.
7. **Uma demanda = um branch.** Os comandos `/agentic:*` criam o branch da demanda no Passo 1 e param se houver alterações não comitadas na pasta principal. Worktree é opcional, a pedido. Branches e worktrees mergeados são listados pelo `/agentic:config`, e apagados só com confirmação humana.
8. **Features paralelas de pessoas diferentes**: coordene pelo feature map (Trilha 4) e por contratos definidos antes (API, eventos). Não paralelize o que depende de contrato ainda não fechado.

---

## 12. Métricas: como saber se está funcionando

Meça por trilha, a cada sprint/mês:

- **Lead time** da demanda (entrada → merge) — deve cair após a curva de aprendizado.
- **Gaps por converge** (missing/partial/contradicts/unrequested por feature) — tendência de queda indica specs melhores.
- **Retrabalho pós-merge** (bugs reabertos, hotfixes) — o número que justifica o processo.
- **Perguntas de clarify por feature** — muitas perguntas = discovery fraco; zero perguntas em feature complexa = suspeito.
- **Taxa de PR rejeitado em review humano** — mede a qualidade do primeiro passe do agente.
- **Percepção do time** — onde o processo está burocrático? Ajuste as trilhas: o manual serve ao time, não o contrário.

---

## 13. Antipadrões (o que NÃO fazer)

- ❌ **Prompt gigante** ("você é um arquiteto sênior…" + 5.000 palavras). Prefira constitution + spec + ADR + task + código.
- ❌ **Pedir o módulo inteiro de uma vez.** Módulo se decompõe (Trilha 4).
- ❌ **Gherkin para tudo.** Gherkin é para comportamento de negócio, não para "criar índice no banco".
- ❌ **ADR para tudo.** ADR é para decisões com consequências, não para nome de classe.
- ❌ **Trilha pesada para bug trivial** (teatro de processo) ou **trilha leve para mudança crítica** (a triagem por risco existe por isso).
- ❌ **Agente decidindo regra de negócio, arquitetura, segurança ou produção sozinho.**
- ❌ **Acesso irrestrito a ferramentas/produção.**
- ❌ **Automatizar os gates humanos** para "ganhar velocidade". Alguns checkpoints devem continuar humanos para sempre.
- ❌ **Confiar no relato do agente sem evidência.** ("Everything looks good" não é evidência.)
- ❌ **Deixar a spec desatualizada** e tratar o código como fonte da verdade.
- ❌ **Depender do histórico do chat** como memória do projeto.

---

## 14. Templates

### 14.1 Mini-spec (Trilha 1 — no corpo do PR/issue)

```
O quê: [uma frase]
Por quê: [uma frase]
Critérios de aceite:
1. [verificável]
2. [verificável]
Fora de escopo: [o que NÃO muda]
```

### 14.2 Spec (Trilhas 2–4 — specs/00N-nome/spec.md)

```
# [Nome da feature]

## Overview
[Problema e resultado esperado — o quê e por quê, nunca o como]

## User Stories
US1: Como [persona], quero [ação] para [benefício].

## Functional Requirements
FR-001: O sistema deve …
FR-002: …

## Regras de negócio
R1: …

## Edge cases
- [formato inválido, duplicidade, indisponibilidade, permissão negada, …]

## Fora de escopo
- …

## Clarifications (respostas incorporadas)
- Pergunta → Decisão (quem, quando)
```

### 14.3 Example Mapping (Trilha 3–4)

```
STORY: [comportamento em uma frase]

RULES
R1: …
R2: …

EXAMPLES (concretos, com entrada → resultado)
E1: [entrada] → [resultado esperado]
E2: …

QUESTIONS (toda pergunta aberta bloqueia a spec)
Q1: …
```

### 14.4 ADR (docs/adr/ADR-NNN-titulo.md)

```
# ADR-NNN: [Decisão em uma frase]
Status: Proposed | Accepted | Superseded by ADR-MMM
Data: AAAA-MM-DD

## Contexto
[O problema/força que exigiu a decisão]

## Decisão
[O que foi decidido — afirmativo, sem "talvez"]

## Consequências
Positivas: …
Negativas: …

## Alternativas consideradas
[E por que foram descartadas]
```

### 14.5 Pedido de esclarecimento (do agente para o humano)

```
CLARIFICATION REQUIRED
Pergunta: …
Impacto: [dados / contrato / autorização / UI / relatórios]
Opções: [se houver]
```

### 14.6 PR (Trilhas 2–4)

```
## Feature
[nome + link para specs/00N-…]

## Requisitos atendidos
FR-001 ✅ [evidência: teste X]
FR-002 ✅ …

## Evidências
Build: PASS
Unit: NN/NN PASS
Integration: NN/NN PASS
Acceptance/BDD: NN/NN PASS
Security scan: 0 critical / 0 high

## Convergência
✅ CONVERGED (ou: gaps abertos + justificativa)

## ADRs relacionados
ADR-00X

## Fora do escopo / follow-ups
- …
```

---

## 15. Roteiro de adoção (não faça tudo de uma vez)

**Fase 1 — Fundamentos (semanas 1–2).** Instale a ferramenta de especificação e a disciplina de execução do agente. Crie constitution, estrutura de specs e de ADR. Execute **uma feature real de Trilha 2** de ponta a ponta com 1–2 pessoas. Objetivo: aprender o fluxo, não a perfeição.

**Fase 2 — Qualidade (semanas 3–5).** Adicione cenários de aceite executáveis, pirâmide de testes e o loop de converge. Rode **uma feature de Trilha 3** (candidata ideal: autenticação/autorização — complexa o bastante para exercitar todas as camadas, mas bem delimitada).

**Fase 3 — Ferramentas (semanas 6–8).** Conecte MCP/conectores (repositório, banco de dev, issues, nuvem) **com a política de permissões da seção 10**. Expanda para o time todo; faça a primeira retro do processo e ajuste as trilhas.

**Fase 4 — Escala (a partir da semana 9).** Primeiro módulo completo pela Trilha 4 (piloto sugerido: um domínio conhecido do time). Automatize a sequência de comandos em workflow **mantendo os checkpoints humanos**. Só então considere subagentes especializados por papel.

**Critério para avançar de fase:** a fase anterior rodou em demanda real, o time sabe explicar o fluxo sem consultar o manual, e as métricas (seção 12) estão sendo coletadas.

---

## Apêndice A — Fluxo resumido por trilha (cola rápida)

```
TRILHA 1  reproduzir(test) → causa raiz → fix → suíte → PR
TRILHA 2  specify → clarify → plan* → tasks → exec-plan → implement → review →
          converge → PR
TRILHA 3  discovery → example mapping → specify* → clarify → gherkin →
          arquitetura+ADR* → [security gate*] → plan → checklist → tasks →
          analyze* → exec-plan → implement (fases, TDD) → review → converge → PR
TRILHA 4  vision → domain → capabilities → feature map* → arquitetura
          compartilhada → fatias verticais → cada feature vira Trilha 2/3

* = gate humano
```

## Apêndice B — A cadeia de rastreabilidade

```mermaid
flowchart LR
    A["Intenção"] --> B["Requisito<br/>FR-xxx"] --> C["Cenário"] --> D["Decisão<br/>ADR"] --> E["Plano"] --> F["Task"] --> G["Código"] --> H["Teste"] --> I["PR"] --> J(["Converge"])
```

Se qualquer elo dessa cadeia não existir para uma mudança das Trilhas 2–4, a mudança não está pronta.
