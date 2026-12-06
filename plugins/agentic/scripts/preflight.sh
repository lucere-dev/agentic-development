#!/usr/bin/env bash
# preflight.sh — checagem rápida antes das trilhas (ADR-005 §3).
# Roda na raiz do projeto, chamado por /agentic:feature, /agentic:bug e
# /agentic:modulo:  bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .
#   com a opção --autonomo (ADR-006), confere também a exceção no CLAUDE.md,
#   multi-repo e árvore limpa:  preflight.sh . --autonomo
# Saída: uma linha "Pendente: ..." por pendência e exit 1; sem pendências,
# "PREFLIGHT OK" e exit 0. Não substitui o validate-structure.sh do CI.

set -u
PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${1:-.}" || { echo "Pendente: pasta do projeto inacessível: ${1:-.}"; exit 1; }
N=0
pend() { echo "Pendente: $1"; N=$((N+1)); }

CONST=".specify/memory/constitution.md"
if [ ! -d ".specify" ]; then
  pend ".specify/ ausente (Spec Kit não iniciado no projeto)"
elif [ ! -f "$CONST" ]; then
  pend "constitution ausente ($CONST)"
elif grep -qE "\[AJUSTAR|\[PENDENTE" "$CONST"; then
  pend "constitution com [AJUSTAR]/[PENDENTE] não resolvidos ($CONST)"
fi
# Spec Kit antigo: comandos /speckit.X em .claude/commands, sem as skills speckit-* que as trilhas chamam
if [ -d ".specify" ] && [ ! -f ".claude/skills/speckit-specify/SKILL.md" ] && ls .claude/commands/speckit.* >/dev/null 2>&1; then
  pend "Spec Kit antigo (comandos /speckit.X): as trilhas chamam /speckit-X — reinstale na v1.4.5 e rode specify init --here --force --non-interactive --integration claude"
fi
[ -f "docs/agentic-manual.md" ] || pend "arquivos do processo ausentes (docs/agentic-manual.md)"
if [ -f "docs/architecture/overview.md" ] && grep -q "\[AJUSTAR" docs/architecture/overview.md; then
  pend "docs/architecture/overview.md ainda é esqueleto ([AJUSTAR]) — obrigatório antes da 1ª feature"
fi
grep -qE '"agentic@agentic-development" *: *true' .claude/settings.json 2>/dev/null \
  || pend ".claude/settings.json não liga o plugin agentic@agentic-development"
# só os .kit que o adopt.sh gera (um por arquivo do payload): rápido em repositório
# grande e sem falso positivo com outros arquivos .kit do projeto
PROJ="$(pwd)"
KITS=$(cd "$PLUGIN_ROOT/payload" 2>/dev/null && find . -type f | sed 's|^\./||' | while IFS= read -r rel; do
  [ -f "$PROJ/$rel.kit" ] && echo "$rel.kit"
done | head -5)
[ -n "$KITS" ] && pend "merge .kit não concluído: $(echo "$KITS" | tr '\n' ' ')"
if git rev-parse --git-dir >/dev/null 2>&1; then
  CONF=$(git grep --untracked -I -l "CONFLITO: decidir" 2>/dev/null | head -5)
  [ -n "$CONF" ] && pend "trechos 'CONFLITO: decidir' sem decisão humana: $(echo "$CONF" | tr '\n' ' ')"
fi
# modo multi-repo (só se configurado)
MR=".agentic/multirepo.json"
if [ -f "$MR" ]; then
  MRP="$(tr -d '\r\n' < "$MR" | sed -n 's/.*"papel"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  MRU="$(tr -d '\r\n' < "$MR" | sed -n 's/.*"specs_repo"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  case "$MRP" in
    specs) ;;
    codigo) [ -n "$MRU" ] || pend "$MR com papel codigo sem specs_repo" ;;
    *) pend "$MR com papel inválido (${MRP:-vazio}): use specs ou codigo" ;;
  esac
fi
# modo autônomo (ADR-006 do kit): só com a opção --autonomo
if [ "${2:-}" = "--autonomo" ]; then
  # cada regra com a sua ressalva: um merge pela metade (só a seção de orquestradores) não basta
  for r in "Nunca invente regra de negócio" "Aprovar arquitetura" "Mudanças de segurança"; do
    grep -F -- "$r" CLAUDE.md 2>/dev/null | grep -q -- "--autonomo" \
      || { pend "--autonomo: CLAUDE.md sem a exceção do modo autônomo (\"$r\") — rode /agentic:config"; break; }
  done
  [ -f "$MR" ] && pend "--autonomo: não roda no modo multi-repo — rode sem --autonomo"
  if git rev-parse --git-dir >/dev/null 2>&1 && [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    pend "--autonomo: alterações não comitadas — commite ou guarde antes"
  fi
fi

if [ "$N" -gt 0 ]; then
  echo "→ rode /agentic:config"
  exit 1
fi
echo "PREFLIGHT OK"
