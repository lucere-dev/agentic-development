#!/usr/bin/env bash
# isolamento.sh — um branch por demanda (design: isolamento por demanda, do kit).
# Roda na raiz do projeto, chamado pelas trilhas e pelo /agentic:config:
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh <branch>     prepara a demanda
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/isolamento.sh --limpeza    lista o que pode ser apagado
# Nunca apaga, descarta nem guarda nada: isso é decisão humana, conduzida pela skill.
# Saídas: "Pendente:" (exit 1 sem git, exit 2 alterações não comitadas),
#         "JÁ ISOLADO:" / "BRANCH CRIADO:" (exit 0), "ERRO:" (exit 3).
# Compatível com bash 3.2; sem pipefail (git que falha num pipe não pode matar o script).

set -u
ARG="${1:-}"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Pendente: não é um repositório git — abra o claude na raiz do repositório do projeto"
  exit 1
fi

# branch principal: HEAD do origin, senão main, senão master
principal() {
  local ref
  ref="$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null)" || ref=""
  if [ -n "$ref" ]; then echo "${ref#refs/remotes/origin/}"; return; fi
  if git rev-parse -q --verify refs/heads/main >/dev/null 2>&1; then echo main; return; fi
  echo master
}
MAIN="$(principal)"

if [ "$ARG" = "--limpeza" ]; then
  N=0
  CURRENT="$(git branch --show-current 2>/dev/null)" || CURRENT=""
  LISTED=" "
  MERGED="$(git branch --merged "$MAIN" --format='%(refname:short)' 2>/dev/null)" || MERGED=""
  for b in $MERGED; do
    [ "$b" = "$MAIN" ] || [ "$b" = "$CURRENT" ] && continue
    echo "MERGEADO: $b"; LISTED="$LISTED$b "; N=$((N+1))
  done
  TRACK="$(git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads 2>/dev/null)" || TRACK=""
  while IFS= read -r line; do
    b="${line%% *}"
    case "$line" in *"[gone]"*) ;; *) continue ;; esac
    [ "$b" = "$MAIN" ] || [ "$b" = "$CURRENT" ] && continue
    case "$LISTED" in *" $b "*) continue ;; esac
    echo "REMOTO REMOVIDO: $b (provavelmente mergeado por squash; confira antes de apagar)"
    LISTED="$LISTED$b "; N=$((N+1))
  done <<EOF
$TRACK
EOF
  WT="$(git worktree list --porcelain 2>/dev/null)" || WT=""
  path=""
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) path="${line#worktree }" ;;
      "branch refs/heads/"*)
        b="${line#branch refs/heads/}"
        case "$LISTED" in *" $b "*) echo "WORKTREE: $path ($b)"; N=$((N+1)) ;; esac ;;
    esac
  done <<EOF
$WT
EOF
  [ "$N" -eq 0 ] && echo "NADA A LIMPAR"
  exit 0
fi

if [ -z "$ARG" ]; then
  echo "ERRO: uso: isolamento.sh <branch> | isolamento.sh --limpeza"
  exit 3
fi

if ! git rev-parse -q --verify HEAD >/dev/null 2>&1; then
  echo "ERRO: o repositório ainda não tem commits — faça o primeiro commit na $MAIN antes de começar uma demanda"
  exit 3
fi

# já num worktree (git-dir diferente do git-common-dir, e não é submódulo)
GD="$(cd "$(git rev-parse --git-dir)" && pwd -P)"
GC="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)"
SUPER="$(git rev-parse --show-superproject-working-tree 2>/dev/null)" || SUPER=""
CURRENT="$(git branch --show-current 2>/dev/null)" || CURRENT=""
if [ "$GD" != "$GC" ] && [ -z "$SUPER" ]; then
  echo "JÁ ISOLADO: worktree $(git rev-parse --show-toplevel) (${CURRENT:-HEAD destacado})"
  exit 0
fi

if [ -z "$CURRENT" ]; then
  echo "ERRO: HEAD destacado (fora de qualquer branch) — volte para a $MAIN ou para o branch da demanda"
  exit 3
fi

if [ "$CURRENT" != "$MAIN" ]; then
  echo "JÁ ISOLADO: $CURRENT"
  exit 0
fi

# no principal: alterações não comitadas param (arquivos ignorados não contam)
DIRTY="$(git status --porcelain 2>/dev/null | head -10)"
if [ -n "$DIRTY" ]; then
  echo "Pendente: alterações não comitadas na $MAIN: $(echo "$DIRTY" | sed 's/^...//' | tr '\n' ' ')"
  echo "→ comitar, guardar (stash) ou descartar é decisão sua; depois rode o comando de novo"
  exit 2
fi

if ! git check-ref-format --branch "$ARG" >/dev/null 2>&1; then
  echo "ERRO: nome de branch inválido: $ARG"
  exit 3
fi
if git rev-parse -q --verify "refs/heads/$ARG" >/dev/null 2>&1; then
  echo "ERRO: o branch $ARG já existe — escolha outro nome ou continue nele (git switch $ARG)"
  exit 3
fi

if git switch -q -c "$ARG" 2>/dev/null || git checkout -q -b "$ARG" 2>/dev/null; then
  echo "BRANCH CRIADO: $ARG (a partir de $MAIN)"
  exit 0
fi
echo "ERRO: não foi possível criar o branch $ARG"
exit 3
