# ADR-005: Plugin autossuficiente — instalar e configurar o projeto sem clonar o kit

Status: Accepted
Data: 2026-12-01
Decisores: Thiago Fernandes

> ADR do kit. Não é copiado para os projetos. Altera o ADR-003 (onde fica o `payload/`) e o ADR-004 (escopo de instalação e o que o plugin carrega).

## Contexto

Hoje, para usar o processo num projeto, a pessoa:

1. clona o kit (`~/agentic-template`);
2. roda `adopt.sh`, `specify init` e os dois comandos `claude plugin`;
3. segue os passos de constitution e protocolo brownfield lendo o README e o manual.

Nos projetos adotados antes do plugin, a migração é uma lista manual de passos no README.

Os comandos já chegam por plugin (ADR-004). A proposta do humano é que o plugin baste:

- o dev instala o plugin;
- um comando (`/agentic:config`) confere os requisitos, configura o projeto aberto e diz o que falta;
- `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` avisam quando algo ainda está pendente.

### Spike (2026-12-01, Claude Code 2.1.326, Windows 11 + Git Bash)

Plugin de teste com `payload/`, `scripts/copy.sh` e uma skill, num marketplace local; projetos de treino vazios. Tudo foi removido de `~/.claude` ao final.

| # | Teste | Resultado |
|---|---|---|
| 1 | `${CLAUDE_PLUGIN_ROOT}` no corpo da skill | ✅ substituído pelo caminho real do plugin |
| 2 | A skill roda um script do plugin que copia `payload/` para o projeto, com `allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/copy.sh:*)` no frontmatter, sem nenhuma permissão extra na linha de comando | ✅ `docs/hello.md` copiado para o projeto |
| 3 | Injeção `` !`ls ${CLAUDE_PLUGIN_ROOT}/...` `` no corpo da skill | ❌ bloqueada: só lista arquivos dentro da pasta do projeto. Não usar injeção para ler o plugin. |
| 4 | Comando com `"$(pwd)"` no lugar do script pré-autorizado | ❌ bloqueado pela checagem de permissão. O comando da skill deve ser fixo, sem substituição de shell. |
| 5 | `dependencies: ["example-plugin@claude-plugins-official"]` no `plugin.json`, dependência não instalada | ⚠️ a dependência **não** é instalada sozinha, e o plugin **não carrega** ("Dependency ... is not installed"). |
| 6 | Projeto com `extraKnownMarketplaces` + `enabledPlugins` no `settings.json`, nada instalado, em `claude -p` | ⚠️ nada é instalado: a pasta não é confiável em modo não interativo (comportamento documentado). O fluxo interativo de confiança não foi testado. |

### Teste real a partir do GitHub (2026-12-01, implementação, branch do PR #6)

O plugin foi instalado com `claude plugin marketplace add lucere-dev/agentic-development#<branch>` e chegou ao cache (`~/.claude/plugins/cache/agentic-development/agentic/1.1.0/`), **sem repositório git**.

| # | Teste | Resultado |
|---|---|---|
| 7 | `adopt.sh` rodando do cache | ❌ → ✅ copiava 0 arquivos com exit 0: fora de um repositório o `git ls-files` falhava e, com `pipefail`, a listagem morria em silêncio. Corrigido, com teste no `validate-kit.sh` (cópia do plugin fora de qualquer repositório) e erro explícito para payload vazio. |
| 8 | `/agentic:feature` num repositório vazio, `claude -p`, plugin do **cache** | ⚠️ → ✅ o comando pediu aprovação para o `preflight.sh`. **Causa real (achada no PR #9):** o frontmatter do `feature/SKILL.md` era YAML inválido (`argument-hint` com aspas seguidas de texto), e o Claude Code carregava a skill sem metadados, sem `allowed-tools`. Corrigido, refeito a partir do GitHub (plugin 1.3.0): `/agentic:feature` e `/agentic:bug` rodam o `preflight.sh` do cache **sem pedir aprovação**. |
| 9 | O mesmo, plugin lido de uma **pasta local** (marketplace de diretório) | ✅ o `allowed-tools` funciona: saem as linhas `Pendente:` e a orientação para rodar `/agentic:config`, sem nenhum arquivo criado. |

**Consequência dos testes 8 e 9 (revista no PR #9):** a pré-autorização pelo `allowed-tools` funciona também do cache. Se alguma configuração de permissões da máquina pedir aprovação, a pessoa aprova e o comando segue. Sem aprovação, o comando para sem fazer nada. O `validate-kit.sh` passou a validar o frontmatter das skills, para o defeito não voltar.

**Ainda não verificado:**
- Linux e macOS;
- o prompt de instalação que um segundo dev recebe ao confiar na pasta do projeto (teste interativo, humano).

## Decisão

### 1. O plugin carrega tudo o que vai para o projeto

```
plugins/agentic/
├── .claude-plugin/plugin.json
├── skills/{config,feature,bug,modulo}/SKILL.md
├── scripts/adopt.sh          ← movido de scripts/
├── scripts/preflight.sh      ← novo: checagem rápida antes das trilhas
├── templates/constitution-seed.md   ← movido de templates/
└── payload/                  ← movido da raiz (ADR-003 continua valendo: espelho da raiz de um projeto)
```

- Os arquivos continuam sendo **copiados** para o projeto. O manual, os templates, o `validate-structure.sh` e o CI continuam no repositório de cada projeto, onde as pessoas leem e o CI roda.
- A raiz do kit fica com o README, `CLAUDE.md`, `docs/`, o `validate-kit.sh` e o marketplace.
- Quem mantém o kit ainda pode rodar o script direto do clone: `plugins/agentic/scripts/adopt.sh <projeto>`.

### 2. `/agentic:config` — configurar e diagnosticar

Roda na raiz do projeto aberto: "informar o projeto" é abrir o `claude` nele. Pode rodar quantas vezes quiser; cada execução:

1. **Requisitos da máquina.** Confere `git`, `uv`, `specify` e Superpowers. Para cada item faltando, mostra o comando de instalação e só roda com a permissão da pessoa.
2. **Arquivos do processo.** Roda o `adopt.sh` do plugin, pré-autorizado no `allowed-tools`. Nunca sobrescreve: colisão vira `.kit`, e a skill conduz o merge com as regras de hoje.
3. **Spec Kit.** Se não houver `.specify/`, roda `specify init --here --integration claude`, com permissão.
4. **Constitution e protocolo brownfield.** Conduz os prompts do manual (§3.1 e §3.2) e **para nos gates humanos**: revisão da constitution e aprovação de ADRs.
5. **Fecha.** Roda `./scripts/validate-structure.sh` e mostra uma lista de pendências: o que está feito, o que falta e quem faz (agente ou humano).

A migração dos projetos adotados antes do plugin passa a ser rodar `/agentic:config`. Ele detecta `.claude/skills/{feature,bug,modulo}` e o `validate-structure.sh` antigo, e propõe a troca. A seção de migração sai do README.

### 3. Checagem antes das trilhas

`/agentic:feature`, `/agentic:bug` e `/agentic:modulo` começam rodando `preflight.sh` (pré-autorizado). Ele confere:
- se existe `.specify/`;
- se a constitution está sem `[AJUSTAR]`/`PENDENTE`;
- se o `.claude/settings.json` liga o plugin;
- se não sobrou nenhum `.kit`.

Se algo falha, o comando **para** e mostra: `Pendente: <itens> — rode /agentic:config`. A checagem é rápida e não substitui o `validate-structure.sh` do CI.

### 4. Superpowers: checado, não declarado como dependência

O spike mostrou que uma dependência de outro marketplace não é instalada sozinha e impede o `agentic` de carregar. Se ela fosse declarada, o dev sem Superpowers não teria nem o `/agentic:config` para guiá-lo. Então:
- o `/agentic:config` confere o Superpowers e mostra o comando de instalação;
- o `.claude/settings.json` do payload passa a ligar também `superpowers@claude-plugins-official`, se o teste interativo confirmar que isso oferece a instalação ao dev.

### 5. Instalação: uma vez por máquina

```
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development
```

- A instalação passa a ser no escopo do usuário (padrão), não mais `--scope project` por clone. O `/agentic:config` precisa existir antes de o projeto estar configurado.
- O `.claude/settings.json` do projeto continua registrando o marketplace e ligando o plugin, para quem clona o projeto depois.

### 6. Documentação e validação

- O README encolhe para:
  - o que é;
  - requisitos (só o Claude Code é obrigatório antes; o resto o `/agentic:config` confere);
  - os dois comandos;
  - `/agentic:config`;
  - uso diário;
  - para o time;
  - manter o kit.
- O `validate-kit.sh` segue os novos caminhos e ganha testes:
  - `preflight.sh` num projeto incompleto (falha) e num completo (passa);
  - o `allowed-tools` das skills aponta para scripts que existem no plugin.

## Consequências

**Positivas**
- O dev não clona nada: dois comandos, uma vez por máquina, e `/agentic:config`.
- Adoção, diagnóstico e migração viram o mesmo comando, que pode ser repetido.
- Ninguém começa uma trilha num projeto pela metade: a checagem barra e diz o que fazer.
- Melhorias no `adopt.sh` e na seed chegam pelo mesmo canal do plugin.

**Negativas**
- Arquivos novos do payload chegam com o plugin, mas só entram no projeto quando alguém roda `/agentic:config` de novo, e por PR, como hoje.
- O `/agentic:config` executa passos que hoje são manuais (`specify init`, instalação de ferramentas). Cada um depende de a pessoa aprovar a permissão. Um passo mal escrito na skill atinge todos os projetos ao mesmo tempo (mesmo risco do ADR-004).
- A checagem antes das trilhas acrescenta alguns segundos a cada comando.
- O plugin fica maior: o cache passa a ter o payload inteiro, que é pequeno, só texto.
- Os ADRs 003 e 004 ficam parcialmente substituídos. A estrutura da raiz muda de novo, logo depois do ADR-003.

## Alternativas consideradas

- **Manter o clone do kit e só criar o `/agentic:config` como guia (sem cópia pelo plugin):** muda menos a estrutura, mas o dev continua clonando. É justamente o que se quer eliminar.
- **Plugin sem cópia (manual e templates lidos direto do cache do plugin):** nada copiado. Mas o manual sai do repositório do projeto, o CI não tem o `validate-structure.sh` e os projetos deixam de poder revisar o processo por PR. Já descartada no ADR-004.
- **Declarar o Superpowers em `dependencies`:** erro explícito quando falta, mas o `agentic` não carrega e ninguém guia o dev (spike, teste 5).
- **Checagem antes das trilhas só avisando, sem parar:** menos atrito, mas é o tipo de aviso que vira costume ignorar (regra do roadmap: nenhuma etapa "pulada por costume").

## Decisões humanas (2026-12-01)

Aprovadas as propostas:
1. ADR aprovado como está.
2. Nome do comando: `/agentic:config`.
3. A checagem antes das trilhas **para** o comando quando há pendência.
4. Esta melhoria entra no roadmap antes do paralelismo (4ª melhoria).
