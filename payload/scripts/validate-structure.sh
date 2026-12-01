#!/usr/bin/env bash
# validate-structure.sh — valida a estrutura de Agentic Development.
# Uso:
#   ./scripts/validate-structure.sh          # modo projeto (padrão): repo instanciado, pós specify init
#   ./scripts/validate-structure.sh kit      # modo kit/template: valida o próprio agentic-template
# Sai com código != 0 se houver erro (uso em CI). Avisos não reprovam.

set -u
MODE="${1:-project}"
ERRORS=0
WARNINGS=0

err()  { echo "  ❌ ERRO: $1"; ERRORS=$((ERRORS+1)); }
warn() { echo "  ⚠️  AVISO: $1"; WARNINGS=$((WARNINGS+1)); }
ok()   { echo "  ✅ $1"; }

require_file() { [ -f "$1" ] && ok "$1" || err "arquivo obrigatório ausente: $1"; }
require_dir()  { [ -d "$1" ] && ok "$1/" || err "diretório obrigatório ausente: $1/"; }
# lvl: ERRO no modo kit, AVISO no modo projeto (projeto já adotado com arquivos antigos não quebra o CI)
lvl() { if [ "$MODE" = "kit" ]; then err "$1"; else warn "$1"; fi; }
require_cite() {
  f="$1"; shift
  [ -f "$f" ] || return 0   # ausência já é ERRO em "Arquivos base"
  for s in "$@"; do
    grep -q "superpowers:$s" "$f" && ok "$f cita superpowers:$s"       || lvl "$f não cita superpowers:$s"
  done
}

echo "== Validação de estrutura (modo: $MODE) =="
echo
echo "-- Arquivos base --"
require_file "CLAUDE.md"
require_file "ROADMAP.md"
require_file "docs/agentic-manual.md"
require_file "docs/adr/ADR-000-template.md"
require_file "docs/architecture/overview.md"
require_file "docs/product/README.md"
require_file "templates/spec-template.md"
require_file "templates/mini-spec.md"
require_file "templates/example-mapping.md"
require_file "templates/clarification.md"
# template novo (acompanhamento visual): projeto já adotado antes dele só recebe AVISO
[ -f "templates/acompanhamento-visual.html" ] && ok "templates/acompanhamento-visual.html"   || lvl "arquivo ausente: templates/acompanhamento-visual.html (rode o adopt.sh de novo para recebê-lo)"
# a seed da constitution é material do template corporativo: obrigatória no
# modo kit, dispensável num projeto (que carrega a constitution resultante)
if [ "$MODE" = "kit" ]; then
  require_file "templates/constitution-seed.md"
fi
require_file ".github/PULL_REQUEST_TEMPLATE.md"
require_file ".claude/skills/feature/SKILL.md"
require_file ".claude/skills/bug/SKILL.md"
require_file ".claude/skills/modulo/SKILL.md"
require_dir  "specs"
require_dir  "docs/adr"

echo
echo "-- CLAUDE.md aponta para o processo --"
if [ -f "CLAUDE.md" ]; then
  grep -q "agentic-manual" CLAUDE.md && ok "referencia docs/agentic-manual.md" \
    || err "CLAUDE.md não referencia docs/agentic-manual.md"
  grep -qi "constitution" CLAUDE.md && ok "referencia a constitution" \
    || err "CLAUDE.md não referencia a constitution"
fi

echo
echo "-- Constitution --"
if [ "$MODE" = "kit" ]; then
  ok "modo kit: constitution avaliada apenas como seed (templates/constitution-seed.md)"
else
  CONST=".specify/memory/constitution.md"
  if [ ! -d ".specify" ]; then
    err "diretório .specify/ ausente — rode: specify init --here --integration claude"
  elif [ ! -f "$CONST" ]; then
    err "$CONST ausente — crie via /speckit.constitution com a constitution-seed do template como base (ADOPTION.md, Passo 5)"
  else
    ok "$CONST existe"
    if grep -q "\[AJUSTAR" "$CONST"; then
      err "constitution contém placeholders [AJUSTAR: ...] não preenchidos:"
      grep -n "\[AJUSTAR" "$CONST" | head -10 | sed 's/^/       linha /'
    else
      ok "constitution sem placeholders pendentes"
    fi
    LINES=$(grep -c "^[0-9]" "$CONST" 2>/dev/null || echo 0)
    [ "${LINES:-0}" -ge 10 ] && ok "constitution tem ${LINES} regras numeradas" \
      || warn "constitution tem menos de 10 regras numeradas — confirme que está completa"
  fi
  if [ -f "docs/architecture/overview.md" ] && grep -q "\[AJUSTAR" docs/architecture/overview.md; then
    warn "docs/architecture/overview.md ainda tem placeholders — obrigatório antes da 1ª feature"
  fi
fi

echo
echo "-- Integração Superpowers (hierarquia: manual §2.1) --"
require_cite ".claude/skills/feature/SKILL.md" brainstorming writing-plans test-driven-development   systematic-debugging verification-before-completion requesting-code-review
require_cite ".claude/skills/bug/SKILL.md" test-driven-development systematic-debugging   verification-before-completion
require_cite ".claude/skills/modulo/SKILL.md" brainstorming
for f in .claude/skills/feature/SKILL.md .claude/skills/bug/SKILL.md .claude/skills/modulo/SKILL.md; do
  [ -f "$f" ] || continue
  grep -q "templates/acompanhamento-visual.html" "$f" && ok "$f oferece o acompanhamento visual"     || lvl "$f não oferece o acompanhamento visual (templates/acompanhamento-visual.html)"
done
if [ -f "docs/agentic-manual.md" ]; then
  grep -q "Hierarquia de ferramentas" docs/agentic-manual.md     && ok "manual tem a seção Hierarquia de ferramentas"     || lvl "manual sem a seção Hierarquia de ferramentas"
fi
if [ -f "CLAUDE.md" ]; then
  grep -q "Hierarquia de ferramentas (Spec Kit × Superpowers)" CLAUDE.md     && ok "CLAUDE.md define a Hierarquia de ferramentas"     || lvl "CLAUDE.md não define a Hierarquia de ferramentas"
fi

echo
echo "-- Specs --"
SPEC_DIRS=$(find specs -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
if [ -z "$SPEC_DIRS" ]; then
  warn "nenhuma spec em specs/ (esperado em repositório recém-criado)"
else
  for d in $SPEC_DIRS; do
    base=$(basename "$d")
    echo "$base" | grep -Eq "^[0-9]{3}-[a-z0-9-]+$" \
      || warn "$d: nome fora do padrão NNN-nome-kebab"
    if [ ! -f "$d/spec.md" ]; then
      err "$d: sem spec.md"
    else
      grep -q "FR-" "$d/spec.md" && ok "$base: spec.md com requisitos FR-xxx" \
        || err "$base: spec.md sem requisitos numerados (FR-xxx)"
    fi
    [ -f "$d/tasks.md" ] && [ ! -f "$d/plan.md" ] \
      && warn "$base: tasks.md sem plan.md (tasks antes do plano aprovado?)"
    if [ -f "$d/execution-plan.md" ]; then
      [ -f "$d/tasks.md" ]         || err "$base: execution-plan.md sem tasks.md (plano órfão)"
      grep -Eq "T[0-9]{3}" "$d/execution-plan.md"         || warn "$base: execution-plan.md não referencia nenhuma task Txxx"
    elif [ -f "$d/tasks.md" ]; then
      warn "$base: tasks.md sem execution-plan.md"
    fi
  done
fi

echo
echo "-- ADRs --"
ADR_COUNT=$(find docs/adr -name "ADR-[0-9]*.md" ! -name "ADR-000-*" 2>/dev/null | wc -l | tr -d ' ')
[ "$ADR_COUNT" -ge 1 ] && ok "$ADR_COUNT ADR(s) registrados" \
  || warn "nenhum ADR além do template — em projeto legado, registre as decisões já de pé"

[ -d "docs/superpowers" ]   && warn "docs/superpowers/ existe — possível segunda fonte de verdade (use specs/NNN-*/)"

echo
echo "-- Higiene --"
if [ -d ".git" ]; then
  SECRET_HITS=$(grep -rEl "(password|secret|api[_-]?key)\s*[:=]\s*['\"][^'\"]{8,}" \
    --include="*.md" --include="*.json" --include="*.yml" --include="*.yaml" \
    --exclude-dir=".git" . 2>/dev/null | grep -v "validate-structure" | head -5)
  [ -n "$SECRET_HITS" ] && warn "possíveis segredos hardcoded (verifique): $SECRET_HITS" \
    || ok "nenhum padrão óbvio de segredo hardcoded"
fi

echo
echo "== Resultado: $ERRORS erro(s), $WARNINGS aviso(s) =="
if [ "$ERRORS" -gt 0 ]; then
  echo "ESTRUTURA REPROVADA — corrija os erros acima."
  exit 1
fi
echo "ESTRUTURA OK"
