#!/usr/bin/env bash
# remoto.sh — reconhece o remoto do projeto (origin) e confere a CLI do PR e o CI.
# Só lê: não faz login, não cria token, não altera nada. Roda na raiz do projeto,
# chamado por /agentic:config, /agentic:feature e /agentic:bug:
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh
# Saída: uma linha por resultado (REMOTO:, CLI OK:, TEMPLATE PR:, CI:, PENDENTE:,
# AVISO:). Termina em "REMOTO OK" (exit 0) ou "N pendência(s)" (exit 1). O exit 1
# não bloqueia nada: diz à skill que há o que mostrar. Remoto "outro" ou "nenhum"
# só informa (exit 0). Credenciais embutidas na URL nunca aparecem na saída.
# Design: docs/process/2026-12-02-remoto-e-pr-design.md (do kit).

set -u
[ $# -eq 0 ] || { echo "Uso: bash remoto.sh   (na raiz do projeto, sem argumentos)"; exit 2; }

N=0
pend() { echo "PENDENTE: $1"; N=$((N+1)); }
fim() {
  if [ "$N" -gt 0 ]; then echo "$N pendência(s)"; exit 1; fi
  echo "REMOTO OK"; exit 0
}

URL=""
git rev-parse --git-dir >/dev/null 2>&1 && URL="$(git remote get-url origin 2>/dev/null)" || URL=""
# tira usuario[:senha]@ de esquema://...; o [^/]* vai até o último @ antes do caminho
# (senha com @). SSH (git@host:...) não tem credencial: fica como está.
U="$(printf '%s' "$URL" | sed -E 's#^([A-Za-z][A-Za-z0-9+.-]*://)[^/]*@#\1#')"

case "$U" in
  "") TIPO=nenhum ;;
  *github.com[:/]*) TIPO=github ;;
  *dev.azure.com*|*visualstudio.com*) TIPO=azure ;;
  *) TIPO=outro ;;
esac

if [ "$TIPO" = nenhum ]; then
  echo "REMOTO: nenhum"
  echo "AVISO: sem remoto origin não há PR nem CI; o trabalho fica só nesta máquina"
  exit 0
fi

if [ "$TIPO" = outro ]; then
  H="$(printf '%s' "$U" | sed -E 's#^[A-Za-z][A-Za-z0-9+.-]*://##; s#^[^@/]*@##; s#[:/].*$##')"
  echo "REMOTO: outro ${H:-desconhecido}"
  echo "AVISO: o kit cobre GitHub e Azure DevOps; neste remoto, PR e CI são configurados à mão"
  exit 0
fi

if [ "$TIPO" = github ]; then
  P="$(printf '%s' "$U" | sed -E 's#^.*github\.com[:/]##; s#/+$##; s#\.git$##')"
  echo "REMOTO: github github.com/$P"
  if ! command -v gh >/dev/null 2>&1; then
    pend "gh não instalado → https://cli.github.com (depois: gh auth login)"
  elif ! gh auth status --hostname github.com >/dev/null 2>&1; then
    pend "gh sem login → gh auth login"
  else
    echo "CLI OK: gh"
  fi
  T=".github/PULL_REQUEST_TEMPLATE.md"
  [ -f "$T" ] && echo "TEMPLATE PR: $T" || echo "TEMPLATE PR: $T (ausente)"
  CI=""
  for f in .github/workflows/*.yml .github/workflows/*.yaml; do
    [ -f "$f" ] && grep -q "validate-structure.sh" "$f" && { CI="$f"; break; }
  done
  [ -n "$CI" ] && echo "CI: ok $CI" \
    || pend "CI sem o validate-structure → .github/workflows/validate-structure.yml (rode /agentic:config)"
  fim
fi

# Azure DevOps
ORG=""; PROJ=""; REPO=""
case "$U" in
  *:v3/*)   # SSH: git@ssh.dev.azure.com:v3/org/proj/repo (ou vs-ssh.visualstudio.com)
    R="${U#*:v3/}"; ORG="${R%%/*}"; R="${R#*/}"; PROJ="${R%%/*}"; REPO="${R#*/}" ;;
  *dev.azure.com/*)   # https://dev.azure.com/org/proj/_git/repo ou .../org/_git/repo
    R="${U#*dev.azure.com/}"; ORG="${R%%/*}"; R="${R#*/}" ;;
  *visualstudio.com/*)   # https://org.visualstudio.com/[DefaultCollection/]proj/_git/repo
    ORG="$(printf '%s' "$U" | sed -E 's#^[A-Za-z][A-Za-z0-9+.-]*://##; s#\.visualstudio\.com.*$##')"
    R="${U#*visualstudio.com/}"; R="${R#DefaultCollection/}" ;;
esac
case "$U" in
  *:v3/*) ;;
  *)
    case "$R" in
      _git/*)   REPO="${R#_git/}"; PROJ="${REPO%%/*}" ;;   # sem projeto: o projeto tem o nome do repositório
      */_git/*) PROJ="${R%%/_git/*}"; REPO="${R#*/_git/}" ;;
    esac ;;
esac
REPO="${REPO%%/*}"; REPO="${REPO%.git}"
if [ -z "$ORG" ] || [ -z "$PROJ" ] || [ -z "$REPO" ]; then
  echo "REMOTO: azure (URL não reconhecida)"
  pend "não reconheci organização/projeto/repositório na URL do origin → confira com git remote -v"
  fim
fi
echo "REMOTO: azure $ORG/$PROJ/$REPO"
if ! command -v az >/dev/null 2>&1; then
  pend "az não instalado → https://aka.ms/installazurecli (depois: az extension add --name azure-devops e az login)"
elif ! az extension show --name azure-devops >/dev/null 2>&1; then
  pend "az sem a extensão azure-devops → az extension add --name azure-devops"
elif ! az repos show --repository "$REPO" --project "$PROJ" --organization "https://dev.azure.com/$ORG" -o none >/dev/null 2>&1; then
  pend "az sem acesso a $ORG/$PROJ/$REPO → az login (ou az devops login com um PAT)"
else
  echo "CLI OK: az"
fi
T=".azuredevops/pull_request_template.md"
[ -f "$T" ] && echo "TEMPLATE PR: $T" || echo "TEMPLATE PR: $T (ausente)"
CI=""
for f in azure-pipelines*.yml azure-pipelines*.yaml .azure-pipelines/*.yml .azure-pipelines/*.yaml; do
  [ -f "$f" ] && grep -q "validate-structure.sh" "$f" && { CI="$f"; break; }
done
[ -n "$CI" ] && echo "CI: ok $CI" \
  || pend "CI sem o validate-structure → azure-pipelines.yml (rode /agentic:config) e build validation na política da main (humano)"
fim
