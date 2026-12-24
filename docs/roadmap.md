# Roadmap — evolução do processo de Agentic Development

Este arquivo é versionado para o futuro não se perder: registra em que estágio o processo está, o que vem depois e **qual gatilho autoriza avançar**. Atualize os status (⏳ pendente · 🔄 em andamento · ✅ concluído) por PR, como qualquer artefato. Dono: tech lead (mesmo dono da constitution).

**Regra do roadmap: nenhum horizonte começa antes de o gatilho do anterior ser atingido.** Automação em cima de processo imaturo só acelera o erro.

---

## Horizonte 1 — Adoção (processo manual assistido) `🔄`

O que já existe neste kit: manual com 4 trilhas, constitution-seed, templates, feature-exemplo, comandos `/agentic:feature` `/agentic:bug` `/agentic:modulo` (plugin), validação de estrutura no CI. Guia único: `README.md`.

- [ ] Requisitos e proteções do `README.md` aplicados (ferramentas, branch protection) e piloto com a feature-exemplo — roteiro: `docs/process/2026-12-01-roteiro-teste-interativo.md`
- [ ] Repo de treino criado e todos os devs habilitados (README, "Para o time")
- [ ] Primeiras 5+ features reais entregues pelas trilhas (registrar nº aqui: ___)
- [ ] Retro do processo realizada e ajustes incorporados ao kit
- [x] Integração explícita das skills Superpowers + hierarquia Spec Kit × Superpowers (ADR-002) — 1ª melhoria (PR #1)
- [x] Separar o kit do payload (ADR-003): raiz = kit, `payload/` = o que vai para os projetos — 2ª melhoria
- [x] Comandos `/feature` `/bug` `/modulo` distribuídos como plugin `agentic` (ADR-004) — 3ª melhoria
- [x] Plugin autossuficiente: `/agentic:config` configura o projeto sem clonar o kit, e as trilhas param quando falta algo (ADR-005) — 4ª melhoria (PR #6); template de stack .NET + Angular (PR #8)
- [ ] Paralelismo de baixo risco e modelo por etapa (revisor em subagente, revisões/buscas paralelas, ADR próprio) — 5ª melhoria
- [x] Modo multi-repo opcional (repo de specs + cópia travada nos repos de código; `sync-spec.sh`; contrato com CODEOWNERS) — 6ª melhoria (PR #10); design em `docs/process/2026-12-01-multi-repo-design.md`
- [x] Todo trabalho isolado por demanda: branch sempre, worktree opcional (`superpowers:using-git-worktrees`); limpeza de mergeados oferecida pelo `/agentic:config`, sempre com confirmação humana — 7ª melhoria (PR #9)

**Gatilho para o Horizonte 2:** 5+ features reais convergidas · devs habilitados · nenhuma etapa do manual sendo "pulada por costume".

## Horizonte 2 — Qualidade e medição `⏳`

- [ ] Métricas da seção 12 do manual coletadas por sprint/mês (lead time, gaps por converge, retrabalho pós-merge, perguntas de clarify, taxa de rejeição em review)
- [ ] Auditoria mensal de rastreabilidade (1 PR por time contra a cadeia FR → teste → evidência)
- [ ] MCP/conectores adicionados com a política de permissões da seção 10 (READ automático · WRITE com aprovação · PRODUCTION sempre humano)
- [ ] `frontend-template` (e outros templates de stack) criados pela Trilha 3, com ADRs e feature de referência

**Gatilho para o Horizonte 3:** 2+ ciclos de métricas coletados · tendência de queda em gaps por converge · time pedindo automação dos passos repetitivos (e não o contrário).

## Horizonte 3 — Automação com Spec Kit Workflows `⏳`  ← **NÃO ESQUECER**

Substituir a digitação manual da sequência `/speckit.*` (hoje orquestrada pelas skills `/feature`, `/bug`, `/modulo`) por **workflows compostos do Spec Kit** — sequências declarativas com etapas, condições, loops e **checkpoints humanos com pause/resume**.

Passos quando chegar aqui:

- [ ] Reler a documentação atual de workflows do Spec Kit (o recurso evolui rápido): <https://github.com/github/spec-kit> e <https://github.github.io/spec-kit/> — conferir também presets/bundles prontos (ex.: MAQA, multi-agent com quality gates)
- [ ] Atualizar o Spec Kit para a versão homologada mais recente (`specify self check` / `specify self upgrade`) e testar as features existentes contra ela **antes** de escrever workflows
- [ ] Modelar 1 workflow por trilha, espelhando exatamente os gates das skills atuais:
      `wf-trilha2`: specify → clarify → checkpoint(plan) → tasks → implement → converge → PR
      `wf-trilha3`: + example mapping, gherkin, ADR/checkpoint(arquitetura), checkpoint(security), checklist, analyze/checkpoint
- [ ] **Regra inegociável:** todo gate humano das skills vira checkpoint humano no workflow — automatizar etapas, nunca aprovações
- [ ] Workflows preservam a hierarquia do ADR-002 do kit e as invocações de skill (manual §2.1)
- [ ] Rodar o piloto do workflow na feature-exemplo (`specs/000-exemplo-favoritar-itens`) no repo de treino, comparando com o resultado do fluxo manual
- [ ] Atualizar as skills `/feature`/`/bug`/`/modulo` para invocarem os workflows (elas viram o "front-end" da triagem; o workflow executa a sequência)
- [ ] Atualizar manual (seções 2 e 7), README e este roadmap; registrar a mudança como ADR (ex.: ADR-00X "Orquestração via Spec Kit Workflows")
- [ ] Validação: uma feature Trilha 2 real de ponta a ponta via workflow, com os mesmos artefatos e gates do processo manual

**Gatilho para o Horizonte 4:** workflows rodando em 10+ features sem regressão de qualidade nas métricas do Horizonte 2.

## Horizonte 4 — Escala (subagentes e papéis) `⏳`

- [ ] Subagentes especializados por papel (Product / Arquitetura / Desenvolvimento / Review), possivelmente com modelos distintos — a mesma "conversa" nunca decide produto e aprova o próprio código
- [ ] Paralelização controlada: specs preparadas à frente da implementação (N+1, N+2); implementação continua uma feature por vez até CONVERGED. Implementação de referência: `superpowers:subagent-driven-development` / `superpowers:dispatching-parallel-agents` com worktrees
- [ ] Primeiro módulo completo (Trilha 4) conduzido com workflows + subagentes
- [ ] Avaliar automações no CI: converge como check de PR, geração automática do relatório de evidências

**Revisão contínua:** este roadmap é revisitado na retro quinzenal do processo; datas e aprendizados ficam no histórico abaixo.

---

## Histórico

| Data | Mudança | Quem |
|---|---|---|
| [AJUSTAR: data de adoção do kit] | Roadmap criado junto com o starter kit (Horizonte 1 iniciado) | [nome] |
| 2026-12-01 | Hierarquia Spec Kit × Superpowers e skills invocadas por etapa | [nome] |
| 2026-12-01 | ADR-003: kit e payload separados | Thiago Fernandes |
| 2026-12-01 | ADR-004: comandos como plugin agentic | Thiago Fernandes |
| 2026-12-01 | Documentação enxuta: README único; SETUP, ADOPTION e ONBOARDING removidos; roadmap em docs/ | Thiago Fernandes |
| 2026-12-01 | ADR-005: plugin autossuficiente (`/agentic:config`, payload dentro do plugin, checagem antes das trilhas) | Thiago Fernandes |
| 2026-12-01 | Template de stack .NET + Angular no `/agentic:config` (novo: ponto de partida; existente: lista de verificação) | Thiago Fernandes |
| 2026-12-01 | Isolamento por demanda: branch sempre, worktree opcional, limpeza com confirmação (7ª melhoria) | Thiago Fernandes |
| 2026-12-01 | Modo multi-repo: repositório de specs, cópia travada por repositório de código, contrato com CODEOWNERS (6ª melhoria) | Thiago Fernandes |
| 2026-12-01 | Faxina: comandos do Spec Kit com hífen e v1.4.5 homologada; CI do kit também no macOS; roteiro do teste interativo (`docs/process/2026-12-01-roteiro-teste-interativo.md`) | Thiago Fernandes |
| 2026-12-02 | Remoto e PR: `/agentic:config` e as linhas reconhecem GitHub ou Azure DevOps, conferem a CLI do PR e abrem o PR por ela; `validate-structure` no Azure Pipelines (achado do piloto no Financ) | Thiago Fernandes |
| 2026-12-02 | K3 do piloto: apagar branch ou worktree pede confirmação humana (`CLAUDE.md` e manual do payload) | Thiago Fernandes |
| 2026-12-02 | K5 do piloto: `new-feature.sh` numera em decimal (052 → 053; 008 e 009 não quebram), correção trazida do Project | Thiago Fernandes |
| 2026-12-02 | K8 do piloto: README explica como atualizar o plugin (`claude plugin update`; `/reload-plugins` não baixa versão nova) | Thiago Fernandes |
| 2026-12-02 | K6/K7 do piloto: templates de documento fundidos (não substituídos); `execution-plan.md` exigido a partir de `.agentic/adocao.json` | Thiago Fernandes |
| 2026-12-05 | K4 do piloto: `az repos pr create` com `PYTHONUTF8=1` (no Windows a descrição era lida em cp1252 e perdia os acentos); conferir a descrição gravada; sem contorno pela API REST com token | Thiago Fernandes |
| 2026-12-06 | Modo autônomo opcional (ADR-006): `--autonomo` em `/agentic:feature` e `/agentic:bug` leva a demanda até um PR rascunho; decisões humanas viram suposições marcadas; revisão (inclusive de segurança) no PR | Thiago Fernandes |
| 2026-12-17 | K10 do piloto: a conferência dos acentos no PR do Azure usa `length(description)` e `contains(description, …)` no `--query`, e não o texto da descrição (no Windows a saída do `az` sai em cp1252 e os acentos pareciam perdidos, o que levava ao contorno pela API REST) | Thiago Fernandes |
| 2026-12-22 | K12 do piloto: specs anteriores ao marcador da adoção (`.agentic/adocao.json`) sem `spec.md` com FR deixam de reprovar o `validate-structure` (no Equatorial, 41 pastas de mini-spec e revisão davam 41 erros); a partir do marcador, a cobrança continua | Thiago Fernandes |
| 2026-12-22 | K13 do piloto: a checagem de segredos do `validate-structure` olha só o que é do projeto (`git grep`: versionados e novos sem commit); o que o `.gitignore` ignora, como `node_modules` e `bin/obj`, fica de fora; vários arquivos acusados saem na mesma linha do aviso | Thiago Fernandes |
| 2026-12-24 | K9 do piloto: o `new-feature.sh` numera a spec olhando as pastas de todas as worktrees e as specs comitadas nos branches locais e do remoto (busca o remoto antes); fora do git, só a árvore local; num repositório git sem o comando `git`, recusa em vez de repetir um número. Veio do `new-feature.sh` do Equatorial | Thiago Fernandes |
