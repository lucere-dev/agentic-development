# ADR-003: Separar o kit do conteúdo que vai para os projetos (pasta `payload/`)

Status: Proposed
Data: [AJUSTAR: data da aprovação]
Decisores: [AJUSTAR: nomes]

> ADR do kit (repositório-template). Não é copiado para os projetos.

## Contexto

Este repositório faz dois papéis ao mesmo tempo, e as duas coisas ficam lado a lado na raiz:

- **Payload**: o que vai para cada projeto pelo `adopt.sh` ou pelo "Use this template": `CLAUDE.md`, `docs/agentic-manual.md`, `templates/`, `.claude/skills/`, `specs/000-exemplo-*`, ADR-000/001, `.github/` e os esqueletos `docs/architecture/overview.md` e `docs/product/README.md`.
- **Kit**: o desenvolvimento e a distribuição do próprio kit: `README.md`, `SETUP.md`, `ADOPTION.md`, `ONBOARDING.md`, `docs/process/`, os ADRs do kit, `templates/constitution-seed.md` e `scripts/adopt.sh`.

A fronteira entre os dois papéis existe só como uma lista (`MANIFEST`) dentro do `adopt.sh`. Isso já causou problemas concretos:

1. O CI do kit rodava a validação no modo projeto e falhava em todo push com ".specify/ ausente". O workflow é o mesmo arquivo nos dois papéis, e a correção depende de o repositório estar marcado como template.
2. O `CLAUDE.md` da raiz é o dos projetos. Um agente trabalhando no kit recebe instruções que não se aplicam aqui, como ler `.specify/memory/constitution.md`, que não existe, e trabalha como se houvesse Spec Kit.
3. Arquivos copiados não podem apontar para arquivos só do kit. O manual e o ROADMAP precisam escrever "ADR-002 do kit" e "docs/process do repositório-template" em vez de usar links.
4. O `ROADMAP.md` é ao mesmo tempo o roadmap do kit e o roadmap copiado para cada projeto.
5. Os esqueletos de projeto, com placeholders `[AJUSTAR]`, aparecem na raiz como se fossem documentos do kit.
6. A raiz tem cinco documentos de entrada, cada um para um público diferente, sem indicação de qual é para quem.

Cada nova melhoria aumenta esse atrito. O modo multi-repo, por exemplo, vai acrescentar mais conteúdo dos dois lados.

## Decisão

Separar fisicamente os dois papéis:

```
agentic-development/            ← kit (raiz)
├── CLAUDE.md                   ← instruções para quem desenvolve o KIT
├── README.md · SETUP.md · ADOPTION.md · ONBOARDING.md
├── ROADMAP.md                  ← roadmap do kit
├── docs/
│   ├── adr/                    ← ADRs do kit (002, 003, …)
│   └── process/                ← designs e planos das melhorias do kit
├── scripts/
│   ├── adopt.sh                ← copia payload/ inteiro para o projeto
│   └── validate-structure.sh   ← cópia de payload/scripts (modo kit)
├── templates/constitution-seed.md
├── .github/workflows/          ← CI do kit: valida a raiz (kit) e payload/ (projeto)
└── payload/                    ← espelho exato da raiz de um projeto
    ├── CLAUDE.md · ROADMAP.md (roadmap do projeto)
    ├── .claude/skills/ · .github/ · templates/ · scripts/
    ├── docs/agentic-manual.md · docs/adr/ADR-000, ADR-001 · docs/architecture/ · docs/product/
    └── specs/000-exemplo-favoritar-itens/
```

- O `adopt.sh` copia `payload/` inteiro, mantendo a regra atual de gerar `.kit` quando o arquivo já existe. A lista `MANIFEST` deixa de existir: o que está em `payload/` vai para o projeto, e o resto não vai.
- O CI do kit valida a raiz no modo `kit` e `payload/` como projeto (com uma constitution de teste). O workflow que vai para os projetos fica em `payload/.github/` e roda sempre no modo projeto, sem detectar se o repositório é template.
- Projeto novo (greenfield) nasce por script: um repositório vazio mais o `adopt.sh`, o mesmo caminho do brownfield. O "Use this template" deixa de ser o caminho recomendado.
- Arquivos dentro de `payload/` só podem apontar para arquivos dentro de `payload/`. O CI verifica isso.
- Projetos já adotados não mudam: os caminhos dentro do projeto continuam os mesmos.

## Consequências

**Positivas**
- A fronteira passa a ser visível na árvore de pastas.
- Cada papel tem o seu `CLAUDE.md`, o seu ROADMAP e o seu CI.
- Acabam os remendos "do kit" nas referências.
- O `adopt.sh` fica mais simples.
- Um caminho único de instalação (script) para projetos greenfield e brownfield.

**Negativas**
- Uma migração grande de uma vez: mover cerca de 25 arquivos, reescrever README, SETUP e ADOPTION e ajustar os links internos.
- Os comandos `/feature`, `/bug` e `/modulo` deixam de carregar nas sessões abertas na raiz do kit, porque passam a estar em `payload/.claude/`. Para testá-los é preciso abrir uma sessão em `payload/` ou num repositório de treino.
- Perde-se o atalho "Use this template" do GitHub. Usar o botão passaria a trazer o kit inteiro junto.
- O `validate-structure.sh` passa a existir duas vezes (na raiz e em `payload/`). O CI precisa garantir que as duas cópias são iguais, ou a raiz chama a de `payload/`.

## Alternativas consideradas

- **Manter a estrutura e só dar ao kit um `CLAUDE.md` próprio**: o `CLAUDE.md` dos projetos passaria a ser `templates/CLAUDE.project.md`, renomeado pelo `adopt.sh`. É barato e resolve só o problema 2. Os problemas 1 e 3 a 6 continuam, e a fronteira continua sendo uma lista.
- **Dois repositórios** (`agentic-kit` para desenvolvimento e documentação, `agentic-template` só com o payload): mantém o "Use this template" limpo. O custo é sincronizar os dois, porque toda melhoria vira dois PRs e há risco de um ficar desatualizado em relação ao outro. Para um time pequeno, o atrito supera o ganho.
- **Manter tudo como está**: o custo cresce a cada melhoria, e o erro do CI e o `CLAUDE.md` que não se aplica ao kit tendem a se repetir.

## Pontos para decisão humana

1. Nome da pasta: `payload/` (proposto), `projeto/` ou `template/`.
2. Abandonar o "Use this template" como caminho greenfield (proposto) ou manter as duas formas.
3. Momento: depois do merge do PR #1 e antes da melhoria de paralelismo (proposto), porque cada melhoria nova aumenta o custo da mudança.
