#!/usr/bin/env bash
# adopt.sh — adota o processo agentic num PROJETO EXISTENTE (brownfield).
# Copia os arquivos do kit para o repo alvo SEM sobrescrever nada:
# colisões são puladas e listadas no final para merge manual.
#
# Uso (a partir da raiz do kit/template clonado):
#   ./scripts/adopt.sh /caminho/do/projeto-existente
#
# O passo a passo completo e autocontido da adoção (incluindo instalação
# das ferramentas) está em ADOPTION.md, na raiz do template.

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-}"

if [ -z "$TARGET" ] || [ ! -d "$TARGET" ]; then
  echo "Uso: $0 /caminho/do/projeto-existente"
  echo "O diretório alvo deve existir (raiz do repo do projeto)."
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"

if [ "$TARGET" = "$KIT_ROOT" ]; then
  echo "ERRO: o alvo é o próprio kit. Aponte para o repo do projeto."
  exit 1
fi
if [ ! -d "$TARGET/.git" ]; then
  echo "⚠️  AVISO: $TARGET não parece ser um repositório git (.git ausente)."
  echo "   Recomendado: rodar numa branch de adoção (git checkout -b adota-agentic)."
fi

# O que o kit leva para um projeto existente.
# NÃO vão: README.md, SETUP.md, ONBOARDING.md (documentos do template corporativo)
# e este próprio adopt.sh.
MANIFEST=(
  "CLAUDE.md"
  "ROADMAP.md"
  "docs/agentic-manual.md"
  "docs/adr/ADR-000-template.md"
  "docs/adr/ADR-001-adotar-agentic-development.md"
  "docs/product/README.md"
  "templates/spec-template.md"
  "templates/mini-spec.md"
  "templates/example-mapping.md"
  "templates/clarification.md"
  "templates/acompanhamento-visual.html"
  "scripts/validate-structure.sh"
  "scripts/new-feature.sh"
  ".claude/skills/feature/SKILL.md"
  ".claude/skills/bug/SKILL.md"
  ".claude/skills/modulo/SKILL.md"
  ".github/PULL_REQUEST_TEMPLATE.md"
  ".github/ISSUE_TEMPLATE/demanda.md"
  ".github/workflows/validate-structure.yml"
  "specs/000-exemplo-favoritar-itens/spec.md"
  "specs/000-exemplo-favoritar-itens/plan.md"
  "specs/000-exemplo-favoritar-itens/tasks.md"
  "specs/000-exemplo-favoritar-itens/execution-plan.md"
  "specs/000-exemplo-favoritar-itens/scenarios.feature"
)
# docs/architecture/overview.md fica de fora de propósito: em brownfield ele
# deve ser gerado a partir do código real (protocolo da seção 3.2 do manual).
# templates/constitution-seed.md também não vai: a seed é material corporativo
# que vive no template; o projeto carrega apenas a constitution resultante
# (criada no Passo 5 do ADOPTION.md a partir da seed do clone do template).
# docs/adr/ADR-002-hierarquia-speckit-superpowers.md também não vai: é registro
# de decisão do kit; projetos numeram os próprios ADRs a partir do 002
# (ADOPTION.md 6.2) e haveria colisão. A regra chega pelo manual §2.1 e pelo CLAUDE.md.

COPIED=0
SKIPPED=()

for rel in "${MANIFEST[@]}"; do
  src="$KIT_ROOT/$rel"
  dst="$TARGET/$rel"
  if [ ! -f "$src" ]; then
    echo "  ⚠️  ausente no kit (pulado): $rel"
    continue
  fi
  if [ -e "$dst" ]; then
    SKIPPED+=("$rel")
    # deixa a versão do kit ao lado, para o merge assistido por IA
    if [ ! -e "$dst.kit" ]; then
      cp "$src" "$dst.kit"
    fi
    continue
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
  COPIED=$((COPIED+1))
  echo "  ✅ $rel"
done

mkdir -p "$TARGET/docs/architecture"
chmod +x "$TARGET/scripts/"*.sh 2>/dev/null || true

echo
echo "== Adoção: $COPIED arquivo(s) copiado(s), ${#SKIPPED[@]} colisão(ões) =="

if [ ${#SKIPPED[@]} -gt 0 ]; then
  echo
  echo "⚠️  JÁ EXISTIAM no projeto (NÃO sobrescritos). A versão do kit foi"
  echo "   deixada ao lado de cada um, com o sufixo .kit:"
  for s in "${SKIPPED[@]}"; do echo "   - $s   (kit: $s.kit)"; done
  echo
  echo "   ▶ MERGE ASSISTIDO POR IA — abra o Claude Code na raiz do projeto"
  echo "     (comando: claude) e cole o prompt abaixo, inteiro:"
  echo
  echo "─────────────────────── copie daqui ───────────────────────"
  echo "Faça o merge dos pares de arquivos abaixo. Em cada par, o arquivo"
  echo "com sufixo .kit vem do template de Agentic Development e o arquivo"
  echo "sem sufixo é o atual do projeto:"
  echo
  for s in "${SKIPPED[@]}"; do echo "- $s  +  $s.kit"; done
  echo
  echo "Regras do merge:"
  echo "1. Preserve TODO o conteúdo atual do projeto — não remova nem"
  echo "   reescreva nada que já existe."
  echo "2. Acrescente do arquivo .kit tudo o que o arquivo do projeto ainda"
  echo "   não cobre (seções, regras, jobs de CI, campos de template)."
  echo "3. Se uma regra do kit CONTRADISSER uma regra existente do projeto,"
  echo "   mantenha as duas e marque o trecho com '<!-- CONFLITO: decidir -->'"
  echo "   — a decisão é humana, não sua."
  echo "4. Em workflows de CI, apenas ACRESCENTE o job validate-structure ao"
  echo "   pipeline existente; não altere os jobs atuais."
  echo "5. Ao concluir cada merge, exclua o arquivo .kit correspondente."
  echo "6. Ao final, apresente um resumo: o que foi acrescentado em cada"
  echo "   arquivo e a lista de conflitos marcados para decisão."
  echo "Não altere nenhum outro arquivo além dos listados."
  echo "─────────────────────── até aqui ──────────────────────────"
  echo
  echo "   Depois do merge, revise o diff (git diff) antes de comitar e"
  echo "   resolva os trechos marcados com CONFLITO."
fi

cat <<'EOF'

== Próximos passos (guia completo: ADOPTION.md, Passos 5–9) ==
1. specify init --here --integration claude        (na raiz do projeto)
2. cp templates/constitution-seed.md .specify/memory/constitution.md
   → preencha os [AJUSTAR] codificando os padrões que o código JÁ segue
3. Protocolo brownfield (manual, seção 3.2):
   - docs/architecture/overview.md gerado do código real (você revisa)
   - ADRs das 3–5 decisões estruturais já de pé
   - characterization tests onde o agente vai mexer sem cobertura
4. ./scripts/validate-structure.sh                 (até ESTRUTURA OK)
5. Abra o PR da adoção. Primeiras 2–3 demandas: Trilha 1/2 em áreas bem testadas.
EOF
