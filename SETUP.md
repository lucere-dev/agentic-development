# SETUP — Montagem da estrutura de Agentic Development (nível corporativo)

**Público:** quem vai montar e manter a estrutura (tech lead / arquiteto).
**Objetivo:** ao final, você terá um **repositório-template corporativo** que qualquer dev clona e usa sem precisar decidir nada de processo — com validação automática que impede esquecimentos.
**Para o dev novo:** entregue apenas o `ONBOARDING.md` (ele referencia este arquivo quando necessário).

> Comandos de instalação conferidos na documentação oficial em ago/2026. Antes de rodar em escala, releia a doc oficial — versões e flags mudam.

---

## Visão geral do que será montado

```
NÍVEL CORPORATIVO (você faz 1 vez)
│
├── A. Máquina de referência com as ferramentas instaladas e validadas
├── B. Repositório-template "agentic-template" no seu Git corporativo
│      (estrutura + constitution + templates + CLAUDE.md + validação em CI)
├── C. Piloto: instanciar o template num projeto real e rodar o cenário-exemplo
└── D. Rollout: onboarding padronizado por dev + auditoria contínua

NÍVEL PROJETO (cada novo repositório)
│
└── Criar repo vazio → <kit>/scripts/adopt.sh → specify init → colar constitution
     → rodar ./scripts/validate-structure.sh → começar a trabalhar

NÍVEL DEV (cada pessoa nova)
│
└── ONBOARDING.md (instala ferramentas → clona → valida → exercício guiado)
```

---

## FASE A — Ferramentas na máquina (≈ 30 min)

Faça primeiro na sua máquina. Depois, o `ONBOARDING.md` repete isso para cada dev.

### A1. Claude Code (o agente)

Pré-requisitos: macOS 13+/Windows 10 1809+/Ubuntu 20.04+, 4 GB RAM, conta Claude Pro/Max/Team/Enterprise (o plano gratuito não inclui Claude Code).

```bash
# macOS / Linux / WSL
curl -fsSL https://claude.ai/install.sh | bash

# Windows PowerShell
irm https://claude.ai/install.ps1 | iex
```

Autentique: rode `claude` em qualquer pasta e siga o login no navegador (conta corporativa).

**✅ Validação:**

```bash
claude --version    # deve imprimir a versão, ex.: 2.x.x (Claude Code)
claude doctor       # diagnóstico: instalação e settings sem erros
```

*Corporativo:* padronize o canal de release em `settings.json` gerenciado (`"autoUpdatesChannel": "stable"`) para o time inteiro rodar a mesma versão.

### A2. uv (gerenciador Python — pré-requisito do Spec Kit)

Pré-requisito adicional: Python 3.11+ e Git.

```bash
# macOS / Linux / WSL
curl -LsSf https://astral.sh/uv/install.sh | sh

# Windows PowerShell
irm https://astral.sh/uv/install.ps1 | iex
```

**✅ Validação:** `uv --version`

### A3. Spec Kit (a máquina de estados do processo)

```bash
# fixe uma versão (recomendado em ambiente corporativo — troque vX.Y.Z pela release atual)
uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@vX.Y.Z

# ou, sem fixar versão:
uv tool install specify-cli
```

**✅ Validação:**

```bash
specify self check   # confirma instalação e informa se há versão mais nova
```

*Corporativo:* registre no template (seção B) qual versão do Spec Kit é a homologada. Todos usam a mesma; upgrades são testados por você antes.

### A4. Superpowers (disciplina de execução do agente)

Dentro de uma sessão do Claude Code (`claude`):

```
/plugin install superpowers@claude-plugins-official
```

**✅ Validação:** rode `/plugin` e confirme que `superpowers` aparece como instalado; peça ao agente "liste suas skills de TDD e debugging" e confirme que cita red-green-refactor e systematic-debugging.

### A5. Checklist de saída da Fase A

- [ ] `claude --version` e `claude doctor` OK
- [ ] `uv --version` OK
- [ ] `specify self check` OK
- [ ] Plugin superpowers listado no `/plugin`
- [ ] Login feito com a conta corporativa

---

## FASE B — Repositório-template corporativo (≈ 2–4 h, uma vez)

O template é o "mastigado": o dev não cria estrutura, não escreve constitution do zero, não inventa prompt. Ele **herda** tudo.

### B1. Crie o repositório

No seu Git corporativo (GitHub/GitLab/Azure DevOps), crie `agentic-template` e copie para dentro dele **todo o conteúdo deste kit**:

```
agentic-template/                 ← raiz = o KIT (ADR-003)
├── README.md                     ← o que é e como instalar num projeto
├── ROADMAP.md                    ← evolução do processo por horizontes (workflows do Spec Kit etc.)
├── SETUP.md                      ← este arquivo
├── ADOPTION.md                   ← adoção em projeto existente
├── ONBOARDING.md                 ← roteiro do dev novo
├── CLAUDE.md                     ← instruções do agente para quem MANTÉM o kit
├── docs/
│   ├── adr/                      ← ADRs do kit (não vão para os projetos)
│   └── process/                  ← designs e planos das melhorias do kit
├── templates/constitution-seed.md ← constitution inicial (base do /speckit.constitution)
├── scripts/
│   ├── adopt.sh                  ← instala payload/ num projeto (novo ou existente)
│   └── validate-kit.sh           ← valida o kit, o payload e o adopt.sh (CI do kit)
├── .github/                      ← PR template e CI do próprio kit
├── .claude-plugin/marketplace.json ← marketplace agentic-development (ADR-004)
├── plugins/agentic/              ← plugin com /agentic:feature, /agentic:bug, /agentic:modulo
└── payload/                      ← TUDO o que vai para cada projeto, como fica lá
    ├── CLAUDE.md                 ← instruções permanentes do agente no projeto (o "mastigado")
    ├── docs/
    │   ├── agentic-manual.md     ← manual do processo (4 trilhas)
    │   ├── architecture/overview.md  ← esqueleto a preencher por projeto
    │   ├── adr/
    │   │   ├── ADR-000-template.md
    │   │   └── ADR-001-adotar-agentic-development.md   ← exemplo real preenchido
    │   └── product/README.md     ← usado na Trilha 4
    ├── specs/000-exemplo-favoritar-itens/   ← cenário-exemplo COMPLETO (spec, plan,
    │                                          tasks, execution-plan, scenarios.feature)
    ├── templates/                ← spec, mini-spec, example mapping, clarification,
    │                               acompanhamento visual
    ├── scripts/
    │   ├── validate-structure.sh ← valida a estrutura do projeto (local e no CI)
    │   └── new-feature.sh        ← cria specs/NNN-nome/ já com templates
    ├── .claude/settings.json     ← liga o plugin agentic (comandos /agentic:*)
    └── .github/                  ← PR template, issue template, CI validate-structure
```

Não é preciso marcar o repositório como "Template repository": os projetos recebem o processo pelo `scripts/adopt.sh`, que copia só a pasta `payload/` (ADR-003 do kit).

**✅ Validação:** `./scripts/validate-kit.sh` deve terminar com `KIT OK`.

### B2. Ajuste a constitution-seed para a SUA empresa

Abra `templates/constitution-seed.md`. Ela vem com regras universais + espaços `[AJUSTAR: ...]`. Preencha os ajustes (padrões da empresa, política de branch, ferramentas homologadas). Regra de qualidade: **toda regra deve ser objetiva e verificável** — se não dá para dizer "cumpriu/não cumpriu" olhando o código, reescreva.

### B3. Proteções corporativas no Git (parte do "não ocorrer falhas")

Configure no template e replique em cada projeto (no GitHub, via Settings → Branches ou rulesets da organização):

- [ ] Branch `main` protegida: proibido push direto (inclusive admins)
- [ ] PR obrigatório com ≥ 1 aprovação humana
- [ ] Status check obrigatório: no kit, `validate-kit`; em cada projeto, `validate-structure` + build/testes do projeto
- [ ] `CODEOWNERS`: constitution, ADRs e workflows de CI exigem aprovação do tech lead
- [ ] Segredos apenas em cofre/secret manager — ative secret scanning se disponível

**✅ Validação:** tente dar push direto na main (deve falhar) e abra um PR removendo `docs/adr/` (o CI deve reprovar).

### B4. Registre a decisão

O kit já traz `payload/docs/adr/ADR-001-adotar-agentic-development.md` preenchido — revise, ajuste nomes/datas e aprove. Ele é ao mesmo tempo a decisão registrada e o exemplo vivo de como se escreve um ADR.

---

## FASE C — Instanciar num projeto (≈ 30 min por projeto)

### C1. Criar o repositório do projeto

```bash
# crie o repositório VAZIO do projeto no seu Git; depois:
git clone <url-do-projeto>
cd <projeto>
~/agentic-template/scripts/adopt.sh .     # copia payload/ do kit para o projeto
```

### C2. Inicializar o Spec Kit apontando para o Claude Code

```bash
specify init --here --integration claude
```

Isso cria a estrutura `.specify/` e os comandos `/speckit.*` na integração do Claude Code. Em seguida, instale o plugin dos comandos do processo (o marketplace, uma vez por máquina; o plugin, uma vez por clone):

```bash
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development --scope project
```

### C3. Criar a constitution

Use o comando nativo do Spec Kit, alimentado pela seed do kit (assim o formato fica sob domínio do Spec Kit e as regras de casa entram iguais em todos os projetos): rode `claude` e execute `/speckit.constitution` instruindo o agente a usar `~/agentic-template/templates/constitution-seed.md` (no clone do kit) como base obrigatória — sem remover ou enfraquecer regras da seed — e a completar os `[AJUSTAR]` com você (o prompt completo, com as guardas de preenchimento, está no `ADOPTION.md`, Passo 5 — vale igual para projeto novo). **Você revisa linha a linha e comita.**

*Fallback sem Spec Kit:* `cp ~/agentic-template/templates/constitution-seed.md .specify/memory/constitution.md` e preencha os `[AJUSTAR]` manualmente.

### C4. Projeto legado? (brownfield)

Antes da primeira feature:

1. No `claude`: *"Analise este repositório e escreva docs/architecture/overview.md descrevendo a arquitetura REAL atual (módulos, fluxos, dependências, banco). Não proponha melhorias — descreva o que existe."* → você revisa e corrige.
2. Registre como ADR as 3–5 decisões estruturais já de pé (estilo arquitetural, banco, autenticação).
3. Onde o agente vai mexer e não há testes: crie characterization tests primeiro.

### C-bis. Adotar num projeto EXISTENTE (brownfield)

Projeto que já existe recebe o kit pelo mesmo `scripts/adopt.sh`, seguido do protocolo brownfield. O passo a passo completo e **autocontido** (incluindo a instalação das ferramentas, colisões, constitution, CI e calibragem) está em **`ADOPTION.md`**, na raiz do kit — use aquele guia, não esta seção.

### C5. Validação de saída da Fase C

```bash
./scripts/validate-structure.sh
```

Deve terminar com `ESTRUTURA OK`. Só libere o repositório para o time depois disso. Comite tudo (`git add -A && git commit`) — a estrutura versionada É a memória do projeto.

---

## FASE D — Piloto guiado: rode o cenário-exemplo (≈ 1 dia)

Antes de liberar para o time, execute você mesmo, de ponta a ponta, a feature-exemplo do kit: **"Favoritar itens"** (Trilha 2 — genérica de propósito: serve para qualquer domínio; troque "item" pela entidade do seu sistema).

> Atalho: com o template instanciado, todo esse ciclo pode ser disparado com um único comando — `/agentic:feature "Favoritar itens: usuários autenticados podem marcar itens…"` — que faz a triagem e orquestra as etapas abaixo, parando nos gates para a sua aprovação. Rode o piloto uma vez no modo manual (abaixo) para aprender o processo, e use `/agentic:feature` no dia a dia.

O passo a passo completo, com os prompts prontos para copiar, está em `specs/000-exemplo-favoritar-itens/` e resumido aqui:

**D1 — Specify.** No `claude`:

```
/speckit.specify
Usuários autenticados podem marcar itens como favoritos para encontrá-los depois.
- Favoritar e desfavoritar um item
- Listar meus favoritos
- Favorito é por usuário (o favorito de A não aparece para B)
- Item excluído some da lista de favoritos
Não decida implementação. Identifique ambiguidades.
```

Confira o `spec.md` gerado contra o exemplo do kit: requisitos numerados? Edge cases? Nada de nome de tabela/classe?

**D2 — Clarify.** `/speckit.clarify` → responda às perguntas (o exemplo do kit traz respostas de referência: limite de favoritos? duplicado? item inexistente?). Confirme que as respostas **entraram no spec.md**.

**D3 — Plan + Tasks.** `/speckit.plan` → **você aprova o plan (gate humano)** → `/speckit.tasks`. Confira: cada requisito FR tem ao menos uma task?

**D4 — Implement.** `/speckit.implement` (ou task a task), exigindo TDD nas regras de negócio. O CLAUDE.md do template já instrui o agente sobre isso — você só supervisiona.

**D5 — Converge.** `/speckit.converge` → trate os gaps → repita até `CONVERGED`.

**D6 — PR.** Abra o PR — o template de PR vai exigir evidências e referência à spec. O CI roda `validate-structure` + testes.

**✅ Validação da fase:** você concluiu o ciclo inteiro sem editar código na mão e consegue apontar, para cada requisito FR, o teste que o cobre. Anote onde travou — isso vira ajuste no CLAUDE.md ou no manual **antes** do rollout.

### Cenários adicionais para treinar as outras trilhas

- **Trilha 1 (bug):** quebre de propósito uma regra do exemplo (ex.: permitir favoritar duas vezes) e conduza o fluxo: reproduzir com teste → causa raiz → correção → PR.
- **Trilha 3 (crítica):** especifique "exportar meus dados" (toca dados pessoais → security gate humano, Example Mapping e cenários de falha obrigatórios).
- **Trilha 4 (módulo):** peça o discovery de um módulo real seu com o prompt da seção 8 do manual (`docs/agentic-manual.md`) — decomposição apenas, sem implementar.

---

## FASE E — Rollout para o time

1. **Onboarding padronizado:** cada dev segue o `ONBOARDING.md` (instalação → validação → exercício guiado no repo de treino). Critério de habilitação no final do próprio arquivo.
2. **Repo de treino:** crie `agentic-training` vazio, instale o processo com `scripts/adopt.sh` e deixe os devs rodarem o piloto da Fase D nele — não num projeto de produção.
3. **Rituais:** spec review antes de implementar (Trilhas 2–4); retro quinzenal do processo; constitution muda só por PR aprovado pelo dono.
4. **Auditoria contínua (nível corporativo):**
   - CI `validate-structure` obrigatório em todo PR de todo projeto instanciado;
   - relatório mensal: nº de specs criadas, gaps por converge, retrabalho pós-merge, PRs sem spec vinculada (deveria tender a zero nas Trilhas 2–4);
   - amostragem: 1 PR por time/mês auditado contra a cadeia de rastreabilidade (FR → teste → evidência).
5. **Evolução do template:** melhorias descobertas nos projetos voltam para o `agentic-template` por PR — projetos novos já nascem melhores.

---

## Solução de problemas comuns

| Sintoma | Causa provável | Ação |
|---|---|---|
| `claude: command not found` | PATH não recarregado | Abra novo terminal; confira `~/.local/bin` no PATH |
| `specify: command not found` | uv tools fora do PATH | `uv tool update-shell` e reabra o terminal |
| Comandos `/speckit.*` não aparecem no Claude Code | `specify init` rodado sem `--integration claude` ou fora da raiz do repo | Rode `specify init --here --integration claude` na raiz |
| Agente ignora a constitution | Constitution fora de `.specify/memory/` ou CLAUDE.md ausente | `./scripts/validate-structure.sh` aponta; corrija caminhos |
| Agente "inventa" regra de negócio | Prompt sem a instrução de clarificar | Está no CLAUDE.md do template — confirme que o arquivo existe na raiz |
| PR passa sem evidências | Status check não obrigatório | Reveja B3 (branch protection) |
| Validação falha com `[AJUSTAR:` | Constitution/overview com placeholder não preenchido | Preencha — é exatamente o esquecimento que o script existe para pegar |
