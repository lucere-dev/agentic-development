#!/usr/bin/env bash
# adopt.sh — instala o processo agentic num projeto: repositório vazio (projeto
# novo) ou projeto existente (brownfield). Copia payload/ inteiro (ADR-003) SEM
# sobrescrever nada:
# colisões são puladas e listadas no final para merge manual.
#
# Vive dentro do plugin agentic (ADR-005). Normalmente quem o roda é o
# /agentic:config, na raiz do projeto:
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/adopt.sh .
# Quem mantém o kit também pode rodá-lo do clone:
#   plugins/agentic/scripts/adopt.sh /caminho/do/projeto

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-}"

if [ -z "$TARGET" ] || [ ! -d "$TARGET" ]; then
  echo "Uso: $0 /caminho/do/projeto"
  echo "O diretório alvo deve existir (raiz do repo do projeto)."
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"

# alvo não pode ser o plugin, nada dentro dele, nem o kit ou uma pasta do kit —
# venha o script do clone ou do cache do plugin
case "$TARGET/" in
  "$PLUGIN_ROOT"/*) echo "ERRO: o alvo é o próprio plugin agentic. Aponte para a raiz do projeto."; exit 1 ;;
esac
is_kit() { [ -f "$1/.claude-plugin/marketplace.json" ] && [ -d "$1/plugins/agentic/payload" ]; }
TARGET_TOP="$(git -C "$TARGET" rev-parse --show-toplevel 2>/dev/null || true)"
if is_kit "$TARGET" || { [ -n "$TARGET_TOP" ] && is_kit "$TARGET_TOP"; }; then
  echo "ERRO: o alvo é o kit de Agentic Development (ou uma pasta dele). Aponte para a raiz do projeto."
  exit 1
fi
# .git pode ser arquivo (worktree, submódulo): pergunta ao git
TOP="$(git -C "$TARGET" rev-parse --show-toplevel 2>/dev/null)" || TOP=""
[ -n "$TOP" ] && TOP="$(cd "$TOP" && pwd)"
if [ -z "$TOP" ]; then
  echo "⚠️  AVISO: $TARGET não parece ser um repositório git."
  echo "   Recomendado: rodar numa branch de adoção (git checkout -b adota-agentic)."
elif [ "$TOP" != "$TARGET" ]; then
  echo "⚠️  AVISO: $TARGET não é a raiz do repositório git ($TOP)."
  echo "   O processo espera a raiz do projeto; confira se é isso mesmo antes de seguir."
fi

# O que está em payload/ vai para o projeto (ADR-003 e ADR-005).
# Inclui arquivos ocultos (.claude/, .github/).
PAYLOAD="$PLUGIN_ROOT/payload"
if [ ! -d "$PAYLOAD" ]; then
  echo "ERRO: $PAYLOAD não existe — reinstale o plugin agentic."
  exit 1
fi
# No clone do kit, só arquivos versionados: lixo local em payload/ (sessão
# aberta lá, .DS_Store) nunca vai para o projeto. No cache do plugin não há o
# git do kit (ou há outro repositório em volta): lista vazia → usa find.
list_payload() {
  local tracked
  # fora de um repositório o git falha; com pipefail/errexit isso mataria a
  # função em silêncio (manifesto vazio) — por isso o "|| tracked=".
  tracked="$(git -c core.quotepath=off -C "$PLUGIN_ROOT" ls-files -- payload 2>/dev/null | sed 's|^payload/||')" || tracked=""
  if [ -n "$tracked" ]; then
    echo "$tracked"
  else
    (cd "$PAYLOAD" && find . -type f | sed 's|^\./||')
  fi
}
MANIFEST=()   # sem mapfile: compatível com o bash 3.2 do macOS
while IFS= read -r f; do [ -n "$f" ] && MANIFEST+=("$f"); done < <(list_payload | sort)
if [ ${#MANIFEST[@]} -eq 0 ]; then
  echo "ERRO: nenhum arquivo encontrado em $PAYLOAD — reinstale o plugin agentic."
  exit 1
fi

# Esqueletos: se o projeto já tem o arquivo, ele é o documento real — não gera
# .kit (o merge levaria placeholders [AJUSTAR] para dentro dele).
SKELETONS=" docs/architecture/overview.md "

# Arquivos do kit: no projeto, uma versão antiga deles é substituída (após o
# diff e o OK humano), não fundida. Os demais são do projeto e são fundidos —
# inclusive os templates de documento (mini-spec, spec, example mapping,
# clarification), onde o projeto pode acrescentar campos (K6 do piloto).
kit_owned() {
  case "$1" in
    docs/agentic-manual.md|templates/acompanhamento-visual.html|scripts/*|specs/000-exemplo-favoritar-itens/*) return 0 ;;
  esac
  return 1
}

COPIED=0
SAME=0
SKIPPED=()
REPLACE=()

for rel in "${MANIFEST[@]}"; do
  src="$PAYLOAD/$rel"
  dst="$TARGET/$rel"
  if [ ! -f "$src" ]; then
    echo "  ⚠️  ausente no kit (pulado): $rel"
    continue
  fi
  if [ -e "$dst" ]; then
    # igual ao kit: não é colisão (rodar de novo não gera .kit)
    if cmp -s "$src" "$dst"; then SAME=$((SAME+1)); continue; fi
    case "$SKELETONS" in *" $rel "*) echo "  ↷ $rel já existe no projeto (esqueleto do kit não aplicado)"; continue ;; esac
    if kit_owned "$rel"; then REPLACE+=("$rel"); else SKIPPED+=("$rel"); fi
    # deixa a versão do kit ao lado (sempre a atual do plugin)
    cp "$src" "$dst.kit"
    continue
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
  COPIED=$((COPIED+1))
  echo "  ✅ $rel"
done

mkdir -p "$TARGET/docs/architecture"
chmod +x "$TARGET/scripts/"*.sh 2>/dev/null || true

# Marcador da adoção (K7 do piloto): o execution-plan.md só é exigido nas specs
# criadas a partir daqui. Gravado uma vez; rodar de novo não muda nada.
ADOCAO="$TARGET/.agentic/adocao.json"
MARCADOR=""
if [ ! -f "$ADOCAO" ]; then
  ULT=$(find "$TARGET/specs" -mindepth 1 -maxdepth 1 -type d -name '[0-9][0-9][0-9]-*' 2>/dev/null \
    | sed -E 's|.*/([0-9]{3})-.*|\1|' | grep -v '^000$' | sort -n | tail -1) || ULT=""
  # 10#: "052" é decimal (sem isso o bash lê como octal; K5)
  DESDE=$(printf "%03d" $(( 10#${ULT:-0} + 1 )))
  mkdir -p "$TARGET/.agentic"
  printf '{ "execution_plan_desde": "%s" }\n' "$DESDE" > "$ADOCAO"
  MARCADOR="$DESDE"
fi

echo
echo "== Adoção: $COPIED arquivo(s) copiado(s), $SAME já iguais ao kit, $((${#SKIPPED[@]} + ${#REPLACE[@]})) colisão(ões) =="
[ -n "$MARCADOR" ] && echo "   execution-plan.md exigido a partir da spec $MARCADOR (.agentic/adocao.json). Spec em andamento sem execution-plan.md? Ajuste o número para ela."

if [ ${#REPLACE[@]} -gt 0 ]; then
  echo
  echo "⚠️  SUBSTITUIR — arquivos do kit com versão antiga ou alterada no projeto."
  echo "   Não se fundem: revise o diff de cada um e, com OK humano, substitua:"
  for s in "${REPLACE[@]}"; do echo "   - $s   (git diff --no-index $s $s.kit; depois: mv $s.kit $s)"; done
  echo "   Antes, liste as linhas que só existem no projeto: regra do projeto vai para a"
  echo "   constitution ou no CLAUDE.md; correção de defeito vira PR para o kit."
fi

if [ ${#SKIPPED[@]} -gt 0 ]; then
  echo
  echo "⚠️  FUNDIR — JÁ EXISTIAM no projeto (NÃO sobrescritos). A versão do kit foi"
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
  echo "   não cobre (seções, regras, jobs de CI, campos de template). Em"
  echo "   arquivos JSON (ex.: .claude/settings.json), una as chaves; não"
  echo "   apague nenhuma chave do projeto."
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

cat <<EOF

== Próximos passos — o /agentic:config conduz todos e mostra o que falta ==
1. specify init --here --integration claude        (na raiz do projeto)
2. Plugin agentic: claude plugin marketplace add lucere-dev/agentic-development
                   claude plugin install agentic@agentic-development   (uma vez por máquina)
3. Constitution: /speckit-constitution com o prompt do manual (docs/agentic-manual.md §3.1),
   tendo como base $PLUGIN_ROOT/templates/constitution-seed.md
   → os [AJUSTAR] descrevem os padrões que o código JÁ segue; você revisa linha a linha
4. Protocolo brownfield (manual, seção 3.2):
   - docs/architecture/overview.md (esqueleto copiado) preenchido a partir do código real (você revisa)
   - ADRs das 3–5 decisões estruturais já de pé
   - characterization tests onde o agente vai mexer sem cobertura
5. ./scripts/validate-structure.sh                 (até ESTRUTURA OK; o execution-plan.md é exigido
                                                    a partir da spec de .agentic/adocao.json — comite o arquivo)
6. Abra o PR da adoção. Primeiras 2–3 demandas: Trilha 1/2 em áreas bem testadas.
EOF
