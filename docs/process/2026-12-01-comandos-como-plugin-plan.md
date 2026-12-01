# Comandos como plugin — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development ou superpowers:executing-plans para executar este plano task a task. Os passos usam checkbox (`- [ ]`).

**Objetivo:** tirar `/feature`, `/bug` e `/modulo` do `payload/` e distribuí-los como o plugin `agentic` do marketplace `agentic-development`, hospedado no próprio repositório do kit.

**Arquitetura:**
- O kit ganha na raiz:
  - `.claude-plugin/marketplace.json`;
  - `plugins/agentic/` (com `plugin.json` versionado e as três skills).
- O `payload/` passa a levar um `.claude/settings.json` que registra o marketplace e liga o plugin com `autoUpdate`.
- As checagens migram:
  - as citações das skills vão para o `validate-kit.sh`;
  - a presença do plugin no projeto vai para o `validate-structure.sh`;
  - o `validate-kit.sh` passa a cobrar o aumento da versão do plugin.

**Stack:** Bash, JSON, Markdown, GitHub Actions, CLI `claude plugin`.

**Spec:** [docs/adr/ADR-004-comandos-como-plugin.md](../adr/ADR-004-comandos-como-plugin.md) (Accepted, 2026-12-01).

## Restrições globais

- **Início:** só depois do merge do PR #2 (decisão 5 do ADR). Branch `adr-004-plugin`, rebaseada sobre a `main` nesse momento. Nunca comitar na `main`; PR só com OK humano.
- **Nomes exatos:**
  - marketplace `agentic-development`;
  - plugin `agentic`;
  - id `agentic@agentic-development`;
  - origem `{"source":"github","repo":"lucere-dev/agentic-development"}`.
- **Versão inicial:** `plugin.json` → `"version": "1.0.0"`. A versão fica só no `plugin.json`, nunca também na entrada do marketplace.
- **Movimentação:** mover as skills com `git mv` (`payload/.claude/skills/<x>/SKILL.md` → `plugins/agentic/skills/<x>/SKILL.md`). O conteúdo muda em commit separado.
- **Nomes dos comandos no texto:**
  - instrução de uso (como chamar) → `/agentic:feature`, `/agentic:bug`, `/agentic:modulo`;
  - referência a um comando em prosa → pode ficar `/feature`. A primeira menção em cada documento explica que o comando vem do plugin `agentic`.
- **Caminhos nas skills:** continuam relativos ao projeto (`docs/agentic-manual.md`, `templates/…`, `scripts/new-feature.sh`), porque esses arquivos seguem no `payload/`.
- **Regra existente:** arquivo de `payload/` que cita algo só do kit escreve "do kit" (ADR-003).

## Foco de revisão

1. **Projeto adotado antes do ADR-004** (tem `.claude/skills/{feature,bug,modulo}` e não tem `settings.json`). O validate de projeto deve dar AVISO, não ERRO, e mandar para a migração do ADOPTION. Teste na Task 1 e smoke na Task 3.
2. **`settings.json` existente no projeto.** O adopt não sobrescreve e gera `.claude/settings.json.kit`. O prompt de merge precisa juntar as chaves JSON sem apagar as do projeto. Teste na Task 3.
3. **Skill alterada sem aumentar a versão.** Os projetos não receberiam a mudança. O `validate-kit.sh` dá ERRO. Teste na Task 4.
4. **Manifesto inválido** (JSON quebrado ou nome divergente). Checagem por `python3 -c json.load` no `validate-kit.sh` (Task 2). Também rodar `claude plugin validate` localmente (Task 6), porque o CI não tem o CLI.
5. **Nome curto `/feature`.** Não confirmado na documentação. A Task 6 testa e registra o resultado no ADR-004 antes de a documentação prometer qualquer coisa.

---

### Task 1: Testes (RED)

**Arquivos:**
- Modificar: `scripts/validate-kit.sh`, `payload/scripts/validate-structure.sh`

**Interfaces:**
- Produz: as seções `-- Plugin --` no `validate-kit.sh` e `-- Plugin agentic --` no `validate-structure.sh`. As Tasks 2–5 ficam verdes quando elas viram ✅.

- [ ] **Passo 1: `validate-kit.sh`, seção `-- Plugin --`:**
  - exige `.claude-plugin/marketplace.json` com `name == "agentic-development"` e uma entrada `{"name":"agentic","source":"./plugins/agentic"}`;
  - exige `plugins/agentic/.claude-plugin/plugin.json` com `name == "agentic"` e `version` no formato `X.Y.Z`;
  - exige `plugins/agentic/skills/{feature,bug,modulo}/SKILL.md`;
  - JSON lido com `python3 -c` (ou `python -c` quando não houver `python3`);
  - move para cá as citações de skill que hoje estão no validate do payload (mesmas listas `superpowers:<nome>` por comando, e `templates/acompanhamento-visual.html` nos três), apontando para `plugins/agentic/skills/…`.
- [ ] **Passo 2: `validate-kit.sh`, vazamento:**
  - acrescentar `payload/.claude/skills` à lista de "não deveria existir";
  - no smoke greenfield, trocar a exigência de `.claude/skills/feature/SKILL.md` por `.claude/settings.json` contendo `agentic@agentic-development`.
- [ ] **Passo 3: `payload/scripts/validate-structure.sh`:**
  - remover os `require_file .claude/skills/...`, os `require_cite` e o laço do painel visual (foram para o kit);
  - nova seção `-- Plugin agentic --`:
    - `.claude/settings.json` existe e contém `"agentic@agentic-development"` e `lucere-dev/agentic-development`, senão `lvl "plugin agentic não configurado em .claude/settings.json (ADOPTION.md do kit, migração para o plugin)"`;
    - se existir `.claude/skills/feature/SKILL.md`, `.claude/skills/bug/SKILL.md` ou `.claude/skills/modulo/SKILL.md` → `warn "cópia antiga do comando em <arq> — remova após instalar o plugin (ADOPTION.md do kit)"`.
- [ ] **Passo 4: Rodar e confirmar o RED** — `bash scripts/validate-kit.sh; echo "exit=$?"`. Esperado: `exit=1`, com ERRO de marketplace, de `plugin.json` e de skills ausentes no plugin, de vazamento `payload/.claude/skills` e de `settings.json` ausente no smoke.
- [ ] **Passo 5: Commit** — `test(kit): checagens do plugin agentic`

### Task 2: Marketplace e plugin

**Arquivos:**
- Criar: `.claude-plugin/marketplace.json`, `plugins/agentic/.claude-plugin/plugin.json`, `plugins/agentic/README.md` (uma tela: o que é, como instalar, nomes dos comandos)
- Mover (`git mv`): `payload/.claude/skills/{feature,bug,modulo}/SKILL.md` → `plugins/agentic/skills/{feature,bug,modulo}/SKILL.md`

- [ ] **Passo 1:** `marketplace.json`:
  ```json
  {"name":"agentic-development","owner":{"name":"lucere-dev"},
   "plugins":[{"name":"agentic","source":"./plugins/agentic","description":"Comandos /feature, /bug e /modulo do processo de Agentic Development"}]}
  ```
- [ ] **Passo 2:** `plugin.json` com `name`, `version` `1.0.0`, `description` e `repository`.
- [ ] **Passo 3:** `git mv` das três skills (commit só de movimento).
- [ ] **Passo 4:** nas skills, trocar as instruções de chamada entre comandos (ex.: "oriente a rodar `/modulo`") por `/agentic:modulo`. O `/feature` que manda seguir o fluxo do `/bug` também.
- [ ] **Passo 5: Verificar** — `bash scripts/validate-kit.sh | sed -n '/Plugin/,/Payload/p'` → nenhum ❌.
- [ ] **Passo 6: Commit** — `feat(plugin): marketplace agentic-development e plugin agentic 1.0.0`

### Task 3: Projeto liga o plugin

**Arquivos:**
- Criar: `payload/.claude/settings.json`
- Modificar: `scripts/adopt.sh` (próximos passos)

- [ ] **Passo 1:** `payload/.claude/settings.json`:
  ```json
  {"extraKnownMarketplaces":{"agentic-development":{"source":{"source":"github","repo":"lucere-dev/agentic-development"},"autoUpdate":true}},
   "enabledPlugins":{"agentic@agentic-development":true}}
  ```
- [ ] **Passo 2: `adopt.sh`:**
  - nos "Próximos passos", novo item logo após o `specify init`: `claude plugin install agentic@agentic-development --scope project   (cada dev, uma vez por clone)`;
  - na regra 2 do prompt de merge, acrescentar: "em arquivos JSON (ex.: `.claude/settings.json`), una as chaves; não apague as do projeto".
- [ ] **Passo 3: Smoke adicional no `validate-kit.sh`:** brownfield com `.claude/settings.json` contendo `{"permissions":{}}` → o original é preservado e o `.kit` é criado.
- [ ] **Passo 4: Verificar** — `bash scripts/validate-kit.sh | sed -n '/Adoção/,$p'` → nenhum ❌; `(cd payload && bash scripts/validate-structure.sh kit)` → 0 erros.
- [ ] **Passo 5: Commit** — `feat(payload): projeto registra o marketplace e liga o plugin agentic`

### Task 4: Cobrança de versão

**Arquivos:**
- Modificar: `scripts/validate-kit.sh`, `.github/workflows/validate-kit.yml`

**Interfaces:**
- Produz: a variável `KIT_BASE_REF` (padrão `origin/main`), lida pelo `validate-kit.sh`.

- [ ] **Passo 1: Seção `-- Versão do plugin --`:**
  - `BASE=${KIT_BASE_REF:-origin/main}`;
  - se `git rev-parse --verify -q "$BASE"` falhar → `warn "sem $BASE para comparar a versão do plugin"`;
  - se não, quando `git diff --name-only "$BASE"...HEAD -- plugins/agentic` não for vazio e a `version` do `plugin.json` em `HEAD` for igual à do `$BASE` → `err "plugins/agentic mudou sem aumentar a version do plugin.json (projetos não receberiam a mudança)"`.
- [ ] **Passo 2: Teste:**
  - num commit temporário, alterar uma linha de `plugins/agentic/skills/bug/SKILL.md` sem mexer na versão → rodar com `KIT_BASE_REF=HEAD~1` → ERRO;
  - aumentar para `1.0.1` → ✅;
  - desfazer o commit temporário (`git reset --hard HEAD~1`, só nesse commit de teste).
- [ ] **Passo 3: Workflow:** `actions/checkout@v4` com `fetch-depth: 0` e `env: KIT_BASE_REF: origin/${{ github.base_ref || 'main' }}`.
- [ ] **Passo 4: Commit** — `feat(kit): validate-kit cobra aumento de versao do plugin`

### Task 5: Documentação e migração

**Arquivos:**
- Modificar:
  - `payload/CLAUDE.md` (seção "Comandos orquestradores": comandos do plugin `agentic`; instalação);
  - `payload/docs/agentic-manual.md` (§2.1: primeira menção explica o plugin; o restante pode manter os nomes curtos);
  - `README.md` (comandos do dia a dia → `/agentic:*`, instalação do plugin);
  - `SETUP.md` (fase C: passo de instalação do plugin);
  - `ADOPTION.md` (novo passo de instalação; nova seção "Migração para o plugin (projetos adotados antes do ADR-004)": remover `.claude/skills/{feature,bug,modulo}`, fundir `.claude/settings.json`, instalar o plugin, rodar o validate → sem os avisos de plugin);
  - `docs/visao-geral.html` (árvore do projeto e seção dia a dia);
  - `ROADMAP.md` (item ADR-004 como 3ª melhoria e as seguintes renumeradas; linha no Histórico);
  - `CLAUDE.md` do kit (as skills ficam em `plugins/agentic/`; toda mudança nelas aumenta a versão);
  - `payload/templates/acompanhamento-visual.html` (rótulos que citam `/feature` → só se forem instrução de chamada).
- [ ] **Passo 1:** fazer as edições acima, seguindo a regra de nomes das Restrições globais.
- [ ] **Passo 2: Verificar** — `bash scripts/validate-kit.sh` → exit 0; `grep -rn "\.claude/skills" README.md SETUP.md ADOPTION.md ONBOARDING.md payload docs/visao-geral.html` → só ocorrências na seção de migração.
- [ ] **Passo 3: Commit** — `docs: comandos via plugin agentic e migracao dos projetos adotados`

### Task 6: Teste real do plugin (local)

- [ ] **Passo 1:** `claude plugin validate .` (marketplace) e `claude plugin validate plugins/agentic` → sem erros. Guardar a saída.
- [ ] **Passo 2:** num repositório de treino temporário (scratchpad) instalado com `adopt.sh`, rodar `claude plugin marketplace add <caminho-do-kit> --scope project` e `claude plugin install agentic@agentic-development --scope project`, depois `claude plugin list` → `agentic` instalado.
- [ ] **Passo 3:** numa sessão não interativa nesse repositório (`claude -p "/agentic:bug teste"` com permissões mínimas, só para ver se o comando é reconhecido), e depois com `/bug`: registrar se o nome curto é aceito.
- [ ] **Passo 4:** registrar o resultado no ADR-004 (seção Contexto, linha do nome curto) e ajustar a Task 5, se o nome curto funcionar.
- [ ] **Passo 5: Commit** — `docs(adr): ADR-004 registra o teste real do plugin`

### Task 7: Verificação final, revisão e PR

- [ ] **Passo 1:** `bash scripts/validate-kit.sh; echo "exit=$?"` → `0 erro(s)`, `exit=0`.
- [ ] **Passo 2: Negativos (restaurar depois de cada um):**
  - `marketplace.json` com JSON quebrado → ERRO;
  - `payload/.claude/skills/feature/SKILL.md` recriado → ERRO de vazamento;
  - projeto antigo (worktree da `main` atual + `validate-structure.sh` novo + constitution de 10 regras) → AVISO de plugin, exit 0.
- [ ] **Passo 3:** revisão independente da branch (subagente, modelo mais capaz) com este Foco de revisão.
- [ ] **Passo 4:** rascunho do PR com o template do kit, incluindo a seção "O que os projetos vão receber" com a migração. Apresentar ao humano; abrir só com OK.
- [ ] **Depois do merge (humano):** release 1.0.0 disponível na `main`. Avisar os projetos adotados para seguirem a migração do ADOPTION.
