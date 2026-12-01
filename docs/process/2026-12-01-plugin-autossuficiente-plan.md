# Plugin autossuficiente — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: use superpowers:executing-plans (execução nativa) ou superpowers:subagent-driven-development. Os passos usam checkbox (`- [ ]`). A suíte é `bash scripts/validate-kit.sh`.

**Objetivo:** o dev instala o plugin `agentic` uma vez por máquina e configura qualquer projeto com `/agentic:config`, sem clonar o kit. As trilhas param quando o projeto não está pronto.

**Arquitetura:**
- `payload/`, `scripts/adopt.sh` e `templates/constitution-seed.md` vão para dentro de `plugins/agentic/`.
- Nova skill `config`.
- Novo script `preflight.sh`, chamado no início das três trilhas.
- Os dois scripts são pré-autorizados pelo `allowed-tools` das skills, com caminho `${CLAUDE_PLUGIN_ROOT}/scripts/...` (spike do ADR-005).

**Stack:** Bash, Markdown, JSON, CLI `claude plugin`.

**Spec:** [docs/adr/ADR-005-plugin-autossuficiente.md](../adr/ADR-005-plugin-autossuficiente.md) (Accepted, 2026-12-01).

## Restrições globais

- **Branch:** `adr-005-plugin-autossuficiente`. Nunca comitar na `main`; merge é humano.
- **Movimentações com `git mv`**, em commit separado das mudanças de conteúdo:
  - `payload/` → `plugins/agentic/payload/`;
  - `scripts/adopt.sh` → `plugins/agentic/scripts/adopt.sh`;
  - `templates/constitution-seed.md` → `plugins/agentic/templates/constitution-seed.md`.
- **Versão do plugin:** `1.0.0` → `1.1.0`.
- **Nomes exatos:**
  - comando `/agentic:config` (skill `plugins/agentic/skills/config/SKILL.md`);
  - script `plugins/agentic/scripts/preflight.sh`;
  - saída do preflight: uma linha `Pendente: <item>` por pendência e exit 1; sem pendências, `PREFLIGHT OK` e exit 0.
- **`allowed-tools` nas skills:** formato `Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/<arquivo>.sh:*)`. O comando na skill é sempre fixo:
  - sem `$(...)`;
  - sem aspas em volta do caminho;
  - com o alvo `.` (pasta atual).
  
  O spike mostrou que qualquer outra forma é bloqueada.
- **Proibido nas skills:** injeção `` !`...` `` para ler o plugin (bloqueada no spike, teste 3).
- **Instalação documentada:** `claude plugin marketplace add lucere-dev/agentic-development` + `claude plugin install agentic@agentic-development`, sem `--scope project`.
- **Regras que continuam valendo:**
  - arquivo do payload não cita o caminho `payload/` nem arquivo só do kit sem "do kit" (ADR-003);
  - só nomes `/agentic:*` nos guias (ADR-004).

## Foco de revisão

1. **Plugin no cache, sem `.git`.** O `adopt.sh` lista os arquivos com `git ls-files` quando está dentro de um repositório. No cache não há `.git`, ou pode haver um repositório que não é o kit (ex.: `~` versionado). Regra: usa `git ls-files` só se a lista sair não vazia; senão, `find`. Teste na Task 1 (cópia do plugin fora do git).
2. **Projeto adotado antes do plugin.** Tem `.claude/skills/{feature,bug,modulo}` e o `validate-structure.sh` antigo. O `/agentic:config` precisa detectar os dois e propor a troca; o preflight não pode deixar a trilha rodar com `.kit` pendente. Teste do preflight na Task 1; instruções na Task 3.
3. **Alvo errado.** Rodar o `adopt.sh` dentro do clone do kit ou dentro da pasta do plugin deve recusar, como hoje. Teste na Task 1.
4. **Projeto pronto mas com overview em esqueleto.** O manual exige o overview antes da 1ª feature. O preflight trata `[AJUSTAR` em `docs/architecture/overview.md` como pendência. Teste na Task 1.
5. **Plugin vindo do GitHub** (caminho do cache, Linux/macOS). Não coberto pelo CI; teste real na Task 6.

---

### Task 1: Testes (RED) no `validate-kit.sh`

**Arquivos:** modificar `scripts/validate-kit.sh`.

- [ ] **Passo 1 — caminhos novos:**
  - Raiz exige `plugins/agentic/scripts/adopt.sh`, `plugins/agentic/scripts/preflight.sh`, `plugins/agentic/templates/constitution-seed.md`, `plugins/agentic/payload/` e `docs/adr/ADR-005-*.md`.
  - `absent` na raiz: `payload`, `scripts/adopt.sh` e `templates/constitution-seed.md`. Mensagem: "vive em plugins/agentic/ (ADR-005)".
  - Bit de execução: `plugins/agentic/scripts/*.sh` e `plugins/agentic/payload/scripts/*.sh`.
  - Seções `-- Payload --`, `-- Referências do payload --` e `-- Adoção (smoke) --` apontam para `plugins/agentic/payload` e `plugins/agentic/scripts/adopt.sh`. O `JUNK` vira `plugins/agentic/payload/.lixo-...`.
- [ ] **Passo 2 — skills:**
  - Exige `plugins/agentic/skills/config/SKILL.md`.
  - `feature`, `bug` e `modulo` têm `allowed-tools` com `preflight.sh` e citam `/agentic:config`.
  - `config` tem `allowed-tools` com `adopt.sh` e `preflight.sh`.
  - Todo `${CLAUDE_PLUGIN_ROOT}/scripts/<x>.sh` citado num `SKILL.md` existe em `plugins/agentic/scripts/`.
  - Nenhum `SKILL.md` tem injeção `` !` ``.
- [ ] **Passo 3 — README:**
  - Troca `"scripts/adopt.sh ."` por `"/agentic:config"`.
  - Troca `"claude plugin install agentic@agentic-development --scope project"` por `"claude plugin install agentic@agentic-development"`, e dá ERRO se aparecer `--scope project`.
  - Remove a checagem de `validate-structure.sh.kit`. No lugar: a seção "Para o time" diz que a migração é rodar `/agentic:config`.
  - A checagem do `adopt.sh` (`/speckit.constitution` e não `cp` da seed) passa a olhar o novo caminho e exige `/agentic:config` nos próximos passos.
- [ ] **Passo 4 — smoke do plugin fora do git:** copiar `plugins/agentic` para `$TMP/cache/agentic`, sem `.git`, e rodar o `adopt.sh` de lá num repositório vazio. Deve copiar `CLAUDE.md`, `.claude/settings.json` e `scripts/validate-structure.sh`, sem levar `payload/` nem `scripts/adopt.sh` para o projeto.
- [ ] **Passo 5 — smoke do alvo errado:** `adopt.sh` com o próprio clone do kit como alvo → exit ≠ 0; com `plugins/agentic` como alvo → exit ≠ 0.
- [ ] **Passo 6 — smoke do preflight** (no greenfield do smoke atual, rodando `bash <plugin>/scripts/preflight.sh .` na raiz do projeto):

  | Estado do projeto | Saída esperada | Exit |
  |---|---|---|
  | logo após o adopt, sem `.specify/` | linha `Pendente:` citando `.specify` | 1 |
  | constitution com 10 regras e overview preenchido (substitui o esqueleto) | `PREFLIGHT OK` | 0 |
  | o mesmo, mais `CLAUDE.md.kit` | linha `Pendente:` citando `.kit` | 1 |
  | o mesmo sem o `.kit`, mas com `[AJUSTAR` na constitution | linha `Pendente:` citando a constitution | 1 |
  | o mesmo sem o `[AJUSTAR`, mas com `.claude/settings.json` sem o plugin | linha `Pendente:` citando `settings.json` | 1 |

- [ ] **Passo 7 — RED:** rodar `bash scripts/validate-kit.sh` e anotar N erros. Commit: `test(kit): plugin autossuficiente (ADR-005)`.

### Task 2: Mover para o plugin e ajustar o `adopt.sh`

**Arquivos:** os três `git mv` das Restrições; modificar `plugins/agentic/scripts/adopt.sh` e `plugins/agentic/.claude-plugin/plugin.json`.

- [ ] Fazer os `git mv` e comitar: `refactor(kit): payload, adopt e seed dentro do plugin (ADR-005)`.
- [ ] `adopt.sh`:
  - `PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"` e `PAYLOAD="$PLUGIN_ROOT/payload"`.
  - `list_payload`: `git -C "$PLUGIN_ROOT" ls-files -- payload | sed 's|^payload/||'`, só se a saída não for vazia; senão, `find` (Foco 1).
  - Recusa o alvo se ele for o `PLUGIN_ROOT`, estiver dentro dele, ou for o topo do repositório git que contém o `PLUGIN_ROOT`.
  - Cabeçalho, uso e "Próximos passos" com caminhos do plugin:
    - passo 1: `/agentic:config` conduz o resto;
    - a seed é citada como `$PLUGIN_ROOT/templates/constitution-seed.md`.
- [ ] `plugin.json`: version `1.1.0`.
- [ ] Rodar a suíte. As seções de caminho e o smoke fora do git ficam verdes; os erros de skills, README e preflight continuam.
- [ ] Commit: `feat(plugin): adopt.sh roda de dentro do plugin`.

### Task 3: `preflight.sh` e as skills

**Arquivos:**
- criar `plugins/agentic/scripts/preflight.sh` (com `git update-index --chmod=+x`);
- criar `plugins/agentic/skills/config/SKILL.md`;
- modificar `plugins/agentic/skills/{feature,bug,modulo}/SKILL.md`.

- [ ] **`preflight.sh [alvo]`** (padrão `.`), na raiz do projeto. Pendências, nesta ordem:
  - `.specify/` ausente;
  - `.specify/memory/constitution.md` ausente ou com `[AJUSTAR` ou `PENDENTE`;
  - `docs/agentic-manual.md` ausente;
  - `docs/architecture/overview.md` com `[AJUSTAR`;
  - `.claude/settings.json` sem `agentic@agentic-development`;
  - qualquer `*.kit` fora de `.git/`;
  - qualquer `CONFLITO: decidir` em arquivos rastreados.
  
  Ao final, se houver pendência, imprime `→ rode /agentic:config`.
- [ ] **`skills/config/SKILL.md`.** Frontmatter:
  - `name: config`;
  - `description`: configurar o projeto atual para o processo e dizer o que falta;
  - `allowed-tools` com `adopt.sh` e `preflight.sh`.
  
  Corpo, os 5 passos do ADR-005 §2:
  1. Requisitos: `git --version`, `uv --version` e `specify self check`, rodados com permissão. O Superpowers é conferido pela lista de skills disponíveis na sessão (existe `superpowers:brainstorming`?). Cada falta mostra o comando do README.
  2. Rodar `bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh .`. Se houver colisões, fazer o merge com as regras que o script imprime, parando em `CONFLITO: decidir` para o humano.
  3. Migração: se existir `.claude/skills/{feature,bug,modulo}` ou se o `scripts/validate-structure.sh` exigir `.claude/skills`:
     - propor substituir pelo `.kit` (sem fundir);
     - apagar as cópias antigas, com confirmação humana (ação destrutiva).
  4. Sem `.specify/`: `specify init --here --integration claude`, com permissão.
  5. Constitution e brownfield com os prompts do manual §3.1/§3.2. A seed fica em `${CLAUDE_PLUGIN_ROOT}/templates/constitution-seed.md`. Gate humano na revisão da constitution e em cada ADR.
  6. Fechar: `./scripts/validate-structure.sh` + `bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .`, e uma tabela de pendências (item · feito/falta · quem faz).
  
  Regras do corpo:
  - nunca comitar na `main`;
  - sugerir a branch `adota-agentic`;
  - o PR da adoção é humano;
  - o painel visual segue a regra de privacidade existente.
- [ ] **`feature`, `bug` e `modulo`:**
  - `allowed-tools` com `preflight.sh`;
  - novo "Passo 0": rodar `bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .`. Se o exit ≠ 0, mostrar as linhas `Pendente:` e **parar** (decisão humana 3 do ADR-005). Não oferecer contornar.
- [ ] Rodar a suíte: as seções de skills e preflight ficam verdes.
- [ ] Commit: `feat(plugin): /agentic:config e checagem antes das trilhas`.

### Task 4: Documentação

**Arquivos:**
- `README.md`;
- `CLAUDE.md` (kit);
- `plugins/agentic/README.md`;
- `docs/roadmap.md`;
- `plugins/agentic/payload/docs/agentic-manual.md` (§3.1, §3.2);
- `plugins/agentic/payload/scripts/validate-structure.sh` (mensagens);
- `plugins/agentic/payload/CLAUDE.md`, se citar a instalação.

- [ ] **README:**
  - "Requisitos": o Claude Code vem antes; o resto o `/agentic:config` confere.
  - "Instalar num projeto": os dois comandos, uma vez por máquina, e depois `/agentic:config` na raiz do projeto, numa branch. Sem clone do kit.
  - "Para o time":
    - habilitar um dev = instalar o plugin e abrir o repositório de treino (que o tech lead deixou em `ESTRUTURA OK`);
    - migração = rodar `/agentic:config`.
  - "Manter o kit": o clone é só para quem mantém; a seed fica em `plugins/agentic/templates/`; a árvore mostra o payload dentro do plugin.
- [ ] **`CLAUDE.md` do kit:** a seção Estrutura passa a dizer que o payload fica em `plugins/agentic/payload/` (ADR-005); a regra "Arquivo de `payload/`…" vale para o novo caminho.
- [ ] **Manual §3.1/§3.2:** o prompt cita a seed como "a constitution-seed do plugin agentic (do kit)" e diz que o `/agentic:config` conduz esses passos.
- [ ] **`validate-structure.sh`:** as mensagens que apontam para o "README do kit, migração" passam a dizer "rode /agentic:config".
- [ ] **Roadmap:**
  - entra "Plugin autossuficiente: `/agentic:config` e checagem antes das trilhas (ADR-005) — 4ª melhoria";
  - paralelismo, multi-repo e worktree passam a 5ª, 6ª e 7ª;
  - nova linha no histórico.
- [ ] **Verificar:** `grep -rnE "agentic-template|scripts/adopt\.sh|--scope project" README.md CLAUDE.md plugins/` → só ocorrências intencionais (`plugins/agentic/scripts/adopt.sh` em "Manter o kit").
- [ ] Suíte verde → `0 erro(s)`. Commit: `docs: instalacao pelo plugin e /agentic:config`.

### Task 5: Verificação e revisão

- [ ] `bash scripts/validate-kit.sh` → anotar `N erro(s), M aviso(s)` e exit.
- [ ] **Testes negativos:**
  - tirar o "Passo 0" de uma trilha → ERRO;
  - recriar `scripts/adopt.sh` na raiz → ERRO;
  - pôr `--scope project` no README → ERRO;
  - desfazer os três e voltar a `KIT OK`.
- [ ] `claude plugin validate .` na raiz → sem erros.
- [ ] Revisão independente (subagente, modelo mais capaz) do branch inteiro contra o ADR-005 e o Foco de revisão. Critical/Important: corrigir com teste RED→GREEN.

### Task 6: Teste real a partir do GitHub (antes de pedir o merge)

- [ ] Push do branch. Instalar o marketplace fixado no branch (conferir a sintaxe de `ref` em `claude plugin marketplace add --help`; se não houver, `extraKnownMarketplaces` com `ref` num `settings.json` de teste).
- [ ] Confirmar que o plugin está no cache (`~/.claude/plugins/cache/...`) e que o `adopt.sh` de lá adota um repositório vazio.
- [ ] Num repositório vazio, `claude -p "/agentic:feature teste"` → resposta com `Pendente:` e sem nenhum artefato criado.
- [ ] Limpar `~/.claude` (desinstalar e remover o marketplace de teste) e conferir que não sobrou nada.
- [ ] **Teste humano, interativo:**
  1. `/agentic:config` completo num repositório de treino;
  2. um segundo clone aberto como "outro dev": o que aparece ao confiar na pasta;
  3. se o item 2 oferecer instalar plugins do `settings.json`, decidir se o payload liga também `superpowers@claude-plugins-official` (ADR-005 §4).
  
  O resultado vai para o ADR-005, seção Spike.
- [ ] Rascunho do PR com as evidências. Pedir revisão; merge é humano.
