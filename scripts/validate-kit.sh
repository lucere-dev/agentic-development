#!/usr/bin/env bash
# validate-kit.sh — valida o próprio kit (ADR-003 e ADR-005): a raiz é do kit e
# plugins/agentic/payload/ é o espelho de um projeto, distribuído pelo plugin.
# Também roda testes de ponta a ponta do adopt.sh e do preflight.sh.
# Uso: ./scripts/validate-kit.sh      (sai != 0 se houver erro; uso em CI)

set -u
KIT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$KIT_ROOT" || exit 2
ERRORS=0
WARNINGS=0

err()  { echo "  ❌ ERRO: $1"; ERRORS=$((ERRORS+1)); }
warn() { echo "  ⚠️  AVISO: $1"; WARNINGS=$((WARNINGS+1)); }
ok()   { echo "  ✅ $1"; }
PL=plugins/agentic; PAY="$PL/payload"; ADOPT="$PL/scripts/adopt.sh"; PRE="$PL/scripts/preflight.sh"
need() { [ -e "$1" ] && ok "$1" || err "${2:-obrigatório ausente}: $1"; }
absent() { [ -e "$1" ] && err "${2:-não deveria existir}: $1" || ok "${3:-ausente (ok)}: $1"; }

echo "== Validação do kit (bash $BASH_VERSION) =="
echo
echo "-- Kit (raiz) --"
for f in CLAUDE.md README.md docs/roadmap.md \
         "$PL/templates/constitution-seed.md" "$ADOPT" "$PRE" "$PAY" \
         .github/PULL_REQUEST_TEMPLATE.md .github/workflows/validate-kit.yml; do
  need "$f"
done
for p in "docs/adr/ADR-002-*.md" "docs/adr/ADR-003-*.md" "docs/adr/ADR-004-*.md" "docs/adr/ADR-005-*.md"; do
  # shellcheck disable=SC2086
  ls $p >/dev/null 2>&1 && ok "$p" || err "ADR do kit ausente: $p"
done
for f in .claude/skills specs docs/agentic-manual.md templates/spec-template.md \
         scripts/validate-structure.sh; do
  absent "$f" "conteúdo de projeto vazou para a raiz do kit (deve estar em payload/)" "fora da raiz"
done
for f in payload scripts/adopt.sh templates/constitution-seed.md; do
  absent "$f" "vive em plugins/agentic/ (ADR-005)" "dentro do plugin"
done
if [ -f CLAUDE.md ] && grep -q ".specify/memory/constitution.md" CLAUDE.md; then
  err "CLAUDE.md da raiz é o de projeto (cita .specify/memory/constitution.md); o kit precisa do próprio"
fi

if git rev-parse --git-dir >/dev/null 2>&1; then
  NOEXEC=$(git ls-files -s -- 'scripts/*.sh' "$PL/scripts/*.sh" "$PAY/scripts/*.sh" | awk '$1 != "100755" {print $4}')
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
for c in "/agentic:config" "specify init --here --integration claude" \
         "uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@" \
         "claude plugin marketplace add lucere-dev/agentic-development" \
         "claude plugin install agentic@agentic-development"; do
  grep -qF "$c" README.md 2>/dev/null && ok "README traz: $c" || err "README não traz: $c"
done
# K8 do piloto: o /reload-plugins não baixa versão nova; a máquina ficou na 1.7.0 depois do merge da 1.7.2
grep -qF "claude plugin update agentic@agentic-development" README.md && grep -qF "/reload-plugins" README.md \
  && ok "README: como atualizar o plugin (claude plugin update; /reload-plugins não baixa versão nova)" \
  || err "README não explica como atualizar o plugin (claude plugin update agentic@agentic-development; /reload-plugins não basta)"
# mapa visual do processo (pedido humano em 2026-12-02): página única, aberta direto no navegador
MAPA=docs/mapa-agentic.html
if [ -f "$MAPA" ]; then
  ok "existe: $MAPA"
  head -1 "$MAPA" | grep -qi "^<!doctype html>" && ok "$MAPA é documento completo (doctype)" || err "$MAPA sem <!doctype html> na 1ª linha"
  grep -qi '<meta charset="utf-8">' "$MAPA" && ok "$MAPA declara UTF-8" || err "$MAPA sem <meta charset=\"utf-8\">"
  grep -qE "plugin agentic [0-9]" "$MAPA" && err "$MAPA cita versão do plugin (fica desatualizada a cada release)" || ok "$MAPA não fixa versão do plugin"
else
  err "ausente: $MAPA"
fi
grep -qF "($MAPA)" README.md 2>/dev/null && ok "README aponta para $MAPA" || err "README não aponta para $MAPA"
# decisão humana (2026-12-01): sem padrão corporativo imposto; cada projeto define os seus
for f in README.md "$PL/templates/constitution-seed.md" "$PAY/docs/agentic-manual.md"; do
  grep -qiE "da empresa|corporativ" "$f" 2>/dev/null \
    && err "$f impõe padrão corporativo (decisão: cada projeto define os seus)" \
    || ok "$f sem padrão corporativo imposto"
done
grep -q -- "--scope project" README.md 2>/dev/null \
  && err "README manda instalar com --scope project; a instalação é uma vez por máquina (ADR-005)" \
  || ok "README instala o plugin uma vez por máquina"
grep "repositório de treino" README.md 2>/dev/null | grep -q "ESTRUTURA OK" \
  && ok "README: o repositório de treino chega pronto (ESTRUTURA OK) para o dev" \
  || err "README não diz que o tech lead prepara o repositório de treino até ESTRUTURA OK"
grep -qF "/speckit-constitution" "$ADOPT" 2>/dev/null && ! grep -q 'cp "$[A-Z_]*/templates/constitution-seed.md"' "$ADOPT" \
  && ok "adopt.sh orienta a constitution pelo /speckit-constitution (manual §3.1)" \
  || err "adopt.sh manda copiar a seed na mão, contradizendo README e manual §3.1"
grep -q "/agentic:config" "$ADOPT" 2>/dev/null && ok "adopt.sh encaminha para /agentic:config" \
  || err "adopt.sh não encaminha para /agentic:config nos próximos passos"
grep "main" README.md 2>/dev/null | grep -q "validate-kit" && ok "README cita o check validate-kit na proteção da main" \
  || err "README não cita o check validate-kit na proteção da main do kit"
for p in "PROPOSTAS (não aplicadas)" "OBSERVAÇÕES (não registradas)" "characterization tests"; do
  grep -qF "$p" "$PAY/docs/agentic-manual.md" && ok "manual traz o prompt de adoção: $p" \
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
  [ -n "$(jget "$MKT" "d.get('owner',{}).get('name','')")" ] && ok "$MKT: owner.name preenchido"     || err "$MKT sem owner.name (o marketplace exige)"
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
absent "$PAY/.claude/skills" "os comandos vivem no plugin, não no payload (ADR-004)" "comandos fora do payload"
# só /agentic:* funciona (teste real no ADR-004): guias não podem mandar usar o nome curto
SHORT=$(grep -rnE "(^|[ >(\`#'])/(feature|bug|modulo)([ <\"\`',)]|\$)" README.md "$PAY/CLAUDE.md" "$PAY/docs/agentic-manual.md" \
         "$PAY/templates" "$SK" 2>/dev/null)
[ -n "$SHORT" ] && err "guia cita comando sem o prefixo agentic: (só /agentic:* funciona): $(echo "$SHORT" | cut -d: -f1,2 | tr '\n' ' ')" \
  || ok "guias citam só /agentic:*"
grep -iE "migra|antes do plugin" README.md 2>/dev/null | grep -q "/agentic:config" \
  && ok "README: a migração dos projetos antigos é rodar /agentic:config" \
  || err "README não diz que a migração dos projetos antigos é rodar /agentic:config"

echo
echo "-- Skills do plugin (ADR-005) --"
[ -f "$SK/config/SKILL.md" ] && ok "$SK/config/SKILL.md" || err "skill ausente no plugin: $SK/config/SKILL.md"
for t in feature bug modulo; do
  f="$SK/$t/SKILL.md"
  grep -qE '^allowed-tools:.*scripts/preflight\.sh' "$f" 2>/dev/null && ok "$f pré-autoriza o preflight.sh" \
    || err "$f sem allowed-tools para scripts/preflight.sh"
  grep -qF 'bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .' "$f" 2>/dev/null && grep -q "/agentic:config" "$f" \
    && ok "$f roda o preflight e encaminha para /agentic:config" \
    || err "$f não roda o preflight (Passo 0) ou não encaminha para /agentic:config"
done
for s in adopt preflight; do
  grep -qE "^allowed-tools:.*scripts/$s\.sh" "$SK/config/SKILL.md" 2>/dev/null && ok "config pré-autoriza $s.sh" \
    || err "$SK/config/SKILL.md sem allowed-tools para scripts/$s.sh"
done
for r in $(grep -ohE '\$\{CLAUDE_PLUGIN_ROOT\}/scripts/[A-Za-z0-9_-]+\.sh' "$SK"/*/SKILL.md 2>/dev/null | sort -u); do
  [ -f "$PL/scripts/${r##*/}" ] && ok "script citado existe: $r" || err "skill cita script inexistente: $r"
done
# cada comando "bash ${CLAUDE_PLUGIN_ROOT}/scripts/x.sh" do corpo precisa estar no
# allowed-tools da mesma skill, exatamente como Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/x.sh:*)
for f in "$SK"/*/SKILL.md; do
  AT=$(grep -m1 '^allowed-tools:' "$f")
  for c in $(grep -oE '^bash \$\{CLAUDE_PLUGIN_ROOT\}/scripts/[A-Za-z0-9_-]+\.sh' "$f" | sed 's|.*/||' | sort -u); do
    echo "$AT" | grep -qF "Bash(bash \${CLAUDE_PLUGIN_ROOT}/scripts/$c:*)" \
      && ok "$f: comando $c casa com o allowed-tools" \
      || err "$f: comando $c no corpo não casa com nenhum padrão do allowed-tools"
  done
done
grep -qF "specify init --here --force --non-interactive --integration claude" "$SK/config/SKILL.md" 2>/dev/null \
  && ok "config roda o specify init sem perguntas (não trava sem terminal)" \
  || err "config não usa specify init --here --force --non-interactive --integration claude"
grep -q "ADR-001" "$SK/config/SKILL.md" 2>/dev/null && grep -q "Decisores" "$SK/config/SKILL.md" \
  && ok "config pede data e decisores do ADR-001" \
  || err "config não pede data e decisores do ADR-001"
grep -q "Comandos orquestradores" "$SK/config/SKILL.md" 2>/dev/null && grep -q "SUBSTITUIR" "$SK/config/SKILL.md" \
  && ok "config separa arquivos do kit (substituir) e do projeto (fundir), com a seção do CLAUDE.md" \
  || err "config não separa arquivos do kit (SUBSTITUIR) dos do projeto, ou não troca a seção Comandos orquestradores"
grep -q '\[AJUSTAR' <(sed -n '1,/^## /p' "$PL/templates/constitution-seed.md") \
  && err "cabeçalho da seed contém [AJUSTAR literal: se ficar na constitution, bloqueia para sempre" \
  || ok "cabeçalho da seed sem [AJUSTAR literal"
# frontmatter inválido faz o Claude Code carregar a skill SEM metadados (allowed-tools,
# disable-model-invocation...) — em silêncio. Valor que abre aspas tem de fechá-las.
for f in "$SK"/*/SKILL.md; do
  BAD=$(tr -d '\r' < "$f" | sed -n '2,/^---$/p' | grep -nE '^[a-z-]+: *"' | grep -vE ': *"[^"]*" *$')
  [ -n "$BAD" ] && err "$f: frontmatter YAML inválido (aspas seguidas de texto): $BAD" \
    || ok "$f: frontmatter sem valor com aspas quebradas"
done
if [ -n "$PY" ] && "$PY" -c "import yaml" >/dev/null 2>&1; then
  for f in "$SK"/*/SKILL.md; do
    "$PY" -c "import sys,yaml;s=open(sys.argv[1],encoding='utf-8').read().replace('\r\n','\n');yaml.safe_load(s.split('---\n')[1])" "$f" >/dev/null 2>&1 \
      && ok "$f: frontmatter YAML válido" || err "$f: frontmatter YAML inválido (a skill carregaria sem metadados)"
  done
fi
INJ=$(grep -lF '!`' "$SK"/*/SKILL.md 2>/dev/null)
[ -n "$INJ" ] && err "injeção de comando em skill (bloqueada ao ler o plugin, spike do ADR-005): $INJ" \
  || ok "skills sem injeção de comando"

echo
echo "-- Presets de stack (.NET + Angular) --"
ST="$PL/templates/stacks"
for f in dotnet/constitution.md dotnet/overview.md angular/constitution.md angular/overview.md; do
  if [ -f "$ST/$f" ]; then
    grep -q '\[AJUSTAR' <(sed -n '1,/^## /p' "$ST/$f") \
      && err "$ST/$f: cabeçalho com [AJUSTAR literal (bloquearia o projeto para sempre)" \
      || ok "$ST/$f"
  else
    err "preset ausente: $ST/$f"
  fi
done
for t in Domain Application Infrastructure Api xUnit; do
  grep -q "$t" "$ST/dotnet/constitution.md" 2>/dev/null && ok "preset dotnet cita $t" || err "preset dotnet não cita $t"
done
grep -q "Jest" "$ST/angular/constitution.md" 2>/dev/null && ok "preset angular cita Jest" || err "preset angular não cita Jest"
absent "$PAY/templates/stacks" "presets são do plugin, não vão para o projeto" "presets fora do payload"
# regras que já estão na seed não se repetem nos presets (revisão do PR #7, I2)
for d in "não contêm regra de negócio" "migração versionada" "autorização de verdade"; do
  grep -qi "$d" "$ST"/*/constitution.md 2>/dev/null \
    && err "preset repete regra da seed (\"$d\"): sairia duplicada ou contraditória" \
    || ok "presets não repetem a seed: \"$d\""
done
grep -q '^Clean Architecture' "$ST/dotnet/overview.md" 2>/dev/null \
  && err "overview .NET afirma 'Clean Architecture' fora de [AJUSTAR]: num projeto existente fica sem evidência" \
  || ok "overview .NET não afirma o estilo fora de [AJUSTAR]"
grep -q "pasta do \`angular.json\`" "$ST/angular/constitution.md" 2>/dev/null \
  && ok "preset angular situa src/app/ na pasta do angular.json (monorepo)" \
  || err "preset angular cita src/app/ relativo à raiz do repositório (quebra em monorepo)"
grep -q "## Fluxos críticos" "$ST/angular/overview.md" 2>/dev/null && ok "overview angular tem Fluxos críticos" \
  || err "overview angular sem Fluxos críticos (repositório só de front fica sem fluxos)"
grep "ORM e banco" "$ST/dotnet/constitution.md" 2>/dev/null | grep -q "somente na" \
  && err "preset .NET mistura regra e [AJUSTAR] de ORM/banco na mesma linha" || ok "ORM e banco em linha própria"
for c in '${CLAUDE_PLUGIN_ROOT}/templates/stacks/dotnet' '${CLAUDE_PLUGIN_ROOT}/templates/stacks/angular' \
         "angular.json" ".csproj" "Nenhuma regra do preset entra sem evidência" \
         "lista separada" "regra 5 da seed" "maxdepth 4" "nx.json" "do preset" ; do
  grep -qF "$c" "$SK/config/SKILL.md" 2>/dev/null && ok "config cita $c" || err "config não cita $c (presets de stack)"
done
sed -n '/^## Instalar num projeto/,/^## Uso diário/p' README.md | grep -q "\.NET" \
  && sed -n '/^## Instalar num projeto/,/^## Uso diário/p' README.md | grep -q "Angular" \
  && ok "README cita o template .NET + Angular na instalação" \
  || err "README não cita o template .NET + Angular em \"Instalar num projeto\""

echo
echo "-- Versão do plugin --"
# vgt A B: A > B em semver numérico (1.10.0 > 1.9.0)
vgt() {
  # tira "v" inicial e sufixo (-rc1); parte ausente vale 0
  va=$(echo "$1" | sed 's/^v//; s/-.*//'); vb=$(echo "$2" | sed 's/^v//; s/-.*//')
  a1=$(echo "$va" | cut -d. -f1); a2=$(echo "$va" | cut -s -d. -f2); a3=$(echo "$va" | cut -s -d. -f3)
  b1=$(echo "$vb" | cut -d. -f1); b2=$(echo "$vb" | cut -s -d. -f2); b3=$(echo "$vb" | cut -s -d. -f3)
  [ "${a1:-0}" -gt "${b1:-0}" ] && return 0; [ "${a1:-0}" -lt "${b1:-0}" ] && return 1
  [ "${a2:-0}" -gt "${b2:-0}" ] && return 0; [ "${a2:-0}" -lt "${b2:-0}" ] && return 1
  [ "${a3:-0}" -gt "${b3:-0}" ]
}
vgt 1.10.0 1.9.0 && ! vgt 1.4.0 1.5.0 && ! vgt 1.5.0 1.5.0 && vgt 2.0.0 1.99.99 && vgt 1.5.1-rc1 1.5.0 && ! vgt 1 1.0.0   && ok "comparação de versão numérica (1.10.0 > 1.9.0)" || err "comparação de versão do plugin errada"
BASE="${KIT_BASE_REF:-origin/main}"
if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
  warn "sem $BASE para comparar a versão do plugin (no CI use fetch-depth: 0)"
elif [ -z "$(git diff --name-only "$BASE"...HEAD -- plugins/agentic)" ]; then
  ok "plugins/agentic sem mudanças em relação a $BASE"
else
  V_HEAD=$(jget "$PJ" "d.get('version','')")
  V_BASE=$(git show "$BASE:$PJ" 2>/dev/null | { [ -n "$PY" ] && "$PY" -c "import json,sys;print(json.load(sys.stdin).get('version',''))" 2>/dev/null; })
  if [ -n "$V_BASE" ] && ! vgt "$V_HEAD" "$V_BASE"; then
    err "plugins/agentic mudou sem aumentar a version do plugin.json ($V_BASE → $V_HEAD) — os projetos não receberiam a mudança"
  else
    ok "plugins/agentic mudou e a version foi de ${V_BASE:-nenhuma} para $V_HEAD"
  fi
fi

echo
echo "-- Payload --"
if [ ! -d "$PAY" ]; then
  err "$PAY ausente"
else
  if (cd "$PAY" && bash scripts/validate-structure.sh kit >/tmp/validate-payload.$$ 2>&1); then
    ok "payload aprovado no validate-structure (modo kit)"
  else
    err "payload reprovado no validate-structure (modo kit):"
    grep "ERRO" /tmp/validate-payload.$$ | sed 's/^/     /'
  fi
  rm -f /tmp/validate-payload.$$
fi

echo
echo "-- Referências do payload --"
if [ -d "$PAY" ]; then
  HITS=$(grep -rnE "SETUP\.md|ADOPTION\.md|ONBOARDING\.md|docs/process/|constitution-seed|ADR-00[23]" \
           --include="*.md" --include="*.html" --include="*.sh" --include="*.yml" --include="*.feature" \
           "$PAY" 2>/dev/null | grep -v "do kit")
  if [ -n "$HITS" ]; then
    while IFS= read -r h; do err "cita arquivo só do kit sem \"do kit\": ${h%%:*}:$(echo "$h" | cut -d: -f2)"; done <<< "$HITS"
  else
    ok "nenhuma referência solta ao kit"
  fi
  SELF=$(grep -rln "payload/" "$PAY" 2>/dev/null)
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
  && mkdir -p .claude && echo '{"permissions":{"allow":["Bash(ls)"]}}' > .claude/settings.json \
  && echo "MANUAL-ANTIGO" > docs/agentic-manual.md && mkdir -p scripts && echo "VALIDATE-ANTIGO" > scripts/validate-structure.sh)
# arquivo NÃO rastreado em payload/ (ex.: sessão aberta lá) não pode ir para o projeto
# cópia do plugin fora do git (como no cache), dentro de um repositório que não é o kit:
# o adopt.sh precisa cair no find (Foco 1 do plano do ADR-005). Feita antes do JUNK.
mkdir -p "$TMP/cache" && cp -R "$PL" "$TMP/cache/agentic" && (cd "$TMP/cache" && git init -q)
# e fora de qualquer repositório git, como no cache real (~/.claude/plugins/cache)
mkdir -p "$TMP/nogit" && cp -R "$PL" "$TMP/nogit/agentic"
JUNK="$PAY/.lixo-nao-rastreado-validate-kit"
trap 'rm -rf "$TMP" "$KIT_ROOT/$JUNK"' EXIT
echo lixo > "$JUNK"

if bash "$ADOPT" "$GF" >"$TMP/gf.log" 2>&1; then
  ok "adopt.sh em repositório vazio terminou sem erro"
else
  err "adopt.sh falhou em repositório vazio (log: $(tail -1 "$TMP/gf.log"))"
fi
if bash "$ADOPT" "$GF" >"$TMP/gf2.log" 2>&1 && [ -z "$(find "$GF" -name '*.kit' -not -path '*/.git/*')" ]; then
  ok "adopt.sh de novo no mesmo projeto: nenhum .kit (arquivos iguais não são colisão)"
else
  err "adopt.sh de novo no mesmo projeto gerou .kit para arquivos idênticos (ou falhou)"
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
for f in payload README.md docs/process docs/roadmap.md templates/constitution-seed.md \
         scripts/adopt.sh scripts/preflight.sh "${JUNK#"$PAY"/}"; do
  [ -e "$GF/$f" ] && err "greenfield recebeu arquivo do kit: $f" || ok "greenfield sem $f"
done
# preflight: barra o projeto incompleto (ADR-005 §3)
pf() { (cd "$GF" && bash "$KIT_ROOT/$PRE" .) >"$TMP/pf.log" 2>&1; echo $?; }
pfcheck() { # pfcheck DESCRIÇÃO EXIT_ESPERADO PADRÃO
  rc=$(pf)
  if [ "$rc" = "$2" ] && grep -q -- "$3" "$TMP/pf.log"; then ok "preflight: $1"
  else err "preflight: $1 (exit $rc; esperado $2 com \"$3\")"; fi
}
pfcheck "projeto sem .specify/ fica pendente" 1 "Pendente:.*\.specify"
pfcheck "overview ainda esqueleto fica pendente" 1 "Pendente:.*overview"
mkdir -p "$GF/.specify/memory"
for i in 1 2 3 4 5 6 7 8 9 10; do echo "$i. regra $i"; done > "$GF/.specify/memory/constitution.md"
if [ -f "$GF/scripts/validate-structure.sh" ] \
   && (cd "$GF" && bash scripts/validate-structure.sh >"$TMP/gf-validate.log" 2>&1); then
  ok "projeto recém-adotado passa no validate-structure (modo projeto)"
else
  err "projeto recém-adotado reprovado no validate-structure (modo projeto):"
  grep "ERRO" "$TMP/gf-validate.log" 2>/dev/null | sed 's/^/     /'
fi
grep "AVISO" "$TMP/gf-validate.log" 2>/dev/null | grep -q "ADR-001" \
  && ok "validate-structure avisa ADR-001 sem data/decisores" \
  || err "validate-structure não avisa o ADR-001 com [AJUSTAR] (data e decisores)"
echo "# Arquitetura real" > "$GF/docs/architecture/overview.md"
pfcheck "projeto completo passa" 0 "PREFLIGHT OK"
echo "template do CodeKit" > "$GF/pagina.kit"; pfcheck "arquivo .kit que não é do payload não barra" 0 "PREFLIGHT OK"; rm -f "$GF/pagina.kit"
echo "12. Pedido em status PENDENTE não é faturado" >> "$GF/.specify/memory/constitution.md"
pfcheck "palavra PENDENTE numa regra não barra (só [PENDENTE:)" 0 "PREFLIGHT OK"
echo "<!-- CONFLITO: decidir -->" > "$GF/conflito.md"; (cd "$GF" && git add conflito.md)
pfcheck "trecho CONFLITO: decidir barra" 1 "Pendente:.*CONFLITO"; (cd "$GF" && git rm -q --cached conflito.md); rm -f "$GF/conflito.md"
touch "$GF/CLAUDE.md.kit"; pfcheck "merge .kit pendente barra" 1 "Pendente:.*\.kit"; rm -f "$GF/CLAUDE.md.kit"
cp "$GF/.specify/memory/constitution.md" "$TMP/const.bak"; echo "11. [AJUSTAR: x]" >> "$GF/.specify/memory/constitution.md"
pfcheck "constitution com [AJUSTAR barra" 1 "Pendente:.*constitution"; cp "$TMP/const.bak" "$GF/.specify/memory/constitution.md"
cp "$GF/.claude/settings.json" "$TMP/settings.bak"; echo '{}' > "$GF/.claude/settings.json"
pfcheck "settings.json sem o plugin barra" 1 "Pendente:.*settings\.json"; cp "$TMP/settings.bak" "$GF/.claude/settings.json"

bash "$ADOPT" "$BF" >"$TMP/bf.log" 2>&1 && ok "adopt.sh no brownfield terminou sem erro" \
  || err "adopt.sh falhou no brownfield (log: $(tail -1 "$TMP/bf.log"))"
SUBST=$(sed -n '/SUBSTITUIR/,/^$/p' "$TMP/bf.log")
MERGE=$(sed -n '/copie daqui/,/até aqui/p' "$TMP/bf.log")
for f in docs/agentic-manual.md scripts/validate-structure.sh; do
  echo "$SUBST" | grep -q "$f" && ! echo "$MERGE" | grep -q "$f" \
    && ok "colisão em arquivo do kit ($f): marcado para SUBSTITUIR, fora do merge" \
    || err "colisão em arquivo do kit ($f) não foi marcada para SUBSTITUIR (ou entrou no prompt de merge)"
done
echo "$MERGE" | grep -q "CLAUDE.md" && ok "colisão em arquivo do projeto (CLAUDE.md) vai para o merge" \
  || err "CLAUDE.md fora do prompt de merge"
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


# plugin no cache: sem .git do kit, o adopt.sh usa find — dentro de um repositório
# alheio (cache) e fora de qualquer repositório (nogit, como ~/.claude/plugins/cache)
if git -C "$TMP/nogit" rev-parse --git-dir >/dev/null 2>&1; then
  warn "a pasta temporária está dentro de um repositório git; o caso 'cache sem git' não foi testado"
fi
for v in cache nogit; do
  CG="$TMP/$v-gf"; mkdir -p "$CG" && (cd "$CG" && git init -q)
  bash "$TMP/$v/agentic/scripts/adopt.sh" "$CG" >"$TMP/cg.log" 2>&1 \
    || err "adopt a partir do plugin ($v) saiu com erro: $(tail -1 "$TMP/cg.log")"
  for f in CLAUDE.md .claude/settings.json scripts/validate-structure.sh; do
    [ -f "$CG/$f" ] && ok "adopt a partir do plugin ($v) copiou $f" || err "adopt a partir do plugin ($v) não copiou $f"
  done
  for f in payload scripts/adopt.sh; do
    [ -e "$CG/$f" ] && err "adopt a partir do plugin ($v) levou $f para o projeto" || ok "adopt a partir do plugin ($v) sem $f"
  done
done
# payload vazio não pode terminar como sucesso silencioso
EG="$TMP/empty-gf"; mkdir -p "$EG" "$TMP/emptyplugin/scripts" "$TMP/emptyplugin/payload" && (cd "$EG" && git init -q)
cp "$ADOPT" "$TMP/emptyplugin/scripts/adopt.sh"
if bash "$TMP/emptyplugin/scripts/adopt.sh" "$EG" >"$TMP/eg.log" 2>&1; then
  err "adopt.sh com payload vazio terminou com sucesso (0 arquivos copiados sem erro)"
else
  ok "adopt.sh com payload vazio falha com erro"
fi

# alvo errado: o próprio kit ou a pasta do plugin (numa cópia descartável do kit)
FK="$TMP/fakekit"; mkdir -p "$FK/plugins" "$FK/docs" "$FK/.claude-plugin" && cp -R "$PL" "$FK/plugins/agentic" \
  && cp .claude-plugin/marketplace.json "$FK/.claude-plugin/" && (cd "$FK" && git init -q && git add -A >/dev/null 2>&1)
for case in "$FK/plugins/agentic:$FK" "$FK/plugins/agentic:$FK/plugins/agentic" "$FK/plugins/agentic:$FK/plugins" \
            "$FK/plugins/agentic:$FK/docs" "$TMP/nogit/agentic:$FK" "$TMP/nogit/agentic:$FK/docs"; do
  src="${case%%:*}"; t="${case#*:}"
  if bash "$src/scripts/adopt.sh" "$t" >"$TMP/fk.log" 2>&1; then
    err "adopt.sh (de ${src#"$TMP"/}) aceitou alvo errado: ${t#"$TMP"/}"
  elif grep -q "ERRO: o alvo" "$TMP/fk.log"; then
    ok "adopt.sh (de ${src#"$TMP"/}) recusa alvo errado: ${t#"$TMP"/}"
  else
    err "adopt.sh falhou sem recusar o alvo ${t#"$TMP"/}: $(tail -1 "$TMP/fk.log")"
  fi
done

echo
echo "-- Isolamento (smoke) --"
ISO="$PL/scripts/isolamento.sh"
export GIT_AUTHOR_NAME=kit GIT_AUTHOR_EMAIL=kit@local GIT_COMMITTER_NAME=kit GIT_COMMITTER_EMAIL=kit@local
mkrepo() { # mkrepo DIR [BRANCH]: repositório com 1 commit
  mkdir -p "$1" && (cd "$1" && git init -q -b "${2:-main}" && echo base > README.md && git add README.md && git commit -qm base)
}
isocheck() { # isocheck DESCRIÇÃO DIR EXIT PADRÃO ARGS...
  d="$1"; dir="$2"; ex="$3"; pat="$4"; shift 4
  rc=$( (cd "$dir" && bash "$KIT_ROOT/$ISO" "$@") >"$TMP/iso.log" 2>&1; echo $?)
  if [ "$rc" = "$ex" ] && grep -q -- "$pat" "$TMP/iso.log"; then ok "isolamento: $d"
  else err "isolamento: $d (exit $rc; esperado $ex com \"$pat\"): $(tr '\n' ' ' < "$TMP/iso.log" | cut -c1-300)"; fi
}
cur() { git -C "$1" branch --show-current 2>/dev/null; }
I="$TMP/iso"; mkdir -p "$I"
mkdir -p "$I/nogit"; isocheck "pasta sem git fica pendente" "$I/nogit" 1 "Pendente:" feature/x
mkrepo "$I/a"; isocheck "na main limpa cria o branch" "$I/a" 0 "BRANCH CRIADO: feature/x" feature/x
[ "$(cur "$I/a")" = "feature/x" ] && ok "isolamento: troca para o branch criado" || err "isolamento: não trocou para feature/x"
isocheck "já num branch de demanda segue nele" "$I/a" 0 "JÁ ISOLADO: feature/x" feature/y
git -C "$I/a" rev-parse -q --verify refs/heads/feature/y >/dev/null && err "isolamento: criou feature/y estando em feature/x" \
  || ok "isolamento: não cria outro branch estando isolado"
mkrepo "$I/b"; echo mudou >> "$I/b/README.md"
isocheck "alteração não comitada para" "$I/b" 2 "Pendente:.*README.md" feature/x
[ "$(cur "$I/b")" = "main" ] && ok "isolamento: com alteração pendente continua na main" || err "isolamento: saiu da main com alteração pendente"
mkrepo "$I/c"; (cd "$I/c" && echo "node_modules/" > .gitignore && git add .gitignore && git commit -qm ign && mkdir node_modules && echo x > node_modules/f)
isocheck "arquivo ignorado não conta como alteração" "$I/c" 0 "BRANCH CRIADO" feature/x
mkrepo "$I/d"; (cd "$I/d" && git worktree add -q "$I/d-wt" -b feature/w >/dev/null 2>&1)
isocheck "dentro de worktree segue nele" "$I/d-wt" 0 "JÁ ISOLADO: worktree" feature/x
mkrepo "$I/e"; isocheck "nome inválido é recusado" "$I/e" 3 "ERRO:" "a..b"
git -C "$I/e" branch feature/existe; isocheck "branch existente é recusado" "$I/e" 3 "ERRO:" feature/existe
mkdir -p "$I/f" && (cd "$I/f" && git init -q -b main); isocheck "repositório sem commits é recusado" "$I/f" 3 "ERRO:" feature/x
mkrepo "$I/g"; git -C "$I/g" checkout -q --detach; isocheck "HEAD destacado é recusado" "$I/g" 3 "ERRO:" feature/x
mkrepo "$I/h" master; isocheck "projeto com master e sem origin" "$I/h" 0 "BRANCH CRIADO: feature/x" feature/x
# limpeza: só lista, nunca apaga
mkrepo "$I/m"; (cd "$I/m" && git checkout -qb feature/m && echo m > m.txt && git add m.txt && git commit -qm m \
  && git checkout -q main && git merge -q --no-ff -m merge feature/m)
isocheck "limpeza lista branch mergeado" "$I/m" 0 "MERGEADO: feature/m" --limpeza
git -C "$I/m" rev-parse -q --verify refs/heads/feature/m >/dev/null && ok "isolamento: limpeza não apagou o branch" \
  || err "isolamento: --limpeza apagou o branch (só pode listar)"
mkrepo "$I/r-src"; git init -q --bare "$I/r.git"; (cd "$I/r-src" && git push -q "$I/r.git" main 2>/dev/null)
git clone -q "$I/r.git" "$I/r" 2>/dev/null && (cd "$I/r" && git checkout -qb feature/g && echo g > g.txt && git add g.txt \
  && git commit -qm g && git push -q -u origin feature/g 2>/dev/null && git checkout -q main && git push -q origin --delete feature/g 2>/dev/null)
isocheck "limpeza lista branch com remoto removido (squash merge)" "$I/r" 0 "REMOTO REMOVIDO: feature/g" --limpeza
mkrepo "$I/n"; isocheck "limpeza sem nada a limpar" "$I/n" 0 "NADA A LIMPAR" --limpeza
# revisão do PR #9
isocheck "repositório sem commits cita o branch real" "$I/f" 3 "ERRO:.*na main" feature/x
mkrepo "$I/dv" develop; isocheck "develop sem origin é protegido" "$I/dv" 0 "BRANCH CRIADO" feature/x
mkrepo "$I/oh-src" develop; git init -q --bare "$I/oh.git"; (cd "$I/oh-src" && git push -q "$I/oh.git" develop 2>/dev/null)
git -C "$I/oh.git" symbolic-ref HEAD refs/heads/develop
git clone -q "$I/oh.git" "$I/oh" 2>/dev/null && git -C "$I/oh" checkout -q -b main
isocheck "main local protegido mesmo com origin/HEAD em develop" "$I/oh" 0 "BRANCH CRIADO" feature/x
git -C "$I/m" checkout -q feature/m
isocheck "branch já mergeado avisa no JÁ ISOLADO" "$I/m" 0 "JÁ ISOLADO: feature/m (já mergeado)" feature/z
git -C "$I/m" checkout -q main
git -C "$I/r" checkout -q feature/g
isocheck "branch com remoto removido avisa no JÁ ISOLADO" "$I/r" 0 "JÁ ISOLADO: feature/g (remoto removido)" feature/z
git -C "$I/r" checkout -q main
mkrepo "$I/nv"; git -C "$I/nv" branch feature/novo
isocheck "branch novo, sem commits próprios, não é MERGEADO" "$I/nv" 0 "NADA A LIMPAR" --limpeza
(cd "$I/m" && bash "$KIT_ROOT/$ISO" --limpeza) > "$TMP/iso.log" 2>&1
grep -qE "MERGEADO: (main|master)$" "$TMP/iso.log" && err "isolamento: --limpeza listou o branch principal" \
  || ok "isolamento: --limpeza não lista o branch principal"
git -C "$I/m" checkout -q --detach
(cd "$I/m" && bash "$KIT_ROOT/$ISO" --limpeza) > "$TMP/iso.log" 2>&1
grep -q "(HEAD" "$TMP/iso.log" && err "isolamento: --limpeza com HEAD destacado lista lixo: $(head -1 "$TMP/iso.log")" \
  || ok "isolamento: --limpeza com HEAD destacado sem lixo"
git -C "$I/m" checkout -q main
mkrepo "$I/w"; (cd "$I/w" && echo ".env" > .gitignore && git add .gitignore && git commit -qm ign \
  && git worktree add -q "$I/w-wt" -b feature/wt >/dev/null 2>&1 && cd "$I/w-wt" && echo t > t.txt && git add t.txt \
  && git commit -qm t && echo SEGREDO > .env && cd "$I/w" && git merge -q --no-ff -m mw feature/wt)
isocheck "worktree com arquivos fora do git é sinalizado na limpeza" "$I/w" 0 "WORKTREE:.*fora do git" --limpeza
# estáticas
for p in "branch -d" "branch -D" "worktree remove" "stash" "reset" "checkout --" "clean"; do
  grep -v '^ *#' "$ISO" 2>/dev/null | grep -qF -- "git $p" && err "isolamento.sh contém comando proibido: git $p" \
    || ok "isolamento.sh sem git $p"
done
for t in feature bug modulo config; do
  grep -qE '^allowed-tools:.*scripts/isolamento\.sh' "$SK/$t/SKILL.md" 2>/dev/null && ok "$t pré-autoriza isolamento.sh" \
    || err "$SK/$t/SKILL.md sem allowed-tools para scripts/isolamento.sh"
done
for t in feature bug modulo; do
  grep -q "^## Passo 1 — Isolamento" "$SK/$t/SKILL.md" && grep -q "Quer um worktree para esta demanda?" "$SK/$t/SKILL.md" \
    && ok "$t tem o Passo 1 — Isolamento com a pergunta do worktree" \
    || err "$SK/$t/SKILL.md sem o Passo 1 — Isolamento (ou sem a pergunta do worktree)"
done
for t in feature bug modulo; do
  grep -qF "(já mergeado)" "$SK/$t/SKILL.md" && grep -qF ".git/info/exclude" "$SK/$t/SKILL.md" \
    && ok "$t: não segue em branch já mergeado; worktree sem tocar no .gitignore" \
    || err "$SK/$t/SKILL.md: Passo 1 sem o aviso de branch já mergeado ou ainda edita o .gitignore"
done
grep -qF "fora do git" "$SK/config/SKILL.md" && ok "config: worktree com arquivos locais pede confirmação específica" \
  || err "config não trata worktree com arquivos fora do git na limpeza"
for c in "isolamento.sh --limpeza" "isolamento.sh adota-agentic"; do
  grep -qF "$c" "$SK/config/SKILL.md" && ok "config usa $c" || err "config não usa $c"
done

echo
echo "-- Multi-repo (smoke) --"
SYNC="$PL/scripts/sync-spec.sh"
M="$TMP/mr"; mkdir -p "$M"
mrcfg() { # mrcfg DIR PAPEL [SPECS_REPO]
  mkdir -p "$1/.agentic"
  if [ "$2" = "codigo" ]; then
    printf '{ "papel": "codigo", "frente": "front", "specs_repo": "%s", "specs_ref": "main" }\n' "$3" > "$1/.agentic/multirepo.json"
  else
    printf '{ "papel": "%s" }\n' "$2" > "$1/.agentic/multirepo.json"
  fi
}
syncheck() { # syncheck DESCRIÇÃO DIR EXIT PADRÃO ARGS...
  d="$1"; dir="$2"; ex="$3"; pat="$4"; shift 4
  rc=$( (cd "$dir" && GIT_TERMINAL_PROMPT=0 bash "$KIT_ROOT/$SYNC" "$@") >"$TMP/sync.log" 2>&1; echo $?)
  if [ "$rc" = "$ex" ] && grep -q -- "$pat" "$TMP/sync.log"; then ok "multi-repo: $d"
  else err "multi-repo: $d (exit $rc; esperado $ex com \"$pat\"): $(tr '\n' ' ' < "$TMP/sync.log" | cut -c1-300)"; fi
}
vstruct() { (cd "$1" && bash scripts/validate-structure.sh) > "$TMP/vs.log" 2>&1; }
mkrepo "$M/specs-src"
(cd "$M/specs-src" && mkdir -p specs/007-exportar/contracts \
  && printf '# Exportar\n\n- FR-001: exportar CSV\n' > specs/007-exportar/spec.md \
  && printf 'Funcionalidade: exportar\n' > specs/007-exportar/scenarios.feature \
  && printf 'openapi: 3.0.0\n' > specs/007-exportar/contracts/openapi.yaml \
  && git add -A && git commit -qm spec007 && git init -q --bare "$M/specs.git" && git push -q "$M/specs.git" main 2>/dev/null)
mkrepo "$M/code"; bash "$ADOPT" "$M/code" >/dev/null 2>&1; mkdir -p "$M/code/.specify"
syncheck "sem .agentic/multirepo.json dá erro" "$M/code" 3 "ERRO:" 007
mrcfg "$M/code" codigo "$M/specs.git"
syncheck "puxa a spec aprovada" "$M/code" 0 "SPEC COPIADA: 007-exportar" 007
for f in spec.md scenarios.feature contracts/openapi.yaml .origem.json; do
  [ -f "$M/code/specs/007-exportar/$f" ] && ok "multi-repo: copiou $f" || err "multi-repo: não copiou $f"
done
head -1 "$M/code/specs/007-exportar/spec.md" 2>/dev/null | grep -q "<!-- CÓPIA TRAVADA" \
  && ok "multi-repo: spec.md com cabeçalho de cópia travada" || err "multi-repo: spec.md sem cabeçalho de cópia travada"
grep -q "specs/007-exportar" "$M/code/.specify/feature.json" 2>/dev/null \
  && ok "multi-repo: .specify/feature.json aponta para a cópia" || err "multi-repo: .specify/feature.json não aponta para specs/007-exportar"
syncheck "puxar de novo sem mudança" "$M/code" 0 "SPEC EM DIA" 007
syncheck "testa o acesso" "$M/code" 0 "ACESSO OK" --testar
vstruct "$M/code"; grep "ERRO" "$TMP/vs.log" | grep -qiE "cópia|origem" \
  && err "multi-repo: validate-structure acusou a cópia intacta" || ok "multi-repo: validate-structure aceita a cópia intacta"
cp "$M/code/specs/007-exportar/spec.md" "$TMP/spec.bak"; echo "editado" >> "$M/code/specs/007-exportar/spec.md"
vstruct "$M/code"; grep "ERRO" "$TMP/vs.log" | grep -qi "editada" \
  && ok "multi-repo: validate-structure barra cópia editada" || err "multi-repo: validate-structure não barra cópia editada"
syncheck "não sobrescreve cópia editada" "$M/code" 3 "ERRO:.*editada" 007
cp "$TMP/spec.bak" "$M/code/specs/007-exportar/spec.md"
(cd "$M/specs-src" && echo "- FR-002: exportar Excel" >> specs/007-exportar/spec.md && git commit -qam v2 && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "verificar acusa origem que mudou" "$M/code" 0 "DESATUALIZADA" 007 --verificar
syncheck "puxar atualiza a cópia" "$M/code" 0 "SPEC COPIADA" 007
grep -q "FR-002" "$M/code/specs/007-exportar/spec.md" && ok "multi-repo: cópia atualizada com a origem" || err "multi-repo: cópia não foi atualizada"
syncheck "verificar depois de puxar" "$M/code" 0 "EM DIA" 007 --verificar
syncheck "número inexistente não está aprovado" "$M/code" 3 "ERRO:.*não está aprovada" 999
mkrepo "$M/code2"; bash "$ADOPT" "$M/code2" >/dev/null 2>&1; mrcfg "$M/code2" codigo "$M/specs.git"
mkdir -p "$M/code2/specs/007-outro" && printf '# local\n- FR-001: x\n' > "$M/code2/specs/007-outro/spec.md"
syncheck "pasta local com o mesmo número dá conflito" "$M/code2" 3 "ERRO:.*007-outro" 007
vstruct "$M/code2"; grep "ERRO" "$TMP/vs.log" | grep -q "007-outro" \
  && ok "multi-repo: validate-structure barra spec sem .origem.json no repositório de código" \
  || err "multi-repo: validate-structure aceita spec escrita no repositório de código"
(cd "$M/code" && git add -A >/dev/null 2>&1 && git commit -qm adotado && git worktree add -q "$M/code-wt" -b feature/wt >/dev/null 2>&1)
syncheck "funciona dentro de worktree" "$M/code-wt" 0 "EM DIA" 007 --verificar
[ -d "$M/code/.git/agentic/specs.git" ] && [ ! -d "$(git -C "$M/code-wt" rev-parse --git-dir)/agentic" ] \
  && ok "multi-repo: espelho compartilhado (git-common-dir)" || err "multi-repo: espelho não está no git-common-dir (ou foi recriado no worktree)"
mkrepo "$M/code3"; mrcfg "$M/code3" codigo "$M/specs.git"
syncheck "repositório sem .specify/ também puxa" "$M/code3" 0 "SPEC COPIADA" 007
[ -e "$M/code3/.specify/feature.json" ] && err "multi-repo: criou .specify/feature.json sem .specify/" || ok "multi-repo: sem .specify/, não cria feature.json"
mkrepo "$M/code4"; mrcfg "$M/code4" codigo "https://usuario:senhasecreta@127.0.0.1:9/x.git"
syncheck "URL com credencial: erro sem expor a senha" "$M/code4" 3 "ERRO:" --testar
grep -q "senhasecreta" "$TMP/sync.log" && err "multi-repo: a saída expôs a senha da URL" || ok "multi-repo: senha da URL mascarada"
mkrepo "$M/specsrepo"; bash "$ADOPT" "$M/specsrepo" >/dev/null 2>&1; mrcfg "$M/specsrepo" specs
vstruct "$M/specsrepo"; grep "AVISO" "$TMP/vs.log" | grep -q "contracts/" \
  && ok "multi-repo: repositório de specs sem CODEOWNERS de contracts/ é avisado" \
  || err "multi-repo: validate-structure não avisa CODEOWNERS de contracts/ no repositório de specs"
mkrepo "$M/bad"; mrcfg "$M/bad" outro
(cd "$M/bad" && bash "$KIT_ROOT/$PRE" .) > "$TMP/pf.log" 2>&1
grep -q "Pendente:.*multirepo.json" "$TMP/pf.log" && ok "multi-repo: preflight barra configuração inválida" \
  || err "multi-repo: preflight não confere .agentic/multirepo.json"
# revisão do PR #10
syncheck "erro de cópia editada não manda apagar a pasta (plan/tasks)" "$M/code" 0 "EM DIA" 007 --verificar
echo x >> "$M/code/specs/007-exportar/spec.md"
(cd "$M/code" && bash "$KIT_ROOT/$SYNC" 007) > "$TMP/sync.log" 2>&1
grep -q "apague a pasta" "$TMP/sync.log" && err "multi-repo: mensagem manda apagar a pasta da feature (apagaria plan/tasks)" \
  || ok "multi-repo: mensagem de cópia editada não manda apagar a pasta"
(cd "$M/code" && git checkout -q -- specs/007-exportar/spec.md 2>/dev/null || cp "$TMP/spec.bak" specs/007-exportar/spec.md)
bash "$KIT_ROOT/$SYNC" >/dev/null 2>&1 </dev/null; (cd "$M/code" && bash "$KIT_ROOT/$SYNC" 007 >/dev/null 2>&1)
echo "local: true" > "$M/code/specs/007-exportar/contracts/local.yaml"
syncheck "arquivo avulso na cópia é recusado" "$M/code" 3 "ERRO:.*local.yaml" 007
vstruct "$M/code"; grep "ERRO" "$TMP/vs.log" | grep -q "local.yaml" \
  && ok "multi-repo: validate-structure barra arquivo avulso na cópia" || err "multi-repo: validate-structure aceita arquivo avulso na cópia (contrato fora do repositório de specs)"
rm -f "$M/code/specs/007-exportar/contracts/local.yaml"
(cd "$M/specs-src" && printf 'a: 1\n' > "specs/007-exportar/contracts/my api.yaml" && printf 'b: 1\n' > "specs/007-exportar/contracts/ação.yaml" \
  && printf 'notas\n' > specs/007-exportar/notas.md && git add -A && git commit -qm v3 && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "puxa arquivos com espaço e acento" "$M/code" 0 "SPEC COPIADA" 007
[ -f "$M/code/specs/007-exportar/contracts/ação.yaml" ] && [ -f "$M/code/specs/007-exportar/contracts/my api.yaml" ] \
  && ok "multi-repo: copiou contrato com acento e com espaço" || err "multi-repo: não copiou contrato com acento ou espaço"
(cd "$M/specs-src" && git rm -q "specs/007-exportar/contracts/my api.yaml" && git commit -qm v4 && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "puxa depois de apagar arquivo na origem" "$M/code" 0 "SPEC COPIADA" 007
[ -e "$M/code/specs/007-exportar/contracts/my api.yaml" ] && err "multi-repo: arquivo apagado na origem ficou na cópia" \
  || ok "multi-repo: arquivo apagado na origem sai da cópia"
(cd "$M/specs-src" && echo "mais notas" >> specs/007-exportar/notas.md && git commit -qam v5 && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "mudança em arquivo não copiado não desatualiza" "$M/code" 0 "EM DIA" 007 --verificar
# fim de linha: commit no repositório de código e clone com autocrlf=true (padrão do Git for Windows)
(cd "$M/code" && git add -A >/dev/null 2>&1 && git commit -qm copia)
git -c core.autocrlf=true clone -q "$M/code" "$M/code-crlf" 2>/dev/null && git -C "$M/code-crlf" config core.autocrlf true
mkdir -p "$M/code-crlf/.git/agentic" && cp -R "$M/code/.git/agentic/specs.git" "$M/code-crlf/.git/agentic/"
syncheck "clone com autocrlf=true não vê a cópia como editada" "$M/code-crlf" 0 "EM DIA" 007 --verificar
syncheck "clone com autocrlf=true puxa sem acusar edição" "$M/code-crlf" 0 "SPEC EM DIA" 007
vstruct "$M/code-crlf"; grep "ERRO" "$TMP/vs.log" | grep -qi "editada" \
  && err "multi-repo: validate-structure acusa cópia editada só por fim de linha (CRLF)" || ok "multi-repo: hash ignora fim de linha"
mkrepo "$M/crlf-src"; (cd "$M/crlf-src" && git config core.autocrlf false && mkdir -p specs/010-crlf \
  && printf '# CRLF\r\n- FR-001: x\r\n' > specs/010-crlf/spec.md && git add -A && git commit -qm crlf && git push -q "$M/specs.git" main:crlf 2>/dev/null)
mkrepo "$M/code5"; printf '{ "papel": "codigo", "frente": "front", "specs_repo": "%s", "specs_ref": "crlf" }\n' "$M/specs.git" > "$M/code5/.agentic.tmp"
mkdir -p "$M/code5/.agentic" && mv "$M/code5/.agentic.tmp" "$M/code5/.agentic/multirepo.json"
syncheck "origem com CRLF" "$M/code5" 0 "SPEC COPIADA" 010
grep -q $'\r' "$M/code5/specs/010-crlf/spec.md" && err "multi-repo: cópia gravada com CRLF (o hash quebraria no CI)" || ok "multi-repo: cópia gravada só com LF"
# origem renomeou a pasta
(cd "$M/specs-src" && git mv specs/007-exportar specs/007-exportar-csv && git commit -qm ren && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "verificar avisa pasta renomeada na origem" "$M/code" 0 "DESATUALIZADA:.*007-exportar-csv" 007 --verificar
syncheck "puxar explica a renomeação" "$M/code" 3 "ERRO:.*renome" 007
# credencial com @ na senha e no espelho
mkrepo "$M/code6"; mrcfg "$M/code6" codigo "https://usuario:p@ss-SEGREDO@127.0.0.1:9/x.git"
syncheck "senha com @ não vaza" "$M/code6" 3 "ERRO:" --testar
grep -q "SEGREDO" "$TMP/sync.log" && err "multi-repo: senha com @ vazou na saída" || ok "multi-repo: senha com @ mascarada"
grep -rqs "127.0.0.1" "$M/code6/.git/agentic" && err "multi-repo: URL com credencial gravada no espelho" || ok "multi-repo: espelho sem a URL com credencial"
# vírgula na URL
cp -R "$M/specs.git" "$M/sp,ec.git"; mkrepo "$M/code7"; mrcfg "$M/code7" codigo "$M/sp,ec.git"
syncheck "URL com vírgula" "$M/code7" 0 "ACESSO OK" --testar
# CODEOWNERS com a linha comentada não conta
printf '# specs/*/contracts/ @time-front\n' > "$M/specsrepo/CODEOWNERS"
vstruct "$M/specsrepo"; grep "AVISO" "$TMP/vs.log" | grep -q "contracts/" \
  && ok "multi-repo: CODEOWNERS com a regra comentada ainda é avisado" || err "multi-repo: CODEOWNERS comentado conta como regra de contracts/"
grep -qF "Pule a Etapa 1" "$SK/feature/SKILL.md" && grep -qF "nunca na cópia travada" "$SK/feature/SKILL.md" \
  && ok "feature: modo multi-repo pula a Etapa 1 e protege a cópia nas Etapas 4.5 e 5" \
  || err "$SK/feature/SKILL.md: modo multi-repo não pula a Etapa 1 ou deixa Etapas 4.5/5 editarem a cópia"
grep -q "^## Modo multi-repo" "$SK/feature/SKILL.md" && grep -qE '^allowed-tools:.*scripts/sync-spec\.sh' "$SK/feature/SKILL.md" \
  && grep -qF "sync-spec.sh NNN --verificar" "$SK/feature/SKILL.md" \
  && ok "feature: Modo multi-repo, sync-spec pré-autorizado e --verificar" \
  || err "$SK/feature/SKILL.md sem Modo multi-repo, allowed-tools do sync-spec.sh ou --verificar"
grep -qF ".agentic/multirepo.json" "$SK/config/SKILL.md" && grep -qF "sync-spec.sh --testar" "$SK/config/SKILL.md" \
  && grep -qE '^allowed-tools:.*scripts/sync-spec\.sh' "$SK/config/SKILL.md" \
  && ok "config: liga o modo e testa o acesso" || err "$SK/config/SKILL.md não liga o modo multi-repo (multirepo.json, --testar, allowed-tools)"

echo
echo "-- Specs antigas no multi-repo (PR #12) --"
L="$M/leg"; mkrepo "$L"; bash "$ADOPT" "$L" >/dev/null 2>&1
mkdir -p "$L/specs/001-antiga" "$L/specs/002-outra"
printf '# antiga\n- FR-001: x\n' > "$L/specs/001-antiga/spec.md"
printf '# outra\n- FR-001: y\n' > "$L/specs/002-outra/spec.md"; printf '# plan\n' > "$L/specs/002-outra/plan.md"
mrcfg "$L" codigo "$M/specs.git"; (cd "$L" && git add -A >/dev/null 2>&1 && git commit -qm legado)
syncheck "lista as specs antigas" "$L" 0 "LEGADO: specs/001-antiga" --legado
grep -q "002-outra" "$TMP/sync.log" && ! grep -q "000-exemplo" "$TMP/sync.log" \
  && ok "multi-repo: lista 002 e não lista o gabarito 000-exemplo" || err "multi-repo: lista de legado errada: $(tr '\n' ' ' < "$TMP/sync.log")"
[ -z "$(git -C "$L" status --porcelain)" ] && ok "multi-repo: --legado não altera nada" || err "multi-repo: --legado alterou o repositório"
echo "mudou" >> "$L/specs/002-outra/plan.md"
syncheck "não move spec antiga com alteração pendente" "$L" 3 "ERRO:.*002-outra" --legado --mover
[ -d "$L/specs/001-antiga" ] && [ ! -d "$L/specs/legado" ] && ok "multi-repo: nada movido com alteração pendente" \
  || err "multi-repo: moveu parte das specs antigas apesar da alteração pendente"
git -C "$L" checkout -q -- specs/002-outra/plan.md
syncheck "move as specs antigas para specs/legado/" "$L" 0 "MOVIDO: specs/001-antiga" --legado --mover
[ -f "$L/specs/legado/001-antiga/spec.md" ] && [ -f "$L/specs/legado/002-outra/plan.md" ] && [ -d "$L/specs/000-exemplo-favoritar-itens" ] \
  && ok "multi-repo: specs antigas em specs/legado/, gabarito no lugar" || err "multi-repo: specs antigas não foram para specs/legado/"
git -C "$L" status --porcelain | grep -q "^R" && ok "multi-repo: movidas com git mv (renomeações)" || err "multi-repo: specs antigas não foram movidas com git mv"
syncheck "depois de mover, nada legado" "$L" 0 "NADA LEGADO" --legado
vstruct "$L"; grep -E "ERRO|AVISO" "$TMP/vs.log" | grep -q "legado" \
  && err "multi-repo: validate-structure reclama de specs/legado/: $(grep -E 'ERRO|AVISO' "$TMP/vs.log" | grep legado | head -1)" \
  || ok "multi-repo: validate-structure ignora specs/legado/"
(cd "$M/specs-src" && mkdir -p specs/001-nova && printf '# nova\n- FR-001: z\n' > specs/001-nova/spec.md \
  && git add -A && git commit -qm nova && git push -q "$M/specs.git" main 2>/dev/null)
syncheck "puxa a 001 nova sem conflito com a antiga" "$L" 0 "SPEC COPIADA: 001-nova" 001
grep -q "== Resultado" "$TMP/vs.log" && ok "multi-repo: validate-structure rodou até o fim com specs/legado/" \
  || err "multi-repo: validate-structure não terminou com specs/legado/"
# revisão do PR #12: pastas que o git mv não move (vazia, só ignorados) e outras pendências recusam ANTES de mover
mklegado() { # mklegado DIR: repo de código com 001 e 002 antigas, comitadas
  mkrepo "$1"; bash "$ADOPT" "$1" >/dev/null 2>&1; mkdir -p "$1/specs/001-a" "$1/specs/002-b"
  printf '# a\n' > "$1/specs/001-a/spec.md"; printf '# b\n' > "$1/specs/002-b/spec.md"
  printf '*.log\n' > "$1/.gitignore"; mrcfg "$1" codigo "$M/specs.git"
  (cd "$1" && git add -A >/dev/null 2>&1 && git commit -qm legado)
}
nada_movido() { [ -d "$1/specs/001-a" ] && [ -d "$1/specs/002-b" ] && [ ! -d "$1/specs/legado" ] && [ -z "$(git -C "$1" diff --cached --name-only)" ]; }
mklegado "$M/lg1"; mkdir -p "$M/lg1/specs/003-vazia"
syncheck "pasta vazia recusa antes de mover" "$M/lg1" 3 "ERRO:.*003-vazia" --legado --mover
nada_movido "$M/lg1" && ok "multi-repo: com pasta vazia, nada movido" || err "multi-repo: moveu pela metade com pasta vazia"
mklegado "$M/lg2"; mkdir -p "$M/lg2/specs/004-log" && echo x > "$M/lg2/specs/004-log/x.log"
syncheck "pasta só com ignorados recusa antes de mover" "$M/lg2" 3 "ERRO:.*004-log" --legado --mover
nada_movido "$M/lg2" && ok "multi-repo: com pasta só de ignorados, nada movido" || err "multi-repo: moveu pela metade com pasta só de ignorados"
mklegado "$M/lg3"; echo novo > "$M/lg3/specs/002-b/novo.md"
syncheck "arquivo novo numa spec antiga recusa" "$M/lg3" 3 "ERRO:.*002-b" --legado --mover
mklegado "$M/lg4"; echo mudou >> "$M/lg4/specs/001-a/spec.md"; git -C "$M/lg4" add specs/001-a/spec.md
syncheck "mudança staged numa spec antiga recusa" "$M/lg4" 3 "ERRO:.*001-a" --legado --mover
mklegado "$M/lg5"; mkdir -p "$M/lg5/.specify" && printf '{"feature_directory":"specs/002-b"}\n' > "$M/lg5/.specify/feature.json"
(cd "$M/lg5" && bash "$KIT_ROOT/$SYNC" --legado --mover >/dev/null 2>&1)
grep -q "specs/legado/002-b" "$M/lg5/.specify/feature.json" && ok "multi-repo: feature.json acompanha a spec movida" \
  || err "multi-repo: .specify/feature.json aponta para pasta que foi movida"
(cd "$M/lg5" && bash scripts/new-feature.sh teste-legado) > "$TMP/nf.log" 2>&1 && [ -d "$M/lg5/specs/001-teste-legado" ] \
  && ok "new-feature.sh numera certo com só o gabarito e specs/legado/" || err "new-feature.sh quebra com specs/legado/: $(tail -1 "$TMP/nf.log")"
grep -qF "não comite o \`.agentic/multirepo.json\`" "$SK/config/SKILL.md" && grep -q "branches abertos" "$SK/config/SKILL.md" \
  && ok "config: spec em andamento segura o modo e pergunta por branches abertos" \
  || err "$SK/config/SKILL.md: não segura o multirepo.json com spec em andamento ou não pergunta por branches abertos"
grep -qF "sync-spec.sh --legado" "$SK/config/SKILL.md" && grep -qF -- "--legado --mover" "$SK/config/SKILL.md" \
  && ok "config trata as specs antigas ao ligar o multi-repo" || err "$SK/config/SKILL.md não trata as specs antigas (--legado / --legado --mover)"

echo
echo "-- Faxina (PR #11) --"
SKD=$(grep -rnE 'speckit\.(constitution|specify|clarify|plan|checklist|tasks|analyze|implement|converge)' plugins README.md CLAUDE.md 2>/dev/null | cut -d: -f1,2 | head -5)
[ -n "$SKD" ] && err "comando do Spec Kit com ponto (o Spec Kit instala speckit-<nome>, com hífen): $(echo "$SKD" | tr '
' ' ')"   || ok "comandos do Spec Kit com hífen (/speckit-<nome>)"
grep -qF "spec-kit.git@v1.4.5" README.md && ok "README fixa o Spec Kit v1.4.5 (homologado)" || err "README não fixa o Spec Kit em @v1.4.5"
grep -q "macos-latest" .github/workflows/validate-kit.yml && ok "CI do kit também no macOS (bash 3.2)"   || err "CI do kit não roda no macOS (compatibilidade com bash 3.2 sem teste)"
grep -q "require_cite" "$PAY/scripts/validate-structure.sh" && err "validate-structure.sh ainda tem require_cite (código morto)"   || ok "validate-structure.sh sem código morto (require_cite)"
grep -q "Modo multi-repo" "$SK/modulo/SKILL.md" && grep -q "papel: codigo" "$SK/modulo/SKILL.md"   && ok "modulo: regra do modo multi-repo" || err "$SK/modulo/SKILL.md sem a regra do modo multi-repo (parar em papel: codigo)"
FA="$TMP/fa"; mkdir -p "$FA/plugins" && cp -R "$PL" "$FA/plugins/agentic" && echo acento > "$FA/plugins/agentic/payload/docs/ação.md"   && (cd "$FA" && git init -q && git add -A >/dev/null 2>&1)
mkrepo "$TMP/fa-alvo"; bash "$FA/plugins/agentic/scripts/adopt.sh" "$TMP/fa-alvo" >/dev/null 2>&1
[ -f "$TMP/fa-alvo/docs/ação.md" ] && ok "adopt.sh copia arquivo com acento no nome" || err "adopt.sh não copia arquivo com acento no nome (quotepath)"
mkrepo "$TMP/wt-base"; (cd "$TMP/wt-base" && git worktree add -q "$TMP/wt-alvo" -b adota >/dev/null 2>&1)
[ -f "$TMP/wt-alvo/.git" ] && ok "montagem: worktree com .git arquivo" || err "montagem do teste de worktree falhou (sem $TMP/wt-alvo/.git)"
bash "$ADOPT" "$TMP/wt-alvo" > "$TMP/wt.log" 2>&1 || err "adopt.sh falhou no worktree: $(tail -1 "$TMP/wt.log")"
grep -q "não parece ser um repositório git" "$TMP/wt.log" && err "adopt.sh acha que um worktree (.git arquivo) não é repositório git"   || ok "adopt.sh reconhece worktree (.git como arquivo)"
mkrepo "$M/code8"; mrcfg "$M/code8" codigo "$M/specs.git"; mkdir -p "$M/code8/.specify"
printf '{}\n' > "$M/code3/.specify-vazio.json"; mkdir -p "$M/code9" && cp -R "$M/code8/." "$M/code9/" 2>/dev/null
mkdir -p "$M/code9/.specify" && printf '{}\n' > "$M/code9/.specify/feature.json" && rm -rf "$M/code9/specs/007-"*
(cd "$M/code9" && bash "$KIT_ROOT/$SYNC" 007 >/dev/null 2>&1)
grep -q ',}' "$M/code9/.specify/feature.json" && err "sync-spec.sh gerou JSON inválido a partir de {} no feature.json" \
  || { grep -q "specs/007-" "$M/code9/.specify/feature.json" && ok "sync-spec.sh trata feature.json vazio ({})" \
       || err "sync-spec.sh não gravou feature_directory num feature.json vazio"; }
mkdir -p "$M/code10" && cp -R "$M/code8/." "$M/code10/" && rm -rf "$M/code10/specs/007-"*
printf '{"feature_directory": null}\n' > "$M/code10/.specify/feature.json"
(cd "$M/code10" && bash "$KIT_ROOT/$SYNC" 007 >/dev/null 2>&1)
grep -q "specs/007-" "$M/code10/.specify/feature.json" && ok "sync-spec.sh troca feature_directory nulo" \
  || err "sync-spec.sh deixou feature_directory null sem trocar"
mkrepo "$TMP/sub-repo"; mkdir -p "$TMP/sub-repo/app"
bash "$ADOPT" "$TMP/sub-repo/app" > "$TMP/sub.log" 2>&1
grep -q "não parece ser\|não é a raiz" "$TMP/sub.log" && ok "adopt.sh avisa alvo que é subpasta de um repositório" \
  || err "adopt.sh copia em silêncio para subpasta de um repositório (não é a raiz)"
grep -qF "*.slnx" "$SK/config/SKILL.md" && ok "config detecta .NET também por .slnx" || err "config não detecta .NET por .slnx (padrão do SDK novo)"
mkrepo "$TMP/sk-velho"; mkdir -p "$TMP/sk-velho/.specify/memory" "$TMP/sk-velho/.claude/commands"
touch "$TMP/sk-velho/.claude/commands/speckit.specify.md"
(cd "$TMP/sk-velho" && bash "$KIT_ROOT/$PRE" .) > "$TMP/pf.log" 2>&1
grep -q "Pendente:.*Spec Kit" "$TMP/pf.log" && ok "preflight acusa Spec Kit antigo (comandos com ponto)" \
  || err "preflight não acusa Spec Kit antigo sem as skills speckit-*"
grep -q "specify --version" README.md && ! grep -q "specify self check" README.md "$SK/config/SKILL.md" \
  && ok "README/config conferem o Spec Kit por specify --version" || err "README ou config ainda usam specify self check (sugere sair da versão homologada)"
grep -q "/bin/bash" .github/workflows/validate-kit.yml && grep -q 'BASH_VERSION' scripts/validate-kit.sh \
  && ok "CI no macOS roda no /bin/bash (3.2) e o kit mostra a versão do bash" || err "CI do macOS não garante o bash 3.2"
printf '{"outra_chave":"manter","feature_directory":"specs/velho"}
' > "$M/code8/.specify/feature.json"
(cd "$M/code8" && bash "$KIT_ROOT/$SYNC" 007 >/dev/null 2>&1)
grep -q '"outra_chave"' "$M/code8/.specify/feature.json" && grep -q "specs/007-" "$M/code8/.specify/feature.json"   && ok "sync-spec.sh preserva as outras chaves do feature.json" || err "sync-spec.sh apagou outras chaves do .specify/feature.json"

echo "-- Remoto e PR (docs/process/2026-12-02-remoto-e-pr-plan.md) --"
REM="$PL/scripts/remoto.sh"
need "$REM" "script ausente"
if git rev-parse --git-dir >/dev/null 2>&1 && [ -f "$REM" ]; then
  git ls-files -s -- "$REM" | grep -q "^100755" && ok "remoto.sh com bit de execução no git" \
    || err "remoto.sh sem bit de execução no git (git update-index --chmod=+x)"
fi
AZT="$PL/templates/ci/azure-pipelines-validate-structure.yml"
grep -q "scripts/validate-structure.sh" "$AZT" 2>/dev/null && ok "modelo do pipeline do Azure roda o validate-structure" \
  || err "modelo do pipeline do Azure ausente ou sem scripts/validate-structure.sh: $AZT"
# gh e az falsos: o teste nunca alcança as CLIs reais da máquina
FK="$TMP/falsos"; FK0="$TMP/falsos-vazio"; mkdir -p "$FK" "$FK0"
# revisão do PR #14: no ubuntu-latest o gh e o az ficam em /usr/bin, e no macOS
# (Homebrew) junto do git. O PATH do teste tem só os falsos e embrulhos das
# ferramentas que o remoto.sh usa — nunca um diretório inteiro do sistema.
BASHABS="$(command -v bash)"
FT="$TMP/ferramentas"; mkdir -p "$FT"
for t in git sed grep cat tr cut dirname env head; do
  printf '#!%s\nexec "%s" "$@"\n' "$BASHABS" "$(command -v "$t")" > "$FT/$t"; chmod +x "$FT/$t"
done
cat > "$FK/gh" <<EOF
#!$BASHABS
EOF
cat >> "$FK/gh" <<'EOF'
echo "gh $*" >> "$FAKE_LOG"
[ "$1 $2" = "auth status" ] && { [ "${FAKE_GH_LOGIN:-1}" = 1 ] && exit 0; echo "You are not logged into any GitHub hosts" >&2; exit 1; }
exit 0
EOF
cat > "$FK/az" <<EOF
#!$BASHABS
EOF
cat >> "$FK/az" <<'EOF'
echo "az $*" >> "$FAKE_LOG"
case "$1 $2" in
  "extension show") [ "${FAKE_AZ_EXT:-1}" = 1 ] && exit 0; echo "extension not installed" >&2; exit 1 ;;
  "repos show") [ "${FAKE_AZ_ACESSO:-1}" = 1 ] && exit 0; echo "ERROR: TF400813: not authorized" >&2; exit 1 ;;
esac
exit 0
EOF
chmod +x "$FK/gh" "$FK/az"
TPATH="$FK:$FT"; TPATH0="$FK0:$FT"
if [ "$(PATH="$TPATH" command -v gh)" = "$FK/gh" ] && [ "$(PATH="$TPATH" command -v az)" = "$FK/az" ] \
   && [ -z "$(PATH="$TPATH0" command -v gh)" ] && [ -z "$(PATH="$TPATH0" command -v az)" ]; then
  ok "remoto: o teste usa só gh/az falsos (as CLIs reais ficam fora do PATH)"
else
  err "remoto: o PATH do teste alcança um gh/az real; ajuste TPATH"
fi
RR="$TMP/remoto"; mkdir -p "$RR"
mkrem() { # mkrem NOME [URL]: repositório com origin (sem URL: sem origin)
  mkrepo "$RR/$1" 2>/dev/null; [ -n "${2:-}" ] && git -C "$RR/$1" remote add origin "$2"; return 0
}
remcheck() { # remcheck DESCRIÇÃO NOME EXIT PADRÃO [VAR=VAL...]  (PATH via RPATH, padrão TPATH)
  d="$1"; n="$2"; ex="$3"; pat="$4"; shift 4
  : > "$TMP/fake.log"
  rc=$( (cd "$RR/$n" && env PATH="${RPATH:-$TPATH}" FAKE_LOG="$TMP/fake.log" "$@" "$BASHABS" "$KIT_ROOT/$REM") >"$TMP/rem.log" 2>&1; echo $?)
  if [ "$rc" = "$ex" ] && grep -q -- "$pat" "$TMP/rem.log"; then ok "remoto: $d"
  else err "remoto: $d (exit $rc; esperado $ex com \"$pat\"): $(tr '\n' ' ' < "$TMP/rem.log" | cut -c1-300)"; fi
}
if [ -f "$REM" ]; then
  mkrem gh1 https://github.com/dono/repo.git; mkdir -p "$RR/gh1/.github/workflows"
  echo "run: ./scripts/validate-structure.sh" > "$RR/gh1/.github/workflows/validate-structure.yml"
  remcheck "GitHub com gh logado e CI" gh1 0 "REMOTO: github github.com/dono/repo"
  grep -q "CLI OK: gh" "$TMP/rem.log" && grep -q "REMOTO OK" "$TMP/rem.log" && grep -q "TEMPLATE PR: .github/PULL_REQUEST_TEMPLATE.md" "$TMP/rem.log" \
    && ok "remoto: GitHub mostra CLI OK, modelo de PR e REMOTO OK" || err "remoto: GitHub sem CLI OK/TEMPLATE PR/REMOTO OK: $(tr '\n' ' ' < "$TMP/rem.log")"
  grep -q "CI: ok .github/workflows/validate-structure.yml" "$TMP/rem.log" && ok "remoto: CI do GitHub reconhecido" \
    || err "remoto: não reconheceu o workflow do GitHub"
  mkrem gh2 git@github.com:dono/repo.git
  remcheck "GitHub por SSH sem login" gh2 1 "PENDENTE: gh sem login → gh auth login" FAKE_GH_LOGIN=0
  grep -q "REMOTO: github github.com/dono/repo" "$TMP/rem.log" && ok "remoto: reconhece GitHub por SSH" || err "remoto: não reconheceu git@github.com:dono/repo.git"
  grep -q "PENDENTE: CI" "$TMP/rem.log" && ok "remoto: GitHub sem workflow vira PENDENTE: CI" || err "remoto: GitHub sem workflow não acusa o CI"
  RPATH="$TPATH0" remcheck "GitHub sem o gh instalado" gh2 1 "PENDENTE: gh não instalado"
  mkrem az1 https://dev.azure.com/org/proj/_git/repo
  remcheck "Azure dev.azure.com" az1 1 "REMOTO: azure org/proj/repo"
  grep -q "CLI OK: az" "$TMP/rem.log" && ok "remoto: Azure com az, extensão e acesso → CLI OK" || err "remoto: Azure sem CLI OK: $(tr '\n' ' ' < "$TMP/rem.log")"
  grep -q -- "--organization https://dev.azure.com/org" "$TMP/fake.log" && grep -q -- "--project proj" "$TMP/fake.log" \
    && grep -q -- "--repository repo" "$TMP/fake.log" && ok "remoto: az repos show recebe organização, projeto e repositório" \
    || err "remoto: argumentos do az repos show errados: $(tr '\n' ' ' < "$TMP/fake.log")"
  grep -q "TEMPLATE PR: .azuredevops/pull_request_template.md" "$TMP/rem.log" && ok "remoto: modelo de PR do Azure em .azuredevops/" \
    || err "remoto: Azure sem TEMPLATE PR: .azuredevops/pull_request_template.md"
  grep -q "PENDENTE: CI" "$TMP/rem.log" && ok "remoto: Azure sem pipeline vira PENDENTE: CI" || err "remoto: Azure sem pipeline não acusa o CI"
  printf 'jobs:\n- job: validate\n  steps:\n  - script: ./scripts/validate-structure.sh\n' > "$RR/az1/azure-pipelines.yml"
  remcheck "Azure com pipeline e acesso" az1 0 "CI: ok azure-pipelines.yml"
  mkrem az2 https://org@dev.azure.com/org/proj/_git/repo;           remcheck "Azure com usuário na URL" az2 1 "REMOTO: azure org/proj/repo"
  mkrem az3 https://dev.azure.com/org/_git/repo;                    remcheck "Azure sem o projeto (projeto = repositório)" az3 1 "REMOTO: azure org/repo/repo"
  mkrem az4 https://org.visualstudio.com/proj/_git/repo;            remcheck "Azure visualstudio.com" az4 1 "REMOTO: azure org/proj/repo"
  mkrem az5 git@ssh.dev.azure.com:v3/org/proj/repo;                 remcheck "Azure por SSH v3" az5 1 "REMOTO: azure org/proj/repo"
  remcheck "Azure sem a extensão azure-devops" az1 1 "az extension add --name azure-devops" FAKE_AZ_EXT=0
  remcheck "Azure sem acesso" az1 1 "PENDENTE: az sem acesso a org/proj/repo → az login (ou az devops login com um PAT)" FAKE_AZ_ACESSO=0
  RPATH="$TPATH0" remcheck "Azure sem o az instalado" az1 1 "PENDENTE: az não instalado"
  mkrem az6 https://usuario:SEGREDO123@dev.azure.com/org/proj/_git/repo
  remcheck "Azure com token na URL" az6 1 "REMOTO: azure org/proj/repo" FAKE_AZ_ACESSO=0
  grep -q "SEGREDO123" "$TMP/rem.log" && err "remoto: o token embutido na URL aparece na saída" || ok "remoto: token embutido na URL não aparece na saída"
  # o host do visualstudio.com e o de outro remoto vêm da própria URL: sem tirar a credencial, ela vaza
  mkrem az7 https://usuario:SEGREDO456@org.visualstudio.com/proj/_git/repo
  remcheck "visualstudio.com com token na URL" az7 1 "REMOTO: azure org/proj/repo" FAKE_AZ_ACESSO=0
  grep -q "SEGREDO456" "$TMP/rem.log" "$TMP/fake.log" && err "remoto: token do visualstudio.com aparece na saída ou nos argumentos do az" \
    || ok "remoto: token do visualstudio.com não aparece na saída nem nos argumentos do az"
  mkrem gl2 'https://usuario:SEG@789@gitlab.com/g/r.git'
  remcheck "outro remoto com senha que tem @" gl2 0 "REMOTO: outro gitlab.com"
  grep -qE "SEG|789" "$TMP/rem.log" && err "remoto: senha com @ aparece na saída" || ok "remoto: senha com @ não aparece na saída"
  mkrem gl https://gitlab.com/g/r.git;  remcheck "outro remoto só informa" gl 0 "REMOTO: outro gitlab.com"
  mkrem sem;                            remcheck "sem origin" sem 0 "REMOTO: nenhum"
  # revisão do PR #14
  mkrem az8 https://dev.azure.com:443/org/proj/_git/repo;           remcheck "Azure com porta na URL" az8 1 "REMOTO: azure org/proj/repo"
  mkrem az9 ssh://org@vs-ssh.visualstudio.com:22/DefaultCollection/proj/_ssh/repo
  remcheck "Azure em formato antigo não reconhecido avisa, sem quebrar" az9 1 "URL não reconhecida"
  grep -q "unbound" "$TMP/rem.log" && err "remoto: variável não definida (set -u) com URL do Azure não reconhecida" || ok "remoto: URL do Azure não reconhecida não quebra o script"
  mkrem az10 ssh://git@ssh.dev.azure.com/v3/org/proj/repo;          remcheck "Azure por ssh:// v3" az10 1 "REMOTO: azure org/proj/repo"
  mkrem az11 'https://dev.azure.com/org/My%20Project/_git/My%20Repo'
  remcheck "Azure com espaço no nome (%20)" az11 1 'AZ ARGS: --organization https://dev.azure.com/org --project "My Project" --repository "My Repo"'
  grep -q -- "--project My Project" "$TMP/fake.log" && grep -q -- "--repository My Repo" "$TMP/fake.log" \
    && ok "remoto: az repos show recebe o nome decodificado (%20 → espaço)" || err "remoto: az recebe %20 no nome: $(tr '\n' ' ' < "$TMP/fake.log")"
  mkrem gh3 https://notgithub.com/o/r.git;                          remcheck "host parecido com github.com é outro" gh3 0 "REMOTO: outro notgithub.com"
  mkrem gh4 https://gitlab.com/mirror/github.com/x.git;             remcheck "github.com no caminho não é GitHub" gh4 0 "REMOTO: outro gitlab.com"
  mkrem up; git -C "$RR/up" remote add upstream https://github.com/o/r.git
  remcheck "sem origin, com outro remoto" up 0 "upstream"
  mkdir -p "$RR/naogit"; remcheck "pasta que não é repositório git" naogit 0 "não é um repositório git"
  mkrem az12 https://dev.azure.com/org/proj/_git/repo; mkdir -p "$RR/az12/pipelines"
  echo "- script: ./scripts/validate-structure.sh" > "$RR/az12/pipelines/ci.yml"
  remcheck "Azure com pipeline em pipelines/" az12 0 "CI: ok pipelines/ci.yml"
fi
# skills: config, feature e bug usam o remoto.sh com o comando fixo
for s in config feature bug; do
  f="$SK/$s/SKILL.md"
  grep -qF 'Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh:*)' "$f" 2>/dev/null && grep -qF 'bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh' "$f" \
    && ok "$s: roda o remoto.sh (corpo e allowed-tools)" || err "$s: sem o remoto.sh no corpo e no allowed-tools"
done
grep -qF "specs/NNN-nome/pr.md" "$SK/feature/SKILL.md" && grep -q "pr create" "$SK/feature/SKILL.md" \
  && ok "feature: descrição do PR em specs/NNN-nome/pr.md e PR pela CLI" || err "feature: sem specs/NNN-nome/pr.md ou sem pr create"
grep -qF "agentic/pr-" "$SK/bug/SKILL.md" && grep -qF "git rev-parse --git-dir" "$SK/bug/SKILL.md" && grep -q "pr create" "$SK/bug/SKILL.md" \
  && ok "bug: descrição do PR na pasta do git (vale em worktree) e PR pela CLI" || err "bug: descrição do PR fora de git rev-parse --git-dir, ou sem pr create"
# revisão do PR #14: limite de 4000 caracteres da descrição do PR no Azure DevOps; argumentos do az pela linha AZ ARGS
for s in feature bug; do
  grep -q "4000" "$SK/$s/SKILL.md" && grep -qF "AZ ARGS" "$SK/$s/SKILL.md" \
    && ok "$s: Azure usa a linha AZ ARGS e trata o limite de 4000 caracteres" || err "$s: sem AZ ARGS ou sem o limite de 4000 caracteres do Azure"
done
grep -qF ".azuredevops/pull_request_template.md" "$SK/config/SKILL.md" && grep -qi "build validation" "$SK/config/SKILL.md" \
  && grep -qF "templates/ci/azure-pipelines-validate-structure.yml" "$SK/config/SKILL.md" \
  && ok "config: Azure (modelo de PR, pipeline e build validation)" || err "config: sem o bloco do Azure (modelo de PR, pipeline, build validation)"
# validate-structure aceita o modelo de PR do Azure
AZP="$TMP/azpr"; cp -R "$GF" "$AZP" && mkdir -p "$AZP/.azuredevops" \
  && mv "$AZP/.github/PULL_REQUEST_TEMPLATE.md" "$AZP/.azuredevops/pull_request_template.md"
vstruct "$AZP"; grep "ERRO" "$TMP/vs.log" | grep -qi "pull_request" \
  && err "validate-structure exige .github/PULL_REQUEST_TEMPLATE.md mesmo com o modelo do Azure" \
  || ok "validate-structure aceita o modelo de PR em .azuredevops/"

echo "-- Acentos no PR do Azure (K4 do piloto) --"
# no piloto (Financ), o az do Windows leu --description "@arquivo" em cp1252 e gravou o PR 1186 sem acentos;
# outras sessões contornaram pela API REST com token do az account get-access-token
for s in bug feature; do
  F="$SK/$s/SKILL.md"
  N_AZ=$(grep -c "az repos pr create" "$F"); N_UTF=$(grep -c "PYTHONUTF8=1 az repos pr create" "$F")
  [ "$N_AZ" -gt 0 ] && [ "$N_AZ" = "$N_UTF" ] \
    && ok "$s: az repos pr create sempre com PYTHONUTF8=1 (descrição lida em UTF-8)" \
    || err "$s: az repos pr create sem PYTHONUTF8=1 ($N_UTF de $N_AZ) — no Windows a descrição é lida em cp1252 e perde os acentos"
  grep -qF "PYTHONUTF8=1 az repos pr show" "$F" \
    && ok "$s: confere a descrição gravada com PYTHONUTF8=1 az repos pr show" \
    || err "$s: não manda conferir a descrição gravada (PYTHONUTF8=1 az repos pr show)"
  grep -F "get-access-token" "$F" | grep -qi "nunca" \
    && ok "$s: proíbe contornar pela API REST com token do az" \
    || err "$s: não proíbe o contorno pela API REST com az account get-access-token"
done

echo "-- Conferência dos acentos sem console (K10 do piloto) --"
# no piloto (Project, PR 1271), a conferência pelo texto da descrição (-o tsv, ou a saída redirecionada)
# mostrou os acentos perdidos, porque o az do Windows escreve a saída em cp1252; o que estava gravado
# estava certo, e o agente "corrigiu" pela API REST com token, que a skill proíbe
for s in bug feature; do
  F="$SK/$s/SKILL.md"
  grep -F "az repos pr show" "$F" | grep -qF -- "--query description -o tsv" \
    && err "$s: confere os acentos lendo a descrição (--query description -o tsv) — no Windows a saída do az sai em cp1252 e sempre parece sem acentos" \
    || ok "$s: não confere os acentos pela saída de texto do az"
  grep -F "az repos pr show" "$F" | grep -qF "length(description)" \
    && grep -F "az repos pr show" "$F" | grep -qF "contains(description," \
    && ok "$s: confere com length(description) e contains(description, …) no --query" \
    || err "$s: a conferência não usa length(description) e contains(description, …) no --query (resposta que não depende do console)"
done

echo "-- Apagar branch pede confirmação (K3 do piloto) --"
# no piloto (Financ), depois do merge, o agente apagou o branch da adoção sem perguntar
sed -n '/^## O que você NÃO faz sozinho/,/^## /p' "$PAY/CLAUDE.md" | grep -qi "apagar branch" \
  && ok "CLAUDE.md do payload: apagar branch ou worktree está entre o que o agente não faz sozinho" \
  || err "CLAUDE.md do payload: apagar branch ou worktree não está em \"O que você NÃO faz sozinho\""
grep -i "ações destrutivas" "$PAY/docs/agentic-manual.md" | grep -qi "apagar branch" \
  && ok "manual: apagar branch conta como ação destrutiva (papéis)" || err "manual: a linha de ações destrutivas não cita apagar branch"

echo "-- new-feature.sh numera em decimal (K5 do piloto) --"
# no piloto (Project), 052 foi lido como octal (42): o script calculou 043, que já existia
NF="$TMP/nf-octal"; cp -R "$GF" "$NF"; mkdir -p "$NF/specs/008-a" "$NF/specs/052-b"
(cd "$NF" && bash scripts/new-feature.sh nova) > "$TMP/nf8.log" 2>&1
[ -d "$NF/specs/053-nova" ] && ok "new-feature.sh: depois da 052 vem a 053" \
  || err "new-feature.sh: depois da 052 não criou a 053 (número lido como octal?): $(tail -1 "$TMP/nf8.log")"
NF9="$TMP/nf-octal9"; cp -R "$GF" "$NF9"; mkdir -p "$NF9/specs/009-a"
(cd "$NF9" && bash scripts/new-feature.sh nova) > "$TMP/nf9.log" 2>&1
[ -d "$NF9/specs/010-nova" ] && ok "new-feature.sh: depois da 009 vem a 010" \
  || err "new-feature.sh: depois da 009 não criou a 010 (009 não é octal válido): $(tail -1 "$TMP/nf9.log")"

echo "-- new-feature.sh numera olhando worktrees e branches (K9 do piloto) --"
# no piloto (Financ), duas features abertas em worktrees nasceram com o mesmo número (002):
# o script só olhava o specs/ da árvore local. Ele precisa ver as outras worktrees, os branches
# locais e os do remoto (o Equatorial já fazia isso no próprio projeto).
K9="$TMP/k9"; mkdir -p "$K9"
git init -q --bare "$K9/origin.git"
cp -R "$GF" "$K9/main"
(cd "$K9/main" && git checkout -qb main && git add -A && git commit -qm base && mkdir -p specs/001-a && echo a > specs/001-a/spec.md \
  && git add specs && git commit -qm a && git remote add origin "$K9/origin.git" && git push -q origin main 2>/dev/null)
# worktree com spec ainda sem commit
git -C "$K9/main" worktree add -q "$K9/wt" -b feature/b >/dev/null 2>&1
mkdir -p "$K9/wt/specs/002-b" && echo b > "$K9/wt/specs/002-b/spec.md"
(cd "$K9/main" && bash scripts/new-feature.sh nova) > "$TMP/k9a.log" 2>&1
[ -d "$K9/main/specs/003-nova" ] && ok "new-feature.sh: enxerga a spec de outra worktree (criou a 003)" \
  || err "new-feature.sh: não olhou a outra worktree (esperada 003): $(ls "$K9/main/specs" | tr '\n' ' ')"
# branch local fora de worktree, com spec comitada
(cd "$K9/main" && git checkout -qb feature/c && mkdir -p specs/004-c && echo c > specs/004-c/spec.md \
  && git add specs/004-c && git commit -qm c && git checkout -q main)
(cd "$K9/main" && bash scripts/new-feature.sh outra) > "$TMP/k9b.log" 2>&1
[ -d "$K9/main/specs/005-outra" ] && ok "new-feature.sh: enxerga a spec de um branch local (criou a 005)" \
  || err "new-feature.sh: não olhou os branches locais (esperada 005): $(ls "$K9/main/specs" | tr '\n' ' ')"
# outra pessoa empurrou uma spec num branch do remoto
git clone -q "$K9/origin.git" "$K9/colega" 2>/dev/null
(cd "$K9/colega" && git checkout -qb feature/d && mkdir -p specs/007-d && echo d > specs/007-d/spec.md \
  && git add specs && git -c user.name=c -c user.email=c@c commit -qm d && git push -q origin feature/d 2>/dev/null)
(cd "$K9/main" && bash scripts/new-feature.sh terceira) > "$TMP/k9c.log" 2>&1
[ -d "$K9/main/specs/008-terceira" ] && ok "new-feature.sh: busca o remoto e enxerga a spec de um branch de lá (criou a 008)" \
  || err "new-feature.sh: não olhou os branches do remoto (esperada 008): $(ls "$K9/main/specs" | tr '\n' ' ')"
# repositório git sem o comando git no PATH: recusa, em vez de numerar só pelo specs/ local
K9S="$TMP/k9stub"; mkdir -p "$K9S"
for t in find sed sort tail grep mkdir cat head; do
  printf '#!%s\nexec %s "$@"\n' "$BASH" "$(command -v "$t")" > "$K9S/$t"; chmod +x "$K9S/$t"
done
rc=$( (cd "$K9/main" && PATH="$K9S" "$BASH" scripts/new-feature.sh sem-git) > "$TMP/k9d.log" 2>&1; echo $?)
[ "$rc" != 0 ] && grep -q "git" "$TMP/k9d.log" && [ ! -d "$K9/main/specs/009-sem-git" ] \
  && ok "new-feature.sh: num repositório git sem o comando git, recusa" \
  || err "new-feature.sh: sem o git no PATH numerou só pela árvore local (exit $rc): $(tail -1 "$TMP/k9d.log")"

echo "-- Modo autônomo (ADR-006) --"
# projeto mínimo que passa no preflight, com tudo comitado
AU="$TMP/auto"; mkrepo "$AU"
(cd "$AU" && mkdir -p .specify/memory docs/architecture .claude \
  && echo "1. regra" > .specify/memory/constitution.md && echo "# manual" > docs/agentic-manual.md \
  && echo "# Arquitetura real" > docs/architecture/overview.md \
  && echo '{"enabledPlugins":{"agentic@agentic-development": true}}' > .claude/settings.json \
  && echo "# Instruções (sem a exceção)" > CLAUDE.md && git add -A && git commit -qm proj) >/dev/null 2>&1
aucheck() { # aucheck DESCRIÇÃO EXIT PADRÃO [ARGS...]
  d="$1"; ex="$2"; pat="$3"; shift 3
  rc=$( (cd "$AU" && bash "$KIT_ROOT/$PRE" . "$@") >"$TMP/au.log" 2>&1; echo $?)
  if [ "$rc" = "$ex" ] && grep -q -- "$pat" "$TMP/au.log"; then ok "preflight: $d"
  else err "preflight: $d (exit $rc; esperado $ex com \"$pat\"): $(tr '\n' ' ' < "$TMP/au.log" | cut -c1-300)"; fi
}
aucheck "sem --autonomo, CLAUDE.md antigo não barra" 0 "PREFLIGHT OK"
aucheck "--autonomo com CLAUDE.md sem a exceção fica pendente" 1 "Pendente: --autonomo:.*CLAUDE.md" --autonomo
# revisão final: CLAUDE.md fundido pela metade (só a seção de orquestradores, que vem inteira do kit)
(cd "$AU" && echo 'Com `--autonomo` (opcional), os gates viram registro.' >> CLAUDE.md && git commit -qam orq) >/dev/null 2>&1
aucheck "--autonomo com a exceção só nos orquestradores fica pendente" 1 "Pendente: --autonomo:.*CLAUDE.md" --autonomo
(cd "$AU" && { echo '- **Nunca invente regra de negócio.** Única exceção: com `--autonomo`, suposição marcada.'
  echo '- Aprovar arquitetura ou mudar decisão registrada em ADR (com `--autonomo`, aprovação no PR)'
  echo '- Mudanças de segurança (autenticação) (com `--autonomo`, revisão no PR)'; } >> CLAUDE.md \
  && git commit -qam excecao) >/dev/null 2>&1
aucheck "--autonomo com a exceção e árvore limpa passa" 0 "PREFLIGHT OK" --autonomo
echo mudou >> "$AU/README.md"
aucheck "--autonomo com alteração não comitada fica pendente" 1 "Pendente: --autonomo:.*não comitadas" --autonomo
aucheck "sem --autonomo, alteração não comitada não barra o preflight" 0 "PREFLIGHT OK"
git -C "$AU" checkout -q -- README.md 2>/dev/null
(cd "$AU" && mkdir -p .agentic && echo '{"papel":"specs"}' > .agentic/multirepo.json && git add -A && git commit -qm mr) >/dev/null 2>&1
aucheck "--autonomo no multi-repo fica pendente" 1 "Pendente: --autonomo:.*multi-repo" --autonomo
git -C "$AU" rm -q .agentic/multirepo.json && git -C "$AU" commit -qm sem-mr
# skills: a regra autônoma de cada parada começa com o marcador único
AUM='**Com --autonomo:**'
autosec() { # autosec SKILL: a seção do modo autônomo da skill
  sed -n '/^## Modo autônomo (só com --autonomo)/,/^## /p' "$SK/$1/SKILL.md"
}
for s in feature bug; do
  F="$SK/$s/SKILL.md"
  grep -E '^argument-hint:' "$F" | grep -q -- "--autonomo" && ok "$s: argument-hint cita --autonomo" || err "$s: argument-hint não cita --autonomo"
  grep -qF 'preflight.sh . --autonomo' "$F" && ok "$s: Passo 0 roda o preflight com --autonomo" \
    || err "$s: Passo 0 não roda preflight.sh . --autonomo no modo autônomo"
  [ -n "$(autosec "$s")" ] && ok "$s: tem a seção \"Modo autônomo (só com --autonomo)\"" \
    || err "$s: sem a seção \"## Modo autônomo (só com --autonomo)\""
  for t in INTERROMPIDO "3 tentativas" "[autônomo]" "SUPOSIÇÃO S" "opção conservadora" "Revisão de segurança pendente" "criou nesta execução"; do
    autosec "$s" | grep -qF -- "$t" && ok "$s: modo autônomo cita \"$t\"" || err "$s: a seção do modo autônomo não cita \"$t\""
  done
  grep -qF "gh pr create --draft" "$F" && grep -F "PYTHONUTF8=1 az repos pr create" "$F" | grep -qF -- "--draft true" \
    && ok "$s: no modo autônomo o PR abre como rascunho (gh e az)" || err "$s: sem PR rascunho (gh pr create --draft; az ... --draft true)"
done
N_G=$(grep -c "GATE" "$SK/feature/SKILL.md"); N_GA=$(grep "GATE" "$SK/feature/SKILL.md" | grep -cF -- "$AUM")
[ "$N_G" -gt 0 ] && [ "$N_G" = "$N_GA" ] && ok "feature: todo GATE tem a regra autônoma ($N_GA de $N_G)" \
  || err "feature: GATE sem a regra \"$AUM\" ($N_GA de $N_G)"
for t in autonomo.md "Revisão de segurança pendente"; do
  autosec feature | grep -qF -- "$t" && ok "feature: modo autônomo cita \"$t\"" || err "feature: a seção do modo autônomo não cita \"$t\""
done
# bug: checagem de trilha, worktree, não reproduzir, OK do push/PR e reclassificação têm a regra autônoma
N_BA=$(grep -cF -- "$AUM" "$SK/bug/SKILL.md")
[ "$N_BA" -ge 5 ] && ok "bug: as paradas têm a regra autônoma ($N_BA)" || err "bug: só $N_BA parada(s) com \"$AUM\" (esperado 5 ou mais)"
# a regra autônoma na mesma linha de cada parada (um intervalo pegaria o marcador de outra parada)
for t in "Se não conseguir reproduzir" "recomende reclassificar via" "isso não é Trilha 1"; do
  grep -F -- "$t" "$SK/bug/SKILL.md" | grep -qF -- "$AUM" && ok "bug: \"$t\" tem a regra autônoma na mesma linha" \
    || err "bug: \"$t\" sem a regra autônoma na mesma linha"
done
for s in feature bug; do
  grep -F -- "REMOTO: outro" "$SK/$s/SKILL.md" | grep -qF -- "$AUM" && ok "$s: REMOTO: outro tem a regra autônoma" \
    || err "$s: REMOTO: outro sem a regra autônoma (a sessão sozinha ficaria esperando o OK do push)"
done
autosec bug | grep -qF "Execução autônoma" && ok "bug: relatório na seção \"Execução autônoma\" do PR" \
  || err "bug: a seção do modo autônomo não cita a seção \"Execução autônoma\" do PR"
# CLAUDE.md do payload: as quatro ressalvas, só com --autonomo; as regras de hoje continuam
PC="$PAY/CLAUDE.md"
grep "Nunca invente regra de negócio" "$PC" | grep -q -- "--autonomo" \
  && ok "CLAUDE.md do payload: regra de negócio com a ressalva do --autonomo" || err "CLAUDE.md do payload: \"Nunca invente regra de negócio\" sem a ressalva do --autonomo"
NF_SEC=$(sed -n '/^## O que você NÃO faz sozinho/,/^## /p' "$PC")
for t in "Aprovar arquitetura" "Mudanças de segurança"; do
  echo "$NF_SEC" | grep -F "$t" | grep -q -- "--autonomo" && ok "CLAUDE.md do payload: \"$t\" com a ressalva (revisão no PR, antes do merge)" \
    || err "CLAUDE.md do payload: \"$t\" sem a ressalva do --autonomo"
done
echo "$NF_SEC" | grep -q "Commit/push na \`main\`, merge de PR" && ok "CLAUDE.md do payload: merge e main continuam humanos" \
  || err "CLAUDE.md do payload: a linha de commit/push na main e merge mudou"
sed -n '/^## Comandos orquestradores/,/^## /p' "$PC" | grep -q -- "--autonomo" \
  && ok "CLAUDE.md do payload: comandos orquestradores com a ressalva dos gates" || err "CLAUDE.md do payload: \"Comandos orquestradores\" sem a ressalva do --autonomo"
MS=$(sed -n '/^### 4.1 Modo autônomo (opcional)/,/^## /p' "$PAY/docs/agentic-manual.md")
[ -n "$MS" ] && ok "manual: tem a §4.1 Modo autônomo" || err "manual: sem \"### 4.1 Modo autônomo (opcional)\""
for t in SUPOSIÇÃO rascunho permissões "Continua humano"; do
  echo "$MS" | grep -qF -- "$t" && ok "manual §4.1 cita \"$t\"" || err "manual §4.1 não cita \"$t\""
done
US=$(sed -n '/^## Uso diário/,/^## /p' README.md)
echo "$US" | grep -q -- "--autonomo" && echo "$US" | grep -qi "permiss" \
  && ok "README: --autonomo e o modo de permissão em Uso diário" || err "README: \"Uso diário\" sem --autonomo ou sem o aviso de permissões"
grep -qF "aguarde aprovação explícita" "$SK/feature/SKILL.md" && ok "feature: o modo normal continua com os gates" \
  || err "feature: o texto dos gates do modo normal sumiu"

echo "-- Templates fundidos e specs antigas (K6/K7) --"
# K6: no piloto (Project), substituir templates/mini-spec.md apagou a linha "Nota de versão" do projeto
K6="$TMP/k6"; mkrepo "$K6" 2>/dev/null; mkdir -p "$K6/templates" "$K6/scripts"
{ cat "$PAY/templates/mini-spec.md"; echo "**Nota de versão:** X"; } > "$K6/templates/mini-spec.md"
echo "<!-- painel antigo -->" > "$K6/templates/acompanhamento-visual.html"
echo "# new-feature antigo" > "$K6/scripts/new-feature.sh"
bash "$ADOPT" "$K6" > "$TMP/k6.log" 2>&1 || err "adopt.sh falhou no projeto do K6: $(tail -1 "$TMP/k6.log")"
K6S=$(sed -n '/SUBSTITUIR/,/^$/p' "$TMP/k6.log"); K6M=$(sed -n '/copie daqui/,/até aqui/p' "$TMP/k6.log")
echo "$K6M" | grep -q "templates/mini-spec.md" && ! echo "$K6S" | grep -q "templates/mini-spec.md" \
  && ok "K6: template de documento (mini-spec) vai para o merge, não para SUBSTITUIR" \
  || err "K6: templates/mini-spec.md não foi para o merge (ou ainda está em SUBSTITUIR)"
for f in templates/acompanhamento-visual.html scripts/new-feature.sh; do
  echo "$K6S" | grep -q "$f" && ! echo "$K6M" | grep -q "$f" && ok "K6: $f continua em SUBSTITUIR" \
    || err "K6: $f saiu de SUBSTITUIR (ou entrou no merge)"
done
grep -q "Nota de versão" "$K6/templates/mini-spec.md" && [ -f "$K6/templates/mini-spec.md.kit" ] \
  && ok "K6: mini-spec do projeto preservada, versão do kit em .kit" || err "K6: mini-spec do projeto perdeu a linha ou ficou sem .kit"
sed -n '/\*\*SUBSTITUIR\*\*/,/\*\*FUNDIR\*\*/p' "$SK/config/SKILL.md" | grep -q "git diff --no-index" \
  && sed -n '/\*\*SUBSTITUIR\*\*/,/\*\*FUNDIR\*\*/p' "$SK/config/SKILL.md" | grep -qi "só existem na versão do projeto" \
  && ok "K6: config lista as linhas que só existem no projeto antes de substituir" \
  || err "K6: config não lista as linhas que só existem no projeto antes de substituir"
grep "\*\*FUNDIR\*\*" "$SK/config/SKILL.md" | grep -q "templates de documento" \
  && ok "K6: config põe os templates de documento no FUNDIR" || err "K6: config não cita os templates de documento no FUNDIR"
# K7: marcador da adoção
k7adopt() { # k7adopt NOME [DIRS...]: projeto com as pastas de spec, roda o adopt.sh
  n="$1"; shift; mkrepo "$TMP/k7/$n" 2>/dev/null; for s in "$@"; do mkdir -p "$TMP/k7/$n/specs/$s"; done
  bash "$ADOPT" "$TMP/k7/$n" > "$TMP/k7-$n.log" 2>&1
}
k7want() { # k7want NOME NNN
  grep -q "\"execution_plan_desde\": *\"$2\"" "$TMP/k7/$1/.agentic/adocao.json" 2>/dev/null \
    && ok "K7: marcador $2 ($1)" || err "K7: marcador do $1 não é $2: $(cat "$TMP/k7/$1/.agentic/adocao.json" 2>/dev/null)"
}
k7adopt a 008-a 052-b; k7want a 053
grep -q "execution-plan.md exigido a partir da spec 053" "$TMP/k7-a.log" && ok "K7: adopt.sh avisa o marcador" || err "K7: adopt.sh não imprime o marcador"
k7adopt b 009-a; k7want b 010
k7adopt c legado/070-x; k7want c 001
mkrepo "$TMP/k7/d" 2>/dev/null; mkdir -p "$TMP/k7/d/.agentic" "$TMP/k7/d/specs/060-z"
printf '{ "execution_plan_desde": "040" }\n' > "$TMP/k7/d/.agentic/adocao.json"
bash "$ADOPT" "$TMP/k7/d" > "$TMP/k7-d.log" 2>&1; k7want d 040
[ -f "$TMP/k7/d/.agentic/adocao.json.kit" ] && err "K7: marcador existente gerou .kit" || ok "K7: marcador existente fica como está, sem .kit"
mkspec() { mkdir -p "$1" && printf '# s\n\n- FR-001: x\n' > "$1/spec.md" && echo plan > "$1/plan.md" && echo "- T001 x" > "$1/tasks.md"; }
K7V="$TMP/k7v"; cp -R "$GF" "$K7V"; mkspec "$K7V/specs/008-a"; mkspec "$K7V/specs/010-b"
mkdir -p "$K7V/.agentic"; printf '{ "execution_plan_desde": "010" }\n' > "$K7V/.agentic/adocao.json"
vstruct "$K7V"
grep "AVISO" "$TMP/vs.log" | grep -q "008-a: tasks.md sem execution-plan" && err "K7: validate-structure cobra execution-plan da 008, anterior ao marcador 010" \
  || ok "K7: spec anterior ao marcador sem cobrança de execution-plan"
grep "AVISO" "$TMP/vs.log" | grep -q "010-b: tasks.md sem execution-plan" && ok "K7: spec a partir do marcador continua cobrada" \
  || err "K7: validate-structure não cobra execution-plan da 010 (marcador 010)"
grep -qE "value too great|error token" "$TMP/vs.log" && err "K7: validate-structure fez conta em octal com 008 (falta 10#)" \
  || ok "K7: comparação com o marcador em decimal (008 sem erro)"
K7S="$TMP/k7s"; cp -R "$GF" "$K7S"; rm -f "$K7S/.agentic/adocao.json"
mkspec "$K7S/specs/003-a"; mkspec "$K7S/specs/004-b"; mkspec "$K7S/specs/005-c"
vstruct "$K7S"
N1=$(grep "AVISO" "$TMP/vs.log" | grep -c "tasks.md sem execution-plan")
grep "AVISO" "$TMP/vs.log" | grep -q "3 spec(s) com tasks.md sem execution-plan.md.*/agentic:config" && [ "$N1" = 1 ] \
  && ok "K7: sem marcador, um aviso só com a contagem" || err "K7: sem marcador, esperado 1 aviso agregado (\"3 spec(s)\"), veio $N1: $(grep AVISO "$TMP/vs.log" | head -3 | tr '\n' ' ')"
grep "AVISO" "$TMP/vs.log" | grep -q "003, 004, 005" && ok "K7: lista do aviso agregado separada por vírgula" \
  || err "K7: aviso agregado sem a lista 003, 004, 005"
# K12: no piloto (Equatorial), 41 pastas de antes da adoção (só mini-spec.md e pull-request.md) davam
# "sem spec.md" como ERRO — o validate-structure reprovava para sempre; o marcador só isentava o execution-plan
K12="$TMP/k12"; cp -R "$GF" "$K12"; mkdir -p "$K12/.agentic"; printf '{ "execution_plan_desde": "010" }\n' > "$K12/.agentic/adocao.json"
mkdir -p "$K12/specs/005-revisao-antiga" "$K12/specs/006-antiga-sem-fr" "$K12/specs/010-nova-sem-spec" "$K12/specs/011-nova-sem-fr"
echo "mini" > "$K12/specs/005-revisao-antiga/mini-spec.md"; echo "pr" > "$K12/specs/005-revisao-antiga/pull-request.md"
echo "# antiga" > "$K12/specs/006-antiga-sem-fr/spec.md"; echo "# nova" > "$K12/specs/011-nova-sem-fr/spec.md"
echo "x" > "$K12/specs/010-nova-sem-spec/notas.md"
vstruct "$K12"
grep "ERRO" "$TMP/vs.log" | grep -qE "005-revisao-antiga|006-antiga-sem-fr" \
  && err "K12: specs anteriores ao marcador 010 cobradas por spec.md/FR: $(grep ERRO "$TMP/vs.log" | grep -E '005|006' | tr '\n' ' ')" \
  || ok "K12: specs anteriores ao marcador sem cobrança de spec.md nem de FR"
grep -q "2 spec(s) anteriores à adoção" "$TMP/vs.log" && ok "K12: as specs antigas aparecem numa linha só, com a contagem" \
  || err "K12: falta a linha agregada \"2 spec(s) anteriores à adoção\""
grep "ERRO" "$TMP/vs.log" | grep -q "010-nova-sem-spec: sem spec.md" && ok "K12: spec a partir do marcador sem spec.md continua ERRO" \
  || err "K12: 010 (= marcador) sem spec.md deixou de ser cobrada"
grep "ERRO" "$TMP/vs.log" | grep -q "011-nova-sem-fr: spec.md sem requisitos" && ok "K12: spec a partir do marcador sem FR continua ERRO" \
  || err "K12: 011 sem FR deixou de ser cobrada"
rm -f "$K12/.agentic/adocao.json"; vstruct "$K12"
grep "ERRO" "$TMP/vs.log" | grep -q "005-revisao-antiga: sem spec.md" && ok "K12: sem marcador, toda spec continua cobrada" \
  || err "K12: sem marcador, a 005 sem spec.md deixou de ser cobrada"
echo "-- Segredos fora do node_modules (K13 do piloto) --"
# no piloto (Equatorial), a checagem de segredos varria o node_modules (só excluía .git) e acusava
# src/Web/ClientApp/node_modules/smart-buffer/docs/README_v3.md; dependência ignorada pelo git não é do projeto
K13="$TMP/k13"; cp -R "$GF" "$K13"; rm -rf "$K13/.git"
(cd "$K13" && git init -q -b main && printf 'node_modules/\nbin/\nobj/\n' >> .gitignore && git add -A && git commit -qm base)
mkdir -p "$K13/src/ClientApp/node_modules/pkg/docs" "$K13/src/Api/bin"
printf 'password: "senha-de-exemplo-da-lib"\n' > "$K13/src/ClientApp/node_modules/pkg/docs/README.md"
printf 'api_key: "chave-gerada-no-build"\n' > "$K13/src/Api/bin/appsettings.yml"
vstruct "$K13"
grep "AVISO" "$TMP/vs.log" | grep -qE "node_modules|/bin/" \
  && err "K13: a checagem de segredos acusou arquivo ignorado pelo git: $(grep AVISO "$TMP/vs.log" | grep -E 'node_modules|/bin/')" \
  || ok "K13: dependências e saídas ignoradas pelo git ficam fora da checagem de segredos"
printf 'banco:\n  password: "segredo-de-verdade"\n' > "$K13/config.yml"
vstruct "$K13"
grep "AVISO" "$TMP/vs.log" | grep -q "config.yml" && ok "K13: arquivo novo do projeto (ainda sem commit) continua checado" \
  || err "K13: config.yml com senha, fora do .gitignore, não foi acusado"
(cd "$K13" && git add config.yml && git commit -qm cfg); vstruct "$K13"
grep "AVISO" "$TMP/vs.log" | grep -q "config.yml" && ok "K13: arquivo versionado continua checado" \
  || err "K13: config.yml versionado com senha não foi acusado"
# revisão do PR #18
# I1: multi-repo — specs antigas movidas para legado; as que chegam do repositório de specs começam do 001
mklegado "$TMP/k7mr"; mkdir -p "$TMP/k7mr/.agentic"; printf '{ "execution_plan_desde": "003" }\n' > "$TMP/k7mr/.agentic/adocao.json"
(cd "$TMP/k7mr" && bash "$KIT_ROOT/$SYNC" --legado --mover) > "$TMP/k7mr.log" 2>&1
grep -q '"execution_plan_desde": *"001"' "$TMP/k7mr/.agentic/adocao.json" && grep -q "adocao.json" "$TMP/k7mr.log" \
  && ok "K7: --legado --mover volta o marcador para 001 (as specs do repositório de specs são cobradas)" \
  || err "K7: depois de --legado --mover o marcador continua $(cat "$TMP/k7mr/.agentic/adocao.json" 2>/dev/null)"
# I2: spec em andamento na hora do marcador — o config mostra o marcador e pergunta
grep -q "adocao.json" "$SK/config/SKILL.md" && sed -n '/## Passo 2/,/## Passo 3/p' "$SK/config/SKILL.md" | grep -q "em andamento" \
  && ok "K7: config mostra o marcador e pergunta por spec em andamento" || err "K7: config não pergunta por spec em andamento ao gravar o marcador"
# M3: a saída do adopt.sh dá o mesmo destino que o config para linhas do projeto
grep -q "constitution ou no CLAUDE.md" "$ADOPT" && ! grep -q "Alterações locais que precisem ficar viram PR para o kit" "$ADOPT" \
  && ok "K6: adopt.sh orienta onde guardar regra do projeto" || err "K6: adopt.sh ainda manda toda alteração local virar PR para o kit"
# M5: marcador inválido avisa; 4 dígitos vale
K7I="$TMP/k7i"; cp -R "$GF" "$K7I"; mkdir -p "$K7I/.agentic"; printf '{ "execution_plan_desde": "abc" }\n' > "$K7I/.agentic/adocao.json"
vstruct "$K7I"; grep "AVISO" "$TMP/vs.log" | grep -qi "marcador inválido" && ok "K7: marcador inválido gera aviso" || err "K7: marcador inválido passa em silêncio"
K7Q="$TMP/k7q"; cp -R "$GF" "$K7Q"; mkdir -p "$K7Q/.agentic"; mkspec "$K7Q/specs/999-a"
printf '{ "execution_plan_desde": "1000" }\n' > "$K7Q/.agentic/adocao.json"
vstruct "$K7Q"; grep "AVISO" "$TMP/vs.log" | grep -qE "999-a: tasks.md sem execution|spec\(s\) com tasks.md" \
  && err "K7: marcador 1000 não foi aceito (cobrou a 999)" || ok "K7: marcador com 4 dígitos vale"
grep -q ".agentic/adocao.json" "$PAY/docs/agentic-manual.md" && grep -q ".agentic/adocao.json" README.md \
  && ok "K7: manual e README citam .agentic/adocao.json" || err "K7: manual ou README sem .agentic/adocao.json"
grep -qi "O que é do kit e o que é do projeto" "$PAY/docs/agentic-manual.md" \
  && ok "K6: manual explica o que é do kit e o que é do projeto" || err "K6: manual sem \"O que é do kit e o que é do projeto\""

echo
echo "== Resultado: $ERRORS erro(s), $WARNINGS aviso(s) =="
if [ "$ERRORS" -gt 0 ]; then
  echo "KIT REPROVADO — corrija os erros acima."
  exit 1
fi
echo "KIT OK"
