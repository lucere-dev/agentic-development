# Agentic Development — kit

Orquestrador do **Spec Kit** com o **Superpowers** para desenvolver com agentes de IA (Claude Code). Ele traz três coisas: especificação como fonte de verdade, trilhas por porte e risco, e gates humanos. Um script instala o processo num projeto, os comandos chegam por um plugin e o CI barra o que estiver faltando.

## O que é

```
Spec Kit      → specify · clarify · plan · tasks · analyze · converge   (fonte de verdade: o quê e como)
   ↓
Superpowers   → brainstorming · writing-plans · TDD · debugging · verificação · review   (disciplina de execução)
   ↓
Claude Code   → plugin agentic: /agentic:feature · /agentic:bug · /agentic:modulo   (orquestração e evidências)
```

| Trilha | Quando | Gates humanos |
|---|---|---|
| 1 · Bug | correção pequena, sem mudar requisito | PR |
| 2 · Feature | feature coesa, risco médio, sem arquitetura nova | trilha, plan, PR |
| 3 · Crítica | autenticação, dados pessoais, dinheiro, integrações, ambiguidade alta | spec, arquitetura, segurança, analyze, PR |
| 4 · Módulo | módulo inteiro, só decomposição | discovery, arquitetura, feature map |

**Sempre humano:** regra de negócio, arquitetura e ADRs, segurança, merge e push na `main`, e qualquer ação destrutiva ou em produção.

O processo completo está no manual, que vai para cada projeto: [`payload/docs/agentic-manual.md`](payload/docs/agentic-manual.md).

## Requisitos

| Requisito | Como validar |
|---|---|
| Conta Claude Pro, Max, Team ou Enterprise | login no `claude` |
| Git e Python 3.11+ | `git --version` · `python --version` |
| Claude Code: `curl -fsSL https://claude.ai/install.sh \| bash` (Windows: `irm https://claude.ai/install.ps1 \| iex`) | `claude --version` · `claude doctor` |
| uv: `curl -LsSf https://astral.sh/uv/install.sh \| sh` (Windows: `irm https://astral.sh/uv/install.ps1 \| iex`) | `uv --version` |
| Spec Kit, na versão homologada pelo time: `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@vX.Y.Z` | `specify self check` |
| Superpowers: na sessão `claude`, `/plugin install superpowers@claude-plugins-official` | `/plugin` lista `superpowers` |

**No projeto:**
- permissão de escrita e de criar branch;
- um CI funcionando com build e testes (sem ele, monte o mínimo antes);
- o resultado atual da suíte de testes anotado, para saber o que já estava quebrado antes.

## Instalar num projeto

O mesmo caminho serve para projeto novo (repositório vazio) e existente. Faça numa branch de adoção.

```bash
git clone https://github.com/lucere-dev/agentic-development.git ~/agentic-template   # uma vez
cd <projeto> && git checkout -b adota-agentic
~/agentic-template/scripts/adopt.sh .        # copia payload/; nunca sobrescreve
specify init --here --integration claude
claude plugin marketplace add lucere-dev/agentic-development        # uma vez por máquina
claude plugin install agentic@agentic-development --scope project   # uma vez por clone
```

1. **Colisões.** Quando o projeto já tem um arquivo, o `adopt.sh` deixa a versão do kit ao lado, como `<arquivo>.kit`, e imprime um prompt de merge para colar no `claude`. Revise o `git diff` e não deixe nenhum `.kit` nem `CONFLITO: decidir` para trás.
2. **Constitution.** Crie com `/speckit.constitution` e o prompt do manual (§3.1), a partir de `~/agentic-template/templates/constitution-seed.md`. Em projeto existente, o prompt descreve os padrões que o código já segue e não inventa padrões novos. Em projeto novo, sem código para inspecionar, você define os `[AJUSTAR]` com o agente.
3. **Projeto existente.** Faça overview da arquitetura real, ADRs das decisões já de pé e characterization tests, com os prompts do manual (§3.2).
4. **Validar e abrir o PR.** Rode `./scripts/validate-structure.sh` até `ESTRUTURA OK` e abra o PR da adoção, revisado por outra pessoa.
5. **Calibrar.** As 2–3 primeiras demandas são Trilha 1 ou 2, em área bem testada (manual §3.2).

| Problema | Ação |
|---|---|
| `claude` ou `specify`: command not found | abra um terminal novo; `uv tool update-shell` |
| `/speckit.*` não aparecem | `specify init --here --integration claude` na raiz do projeto |
| `/agentic:*` não aparecem | `claude plugin marketplace add …` e `claude plugin install …` (acima) |
| `validate-structure.sh` reprova com `[AJUSTAR` | preencha a constitution e o overview |
| Agente propõe refatorações não pedidas | reforce na constitution "padrões existentes têm preferência" e melhore o overview |

## Uso diário

```
/agentic:feature "descrição da demanda"   # triagem + Trilha 2 ou 3, parando nos gates
/agentic:bug "descrição + reprodução"     # Trilha 1: teste que reproduz → causa raiz → correção → PR
/agentic:modulo "nome e objetivo"         # Trilha 4: só decomposição
```

Só os nomes com o prefixo `agentic:` funcionam. O nome curto do comando de bug colide com um comando do próprio Claude Code (ADR-004).

No terminal, na raiz do projeto: `./scripts/new-feature.sh nome-da-feature` cria `specs/NNN-nome/`, e `./scripts/validate-structure.sh` roda a mesma checagem do CI.

Quando o kit publica uma versão nova do plugin, os projetos recebem os comandos atualizados sem precisar de PR. Confira em `/plugin` → Marketplaces se a atualização automática do `agentic-development` está ligada.

## Para o time

- **Proteção da `main`**, em cada projeto e no kit:
  - push direto proibido;
  - PR com ao menos uma aprovação humana;
  - status checks obrigatórios na `main`: no projeto, `validate-structure` + build/testes; no kit, `validate-kit`.
  - CODEOWNERS para a constitution, `docs/adr/` e workflows de CI.
- **Habilitar um dev:**
  1. O tech lead prepara um repositório de treino seguindo "Instalar num projeto" até `ESTRUTURA OK`. O dev instala os Requisitos, clona o repositório e roda os dois comandos `claude plugin` no clone.
  2. No repositório de treino, a pessoa refaz a feature-exemplo `specs/000-exemplo-favoritar-itens` com `/agentic:feature`, comparando o resultado com o gabarito.
  3. Depois conduz um `/agentic:bug` num bug introduzido de propósito.
  4. Está habilitada quando aponta, para cada FR, a task e o teste que o cobrem, e sabe triar uma demanda nas 4 trilhas.
- **Rotina:**
  - revisão da spec antes de implementar (Trilhas 2–4);
  - retro quinzenal do processo;
  - a constitution só muda por PR aprovado pelo dono;
  - roteiro por fases e métricas no manual (§15 e §12).
- **Projetos adotados antes do plugin** têm cópias dos comandos em `.claude/skills/`. Para migrar, numa branch:
  1. Rode `~/agentic-template/scripts/adopt.sh .` de novo. Quase tudo volta como `.kit`.
  2. Substitua o script de validação sem fundir: `mv scripts/validate-structure.sh.kit scripts/validate-structure.sh`. O antigo exige `.claude/skills/` e quebra o CI. Faça o mesmo com `.github/workflows/validate-structure.yml.kit`, se o projeto usa o workflow do kit sem alterações.
  3. Una as chaves de `.claude/settings.json.kit` ao `settings.json` existente. Troque a seção "Comandos orquestradores" do `CLAUDE.md` pela do `CLAUDE.md.kit`.
  4. Apague `.claude/skills/feature/`, `.claude/skills/bug/` e `.claude/skills/modulo/`, e instale o plugin (comandos acima).
  5. Rode `./scripts/validate-structure.sh` até `ESTRUTURA OK`, sem avisos do plugin.

## Manter o kit

```
raiz/                     → o kit: README, CLAUDE.md, docs/ (adr, process, roadmap), constitution-seed, scripts
payload/                  → o que vai para cada projeto, exatamente como fica lá (ADR-003)
plugins/agentic/          → os comandos, publicados pelo marketplace .claude-plugin/ (ADR-004)
```

- Regras para quem mantém o kit: [`CLAUDE.md`](CLAUDE.md).
- Uma vez, ao assumir o kit: preencha em `templates/constitution-seed.md` os `[AJUSTAR ... da empresa]` (cofre de segredos, padrão de erro e paginação, convenção de branch e commit, logs, métricas e traces). Assim as regras corporativas saem iguais em todos os projetos.
- Toda melhoria passa por design e plano em `docs/process/`, `bash scripts/validate-kit.sh` verde e PR.
- Mudança em `plugins/agentic/` aumenta a `version` do `plugin.json`.
- Decisões em [`docs/adr/`](docs/adr/). Próximas melhorias em [`docs/roadmap.md`](docs/roadmap.md).
