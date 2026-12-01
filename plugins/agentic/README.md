# Plugin `agentic`

Comandos que configuram e orquestram o processo de Agentic Development num projeto (ADR-004 e ADR-005 do kit):

| Comando | Trilha |
|---|---|
| `/agentic:config` | configura o projeto aberto e mostra o que falta (também migra projetos antigos) |
| `/agentic:feature "descrição"` | triagem + Trilhas 2 e 3, com os gates humanos |
| `/agentic:bug "descrição + reprodução"` | Trilha 1 |
| `/agentic:modulo "nome e objetivo"` | Trilha 4 (só decomposição) |

## Instalação

Uma vez por máquina:

```bash
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development
```

Depois, na raiz de cada projeto, `/agentic:config`. O `.claude/settings.json` que ele copia declara o marketplace com atualização automática e liga o plugin.

## Manutenção

As skills ficam em `skills/<comando>/SKILL.md`. **Toda mudança aqui aumenta a `version` em `.claude-plugin/plugin.json`**, senão os projetos não recebem a atualização. O `scripts/validate-kit.sh` cobra isso no CI.

As skills usam caminhos do projeto (`docs/agentic-manual.md`, `templates/…`, `scripts/new-feature.sh`), que chegam pelo `payload/`. Arquivos do próprio plugin são citados como `${CLAUDE_PLUGIN_ROOT}/...`; scripts chamados por uma skill ficam no `allowed-tools` dela, com o comando fixo (sem `$(...)` nem injeção `!`), como mostrou o spike do ADR-005.

| Pasta | Conteúdo |
|---|---|
| `scripts/adopt.sh` | copia o `payload/` para o projeto, sem sobrescrever (colisão vira `.kit`) |
| `scripts/sync-spec.sh` | modo multi-repo: puxa a spec aprovada do repositório de specs (`<NNN>`), confere atraso (`--verificar`) e acesso (`--testar`) |
| `scripts/isolamento.sh` | branch por demanda (`<branch>`) e lista de limpeza (`--limpeza`); nunca apaga nada |
| `scripts/preflight.sh` | checagem antes das trilhas; `Pendente: ...` e exit 1, ou `PREFLIGHT OK` |
| `templates/constitution-seed.md` | base da constitution de cada projeto |
| `templates/stacks/{dotnet,angular}/` | presets da stack da casa (constitution e overview), usados pelo `/agentic:config`; não são copiados para o projeto |
| `payload/` | espelho da raiz de um projeto (ADR-003) |
