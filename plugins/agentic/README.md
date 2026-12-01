# Plugin `agentic`

Comandos que orquestram o processo de Agentic Development num projeto (ADR-004 do kit):

| Comando | Trilha |
|---|---|
| `/agentic:feature "descrição"` | triagem + Trilhas 2 e 3, com os gates humanos |
| `/agentic:bug "descrição + reprodução"` | Trilha 1 |
| `/agentic:modulo "nome e objetivo"` | Trilha 4 (só decomposição) |

## Instalação no projeto

O `.claude/settings.json` que o `adopt.sh` copia declara o marketplace `agentic-development` e liga o plugin com atualização automática. A declaração só vale em pasta confiável, então cada dev registra o marketplace (uma vez por máquina) e instala o plugin (uma vez por clone):

```bash
claude plugin marketplace add lucere-dev/agentic-development
claude plugin install agentic@agentic-development --scope project
```

## Manutenção

As skills ficam em `skills/<comando>/SKILL.md`. **Toda mudança aqui aumenta a `version` em `.claude-plugin/plugin.json`**, senão os projetos não recebem a atualização. O `scripts/validate-kit.sh` cobra isso no CI.

As skills usam caminhos do projeto (`docs/agentic-manual.md`, `templates/…`, `scripts/new-feature.sh`), que chegam pelo `payload/`.
