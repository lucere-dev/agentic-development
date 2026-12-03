#!/usr/bin/env bash
# sync-spec.sh — modo multi-repo (design: docs/process/2026-12-01-multi-repo-design.md, do kit).
# Roda na raiz de um repositório de CÓDIGO com .agentic/multirepo.json (papel "codigo"):
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh <NNN>               puxa a spec aprovada (cópia travada)
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh <NNN> --verificar   confere se a origem mudou
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/sync-spec.sh --testar            confere o acesso ao repositório de specs
# Saídas: SPEC COPIADA / SPEC EM DIA / EM DIA / DESATUALIZADA / ACESSO OK (exit 0); ERRO: (exit 3).
# Nunca toca plan.md, tasks.md, execution-plan.md nem nada fora de specs/NNN-nome/ e .specify/feature.json.
# A cópia é gravada só com LF e o hash ignora CR: o mesmo arquivo dá o mesmo hash no Windows
# (autocrlf) e no CI Linux. Compatível com bash 3.2; sem pipefail.

set -u
export GIT_TERMINAL_PROMPT=0
A1="${1:-}"; A2="${2:-}"

fail() { echo "ERRO: $*"; exit 3; }

git rev-parse --git-dir >/dev/null 2>&1 || fail "não é um repositório git — rode na raiz do repositório de código"
ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT" || fail "raiz do repositório inacessível"

CFG=".agentic/multirepo.json"
[ -f "$CFG" ] || fail "modo multi-repo não configurado ($CFG ausente) — rode /agentic:config"
# valor de string de uma chave do JSON (aceita vírgulas e chaves dentro do valor)
jval() { tr -d '\r\n' < "$CFG" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p"; }
PAPEL="$(jval papel)"
URL="$(jval specs_repo)"
REF="$(jval specs_ref)"; [ -n "$REF" ] || REF="main"
[ "$PAPEL" = "codigo" ] || fail "este repositório não é de código no modo multi-repo (papel: ${PAPEL:-vazio}) — o sync-spec.sh roda nos repositórios de código"
[ -n "$URL" ] || fail "specs_repo vazio em $CFG — rode /agentic:config"
SAFE_URL="$(echo "$URL" | sed 's#://[^/]*@#://***@#')"

# espelho do repositório de specs, compartilhado entre worktrees e nunca comitado;
# sem remote gravado (a URL, que pode ter credencial, só é passada na hora)
GC="$(cd "$(git rev-parse --git-common-dir)" && pwd)"
MIRROR="$GC/agentic/specs.git"
sync_mirror() {
  if [ ! -d "$MIRROR" ]; then
    mkdir -p "$GC/agentic"
    git init -q --bare "$MIRROR" >/dev/null 2>&1 || fail "não foi possível criar o espelho em $MIRROR"
  fi
  if ! git --git-dir="$MIRROR" fetch -q --prune "$URL" "+refs/heads/*:refs/heads/*" >/dev/null 2>&1; then
    [ -n "$(git --git-dir="$MIRROR" for-each-ref --count=1 refs/heads 2>/dev/null)" ] || rm -rf "$MIRROR"
    fail "não foi possível acessar o repositório de specs ($SAFE_URL) — peça acesso de leitura"
  fi
  git --git-dir="$MIRROR" rev-parse -q --verify "refs/heads/$REF" >/dev/null 2>&1 \
    || fail "o branch $REF não existe no repositório de specs ($SAFE_URL)"
}
g() { git -c core.quotepath=off --git-dir="$MIRROR" "$@"; }

sha() { if command -v sha256sum >/dev/null 2>&1; then tr -d '\r' < "$1" | sha256sum | cut -d' ' -f1
        else tr -d '\r' < "$1" | shasum -a 256 | cut -d' ' -f1; fi; }
# linhas "caminho<TAB>hash" do bloco "arquivos" de um .origem.json (caminhos com espaço e acento)
origem_lista() {
  sed -n '/"arquivos"/,/}/p' "$1" | tr -d '\r' \
    | sed -n 's/^[[:space:]]*"\(.*\)":[[:space:]]*"\([0-9a-f]\{64\}\)".*/\1	\2/p'
}

# specs antigas (escritas aqui antes do modo multi-repo): listar e, com OK humano, mover para specs/legado/
if [ "$A1" = "--legado" ]; then
  LEG=""
  for d in specs/[0-9][0-9][0-9]-*; do
    [ -d "$d" ] || continue
    case "$d" in specs/000-exemplo-*) continue ;; esac   # gabarito do kit
    [ -f "$d/.origem.json" ] && continue
    LEG="$LEG$d
"
  done
  if [ -z "$LEG" ]; then echo "NADA LEGADO"; exit 0; fi
  if [ "$A2" != "--mover" ]; then
    [ -z "$A2" ] || fail "opção desconhecida: $A2 (use --legado ou --legado --mover)"
    printf '%s' "$LEG" | while IFS= read -r d; do [ -n "$d" ] && echo "LEGADO: $d"; done
    exit 0
  fi
  # nada pela metade: qualquer alteração pendente ou destino existente recusa tudo
  PEND=""
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    [ -n "$(git --literal-pathspecs status --porcelain -- "$d" 2>/dev/null)" ] && PEND="$PEND $d (alterações não comitadas);"
    # pasta vazia ou só com arquivos ignorados: o git mv não move — recusa antes de mover qualquer uma
    [ -z "$(git --literal-pathspecs ls-files -- "$d" 2>/dev/null)" ] && PEND="$PEND $d (nenhum arquivo rastreado pelo git: apague a pasta ou comite o conteúdo);"
    [ -e "specs/legado/${d#specs/}" ] && PEND="$PEND $d (specs/legado/${d#specs/} já existe);"
  done <<EOF
$LEG
EOF
  [ -z "$PEND" ] || fail "nada foi movido:$PEND comite ou termine a feature em andamento antes de ligar o modo multi-repo"
  mkdir -p specs/legado
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    git --literal-pathspecs mv "$d" "specs/legado/${d#specs/}" >/dev/null 2>&1 || fail "git mv falhou em $d (o que já foi movido aparece no git status)"
    echo "MOVIDO: $d → specs/legado/${d#specs/}"
    # o Spec Kit pode estar apontando para a spec movida
    FJ=.specify/feature.json
    if [ -f "$FJ" ] && echo "$d" | grep -Eq '^specs/[0-9]{3}-[A-Za-z0-9._-]+$' && grep -q "\"$d\"" "$FJ"; then
      sed "s#\"$d\"#\"specs/legado/${d#specs/}\"#" "$FJ" > "$FJ.tmp" && mv "$FJ.tmp" "$FJ"
      echo "  .specify/feature.json agora aponta para specs/legado/${d#specs/}"
    fi
  done <<EOF
$LEG
EOF
  # marcador da adoção (K7): as specs antigas foram para o legado, e as que chegam
  # do repositório de specs começam do 001 e seguem o processo inteiro
  if [ -f .agentic/adocao.json ]; then
    printf '{ "execution_plan_desde": "001" }\n' > .agentic/adocao.json
    echo "  .agentic/adocao.json: execution-plan.md exigido a partir da spec 001 (as antigas estão em specs/legado/)"
  fi
  echo "→ comite a mudança na branch de adoção; links antigos para essas pastas deixam de apontar"
  exit 0
fi

if [ "$A1" = "--testar" ]; then
  sync_mirror
  echo "ACESSO OK: $SAFE_URL @ $REF"
  exit 0
fi

NNN="$A1"
echo "$NNN" | grep -Eq '^[0-9]{3}$' || fail "uso: sync-spec.sh <NNN> [--verificar] | sync-spec.sh --testar (NNN com 3 dígitos)"
[ -z "$A2" ] || [ "$A2" = "--verificar" ] || fail "opção desconhecida: $A2"
sync_mirror

# pasta única specs/NNN-* no ref aprovado
DIRS="$(g ls-tree --name-only "refs/heads/$REF" specs/ 2>/dev/null | grep -E "^specs/${NNN}-[^/]+$")" || DIRS=""
[ -n "$DIRS" ] || fail "a feature $NNN não está aprovada no repositório de specs (ainda não foi mergeada em $REF)"
[ "$(echo "$DIRS" | grep -c .)" = "1" ] || fail "mais de uma pasta $NNN no repositório de specs: $(echo "$DIRS" | tr '\n' ' ')"
PASTA="$DIRS"                                   # specs/NNN-nome
NOME="${PASTA#specs/}"
g cat-file -e "refs/heads/$REF:$PASTA/spec.md" 2>/dev/null || fail "$PASTA/spec.md não existe no repositório de specs"
# versão = último commit que mexeu nos arquivos copiados (notas e clarifications não contam)
VERSAO="$(g log -1 --format=%H "refs/heads/$REF" -- "$PASTA/spec.md" "$PASTA/scenarios.feature" "$PASTA/contracts")"
V7="$(echo "$VERSAO" | cut -c1-7)"

# pasta local: outro nome com .origem.json = a origem renomeou; sem .origem.json = spec escrita aqui
for d in specs/"$NNN"-*; do
  [ -d "$d" ] || continue
  if [ "$d" != "$PASTA" ]; then
    if [ -f "$d/.origem.json" ]; then
      if [ "$A2" = "--verificar" ]; then
        echo "DESATUALIZADA: a origem renomeou a pasta de $d para $PASTA ($V7)"; exit 0
      fi
      fail "a origem renomeou a pasta de $d para $PASTA — renomeie aqui (git mv $d $PASTA, mantém plan e tasks) e puxe de novo"
    fi
    fail "já existe $d sem .origem.json (spec escrita aqui?) e a origem é $PASTA — no modo multi-repo a spec vem do repositório de specs"
  fi
  [ -f "$d/.origem.json" ] || fail "$d existe sem .origem.json (spec escrita aqui?) — no modo multi-repo a spec vem do repositório de specs"
done

ORIGEM="$PASTA/.origem.json"
ANTERIOR=""
[ -f "$ORIGEM" ] && ANTERIOR="$(tr -d '\r' < "$ORIGEM" | sed -n 's/.*"commit":[[:space:]]*"\([0-9a-f]*\)".*/\1/p')"

if [ "$A2" = "--verificar" ]; then
  [ -n "$ANTERIOR" ] || fail "a spec $NNN ainda não foi puxada neste repositório — rode sync-spec.sh $NNN"
  if [ "$ANTERIOR" = "$VERSAO" ]; then echo "EM DIA: $NOME @ $V7"; exit 0; fi
  MUDOU="$(g diff --name-only "$ANTERIOR" "$VERSAO" -- "$PASTA/spec.md" "$PASTA/scenarios.feature" "$PASTA/contracts" 2>/dev/null \
           | sed "s#^$PASTA/##" | tr '\n' ' ')"
  echo "DESATUALIZADA: a spec $NNN mudou na origem ($V7): ${MUDOU:-arquivos alterados}"
  exit 0
fi

# integridade: nada editado, nada avulso (spec.md, scenarios.feature e contracts/ só vêm da origem)
if [ -f "$ORIGEM" ]; then
  EDITADOS=""; LISTADOS="
"
  while IFS='	' read -r f h; do
    [ -n "$f" ] || continue
    LISTADOS="$LISTADOS$f
"
    if [ ! -f "$PASTA/$f" ] || [ "$(sha "$PASTA/$f")" != "$h" ]; then EDITADOS="$EDITADOS $f;"; fi
  done <<EOF
$(origem_lista "$ORIGEM")
EOF
  AVULSOS=""
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "$LISTADOS" in *"
$f
"*) ;; *) AVULSOS="$AVULSOS $f;" ;; esac
  done <<EOF
$(cd "$PASTA" && { [ -f spec.md ] && echo spec.md; [ -f scenarios.feature ] && echo scenarios.feature; [ -d contracts ] && find contracts -type f; } | sed 's|^\./||')
EOF
  [ -z "$EDITADOS" ] || fail "cópia editada à mão:$EDITADOS mude no repositório de specs; para descartar a edição local, restaure só esses arquivos (git checkout -- <arquivo>) e puxe de novo"
  [ -z "$AVULSOS" ] || fail "arquivo fora da cópia travada:$AVULSOS spec e contrato só vêm do repositório de specs (mudança de contrato vai por PR lá, com os CODEOWNERS)"
  if [ "$ANTERIOR" = "$VERSAO" ]; then echo "SPEC EM DIA: $NOME @ $V7"; exit 0; fi
fi

# copiar: spec.md, scenarios.feature e contracts/** (só LF), removendo antes só os arquivos da cópia anterior
LISTA="$(g ls-tree -r --name-only "refs/heads/$REF" "$PASTA" | sed "s#^$PASTA/##" | grep -E '^(spec\.md|scenarios\.feature|contracts/.+)$')"
AVISO="CÓPIA TRAVADA — origem: $SAFE_URL @ $V7 ($PASTA). Não edite aqui: mude no repositório de specs e rode /agentic:feature $NNN de novo."
mkdir -p "$PASTA"
if [ -f "$ORIGEM" ]; then
  while IFS='	' read -r f h; do [ -n "$f" ] && rm -f "$PASTA/$f"; done <<EOF
$(origem_lista "$ORIGEM")
EOF
fi
TMPF="$PASTA/.origem.json.tmp"
printf '{\n  "repo": "%s",\n  "ref": "%s",\n  "commit": "%s",\n  "pasta": "%s",\n  "arquivos": {\n' "$SAFE_URL" "$REF" "$VERSAO" "$PASTA" > "$TMPF"
first=1
while IFS= read -r f; do
  [ -n "$f" ] || continue
  dst="$PASTA/$f"; mkdir -p "$(dirname "$dst")"
  case "$f" in
    *.md)                   { echo "<!-- $AVISO -->"; g show "refs/heads/$REF:$PASTA/$f" | tr -d '\r'; } > "$dst" ;;
    *.feature|*.yaml|*.yml) { echo "# $AVISO"; g show "refs/heads/$REF:$PASTA/$f" | tr -d '\r'; } > "$dst" ;;
    *)                      g show "refs/heads/$REF:$PASTA/$f" > "$dst" ;;
  esac
  [ $first -eq 1 ] || printf ',\n' >> "$TMPF"
  printf '    "%s": "%s"' "$f" "$(sha "$dst")" >> "$TMPF"
  first=0
done <<EOF
$LISTA
EOF
printf '\n  }\n}\n' >> "$TMPF"
mv "$TMPF" "$ORIGEM"
# arquivos de texto da cópia sempre com LF, em qualquer máquina
printf 'spec.md text eol=lf\nscenarios.feature text eol=lf\ncontracts/** text eol=lf\n' > "$PASTA/.gitattributes"

if [ -d .specify ]; then
  FJ=.specify/feature.json
  # só nomes seguros (o Spec Kit e o new-feature.sh geram [a-z0-9-]); sem isso, não mexe no arquivo
  if ! echo "$PASTA" | grep -Eq '^specs/[0-9]{3}-[A-Za-z0-9._-]+$'; then
    echo "AVISO: nome de pasta incomum ($PASTA): .specify/feature.json não foi atualizado; aponte o Spec Kit para a pasta manualmente"
  elif [ -f "$FJ" ] && grep -q '"feature_directory"' "$FJ"; then
    # troca só o valor de feature_directory (string ou null); as outras chaves ficam
    sed -E "s#\"feature_directory\"[[:space:]]*:[[:space:]]*(null|\"[^\"]*\")#\"feature_directory\":\"$PASTA\"#" "$FJ" > "$FJ.tmp" && mv "$FJ.tmp" "$FJ"
  elif [ -f "$FJ" ] && [ -n "$(tr -d ' \t\r\n{}' < "$FJ")" ]; then
    # objeto com outras chaves: acrescenta a chave logo após a primeira {
    awk -v p="$PASTA" '!d && /\{/ { sub(/\{/, "{\"feature_directory\":\"" p "\","); d = 1 } { print }' "$FJ" > "$FJ.tmp" && mv "$FJ.tmp" "$FJ"
  else
    printf '{"feature_directory":"%s"}\n' "$PASTA" > "$FJ"
  fi
fi
echo "SPEC COPIADA: $NOME @ $V7 (de $SAFE_URL, $REF)"
exit 0
