# Templates fundidos e specs antigas sem execution-plan (K6 e K7 do piloto) — design

> Status: **aprovado pelo humano em 2026-12-02**. Plano: `docs/process/2026-12-02-templates-e-specs-antigas-plan.md`.

## Por quê

Os dois problemas apareceram no piloto, no Project, em 2026-12-02, ao rodar o `/agentic:config` num projeto que já usava o processo antigo.

- **K6.** O `adopt.sh` trata `docs/agentic-manual.md`, `templates/*`, `scripts/*` e a feature-exemplo como arquivos do kit (grupo SUBSTITUIR). Com o OK da pessoa, eles são trocados por inteiro. O Project perdeu assim dois acréscimos próprios:
  - a linha "Nota de versão" do `templates/mini-spec.md` (ADR-059 do projeto);
  - a regra 8 do manual.

  Templates de documento são o lugar natural para um projeto acrescentar campos, e hoje não há como fazer isso sem perder o acréscimo na próxima atualização.
- **K7.** O `validate-structure.sh` avisa `tasks.md sem execution-plan.md` em cada spec. O `execution-plan.md` só existe a partir da hierarquia Spec Kit × Superpowers. No Project, as 49 specs anteriores à adoção geraram 49 avisos, e esse barulho esconde os avisos de verdade.

## Decisões humanas (2026-12-02)

- **K6-A:**
  - os templates de documento passam a ser **fundidos**, como o `CLAUDE.md`;
  - o manual e os scripts continuam **substituídos**, mas o config lista antes o que o projeto perderia e sugere onde guardar cada regra (constitution ou `CLAUDE.md`).
- **K7-A, com a C como reserva:**
  - o projeto registra a partir de qual spec o `execution-plan.md` vale, e o `validate-structure` só cobra dali em diante;
  - sem esse registro, os avisos viram **um só**, com a contagem.

## Abordagens consideradas

- **K6:**
  - **A (escolhida):** templates fundidos; manual e scripts substituídos, com a lista do que se perde.
  - **B:** tudo substituído, só com o aviso. O projeto continuaria sem onde customizar um template.
  - **C:** pasta de sobreposição `templates/projeto/`. Mexe em todas as skills que leem templates; é complexidade demais para o ganho.
- **K7:**
  - **A (escolhida):** marcador explícito do início da exigência.
  - **B:** dispensar specs com `converge.md` ou `pr.md`. É uma heurística: as specs 003 a 012 do Project não têm nenhum dos dois.
  - **C:** um aviso agregado. Entra como reserva para projeto sem o marcador.

## Como fica

### K6 — `adopt.sh` e `/agentic:config`

- **`adopt.sh`, função `kit_owned`.** Os templates de documento saem da lista. Continuam do kit:
  - `docs/agentic-manual.md`;
  - `scripts/*`;
  - `specs/000-exemplo-favoritar-itens/*`;
  - `templates/acompanhamento-visual.html`, que é uma ferramenta do kit (o painel), não um modelo de documento.

  `templates/spec-template.md`, `mini-spec.md`, `example-mapping.md` e `clarification.md` entram no grupo FUNDIR. A versão do kit fica ao lado, como `.kit`, e o merge segue as regras de sempre: preservar o projeto e acrescentar o que falta.
- **`/agentic:config`, Passo 2, grupo SUBSTITUIR.** Antes de pedir o OK de cada arquivo, o agente lista as linhas que existem só na versão do projeto (`git diff --no-index <arquivo> <arquivo>.kit`, linhas que saem). Para cada uma, mostra uma de três saídas:
  - é uma regra do projeto → propõe levá-la à constitution ou ao `CLAUDE.md`, que são do projeto, antes de substituir;
  - é correção de defeito do kit → vira PR para o kit (foi o caso do `new-feature.sh`, K5);
  - é sobra de uma versão antiga do kit → pode sair.

  A substituição só acontece depois dessa lista e do OK.
- **Manual (§3) e README:** uma linha cada sobre o que é do kit (substituído) e o que é do projeto (fundido).

### K7 — `.agentic/adocao.json` e `validate-structure.sh`

- **Marcador:** `.agentic/adocao.json` com `{ "execution_plan_desde": "NNN" }`. Ele é do projeto, versionado.
- **Quem grava:** o `adopt.sh`, só se o arquivo não existir. O `NNN` é a última spec numerada do projeto mais um, ignorando `specs/000-*` e `specs/legado/`, com conta em decimal (`10#`, lição do K5).
  - Sem spec nenhuma, o marcador fica `"001"`.
  - O script imprime a linha `execution-plan.md exigido a partir da spec NNN (.agentic/adocao.json)`.

  Rodar o config de novo não muda o marcador.
- **`validate-structure.sh`:**
  - com o marcador, só cobra `execution-plan.md` nas specs de número igual ou maior;
  - sem o marcador (projeto adotado antes desta versão que não rodou o config de novo), junta tudo num aviso só: `N spec(s) com tasks.md sem execution-plan.md: 003, 004, … (rode /agentic:config para registrar as anteriores à adoção)`.

  As demais checagens do `execution-plan.md` (plano órfão, plano sem `Txxx`) continuam valendo para todas as specs.
- **Modo kit:** o payload não ganha marcador. A feature-exemplo `000` já tem `execution-plan.md`.

### Plugin

`1.7.2` → `1.8.0`. Num projeto já adotado, as mudanças só chegam quando alguém roda `/agentic:config` de novo.

## Fora do escopo

- Separar a regra 8 do manual do Project, ou devolver a linha da mini-spec: isso é decisão e trabalho no próprio Project.
- Mudar o formato do `execution-plan.md`.

## Foco de revisão

1. **Specs `008`/`009`/`052`** no cálculo do marcador e na comparação do `validate-structure` (decimal).
2. **Projeto com `specs/legado/` e `specs/000-*`:** ficam fora do cálculo.
3. **Re-execução do `adopt.sh`:** não reescreve o marcador nem gera `.kit` para ele.
4. **Template fundido igual ao do kit:** continua sem `.kit` (comportamento atual de arquivos iguais).
5. **`templates/acompanhamento-visual.html`** continua no grupo SUBSTITUIR.
