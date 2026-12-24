#!/usr/bin/env bash
# new-feature.sh — cria specs/NNN-nome/ já com os templates da casa.
# Uso: ./scripts/new-feature.sh nome-da-feature-em-kebab
# O número é calculado automaticamente (próximo NNN livre), olhando specs/ de todas as worktrees,
# dos branches locais e dos branches do remoto: features abertas em paralelo não pegam o mesmo NNN.

set -euo pipefail

if [ $# -ne 1 ] || ! echo "$1" | grep -Eq "^[a-z0-9][a-z0-9-]*$"; then
  echo "Uso: $0 nome-da-feature-em-kebab   (ex.: $0 exportar-relatorios)"
  exit 1
fi

NAME="$1"

# lista as pastas de spec que a numeração precisa enxergar (uma por linha)
listar_specs() {
  if [ -e .git ] && ! command -v git >/dev/null 2>&1; then
    # sem o git a numeração não vê as outras worktrees nem os branches e repetiria um NNN
    echo "ERRO: git não encontrado no PATH; sem ele não dá para numerar a spec sem colidir com outras features." >&2
    return 1
  fi
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    find specs -mindepth 1 -maxdepth 1 -type d 2>/dev/null || true   # fora do git: só a árvore local
    return 0
  fi
  # specs ainda sem commit, em cada worktree (a atual entra na lista)
  git worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r wt; do
    find "$wt/specs" "$wt/specs/legado" -mindepth 1 -maxdepth 1 -type d 2>/dev/null || true
  done
  # specs comitadas em qualquer branch, local ou do remoto (depois de buscar o remoto)
  GIT_TERMINAL_PROMPT=0 git fetch --quiet origin 2>/dev/null || true
  git for-each-ref --format='%(refname)' refs/heads refs/remotes | while IFS= read -r ref; do
    git ls-tree -d --name-only "$ref" specs/ specs/legado/ 2>/dev/null || true
  done
}
PASTAS=$(listar_specs) || exit 1
# só pastas numeradas contam; specs/legado/ fica fora, e uma spec que já foi para o legado
# não conta mesmo que um branch antigo ainda a tenha em specs/
LEGADO=$(printf '%s\n' "$PASTAS" | sed -nE 's|.*/legado/([0-9]{3}-[^/]*)$|\1|p' | sort -u)
LAST=$(printf '%s\n' "$PASTAS" | grep -v '/legado/' | sed -nE 's|.*/([0-9]{3}-[^/]*)$|\1|p' \
  | { if [ -n "$LEGADO" ]; then grep -vxF "$LEGADO"; else cat; fi; } | cut -c1-3 | sort -n | tail -1 || true)
# 10#: "052" é decimal; sem isso o bash lê como octal (42) e "008"/"009" dão erro
NEXT=$(printf "%03d" $(( 10#${LAST:-0} + 1 )))
DIR="specs/${NEXT}-${NAME}"

if [ -d "$DIR" ]; then
  echo "ERRO: $DIR já existe."
  exit 1
fi

mkdir -p "$DIR"
sed "s/\[Nome da feature\]/${NAME}/" templates/spec-template.md > "$DIR/spec.md"

cat > "$DIR/README.md" <<EOF
# ${NEXT}-${NAME}

Fluxo (Trilha 2; Trilha 3 acrescenta example mapping, gherkin, ADR, checklist, analyze e gates):
1. spec.md      ← comece aqui (/speckit-specify) — só o quê/por quê
2. clarify      ← respostas entram na seção Clarifications do spec.md
3. plan.md      ← /speckit-plan  [GATE HUMANO: aprovar antes das tasks]
4. tasks.md     ← /speckit-tasks (toda task referencia FRs)
5. implement    ← TDD nas regras de negócio
6. converge     ← /speckit-converge até CONVERGED
7. PR           ← template exige evidências e link para esta pasta
EOF

echo "Criado: $DIR"
echo "Próximo passo: preencher $DIR/spec.md (ou rodar /speckit-specify no Claude Code)."
