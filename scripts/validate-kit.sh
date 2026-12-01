#!/usr/bin/env bash
# validate-kit.sh — valida o próprio kit (ADR-003): a raiz é do kit e payload/
# é o espelho de um projeto. Também roda um teste de ponta a ponta do adopt.sh.
# Uso: ./scripts/validate-kit.sh      (sai != 0 se houver erro; uso em CI)

set -u
KIT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$KIT_ROOT" || exit 2
ERRORS=0
WARNINGS=0

err()  { echo "  ❌ ERRO: $1"; ERRORS=$((ERRORS+1)); }
warn() { echo "  ⚠️  AVISO: $1"; WARNINGS=$((WARNINGS+1)); }
ok()   { echo "  ✅ $1"; }
need() { [ -e "$1" ] && ok "$1" || err "${2:-obrigatório ausente}: $1"; }
absent() { [ -e "$1" ] && err "${2:-não deveria existir}: $1" || ok "${3:-ausente (ok)}: $1"; }

echo "== Validação do kit =="
echo
echo "-- Kit (raiz) --"
for f in CLAUDE.md README.md docs/roadmap.md \
         templates/constitution-seed.md scripts/adopt.sh \
         .github/PULL_REQUEST_TEMPLATE.md .github/workflows/validate-kit.yml; do
  need "$f"
done
for p in "docs/adr/ADR-002-*.md" "docs/adr/ADR-003-*.md"; do
  # shellcheck disable=SC2086
  ls $p >/dev/null 2>&1 && ok "$p" || err "ADR do kit ausente: $p"
done
for f in .claude/skills specs docs/agentic-manual.md templates/spec-template.md \
         scripts/validate-structure.sh; do
  absent "$f" "conteúdo de projeto vazou para a raiz do kit (deve estar em payload/)" "fora da raiz"
done
if [ -f CLAUDE.md ] && grep -q ".specify/memory/constitution.md" CLAUDE.md; then
  err "CLAUDE.md da raiz é o de projeto (cita .specify/memory/constitution.md); o kit precisa do próprio"
fi

if git rev-parse --git-dir >/dev/null 2>&1; then
  NOEXEC=$(git ls-files -s -- 'scripts/*.sh' 'payload/scripts/*.sh' | awk '$1 != "100755" {print $4}')
  [ -n "$NOEXEC" ] && err "script sem bit de execução no git (git update-index --chmod=+x): $NOEXEC" \
    || ok "scripts com bit de execução no git"
fi
# documentação enxuta: o README é o único guia (docs/process/2026-12-01-docs-enxutos-plan.md)
for f in SETUP.md ADOPTION.md ONBOARDING.md ROADMAP.md docs/visao-geral.html; do
  absent "$f" "guia antigo — o conteúdo vive no README.md, no manual ou em docs/roadmap.md" "removido"
done
for h in "## O que é" "## Requisitos" "## Instalar num projeto" "## Uso diário" "## Para o time" "## Manter o kit"; do
  # tr: cópia de trabalho com CRLF (Windows) não pode dar falso negativo
  tr -d '\r' < README.md 2>/dev/null | grep -qx "$h" && ok "README tem a seção \"$h\"" || err "README sem a seção \"$h\""
done
for c in "scripts/adopt.sh ." "specify init --here --integration claude" \
         "uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@" \
         "da empresa" \
         "claude plugin marketplace add lucere-dev/agentic-development" \
         "claude plugin install agentic@agentic-development --scope project"; do
  grep -qF "$c" README.md 2>/dev/null && ok "README traz: $c" || err "README não traz: $c"
done
grep "repositório de treino" README.md 2>/dev/null | grep -q "ESTRUTURA OK" \
  && ok "README: o repositório de treino chega pronto (ESTRUTURA OK) para o dev" \
  || err "README não diz que o tech lead prepara o repositório de treino até ESTRUTURA OK"
grep -q "/speckit.constitution" scripts/adopt.sh && ! grep -q 'cp "$KIT_ROOT/templates/constitution-seed.md"' scripts/adopt.sh \
  && ok "adopt.sh orienta a constitution pelo /speckit.constitution (manual §3.1)" \
  || err "adopt.sh manda copiar a seed na mão, contradizendo README e manual §3.1"
grep "main" README.md 2>/dev/null | grep -q "validate-kit" && ok "README cita o check validate-kit na proteção da main" \
  || err "README não cita o check validate-kit na proteção da main do kit"
for p in "PROPOSTAS (não aplicadas)" "OBSERVAÇÕES (não registradas)" "characterization tests"; do
  grep -qF "$p" payload/docs/agentic-manual.md && ok "manual traz o prompt de adoção: $p" \
    || err "manual sem o conteúdo de adoção em projeto existente: $p"
done

echo
echo "-- Plugin (ADR-004) --"
PY=""
for c in python3 python; do "$c" -c "import json" >/dev/null 2>&1 && { PY="$c"; break; }; done
# jget ARQ EXPR: avalia EXPR (Python) sobre o JSON em d; imprime o resultado ou nada
jget() { [ -n "$PY" ] && [ -f "$1" ] && "$PY" -c "import json,sys;d=json.load(open(sys.argv[1],encoding='utf-8'));print($2)" "$1" 2>/dev/null; }
MKT=".claude-plugin/marketplace.json"; PJ="plugins/agentic/.claude-plugin/plugin.json"
if [ -z "$PY" ]; then
  err "python indisponível — não dá para validar os manifestos JSON do plugin"
else
  [ "$(jget "$MKT" "d['name']")" = "agentic-development" ] && ok "$MKT: marketplace agentic-development" \
    || err "$MKT ausente, inválido ou com name diferente de agentic-development"
  [ "$(jget "$MKT" "[p['source'] for p in d['plugins'] if p['name']=='agentic'][0]")" = "./plugins/agentic" ] \
    && ok "$MKT: plugin agentic em ./plugins/agentic" \
    || err "$MKT sem a entrada {name: agentic, source: ./plugins/agentic}"
  [ -z "$(jget "$MKT" "[p.get('version','') for p in d['plugins'] if p['name']=='agentic'][0]")" ] \
    || err "$MKT: a versão fica só no plugin.json, não na entrada do marketplace"
  [ "$(jget "$PJ" "d['name']")" = "agentic" ] && ok "$PJ: name agentic" \
    || err "$PJ ausente, inválido ou com name diferente de agentic"
  echo "$(jget "$PJ" "d.get('version','')")" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' && ok "$PJ: version $(jget "$PJ" "d['version']")" \
    || err "$PJ sem version no formato X.Y.Z"
fi
SK=plugins/agentic/skills
cite() {
  f="$1"; shift
  [ -f "$f" ] || { err "skill ausente no plugin: $f"; return; }
  for s in "$@"; do
    grep -q "$s" "$f" && ok "$f cita $s" || err "$f não cita $s"
  done
}
cite "$SK/feature/SKILL.md" superpowers:brainstorming superpowers:writing-plans superpowers:test-driven-development \
  superpowers:systematic-debugging superpowers:verification-before-completion superpowers:requesting-code-review \
  templates/acompanhamento-visual.html
cite "$SK/bug/SKILL.md" superpowers:test-driven-development superpowers:systematic-debugging \
  superpowers:verification-before-completion templates/acompanhamento-visual.html
cite "$SK/modulo/SKILL.md" superpowers:brainstorming templates/acompanhamento-visual.html
absent "payload/.claude/skills" "os comandos vivem no plugin, não no payload (ADR-004)" "comandos fora do payload"
# só /agentic:* funciona (teste real no ADR-004): guias não podem mandar usar o nome curto
SHORT=$(grep -nE '`/(feature|bug|modulo)[ `"]' README.md payload/CLAUDE.md 2>/dev/null)
[ -n "$SHORT" ] && err "guia cita comando sem o prefixo agentic: (só /agentic:* funciona): $(echo "$SHORT" | cut -d: -f1,2 | tr '\n' ' ')" \
  || ok "guias citam só /agentic:*"
grep -q "validate-structure.sh.kit" README.md \
  && ok "migração no README substitui o validate-structure.sh antigo" \
  || err "migração no README não troca o validate-structure.sh antigo (ele exige .claude/skills e quebra o CI)"

echo
echo "-- Versão do plugin --"
BASE="${KIT_BASE_REF:-origin/main}"
if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
  warn "sem $BASE para comparar a versão do plugin (no CI use fetch-depth: 0)"
elif [ -z "$(git diff --name-only "$BASE"...HEAD -- plugins/agentic)" ]; then
  ok "plugins/agentic sem mudanças em relação a $BASE"
else
  V_HEAD=$(jget "$PJ" "d.get('version','')")
  V_BASE=$(git show "$BASE:$PJ" 2>/dev/null | { [ -n "$PY" ] && "$PY" -c "import json,sys;print(json.load(sys.stdin).get('version',''))" 2>/dev/null; })
  if [ -n "$V_BASE" ] && [ "$V_HEAD" = "$V_BASE" ]; then
    err "plugins/agentic mudou sem aumentar a version do plugin.json ($V_HEAD) — os projetos não receberiam a mudança"
  else
    ok "plugins/agentic mudou e a version foi de ${V_BASE:-nenhuma} para $V_HEAD"
  fi
fi

echo
echo "-- Payload --"
if [ ! -d payload ]; then
  err "payload/ ausente"
else
  if (cd payload && bash scripts/validate-structure.sh kit >/tmp/validate-payload.$$ 2>&1); then
    ok "payload aprovado no validate-structure (modo kit)"
  else
    err "payload reprovado no validate-structure (modo kit):"
    grep "ERRO" /tmp/validate-payload.$$ | sed 's/^/     /'
  fi
  rm -f /tmp/validate-payload.$$
fi

echo
echo "-- Referências do payload --"
if [ -d payload ]; then
  HITS=$(grep -rnE "SETUP\.md|ADOPTION\.md|ONBOARDING\.md|docs/process/|constitution-seed|ADR-00[23]" \
           --include="*.md" --include="*.html" --include="*.sh" --include="*.yml" --include="*.feature" \
           payload 2>/dev/null | grep -v "do kit")
  if [ -n "$HITS" ]; then
    while IFS= read -r h; do err "cita arquivo só do kit sem \"do kit\": ${h%%:*}:$(echo "$h" | cut -d: -f2)"; done <<< "$HITS"
  else
    ok "nenhuma referência solta ao kit"
  fi
  SELF=$(grep -rln "payload/" payload 2>/dev/null)
  [ -n "$SELF" ] && err "arquivo do payload cita 'payload/' (no projeto essa pasta não existe): $SELF" \
    || ok "nenhum arquivo do payload cita payload/"
fi

echo
echo "-- Adoção (smoke) --"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
GF="$TMP/greenfield"; BF="$TMP/brownfield"
mkdir -p "$GF" "$BF"
(cd "$GF" && git init -q) ; (cd "$BF" && git init -q && echo "PROJETO-ORIGINAL" > CLAUDE.md \
  && mkdir -p docs/architecture && echo "ARQUITETURA-REAL" > docs/architecture/overview.md \
  && mkdir -p .claude && echo '{"permissions":{"allow":["Bash(ls)"]}}' > .claude/settings.json)
# arquivo NÃO rastreado em payload/ (ex.: sessão aberta lá) não pode ir para o projeto
JUNK="payload/.lixo-nao-rastreado-validate-kit"
trap 'rm -rf "$TMP" "$KIT_ROOT/$JUNK"' EXIT
echo lixo > "$JUNK"

if bash scripts/adopt.sh "$GF" >"$TMP/gf.log" 2>&1; then
  ok "adopt.sh em repositório vazio terminou sem erro"
else
  err "adopt.sh falhou em repositório vazio (log: $(tail -1 "$TMP/gf.log"))"
fi
grep -q '"agentic@agentic-development"' "$GF/.claude/settings.json" 2>/dev/null \
  && ok "greenfield liga o plugin agentic em .claude/settings.json" \
  || err "greenfield sem o plugin agentic em .claude/settings.json"
[ -e "$GF/.claude/skills" ] && err "greenfield recebeu cópia dos comandos em .claude/skills (devem vir do plugin)" \
  || ok "greenfield sem cópia dos comandos"
for f in CLAUDE.md .github/workflows/validate-structure.yml \
         specs/000-exemplo-favoritar-itens/execution-plan.md docs/architecture/overview.md; do
  [ -f "$GF/$f" ] && ok "greenfield recebeu $f" || err "greenfield não recebeu $f"
done
for f in payload README.md docs/process docs/roadmap.md templates/constitution-seed.md "${JUNK#payload/}"; do
  [ -e "$GF/$f" ] && err "greenfield recebeu arquivo do kit: $f" || ok "greenfield sem $f"
done
mkdir -p "$GF/.specify/memory"
for i in 1 2 3 4 5 6 7 8 9 10; do echo "$i. regra $i"; done > "$GF/.specify/memory/constitution.md"
if [ -f "$GF/scripts/validate-structure.sh" ] \
   && (cd "$GF" && bash scripts/validate-structure.sh >"$TMP/gf-validate.log" 2>&1); then
  ok "projeto recém-adotado passa no validate-structure (modo projeto)"
else
  err "projeto recém-adotado reprovado no validate-structure (modo projeto):"
  grep "ERRO" "$TMP/gf-validate.log" 2>/dev/null | sed 's/^/     /'
fi

bash scripts/adopt.sh "$BF" >"$TMP/bf.log" 2>&1
grep -q "PROJETO-ORIGINAL" "$BF/CLAUDE.md" && ok "colisão: CLAUDE.md do projeto preservado" \
  || err "colisão: CLAUDE.md do projeto foi sobrescrito"
[ -f "$BF/CLAUDE.md.kit" ] && ok "colisão: CLAUDE.md.kit deixado ao lado" \
  || err "colisão: CLAUDE.md.kit não foi criado"
grep -q "Bash(ls)" "$BF/.claude/settings.json" && grep -q "agentic@agentic-development" "$BF/.claude/settings.json.kit" 2>/dev/null \
  && ok "colisão: .claude/settings.json do projeto preservado, plugin em settings.json.kit para o merge" \
  || err "colisão: .claude/settings.json do projeto sobrescrito ou sem .kit com o plugin"
grep -q "ARQUITETURA-REAL" "$BF/docs/architecture/overview.md" && [ ! -e "$BF/docs/architecture/overview.md.kit" ] \
  && ok "esqueleto: overview.md existente preservado, sem .kit" \
  || err "esqueleto: overview.md existente recebeu .kit (o merge levaria [AJUSTAR] ao documento real)"

echo
echo "== Resultado: $ERRORS erro(s), $WARNINGS aviso(s) =="
if [ "$ERRORS" -gt 0 ]; then
  echo "KIT REPROVADO — corrija os erros acima."
  exit 1
fi
echo "KIT OK"
