# ONBOARDING — Agentic Development (dev novo no time)

Bem-vindo! Este roteiro te deixa operacional no nosso processo de desenvolvimento com agentes. Tempo estimado: **meio dia de setup + 1 dia de exercício guiado**. Siga na ordem e não pule as validações — cada ✅ confirma que o passo anterior funcionou.

## Como funciona aqui (2 minutos de contexto)

Nós não pedimos código direto para a IA. Toda demanda segue uma **trilha** conforme porte e risco (bug/pequena → maior → complexa → módulo), com especificação, plano, tarefas, implementação com TDD, convergência e PR com evidências. O agente decide *como* implementar; humanos decidem regras de negócio, arquitetura e segurança. A referência completa é `docs/agentic-manual.md` — leia as seções 1, 2 e 4 antes do exercício; o resto você consulta quando precisar.

---

## Passo 1 — Instale as ferramentas (≈ 30 min)

### 1.1 Claude Code

```bash
# macOS / Linux / WSL
curl -fsSL https://claude.ai/install.sh | bash

# Windows PowerShell
irm https://claude.ai/install.ps1 | iex
```

Depois rode `claude` e faça login com sua **conta corporativa**.

**✅ Valide:** `claude --version` imprime a versão e `claude doctor` não mostra erros.

### 1.2 uv + Spec Kit

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh        # (Windows: irm https://astral.sh/uv/install.ps1 | iex)
uv tool install specify-cli                             # use a versão homologada pelo tech lead, se indicada
```

**✅ Valide:** `uv --version` e `specify self check` respondem sem erro.

### 1.3 Plugin Superpowers

Dentro de uma sessão `claude`:

```
/plugin install superpowers@claude-plugins-official
```

**✅ Valide:** `/plugin` lista `superpowers` como instalado.

> Algo falhou? Consulte "Solução de problemas comuns" no `SETUP.md` ou chame o tech lead. Não siga adiante com validação vermelha.

---

## Passo 2 — Clone e valide o repositório (≈ 10 min)

```bash
git clone <URL-DO-REPO-DE-TREINO>    # peça a URL ao tech lead (repo agentic-training)
cd <repo>
./scripts/validate-structure.sh
claude plugin marketplace add lucere-dev/agentic-development   # uma vez por máquina
claude plugin install agentic@agentic-development --scope project   # uma vez por clone
```

> Importante: clone o **repo de treino indicado pelo tech lead** — não o repositório-template cru. O repo de treino já foi preparado (estrutura + `specify init` + constitution preenchida); você não monta nada, só valida. Se rodar o script num clone do template sem preparação, ele reprova de propósito — é o guard-rail funcionando.

**✅ Valide:** a saída termina com `ESTRUTURA OK`, e numa sessão `claude` os comandos `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` aparecem.

Agora conheça os arquivos que mandam em tudo:

| Arquivo | O que é |
|---|---|
| `CLAUDE.md` (raiz) | Instruções permanentes do agente — você quase nunca precisa "prompt de contexto": está aqui |
| `.specify/memory/constitution.md` | Regras invioláveis do projeto |
| `docs/agentic-manual.md` | O processo (as 4 trilhas) |
| `specs/000-exemplo-favoritar-itens/` | Uma feature completa especificada, para você ver o padrão |
| `templates/` | Modelos prontos (mini-spec, example mapping, clarification) |
| `.github/PULL_REQUEST_TEMPLATE.md` | O que todo PR precisa apresentar |

Leia `specs/000-exemplo-favoritar-itens/spec.md` de ponta a ponta — é o seu gabarito de "como uma spec boa se parece".

---

## Passo 3 — Exercício guiado A: Trilha 2 (≈ meio dia)

Você vai refazer a feature-exemplo **Favoritar itens** no repo de treino, do zero, usando o processo real. Os prompts prontos estão em `SETUP.md`, Fase D — em resumo:

1. `claude` na raiz do repo
2. `/speckit.specify` com a descrição da feature (copie do SETUP.md, Fase D1)
3. `/speckit.clarify` → responda às perguntas do agente (respostas de referência estão no exemplo)
4. `/speckit.plan` → **pare e peça revisão do plan a um colega/tech lead** (este é o gate humano)
5. `/speckit.tasks` → confira se todo FR tem task
6. `/speckit.implement` → observe o agente trabalhar com TDD; intervenha se ele sair do escopo
7. `/speckit.converge` → feche os gaps até `CONVERGED`
8. Abra o PR e preencha o template com as evidências reais

**✅ Valide (com o tech lead):** para cada FR da sua spec, você consegue apontar a task e o teste que o cobre; o CI passou; o converge terminou `CONVERGED`.

## Passo 4 — Exercício guiado B: Trilha 1 (≈ 1–2 h)

O tech lead vai introduzir (ou apontar) um bug no repo de treino. Conduza:

1. Peça ao agente para **reproduzir o bug com um teste automatizado que falhe** — antes de qualquer correção
2. Exija a **causa raiz** por escrito
3. Só então: corrigir → suíte completa verde → PR pequeno com a causa raiz descrita

**✅ Valide:** o PR contém o teste de reprodução, a causa raiz e nenhuma mudança fora do escopo.

---

## Passo 5 — Regras que você precisa saber de cor

1. **Nunca peça código antes de especificar** (exceto Trilha 1, que tem mini-spec no PR).
2. **Dúvida de negócio não se decide — se pergunta**, no formato `CLARIFICATION REQUIRED` (template em `templates/clarification.md`). A resposta entra na spec.
3. **Toca autenticação, autorização, pagamento, dados pessoais ou migração destrutiva → é Trilha 3**, por menor que pareça.
4. **Evidência ou não aconteceu:** "testes passando" = saída real da execução no PR, e o CI reconfere.
5. **O agente nunca comita na main** e nunca executa ação destrutiva/produção — isso é sempre humano.
6. **Uma sessão por tarefa:** o contexto vive nos arquivos do repo, não no histórico do chat.

## Critério de habilitação

Você está liberado para demandas reais quando: os dois exercícios foram validados pelo tech lead, você sabe classificar uma demanda nas 4 trilhas (o tech lead vai te dar 5 demandas de exemplo para triar) e sabe explicar a cadeia de rastreabilidade (Apêndice B do manual) sem consultar. Em caso de dúvida no dia a dia: primeiro o manual, depois o tech lead.
