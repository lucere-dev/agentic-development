#!/usr/bin/env bash
# isolamento.sh — um branch por demanda (design: isolamento por demanda, do kit).
# Roda na raiz do projeto, chamado pelas trilhas e pelo /agentic:config:
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh <branch>     prepara a demanda
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh --limpeza    lista o que pode ser apagado
# Nunca apaga, descarta nem guarda nada: isso é decisão humana, conduzida pela skill.
# Saídas: "Pendente:" (exit 1 sem git, exit 2 alterações não comitadas),
#         "JÁ ISOLADO:" / "BRANCH CRIADO:" (exit 0), "ERRO:" (exit 3).
# Compatível com bash 3.2 e git >= 2.7; sem pipefail (git que falha num pipe não
# pode matar o script).

set -u
ARG="${1:-}"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Pendente: não é um repositório git — abra o claude na raiz do repositório do projeto"
  exit 1
fi

has_ref() { git rev-parse -q --verify "$1" >/dev/null 2>&1; }

# Branches protegidos: nunca recebem trabalho de demanda direto.
ORIGIN_HEAD="$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null)" || ORIGIN_HEAD=""
ORIGIN_HEAD="${ORIGIN_HEAD#refs/remotes/origin/}"
DEFAULT_CFG="$(git config --get init.defaultBranch 2>/dev/null)" || DEFAULT_CFG=""
PROTECTED=" main master develop ${ORIGIN_HEAD} ${DEFAULT_CFG} "
is_protected() { case "$PROTECTED" in *" $1 "*) return 0 ;; esac; return 1; }

# Base de comparação (o que é "mergeado"): o HEAD do origin, senão main, master ou develop.
BASE=""
if [ -n "$ORIGIN_HEAD" ]; then
  if has_ref "refs/heads/$ORIGIN_HEAD"; then BASE="refs/heads/$ORIGIN_HEAD"
  elif has_ref "refs/remotes/origin/$ORIGIN_HEAD"; then BASE="refs/remotes/origin/$ORIGIN_HEAD"; fi
fi
if [ -z "$BASE" ]; then
  for b in main master develop; do
    if has_ref "refs/heads/$b"; then BASE="refs/heads/$b"; break; fi
  done
fi
BASE_NAME="${BASE#refs/heads/}"; BASE_NAME="${BASE_NAME#refs/remotes/}"

CURRENT="$(git symbolic-ref -q --short HEAD 2>/dev/null)" || CURRENT=""

# mergeado: sem commits fora da base E já não está na ponta da base
# (branch recém-criado, sem commits próprios, não é "mergeado").
merged() {
  [ -n "$BASE" ] || return 1
  local ahead tip base_tip
  ahead="$(git rev-list --count "$BASE..refs/heads/$1" 2>/dev/null)" || return 1
  [ "$ahead" = "0" ] || return 1
  tip="$(git rev-parse "refs/heads/$1" 2>/dev/null)" || return 1
  base_tip="$(git rev-parse "$BASE" 2>/dev/null)" || return 1
  [ "$tip" != "$base_tip" ]
}
gone() {
  local t
  t="$(git for-each-ref --format='%(upstream:track)' "refs/heads/$1" 2>/dev/null)" || return 1
  case "$t" in *"[gone]"*) return 0 ;; esac
  return 1
}
estado() { # sufixo para o JÁ ISOLADO
  [ -n "$1" ] || return 0
  if merged "$1"; then echo " (já mergeado)"; elif gone "$1"; then echo " (remoto removido)"; fi
}

if [ "$ARG" = "--limpeza" ]; then
  if [ -z "$BASE" ]; then
    echo "ERRO: branch principal não encontrado (nem origin/HEAD, nem main, master ou develop)"
    exit 3
  fi
  N=0
  LISTED=" "
  REFS="$(git for-each-ref --format='%(refname:short)' refs/heads 2>/dev/null)" || REFS=""
  while IFS= read -r b; do
    [ -n "$b" ] || continue
    if is_protected "$b" || [ "$b" = "$CURRENT" ]; then continue; fi
    if merged "$b"; then
      echo "MERGEADO: $b"; LISTED="$LISTED$b "; N=$((N+1))
    elif gone "$b"; then
      echo "REMOTO REMOVIDO: $b (provavelmente mergeado por squash; confira antes de apagar)"
      LISTED="$LISTED$b "; N=$((N+1))
    fi
  done <<EOF
$REFS
EOF
  WT="$(git worktree list --porcelain 2>/dev/null)" || WT=""
  path=""
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) path="${line#worktree }" ;;
      "branch refs/heads/"*)
        b="${line#branch refs/heads/}"
        case "$LISTED" in
          *" $b "*)
            extra="$(git -C "$path" status --porcelain --ignored 2>/dev/null | grep -c .)" || extra=0
            if [ "${extra:-0}" -gt 0 ]; then
              echo "WORKTREE: $path ($b) — tem $extra arquivo(s) fora do git (ex.: .env); remover apaga esses arquivos"
            else
              echo "WORKTREE: $path ($b)"
            fi
            N=$((N+1)) ;;
        esac ;;
    esac
  done <<EOF
$WT
EOF
  [ "$N" -eq 0 ] && echo "NADA A LIMPAR (base: $BASE_NAME)"
  exit 0
fi

if [ -z "$ARG" ]; then
  echo "ERRO: uso: isolamento.sh <branch> | isolamento.sh --limpeza"
  exit 3
fi

if ! has_ref HEAD; then
  echo "ERRO: o repositório ainda não tem commits — faça o primeiro commit na ${CURRENT:-branch principal} antes de começar uma demanda"
  exit 3
fi

# já num worktree (git-dir diferente do git-common-dir, e não é submódulo)
GD="$(cd "$(git rev-parse --git-dir)" && pwd -P)"
GC="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)"
SUPER="$(git rev-parse --show-superproject-working-tree 2>/dev/null)" || SUPER=""
if [ "$GD" != "$GC" ] && [ -z "$SUPER" ]; then
  echo "JÁ ISOLADO: worktree $(git rev-parse --show-toplevel) (${CURRENT:-HEAD destacado})$(estado "$CURRENT")"
  exit 0
fi

if [ -z "$CURRENT" ]; then
  echo "ERRO: HEAD destacado (fora de qualquer branch) — volte para o branch principal ou para o branch da demanda"
  exit 3
fi

if ! is_protected "$CURRENT"; then
  echo "JÁ ISOLADO: $CURRENT$(estado "$CURRENT")"
  exit 0
fi

# num branch protegido: alterações não comitadas param (arquivos ignorados não contam)
DIRTY="$(git status --porcelain 2>/dev/null | head -10)"
if [ -n "$DIRTY" ]; then
  echo "Pendente: alterações não comitadas na $CURRENT: $(echo "$DIRTY" | sed 's/^...//' | tr '\n' ' ')"
  echo "→ comitar, guardar (stash) ou descartar é decisão sua; depois rode o comando de novo"
  exit 2
fi

if ! git check-ref-format --branch "$ARG" >/dev/null 2>&1; then
  echo "ERRO: nome de branch inválido: $ARG"
  exit 3
fi
if has_ref "refs/heads/$ARG"; then
  echo "ERRO: o branch $ARG já existe — escolha outro nome ou continue nele (git checkout $ARG)"
  exit 3
fi

if git checkout -q -b "$ARG" 2>/dev/null; then
  echo "BRANCH CRIADO: $ARG (a partir de $CURRENT)"
  exit 0
fi
echo "ERRO: não foi possível criar o branch $ARG"
exit 3
