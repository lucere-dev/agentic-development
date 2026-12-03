#!/usr/bin/env bash
# new-feature.sh — cria specs/NNN-nome/ já com os templates da casa.
# Uso: ./scripts/new-feature.sh nome-da-feature-em-kebab
# O número é calculado automaticamente (próximo NNN livre).

set -euo pipefail

if [ $# -ne 1 ] || ! echo "$1" | grep -Eq "^[a-z0-9][a-z0-9-]*$"; then
  echo "Uso: $0 nome-da-feature-em-kebab   (ex.: $0 exportar-relatorios)"
  exit 1
fi

NAME="$1"
# só pastas numeradas (specs/legado/ e outras ficam fora da contagem)
LAST=$(find specs -mindepth 1 -maxdepth 1 -type d -name '[0-9][0-9][0-9]-*' 2>/dev/null \
  | sed -E 's|.*/([0-9]{3})-.*|\1|' | sort -n | tail -1)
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
