# ADR-004: Distribuir `/feature`, `/bug` e `/modulo` como plugin do Claude Code

Status: Accepted
Data: 2026-12-01
Decisores: Thiago Fernandes

> ADR do kit. Não é copiado para os projetos. Altera o ADR-003 só no ponto em que `payload/.claude/skills/` deixa de existir.

## Contexto

Pelo ADR-003, os comandos orquestradores (`/feature`, `/bug`, `/modulo`) estão em `payload/.claude/skills/` e chegam aos projetos como cópia feita pelo `adopt.sh`. Quando o processo muda, cada projeto precisa:

1. rodar o `adopt.sh` de novo;
2. fundir os `.kit`;
3. abrir um PR.

São justamente esses três arquivos que mais mudam: a integração com o Superpowers e o acompanhamento visual mexeram neles, e as próximas melhorias (paralelismo e multi-repo) também vão mexer.

As skills do Superpowers não são copiadas. Elas chegam por um plugin do Claude Code, instalado a partir de um marketplace, e se atualizam sem PR nos projetos.

Fatos verificados na documentação oficial do Claude Code em 2026-12-01 (code.claude.com/docs, páginas de plugins):

- Plugin = `.claude-plugin/plugin.json` (`name` obrigatório, em kebab-case) + `skills/<nome>/SKILL.md`. As skills são invocadas como `/<plugin>:<skill>`. **Teste real (2026-12-01, Claude Code CLI, `claude -p` num repositório de treino com o plugin instalado):** `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` carregam as instruções do comando; `/feature` e `/modulo` não carregam nada, e `/bug` colide com um comando do próprio Claude Code ("isn't available in this environment"). Conclusão: só os nomes com prefixo valem, e a documentação usa apenas eles.
- Marketplace = `.claude-plugin/marketplace.json` (`name`, `owner`, `plugins[]`). Um mesmo repositório pode ter o marketplace e o plugin numa subpasta (`"source": "./plugins/agentic"`). A origem pode ser fixada por `ref` (tag ou branch) ou `sha`.
- Projeto: `.claude/settings.json` com `extraKnownMarketplaces` e `enabledPlugins` registra o marketplace e liga o plugin. O registro só vale depois que a pessoa aceita a pasta como confiável. Ligar o plugin **não instala**: cada dev roda `claude plugin install <plugin>@<marketplace> --scope project` uma vez por clone. Quando a organização define `enabledPlugins` nas *managed settings*, a instalação é forçada para todos.
- Atualização automática: **desligada por padrão** para marketplaces de terceiros. Liga com `"autoUpdate": true` na entrada do marketplace. A verificação roda depois da primeira mensagem da sessão, em até 10 minutos.
- Versão: se o `plugin.json` tem `version` e ela não muda, ninguém recebe a atualização. Sem `version`, cada commit conta como versão nova.
- Arquivos dentro do plugin são referenciados por `${CLAUDE_PLUGIN_ROOT}`, que é substituído no corpo da skill.
- Repositório privado: o Claude Code usa as credenciais git da máquina (SSH ou credential helper, por exemplo `gh auth setup-git`). Um `GITHUB_TOKEN` sozinho não basta.

## Decisão

O repositório do kit passa a ser também um marketplace com um plugin. **Só os três comandos** vão para o plugin. O resto do `payload/` continua sendo copiado.

```
agentic-development/
├── .claude-plugin/marketplace.json      ← marketplace do kit
├── plugins/agentic/                     ← o plugin
│   ├── .claude-plugin/plugin.json       ← name "agentic", version
│   └── skills/{feature,bug,modulo}/SKILL.md
└── payload/
    └── .claude/settings.json            ← registra o marketplace, liga agentic@<marketplace>, autoUpdate
                                           (sai payload/.claude/skills/)
```

- **Canal de atualização:** o `plugin.json` tem `version`. Toda mudança nas skills aumenta a versão, e o CI do kit cobra isso. Os projetos seguem a branch `main` do kit com `autoUpdate: true`. O PR do kit, com revisão humana e CI, é o portão de release.
- **O que continua sendo copiado e por quê:**
  - `CLAUDE.md` e constitution: são de cada projeto;
  - manual, templates e feature-exemplo: são lidos por pessoas no repositório do projeto;
  - `validate-structure.sh` e o workflow: o CI não roda Claude Code.
- **Validação:**
  - o `validate-kit.sh` passa a checar as citações das skills (Superpowers, painel visual) em `plugins/agentic/`, além do `marketplace.json` e do `plugin.json`;
  - o `validate-structure.sh` dos projetos deixa de exigir `.claude/skills/` e passa a exigir que o `.claude/settings.json` registre o marketplace e ligue o plugin.
- **Instalação nos projetos:** o `adopt.sh` e o ADOPTION passam a incluir o passo `claude plugin install agentic@<marketplace> --scope project`. O ONBOARDING também, porque é um passo por dev e por clone.
- **Nomes dos comandos:** `/agentic:feature`, `/agentic:bug` e `/agentic:modulo` — os únicos que funcionam (teste real acima).

## Consequências

**Positivas**
- Uma mudança nos comandos chega a todos os projetos sem PR em cada um.
- Mesmo modelo de distribuição do Superpowers.
- Versão explícita e histórico de releases no kit.

**Negativas**
- Uma mudança errada nos comandos atinge todos os projetos ao mesmo tempo. O único filtro passa a ser o PR e o CI do kit.
- Cada dev precisa instalar o plugin uma vez por clone, a menos que a organização use *managed settings*.
- O nome dos comandos fica mais longo (`/agentic:feature`).
- Um projeto deixa de "congelar" a versão do processo, a menos que fixe um `ref`.
- Se o repositório do kit virar privado, cada máquina precisa de credencial git para instalar e atualizar.
- Os projetos já adotados precisam de uma migração única: remover `.claude/skills/{feature,bug,modulo}` e adicionar o `settings.json`. Se as cópias antigas ficarem, `/feature` (cópia antiga) e `/agentic:feature` (plugin) coexistem.

## Alternativas consideradas

- **Plugin com tudo (comandos, manual e templates):** menos coisas copiadas. Em troca, o manual e os templates somem do repositório do projeto, onde as pessoas leem e revisam, e as skills dependem de `${CLAUDE_PLUGIN_ROOT}` para achar os templates. Pode ser um passo seguinte.
- **Continuar copiando as skills:** sem instalação extra nem nome longo, mas mantém o custo de rever todos os projetos a cada mudança. É o problema que motivou este ADR.
- **Projetos fixam uma tag (`ref`) em vez de seguir a `main`:** atualização controlada por projeto, mas trocar a tag volta a exigir um PR por projeto. Útil como exceção, não como padrão.

## Decisões humanas (2026-12-01)

Aprovadas as propostas:
1. Plugin `agentic`, marketplace `agentic-development`.
2. Projetos seguem a `main` do kit com `autoUpdate: true`; versão do plugin aumenta a cada mudança nas skills.
3. Instalação por dev (`claude plugin install agentic@agentic-development --scope project`).
4. Migração dos projetos já adotados por passo documentado no ADOPTION.
5. Implementação depois do merge do PR #2, antes do paralelismo. Alterado pelo humano no mesmo dia: começar já, empilhado sobre o PR #2.
