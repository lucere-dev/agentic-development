#!/usr/bin/env bash
# sync-spec.sh — modo multi-repo (design: docs/process/2026-12-01-multi-repo-design.md, do kit).
# Roda na raiz de um repositório de CÓDIGO com .agentic/multirepo.json (papel "codigo"):
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh <NNN>               puxa a spec aprovada (cópia travada)
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh <NNN> --verificar   confere se a origem mudou
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --testar            confere o acesso ao repositório de specs
# Saídas: SPEC COPIADA / SPEC EM DIA / EM DIA / DESATUALIZADA / ACESSO OK (exit 0); ERRO: (exit 3).
# Nunca toca plan.md, tasks.md, execution-plan.md nem nada fora de specs/NNN-nome/ e .specify/feature.json.
# Compatível com bash 3.2; sem pipefail.

set -u
export GIT_TERMINAL_PROMPT=0
A1="${1:-}"; A2="${2:-}"

fail() { echo "ERRO: $*"; exit 3; }

git rev-parse --git-dir >/dev/null 2>&1 || fail "não é um repositório git — rode na raiz do repositório de código"
ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT" || fail "raiz do repositório inacessível"

CFG=".agentic/multirepo.json"
[ -f "$CFG" ] || fail "modo multi-repo não configurado ($CFG ausente) — rode /agentic:config"
jval() { tr -d '\r' < "$CFG" | tr ',{}' '\n\n\n' | grep "\"$1\"" | head -1 | sed 's/^[^:]*:[[:space:]]*"\{0,1\}//; s/"[[:space:]]*$//'; }
PAPEL="$(jval papel)"
URL="$(jval specs_repo)"
REF="$(jval specs_ref)"; [ -n "$REF" ] || REF="main"
[ "$PAPEL" = "codigo" ] || fail "este repositório não é de código no modo multi-repo (papel: ${PAPEL:-vazio}) — o sync-spec.sh roda nos repositórios de código"
[ -n "$URL" ] || fail "specs_repo vazio em $CFG — rode /agentic:config"
SAFE_URL="$(echo "$URL" | sed 's#://[^/@]*@#://***@#')"

# espelho do repositório de specs, compartilhado entre worktrees e nunca comitado
GC="$(cd "$(git rev-parse --git-common-dir)" && pwd)"
MIRROR="$GC/agentic/specs.git"
sync_mirror() {
  if [ -d "$MIRROR" ]; then
    git --git-dir="$MIRROR" fetch -q "$URL" "+refs/heads/*:refs/heads/*" >/dev/null 2>&1 \
      || fail "não foi possível atualizar o repositório de specs ($SAFE_URL) — confira o acesso de leitura"
  else
    mkdir -p "$GC/agentic"
    git clone --bare -q "$URL" "$MIRROR" >/dev/null 2>&1 \
      || { rm -rf "$MIRROR"; fail "não foi possível acessar o repositório de specs ($SAFE_URL) — peça acesso de leitura"; }
  fi
  git --git-dir="$MIRROR" rev-parse -q --verify "refs/heads/$REF" >/dev/null 2>&1 \
    || fail "o branch $REF não existe no repositório de specs ($SAFE_URL)"
}
g() { git --git-dir="$MIRROR" "$@"; }

sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

if [ "$A1" = "--testar" ]; then
  sync_mirror
  echo "ACESSO OK: $SAFE_URL @ $REF"
  exit 0
fi

NNN="$A1"
echo "$NNN" | grep -Eq '^[0-9]{3}$' || fail "uso: sync-spec.sh <NNN> [--verificar] | sync-spec.sh --testar (NNN com 3 dígitos)"
sync_mirror

# pasta única specs/NNN-* no ref aprovado
DIRS="$(g ls-tree --name-only "refs/heads/$REF" specs/ 2>/dev/null | grep -E "^specs/${NNN}-[^/]+$")" || DIRS=""
[ -n "$DIRS" ] || fail "a feature $NNN não está aprovada no repositório de specs (ainda não foi mergeada em $REF)"
[ "$(echo "$DIRS" | grep -c .)" = "1" ] || fail "mais de uma pasta $NNN no repositório de specs: $(echo "$DIRS" | tr '\n' ' ')"
PASTA="$DIRS"                                   # specs/NNN-nome
NOME="${PASTA#specs/}"
g cat-file -e "refs/heads/$REF:$PASTA/spec.md" 2>/dev/null || fail "$PASTA/spec.md não existe no repositório de specs"
VERSAO="$(g log -1 --format=%H "refs/heads/$REF" -- "$PASTA")"
V7="$(echo "$VERSAO" | cut -c1-7)"

# conflito local: outra pasta NNN, ou pasta sem .origem.json
for d in specs/"$NNN"-*; do
  [ -d "$d" ] || continue
  if [ "$d" != "$PASTA" ]; then
    fail "já existe $d neste repositório (a origem é $PASTA) — resolva antes de puxar (a spec nasce no repositório de specs)"
  fi
  [ -f "$d/.origem.json" ] || fail "$d existe sem .origem.json (spec escrita aqui?) — no modo multi-repo a spec vem do repositório de specs"
done

ORIGEM="$PASTA/.origem.json"
ANTERIOR=""
if [ -f "$ORIGEM" ]; then
  ANTERIOR="$(grep '"commit"' "$ORIGEM" | sed 's/.*"commit":[[:space:]]*"//; s/".*//')"
fi

if [ "$A2" = "--verificar" ]; then
  if [ -z "$ANTERIOR" ]; then fail "a spec $NNN ainda não foi puxada neste repositório — rode sync-spec.sh $NNN"; fi
  if [ "$ANTERIOR" = "$VERSAO" ]; then echo "EM DIA: $NOME @ $V7"; exit 0; fi
  MUDOU="$(g diff --name-only "$ANTERIOR" "$VERSAO" -- "$PASTA" 2>/dev/null | sed "s#^$PASTA/##" | tr '\n' ' ')"
  echo "DESATUALIZADA: a spec $NNN mudou na origem ($V7): ${MUDOU:-arquivos alterados}"
  exit 0
fi
[ -z "$A2" ] || fail "opção desconhecida: $A2"

# integridade da cópia existente: nunca sobrescreve cópia editada à mão
if [ -f "$ORIGEM" ]; then
  EDITADOS=""
  while IFS= read -r line; do
    f="$(echo "$line" | sed 's/^[[:space:]]*"//; s/":.*//')"
    h="$(echo "$line" | sed 's/.*:[[:space:]]*"//; s/".*//')"
    if [ ! -f "$PASTA/$f" ] || [ "$(sha "$PASTA/$f")" != "$h" ]; then EDITADOS="$EDITADOS $f"; fi
  done <<EOF
$(sed -n '/"arquivos"/,/}/p' "$ORIGEM" | grep -E '^[[:space:]]*"[^"]+":[[:space:]]*"[0-9a-f]{64}"')
EOF
  [ -z "$EDITADOS" ] || fail "cópia editada à mão:$EDITADOS — mude no repositório de specs; para descartar a edição local, apague a pasta $PASTA e puxe de novo"
  if [ "$ANTERIOR" = "$VERSAO" ]; then echo "SPEC EM DIA: $NOME @ $V7"; exit 0; fi
fi

# copiar: spec.md, scenarios.feature e contracts/**
LISTA="$(g ls-tree -r --name-only "refs/heads/$REF" "$PASTA" | sed "s#^$PASTA/##" | grep -E '^(spec\.md|scenarios\.feature|contracts/.+)$')"
AVISO="CÓPIA TRAVADA — origem: $SAFE_URL @ $V7 ($PASTA). Não edite aqui: mude no repositório de specs e rode /agentic:feature $NNN de novo."
mkdir -p "$PASTA"
# remove só os arquivos copiados antes (listados no .origem.json), nunca plan/tasks
if [ -f "$ORIGEM" ]; then
  for f in $(sed -n '/"arquivos"/,/}/p' "$ORIGEM" | grep -oE '^[[:space:]]*"[^"]+"' | tr -d ' "'); do rm -f "$PASTA/$f"; done
fi
TMPF="$PASTA/.origem.json.tmp"
{
  printf '{\n  "repo": "%s",\n  "ref": "%s",\n  "commit": "%s",\n  "pasta": "%s",\n  "arquivos": {\n' "$SAFE_URL" "$REF" "$VERSAO" "$PASTA"
} > "$TMPF"
first=1
while IFS= read -r f; do
  [ -n "$f" ] || continue
  dst="$PASTA/$f"; mkdir -p "$(dirname "$dst")"
  case "$f" in
    *.md)                  { echo "<!-- $AVISO -->"; g show "refs/heads/$REF:$PASTA/$f"; } > "$dst" ;;
    *.feature|*.yaml|*.yml) { echo "# $AVISO"; g show "refs/heads/$REF:$PASTA/$f"; } > "$dst" ;;
    *)                     g show "refs/heads/$REF:$PASTA/$f" > "$dst" ;;
  esac
  [ $first -eq 1 ] || printf ',\n' >> "$TMPF"
  printf '    "%s": "%s"' "$f" "$(sha "$dst")" >> "$TMPF"
  first=0
done <<EOF
$LISTA
EOF
printf '\n  }\n}\n' >> "$TMPF"
mv "$TMPF" "$ORIGEM"

if [ -d .specify ]; then
  printf '{"feature_directory":"%s"}\n' "$PASTA" > .specify/feature.json
fi
echo "SPEC COPIADA: $NOME @ $V7 (de $SAFE_URL, $REF)"
exit 0
