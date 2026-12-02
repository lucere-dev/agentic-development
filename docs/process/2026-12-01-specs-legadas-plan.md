# Specs antigas no modo multi-repo — design curto e plano

> **Para agentes executores:** superpowers:executing-plans (execução nativa). Suíte: `bash scripts/validate-kit.sh`.

## Design (aprovado pelo humano em 2026-12-01)

**Por quê.** Um projeto que já usava o processo tem specs escritas no próprio repositório de código (`specs/NNN-*/`, sem `.origem.json`). Ao ligar o modo multi-repo, isso causa dois problemas:
1. **CI.** O `validate-structure.sh` barra spec sem `.origem.json`.
2. **Numeração.** O repositório de specs numera desde `001`. O `sync-spec.sh 001` daria conflito com a `specs/001-*` antiga.

**Decisão humana:** abordagem **A**. Ao ligar o modo num repositório de código, as specs antigas são **movidas para `specs/legado/NNN-nome/`** com `git mv`, só com o OK humano. Descartada: B, que mantinha as specs no lugar com uma lista de legadas e deslocava a numeração no repositório de specs. Ela exigiria coordenar números entre repositórios e depender de um número inicial no Spec Kit.

**Como fica:**
- **`sync-spec.sh --legado`** só lista e nunca altera nada:
  - `LEGADO: specs/NNN-nome`, para cada pasta `specs/NNN-*` sem `.origem.json`, exceto o gabarito `specs/000-exemplo-*`;
  - `NADA LEGADO`, quando não há nenhuma.
- **`sync-spec.sh --legado --mover`** faz `git mv specs/NNN-nome specs/legado/NNN-nome` para cada pasta listada e imprime `MOVIDO: ...`.
  - Recusa (`ERRO`, exit 3, nada movido) se alguma pasta listada tiver alterações não comitadas ou arquivos não rastreados: pode ser uma feature em andamento, que precisa ser terminada antes.
  - Recusa também se `specs/legado/NNN-nome` já existir.
  - Não comita: o commit é humano, na branch de adoção.
- **`/agentic:config`, Passo 4.1, papel código:** depois de gravar o `.agentic/multirepo.json` e testar o acesso, roda `--legado`. Se houver specs antigas:
  - mostra a lista;
  - pergunta se alguma está em andamento (se estiver, termine antes de ligar o modo);
  - explica que os links antigos para essas pastas deixam de apontar;
  - só com o OK roda `--legado --mover`.
- **`validate-structure.sh`:** ignora `specs/legado/` na seção Specs (nome fora do padrão `NNN`, sem `spec.md` na raiz) e na seção Multi-repo. As specs dentro de `legado/` não são validadas como features ativas.
- **Manual §3.4:** uma linha sobre specs antigas.
- **Plugin:** `1.5.0` → `1.6.0`.

**Fora do escopo:** reescrever links antigos; levar as specs antigas para o repositório de specs.

## Restrições globais

- **Branch:** `specs-legadas`, a partir de `faxina` (PR #11 ainda não mergeado). PR para a `main`. O merge vem depois do #11.
- O script nunca comita, nunca apaga e nunca usa `git mv -f`.
- bash 3.2, `set -u`, sem `pipefail` em pipeline com git.
- Comando na skill: `bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --legado` e `... --legado --mover`, com o comando fixo. O `allowed-tools` do `sync-spec.sh` já existe no `config`.

## Foco de revisão

1. Uma spec antiga **em andamento** (arquivo modificado ou novo) nunca é movida pela metade.
2. O gabarito `000-exemplo-*` nunca é listado nem movido.
3. Depois de mover, o `sync-spec.sh 001` vindo do repositório de specs funciona sem conflito.
4. O `validate-structure.sh` não reclama de `specs/legado/` em nenhuma seção.

---

### Task 1 — Testes (RED)

Num repositório de código com `.agentic/multirepo.json` (papel `codigo`, origem = o `specs.git` local do smoke) e com specs antigas comitadas: `specs/001-antiga/spec.md` e `specs/002-outra/{spec.md,plan.md}`, mais o `000-exemplo` do payload.

| Caso | Esperado |
|---|---|
| `--legado` | lista `001-antiga` e `002-outra`, sem `000-exemplo`, e não altera nada (`git status` limpo) |
| modificar `specs/002-outra/plan.md` e rodar `--legado --mover` | `ERRO`, nada movido |
| desfazer e rodar `--legado --mover` | `MOVIDO` para as duas; `specs/legado/001-antiga/spec.md` existe; `git status` mostra renomeações |
| `--legado` de novo | `NADA LEGADO` |
| `validate-structure.sh` | nenhuma linha de ERRO ou AVISO citando `legado` |
| `sync-spec.sh 001`, com a origem tendo `specs/001-*` | `SPEC COPIADA` |

Checagem estática: o `config` cita `sync-spec.sh --legado` e `--legado --mover`.

- [ ] Rodar e anotar N erros. Commit: `test(kit): specs antigas no modo multi-repo`.

### Task 2 — Implementação

- [ ] `sync-spec.sh`: modos `--legado` e `--legado --mover`, com as regras do design. Eles rodam antes de `sync_mirror`, porque não precisam de rede.
- [ ] `validate-structure.sh`: excluir `specs/legado` nas seções Specs e Multi-repo.
- [ ] `config/SKILL.md`: passo das specs antigas no Passo 4.1.
- [ ] Manual §3.4: a linha sobre specs antigas.
- [ ] `plugin.json` → `1.6.0`.
- [ ] Commit: `feat: specs antigas vao para specs/legado ao ligar o multi-repo`.

### Task 3 — Verificação e PR

- [ ] Suíte → `0 erro(s)`. Teste negativo: tirar a recusa de pasta com alteração → ERRO.
- [ ] `claude plugin validate plugins/agentic`. CI verde em Ubuntu e macOS.
- [ ] Revisão independente (subagente opus). Critical/Important: corrigir com RED→GREEN.
- [ ] PR para a `main`. Merge humano, depois do #11.
