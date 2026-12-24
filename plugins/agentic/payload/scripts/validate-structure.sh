#!/usr/bin/env bash
# validate-structure.sh — valida a estrutura de Agentic Development.
# Uso:
#   ./scripts/validate-structure.sh          # modo projeto (padrão): repo instanciado, pós specify init
#   ./scripts/validate-structure.sh kit      # modo kit: valida o payload dentro do kit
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

echo "== Validação de estrutura (modo: $MODE) =="
echo
echo "-- Arquivos base --"
require_file "CLAUDE.md"
require_file "docs/agentic-manual.md"
require_file "docs/adr/ADR-000-template.md"
require_file "docs/architecture/overview.md"
require_file "docs/product/README.md"
require_file "templates/spec-template.md"
require_file "templates/mini-spec.md"
require_file "templates/example-mapping.md"
require_file "templates/clarification.md"
# template novo (acompanhamento visual): projeto já adotado antes dele só recebe AVISO
[ -f "templates/acompanhamento-visual.html" ] && ok "templates/acompanhamento-visual.html"   || lvl "arquivo ausente: templates/acompanhamento-visual.html (rode /agentic:config para recebê-lo)"
# modelo de PR: GitHub (.github/) ou Azure DevOps (.azuredevops/, que não lê o .github/)
if [ -f ".azuredevops/pull_request_template.md" ]; then ok ".azuredevops/pull_request_template.md"
else require_file ".github/PULL_REQUEST_TEMPLATE.md"; fi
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
  ok "modo kit: sem constitution (a seed fica no plugin agentic do kit)"
else
  CONST=".specify/memory/constitution.md"
  if [ ! -d ".specify" ]; then
    err "diretório .specify/ ausente — rode: specify init --here --integration claude"
  elif [ ! -f "$CONST" ]; then
    err "$CONST ausente — rode /agentic:config (constitution a partir da seed do kit, manual §3.1)"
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
# as citações das skills por comando são checadas no plugin agentic, no CI do kit
if [ -f "docs/agentic-manual.md" ]; then
  grep -q "Hierarquia de ferramentas" docs/agentic-manual.md     && ok "manual tem a seção Hierarquia de ferramentas"     || lvl "manual sem a seção Hierarquia de ferramentas"
fi
if [ -f "CLAUDE.md" ]; then
  grep -q "Hierarquia de ferramentas (Spec Kit × Superpowers)" CLAUDE.md     && ok "CLAUDE.md define a Hierarquia de ferramentas"     || lvl "CLAUDE.md não define a Hierarquia de ferramentas"
fi

echo
echo "-- Plugin agentic (comandos /agentic:feature, /agentic:bug, /agentic:modulo) --"
SETTINGS=".claude/settings.json"
if [ -f "$SETTINGS" ] && grep -q '"agentic@agentic-development"' "$SETTINGS" \
   && grep -q "lucere-dev/agentic-development" "$SETTINGS"; then
  ok "$SETTINGS registra o marketplace e liga o plugin agentic"
else
  lvl "plugin agentic não configurado em $SETTINGS — rode /agentic:config"
fi
for f in .claude/skills/feature/SKILL.md .claude/skills/bug/SKILL.md .claude/skills/modulo/SKILL.md; do
  [ -f "$f" ] && warn "cópia antiga do comando em $f — rode /agentic:config para migrar"
done

echo
echo "-- Specs --"
# specs/legado/: specs antigas, de antes do modo multi-repo — não são features ativas
SPEC_DIRS=$(find specs -mindepth 1 -maxdepth 1 -type d ! -name legado 2>/dev/null | sort)
# .agentic/adocao.json: o execution-plan.md só é exigido a partir desta spec; as
# anteriores são de antes da adoção. Sem o arquivo, os avisos viram um só.
EP_DESDE=""
if [ -f ".agentic/adocao.json" ]; then
  EP_DESDE="$(tr -d '\r\n' < .agentic/adocao.json \
    | sed -n 's/.*"execution_plan_desde"[[:space:]]*:[[:space:]]*"\([0-9][0-9]*\)".*/\1/p')"
  [ -n "$EP_DESDE" ] || warn "marcador inválido em .agentic/adocao.json (esperado { \"execution_plan_desde\": \"NNN\" }); corrija o número à mão: o /agentic:config não reescreve um marcador existente"
fi
EP_FALTA=""; EP_N=0; ANT_N=0
if [ -z "$SPEC_DIRS" ]; then
  warn "nenhuma spec em specs/ (esperado em repositório recém-criado)"
else
  for d in $SPEC_DIRS; do
    base=$(basename "$d")
    echo "$base" | grep -Eq "^[0-9]{3}-[a-z0-9-]+$" \
      || warn "$d: nome fora do padrão NNN-nome-kebab"
    # anterior ao marcador da adoção: pasta de antes do processo (mini-spec, revisão, spec sem FR); não é cobrada
    num="${base%%-*}"
    if [ -n "$EP_DESDE" ] && case "$num" in *[!0-9]*|"") false ;; *) [ $((10#$num)) -lt $((10#$EP_DESDE)) ] ;; esac \
       && { [ ! -f "$d/spec.md" ] || ! grep -q "FR-" "$d/spec.md"; }; then
      ANT_N=$((ANT_N+1))
    elif [ ! -f "$d/spec.md" ]; then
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
      num="${base%%-*}"
      if [ -n "$EP_DESDE" ]; then
        # 10#: "052" e "008" são decimais (sem isso o bash lê como octal)
        case "$num" in
          *[!0-9]*|"") warn "$base: tasks.md sem execution-plan.md" ;;
          *) [ $((10#$num)) -ge $((10#$EP_DESDE)) ] && warn "$base: tasks.md sem execution-plan.md" ;;
        esac
      else
        EP_N=$((EP_N+1)); [ "$EP_N" -le 10 ] && EP_FALTA="${EP_FALTA:+$EP_FALTA, }${num}"
      fi
    fi
  done
  if [ "$EP_N" -gt 0 ]; then
    [ "$EP_N" -gt 10 ] && EP_FALTA="$EP_FALTA, …"
    warn "$EP_N spec(s) com tasks.md sem execution-plan.md: $EP_FALTA (rode /agentic:config para registrar as anteriores à adoção em .agentic/adocao.json)"
  fi
  [ "$ANT_N" -gt 0 ] && ok "$ANT_N spec(s) anteriores à adoção (antes da $EP_DESDE, em .agentic/adocao.json) sem spec.md com FR: não são cobradas"
fi

echo
echo "-- ADRs --"
if [ "$MODE" != "kit" ] && grep -q "\[AJUSTAR" docs/adr/ADR-001-*.md 2>/dev/null; then
  warn "ADR-001 sem data e decisores ([AJUSTAR]) — registre quem aprovou a adoção (/agentic:config)"
fi
ADR_COUNT=$(find docs/adr -name "ADR-[0-9]*.md" ! -name "ADR-000-*" 2>/dev/null | wc -l | tr -d ' ')
[ "$ADR_COUNT" -ge 1 ] && ok "$ADR_COUNT ADR(s) registrados" \
  || warn "nenhum ADR além do template — em projeto legado, registre as decisões já de pé"

[ -d "docs/superpowers" ]   && warn "docs/superpowers/ existe — possível segunda fonte de verdade (use specs/NNN-*/)"

echo
echo "-- Multi-repo --"
MR=".agentic/multirepo.json"
if [ ! -f "$MR" ]; then
  ok "modo multi-repo desligado (repositório único)"
else
  MRP="$(tr -d '\r\n' < "$MR" | sed -n 's/.*"papel"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  # hash sem CR: o mesmo arquivo dá o mesmo hash no Windows (autocrlf) e no CI Linux
  sha() { if command -v sha256sum >/dev/null 2>&1; then tr -d '\r' < "$1" | sha256sum | cut -d' ' -f1
          else tr -d '\r' < "$1" | shasum -a 256 | cut -d' ' -f1; fi; }
  case "$MRP" in
    codigo)
      for d in specs/*/; do
        d="${d%/}"; [ -d "$d" ] || continue
        case "$d" in specs/000-exemplo-*|specs/legado) continue ;; esac   # gabarito do kit e specs antigas
        if [ -f "$d/.origem.json" ]; then
          ED=""; LIST="
"
          while IFS='	' read -r f h; do
            [ -n "$f" ] || continue
            LIST="$LIST$f
"
            if [ ! -f "$d/$f" ] || [ "$(sha "$d/$f")" != "$h" ]; then ED="$ED $f;"; fi
          done <<EOF2
$(sed -n '/"arquivos"/,/}/p' "$d/.origem.json" | tr -d '\r' | sed -n 's/^[[:space:]]*"\(.*\)":[[:space:]]*"\([0-9a-f]\{64\}\)".*/\1	\2/p')
EOF2
          AV=""
          while IFS= read -r f; do
            [ -n "$f" ] || continue
            case "$LIST" in *"
$f
"*) ;; *) AV="$AV $f;" ;; esac
          done <<EOF2
$(cd "$d" && { [ -f spec.md ] && echo spec.md; [ -f scenarios.feature ] && echo scenarios.feature; [ -d contracts ] && find contracts -type f; } | sed 's|^\./||')
EOF2
          if [ -z "$ED" ] && [ -z "$AV" ]; then ok "$d: cópia travada íntegra"; fi
          [ -z "$ED" ] || err "$d: cópia editada à mão:$ED mude no repositório de specs e puxe de novo (/agentic:feature)"
          [ -z "$AV" ] || err "$d: arquivo fora da cópia travada:$AV spec e contrato só vêm do repositório de specs"
        elif [ -f "$d/spec.md" ]; then
          err "$d: spec.md sem .origem.json — no modo multi-repo a spec nasce no repositório de specs"
        fi
      done ;;
    specs)
      CO=""
      for c in CODEOWNERS .github/CODEOWNERS docs/CODEOWNERS; do [ -f "$c" ] && CO="$c"; done
      if [ -n "$CO" ] && grep -qE '^[^#]*contracts/' "$CO"; then ok "$CO cobre contracts/ (aprovação dos consumidores)"
      else warn "CODEOWNERS sem regra para contracts/ — mudança de contrato exige aprovação dos times consumidores (configuração humana)"; fi ;;
    *) err "$MR com papel inválido (${MRP:-vazio}): use specs ou codigo" ;;
  esac
fi

echo
echo "-- Higiene --"
if [ -d ".git" ]; then
  # git grep: só arquivos versionados e os novos ainda sem commit; o que o .gitignore ignora
  # (node_modules, bin/obj, saídas de build) não é do projeto e fica de fora
  SECRET_HITS=$(git grep -lIE --untracked "(password|secret|api[_-]?key)[[:space:]]*[:=][[:space:]]*['\"][^'\"]{8,}" \
    -- '*.md' '*.json' '*.yml' '*.yaml' 2>/dev/null | grep -v "validate-structure" | head -5 \
    | sed 's|^|./|' | paste -sd ',' - | sed 's/,/, /g')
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
