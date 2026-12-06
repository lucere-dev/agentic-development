# Agentic Development — kit

Orquestrador do **Spec Kit** com o **Superpowers** para desenvolver com agentes de IA (Claude Code). Ele traz três coisas: especificação como fonte de verdade, trilhas por porte e risco, e gates humanos. Tudo chega por um plugin do Claude Code: um comando configura o projeto, os comandos das trilhas param quando falta algo e o CI barra o que estiver faltando.

## O que é

```
Spec Kit      → specify · clarify · plan · tasks · analyze · converge   (fonte de verdade: o quê e como)
   ↓
Superpowers   → brainstorming · writing-plans · TDD · debugging · verificação · review   (disciplina de execução)
   ↓
Claude Code   → plugin agentic: /agentic:config · /agentic:feature · /agentic:bug · /agentic:modulo   (orquestração e evidências)
```

| Trilha | Quando | Gates humanos |
|---|---|---|
| 1 · Bug | correção pequena, sem mudar requisito | PR |
| 2 · Feature | feature coesa, risco médio, sem arquitetura nova | trilha, plan, PR |
| 3 · Crítica | autenticação, dados pessoais, dinheiro, integrações, ambiguidade alta | spec, arquitetura, segurança, analyze, PR |
| 4 · Módulo | módulo inteiro, só decomposição | discovery, arquitetura, feature map |

**Sempre humano:** regra de negócio, arquitetura e ADRs, segurança, merge e push na `main`, e qualquer ação destrutiva ou em produção.

O processo completo está no manual, que vai para cada projeto: [`plugins/agentic/payload/docs/agentic-manual.md`](plugins/agentic/payload/docs/agentic-manual.md).

Para apresentar o processo a quem nunca o viu, há o mapa visual em estilo metrô: [`docs/mapa-agentic.html`](docs/mapa-agentic.html). Baixe o arquivo e abra no navegador. Cada estação explica o que acontece nela.

## Requisitos

Antes de tudo, só o Claude Code. O resto o `/agentic:config` confere e mostra como instalar.

| Requisito | Como validar |
|---|---|
| Conta Claude Pro, Max, Team ou Enterprise | login no `claude` |
| Claude Code: `curl -fsSL https://claude.ai/install.sh \| bash` (Windows: `irm https://claude.ai/install.ps1 \| iex`) | `claude --version` · `claude doctor` |
| Git e Python 3.11+ | `git --version` · `python --version` |
| uv: `curl -LsSf https://astral.sh/uv/install.sh \| sh` (Windows: `irm https://astral.sh/uv/install.ps1 \| iex`) | `uv --version` |
| Spec Kit, na versão homologada pelo time (**v1.4.5**): `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@v1.4.5` | `specify --version` → 1.4.5 |
| Superpowers: na sessão `claude`, `/plugin install superpowers@claude-plugins-official` | `/plugin` lista `superpowers` |
| Opcional, para abrir o PR pela linha de comando: [`gh`](https://cli.github.com) (GitHub) ou [`az`](https://aka.ms/installazurecli) com `az extension add --name azure-devops` (Azure DevOps), com login feito por você | `gh auth status` · `az repos list` |

**No projeto:**
- permissão de escrita e de criar branch;
- um CI funcionando com build e testes (sem ele, monte o mínimo antes);
- o resultado atual da suíte de testes anotado, para saber o que já estava quebrado antes.

## Instalar num projeto

Uma vez por máquina, sem clonar nada:

```bash
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development
```

Depois, na raiz do projeto (novo ou existente), abra o `claude` e rode:

```
/agentic:config
```

Ele propõe uma branch de adoção e conduz tudo, parando nos gates humanos:
1. **Requisitos.** Confere `git`, `uv`, `specify` e Superpowers e mostra o comando do que faltar.
2. **Arquivos do processo.** Copia o manual, os templates, o `CLAUDE.md`, a validação e o CI. Nunca sobrescreve: quando o projeto já tem o arquivo, conduz o merge com a versão do kit. Conflitos ficam marcados `CONFLITO: decidir` para você.
3. **Spec Kit.** Roda `specify init --here --integration claude`.
4. **Constitution.** Parte da seed do kit: regras do processo, iguais em todos os projetos, e trechos `[AJUSTAR]` que cada projeto define. Em projeto existente, descreve os padrões que o código já segue, sem inventar padrões novos. Em projeto novo, você define os `[AJUSTAR]` com o agente. Você revisa linha a linha.
   - **.NET e Angular (padrão da casa).** O `/agentic:config` detecta a stack (`.csproj`/`.sln`, `angular.json`).
     - Projeto novo: a constitution e o overview partem do template da stack (Clean Architecture, xUnit, Jest). Sobram para definir as versões, o ORM e o banco, o estilo de componente Angular e os itens por projeto da seed (segredos, API, branch/commit, observabilidade).
     - Projeto existente: o template vira lista de verificação. O que o código já segue vira regra; o que diverge vira proposta para você decidir.
5. **Projeto existente.** Faz o overview da arquitetura real, os ADRs das decisões já de pé e os characterization tests (manual §3.2). Cada ADR é aprovado por você.
   - **Vários repositórios (back, front, mobile)?** O `/agentic:config` liga o modo multi-repo: a spec nasce num repositório de specs e cada repositório de código puxa uma cópia travada (manual §3.4).
6. **Fechamento.** Roda `./scripts/validate-structure.sh` e mostra uma tabela do que falta e de quem faz.

Os scripts do plugin (`adopt.sh`, `preflight.sh` e `isolamento.sh`) já vêm pré-autorizados. Se a configuração de permissões da sua máquina pedir aprovação, aprove com "não perguntar de novo". Rode quantas vezes quiser: da segunda vez em diante, ele mostra só o que falta. Abra o PR da adoção, revisado por outra pessoa. As 2–3 primeiras demandas são Trilha 1 ou 2, em área bem testada (manual §3.2).

| Problema | Ação |
|---|---|
| `claude` ou `specify`: command not found | abra um terminal novo; `uv tool update-shell` |
| `/agentic:*` não aparecem | rode os dois comandos `claude plugin` acima e reinicie o `claude` |
| `/agentic:feature` para com `Pendente:` | rode `/agentic:config` e resolva o que ele listar |
| `/speckit-*` não aparecem | `specify init --here --integration claude` na raiz do projeto |
| `validate-structure.sh` reprova com `[AJUSTAR` | preencha a constitution e o overview (`/agentic:config` conduz) |
| Agente propõe refatorações não pedidas | reforce na constitution "padrões existentes têm preferência" e melhore o overview |

## Uso diário

```
/agentic:feature "descrição da demanda"   # triagem + Trilha 2 ou 3, parando nos gates
/agentic:bug "descrição + reprodução"     # Trilha 1: teste que reproduz → causa raiz → correção → PR
/agentic:modulo "nome e objetivo"         # Trilha 4: só decomposição
/agentic:config                           # o que falta no projeto (e configura)
```

**Modo autônomo (opcional, ADR-006):** acrescente `--autonomo` a `/agentic:feature` ou `/agentic:bug` para o agente levar a demanda sozinho até um PR em rascunho. As decisões que seriam suas viram suposições listadas no PR, e você revisa tudo no fim, inclusive a segurança, antes do merge. Para a sessão não parar em pedidos de permissão, ligue um modo de permissão adequado (por exemplo, o modo `auto`) ou uma lista de permissões própria; isso é decisão sua, e o agente nunca muda permissões. Exige o `CLAUDE.md` do projeto atualizado por um `/agentic:config` recente, a árvore sem alterações não comitadas e projeto sem multi-repo. Detalhes no manual, §4.1.

Só os nomes com o prefixo `agentic:` funcionam. O nome curto do comando de bug colide com um comando do próprio Claude Code (ADR-004).

Antes de começar, cada trilha confere se o projeto está pronto: Spec Kit iniciado, constitution sem `[AJUSTAR]`, overview preenchido, nenhum merge `.kit` pendente. Se faltar algo, o comando para e manda rodar `/agentic:config`.

Cada demanda roda num branch próprio (`feature/…`, `bug/…`, `modulo/…`, ou a convenção da constitution), criado no início do comando. A pasta principal fica protegida: com alterações não comitadas, o comando para e você decide. Worktree é opcional, a pedido. O `/agentic:config` lista branches e worktrees já mergeados e só apaga com sua confirmação.

No modo multi-repo, a feature começa no repositório de specs. Depois do merge, cada time roda `/agentic:feature NNN` no seu repositório, que puxa a spec aprovada e segue do plan em diante.

No terminal, na raiz do projeto: `./scripts/new-feature.sh nome-da-feature` cria `specs/NNN-nome/`, e `./scripts/validate-structure.sh` roda a mesma checagem do CI.

Quando o kit publica uma versão nova do plugin, os projetos recebem os comandos atualizados sem precisar de PR. Confira em `/plugin` → Marketplaces se a atualização automática do `agentic-development` está ligada.

Para pegar uma versão nova na hora, rode `claude plugin update agentic@agentic-development` e reinicie o `claude`. O `/reload-plugins` só recarrega a versão já instalada: ele não baixa versão nova. Para ver qual versão está instalada: `claude plugin list`.

Arquivos do processo que já estão no projeto (manual, scripts, templates, `CLAUDE.md`) não mudam com a atualização do plugin. Eles só chegam quando alguém roda `/agentic:config` de novo, que mostra o que mudou e pede o seu OK. O manual e os scripts são do kit e são substituídos; os templates de documento e o `CLAUDE.md` são do projeto e são fundidos. O `.agentic/adocao.json` registra a partir de qual spec o `execution-plan.md` é exigido.

## Para o time

- **Proteção da `main`**, em cada projeto e no kit:
  - push direto proibido;
  - PR com ao menos uma aprovação humana;
  - status checks obrigatórios na `main`: no projeto, `validate-structure` + build/testes; no kit, `validate-kit`.
  - CODEOWNERS para a constitution, `docs/adr/` e workflows de CI.
- **Habilitar um dev:**
  1. O tech lead prepara um repositório de treino com `/agentic:config` até `ESTRUTURA OK`. O dev instala o plugin (os dois comandos acima) e clona o repositório.
  2. No repositório de treino, a pessoa refaz a feature-exemplo `specs/000-exemplo-favoritar-itens` com `/agentic:feature`, comparando o resultado com o gabarito.
  3. Depois conduz um `/agentic:bug` num bug introduzido de propósito.
  4. Está habilitada quando aponta, para cada FR, a task e o teste que o cobrem, e sabe triar uma demanda nas 4 trilhas.
- **Rotina:**
  - revisão da spec antes de implementar (Trilhas 2–4);
  - retro quinzenal do processo;
  - a constitution só muda por PR aprovado pelo dono;
  - roteiro por fases e métricas no manual (§15 e §12).
- **Projetos adotados antes do plugin** (com cópias dos comandos em `.claude/skills/`): a migração é rodar `/agentic:config` numa branch. Ele troca o script de validação antigo, une o `settings.json`, propõe apagar as cópias antigas e termina em `ESTRUTURA OK`.

## Manter o kit

```
raiz/                        → o kit: README, CLAUDE.md, docs/ (adr, process, roadmap), scripts/validate-kit.sh
.claude-plugin/              → o marketplace (ADR-004)
plugins/agentic/             → o plugin (ADR-005)
├── skills/                  → /agentic:config, feature, bug, modulo
├── scripts/                 → adopt.sh (copia o payload) e preflight.sh (checagem antes das trilhas)
├── templates/               → constitution-seed.md
└── payload/                 → o que vai para cada projeto, exatamente como fica lá (ADR-003)
```

- Regras para quem mantém o kit: [`CLAUDE.md`](CLAUDE.md). Só quem mantém clona o kit; para testar sem o plugin, rode `plugins/agentic/scripts/adopt.sh <projeto>` a partir do clone.
- A seed (`plugins/agentic/templates/constitution-seed.md`) não impõe padrões técnicos comuns: cofre de segredos, padrão de API, convenção de branch e commit e observabilidade são definidos por projeto (decisão de 2026-12-01).
- Toda melhoria passa por design e plano em `docs/process/`, `bash scripts/validate-kit.sh` verde e PR.
- Mudança em `plugins/agentic/` aumenta a `version` do `plugin.json`.
- Decisões em [`docs/adr/`](docs/adr/). Próximas melhorias em [`docs/roadmap.md`](docs/roadmap.md).
