# agentic-template — Starter kit corporativo de Agentic Development

Template de repositório para desenvolvimento com agentes de IA: especificação como fonte de verdade, trilhas por porte/risco, gates humanos e validação automática de estrutura.

## Por onde começar

| Você é... | Leia |
|---|---|
| Tech lead montando a estrutura na empresa | **`SETUP.md`** (fases A–E, com validação em cada etapa) |
| Adotando o processo num projeto que JÁ EXISTE | **`ADOPTION.md`** (autocontido: instalação + adoção brownfield + calibragem) |
| Dev novo no time | **`ONBOARDING.md`** (setup + exercícios guiados) |
| Alguém querendo entender o processo | **`payload/docs/agentic-manual.md`** (as 4 trilhas) |
| Mantendo ou evoluindo o kit | **`CLAUDE.md`** + **`docs/process/`** (designs e planos) |
| Quer a visão geral em uma página (o que é, requisitos, como atua) | **`docs/visao-geral.html`** (abra no navegador) |
| Planejando a evolução do processo (workflows do Spec Kit etc.) | **`ROADMAP.md`** (horizontes com gatilhos de avanço) |

## Estrutura (ADR-003)

```
raiz/       → o KIT: guias, ADRs e designs do kit, constitution-seed, adopt.sh, validate-kit.sh
payload/    → o que vai para cada projeto, exatamente como fica lá
              (CLAUDE.md, manual, templates, skills, scripts, CI, feature-exemplo)
```

## Instalar num projeto (novo ou existente)

```bash
# 1. Clone este kit uma vez:  git clone <url-do-kit> ~/agentic-template
# 2. Na raiz do projeto (repositório vazio ou existente):
~/agentic-template/scripts/adopt.sh .
# 3. Inicialize o Spec Kit e instale o plugin dos comandos:
specify init --here --integration claude
claude plugin marketplace add lucere-dev/agentic-development   # uma vez por máquina
claude plugin install agentic@agentic-development --scope project   # uma vez por clone
# 4. Crie a constitution a partir da seed do kit (ADOPTION.md, Passo 5):
cp ~/agentic-template/templates/constitution-seed.md .specify/memory/constitution.md
# 5. Valide:
./scripts/validate-structure.sh
# → deve terminar com ESTRUTURA OK
```

Projeto existente: siga o **`ADOPTION.md`** (colisões, protocolo brownfield, calibragem).

## Comandos do dia a dia

Dentro do Claude Code, a metodologia inteira é orquestrada por três comandos do plugin **`agentic`** (ADR-004; código em `plugins/agentic/`), instalado com `claude plugin marketplace add lucere-dev/agentic-development` (uma vez por máquina) e `claude plugin install agentic@agentic-development --scope project` (uma vez por clone):

```
/agentic:feature "descrição da demanda"   # triagem + trilha 2/3 de ponta a ponta, parando nos gates humanos
/agentic:bug "descrição + reprodução"     # trilha 1: reproduzir com teste → causa raiz → corrigir → PR
/agentic:modulo "nome e objetivo"         # trilha 4: decomposição completa, sem implementar nada
```

Quando o kit muda os comandos, os projetos recebem a nova versão do plugin automaticamente — sem PR em cada projeto.

No terminal, na raiz do projeto:

```bash
./scripts/new-feature.sh nome-da-feature   # cria specs/NNN-nome/ com os templates
./scripts/validate-structure.sh            # mesma validação que o CI roda no PR
```

## O que está mastigado aqui (e por quê)

- **`payload/CLAUDE.md`** (vira o `CLAUDE.md` do projeto) — o agente já sabe as regras da casa em toda sessão; ninguém precisa lembrar de "prompt de contexto".
- **`templates/constitution-seed.md`** — regras invioláveis prontas; só preencher os `[AJUSTAR]`.
- **`payload/specs/000-exemplo-favoritar-itens/`** — uma feature completa (spec, plan, tasks, cenários) como gabarito e exercício.
- **`payload/scripts/validate-structure.sh` + CI** — esquecimentos viram erro de pipeline, não descoberta em produção.
- **Templates de PR e issue** — evidências e triagem de trilha embutidas no fluxo do Git.
