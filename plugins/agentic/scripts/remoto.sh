#!/usr/bin/env bash
# remoto.sh — reconhece o remoto do projeto (origin) e confere a CLI do PR e o CI.
# Só lê: não faz login, não cria token, não altera nada. Roda na raiz do projeto,
# chamado por /agentic:config, /agentic:feature e /agentic:bug:
#   bash ${CLAUDE_PLUGIN_ROOT}/scripts/remoto.sh
# Saída: uma linha por resultado (REMOTO:, AZ ARGS:, CLI OK:, TEMPLATE PR:, CI:,
# PENDENTE:, AVISO:). Termina em "REMOTO OK" (exit 0) ou "N pendência(s)" (exit 1).
# O exit 1 não bloqueia nada: diz à skill que há o que mostrar. Remoto "outro" ou
# "nenhum" só informa (exit 0). Credenciais embutidas na URL nunca aparecem na saída.
# Design: docs/process/2026-12-02-remoto-e-pr-design.md (do kit).

set -u
[ $# -eq 0 ] || { echo "Uso: bash remoto.sh   (na raiz do projeto, sem argumentos)"; exit 2; }

N=0
pend() { echo "PENDENTE: $1"; N=$((N+1)); }
fim() {
  if [ "$N" -gt 0 ]; then echo "$N pendência(s)"; exit 1; fi
  echo "REMOTO OK"; exit 0
}

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "REMOTO: nenhum"
  echo "AVISO: esta pasta não é um repositório git; sem repositório não há PR nem CI"
  exit 0
fi
URL="$(git remote get-url origin 2>/dev/null)" || URL=""
# tira usuario[:senha]@ de esquema://...; o [^/]* vai até o último @ antes do caminho
# (senha com @). Depois tira a porta (:443, :22). SSH no formato git@host:caminho
# não tem credencial: fica como está.
U="$(printf '%s' "$URL" | sed -E 's#^([A-Za-z][A-Za-z0-9+.-]*://)[^/]*@#\1#; s#^([A-Za-z][A-Za-z0-9+.-]*://[^/:]*):[0-9]+/#\1/#')"
# host: sem esquema, sem usuário (git@) e sem caminho
H="$(printf '%s' "$U" | sed -E 's#^[A-Za-z][A-Za-z0-9+.-]*://##; s#^[^@/]*@##; s#[:/].*$##')"

if [ -z "$U" ]; then
  echo "REMOTO: nenhum"
  OUTROS="$(git remote 2>/dev/null | tr '\n' ' ')"
  if [ -n "$OUTROS" ]; then
    echo "AVISO: sem o remoto origin (há: $OUTROS); o kit usa o origin para PR e CI"
  else
    echo "AVISO: sem remoto origin não há PR nem CI; o trabalho fica só nesta máquina"
  fi
  exit 0
fi

case "$H" in
  github.com|ssh.github.com) TIPO=github ;;
  dev.azure.com|ssh.dev.azure.com|*.visualstudio.com) TIPO=azure ;;
  *) TIPO=outro ;;
esac

if [ "$TIPO" = outro ]; then
  echo "REMOTO: outro ${H:-desconhecido}"
  echo "AVISO: o kit cobre GitHub e Azure DevOps; neste remoto, PR e CI são configurados à mão"
  exit 0
fi

if [ "$TIPO" = github ]; then
  P="$(printf '%s' "$U" | sed -E 's#^[A-Za-z][A-Za-z0-9+.-]*://##; s#^[^@/]*@##; s#^[^:/]*[:/]##; s#/+$##; s#\.git$##')"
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
ORG=""; PROJ=""; REPO=""; R=""
case "$U" in
  *v3/*)   # SSH: git@ssh.dev.azure.com:v3/org/proj/repo, ssh://git@ssh.dev.azure.com/v3/... ou vs-ssh.visualstudio.com
    R="${U#*v3/}"; ORG="${R%%/*}"; R="${R#*/}"; PROJ="${R%%/*}"; REPO="${R#*/}"; R="" ;;
  *dev.azure.com/*)   # https://dev.azure.com/org/proj/_git/repo ou .../org/_git/repo
    R="${U#*dev.azure.com/}"; ORG="${R%%/*}"; R="${R#*/}" ;;
  *visualstudio.com/*)   # https://org.visualstudio.com/[DefaultCollection/]proj/_git/repo
    ORG="${H%%.visualstudio.com}"
    R="${U#*visualstudio.com/}"; R="${R#DefaultCollection/}" ;;
esac
case "$R" in
  _git/*)   REPO="${R#_git/}"; PROJ="${REPO%%/*}" ;;   # sem projeto: o projeto tem o nome do repositório
  */_git/*) PROJ="${R%%/_git/*}"; REPO="${R#*/_git/}" ;;
esac
REPO="${REPO%%/*}"; REPO="${REPO%%\?*}"; REPO="${REPO%.git}"
if [ -z "$ORG" ] || [ -z "$PROJ" ] || [ -z "$REPO" ] || [ "$ORG" = "vs-ssh" ]; then
  echo "REMOTO: azure (URL não reconhecida)"
  pend "não reconheci organização/projeto/repositório na URL do origin → confira com git remote -v"
  fim
fi
# nomes com espaço vêm codificados na URL (%20): a URL fica como está; o az recebe o nome
PROJ_AZ="$(printf '%s' "$PROJ" | sed 's/%20/ /g')"; REPO_AZ="$(printf '%s' "$REPO" | sed 's/%20/ /g')"
echo "REMOTO: azure $ORG/$PROJ/$REPO"
echo "AZ ARGS: --organization https://dev.azure.com/$ORG --project \"$PROJ_AZ\" --repository \"$REPO_AZ\""
if ! command -v az >/dev/null 2>&1; then
  pend "az não instalado → https://aka.ms/installazurecli (depois: az extension add --name azure-devops e az login)"
elif ! az extension show --name azure-devops >/dev/null 2>&1; then
  pend "az sem a extensão azure-devops → az extension add --name azure-devops"
elif ! az repos show --repository "$REPO_AZ" --project "$PROJ_AZ" --organization "https://dev.azure.com/$ORG" -o none >/dev/null 2>&1; then
  pend "az sem acesso a $ORG/$PROJ/$REPO → az login (ou az devops login com um PAT)"
else
  echo "CLI OK: az"
fi
T=".azuredevops/pull_request_template.md"
[ -f "$T" ] && echo "TEMPLATE PR: $T" || echo "TEMPLATE PR: $T (ausente)"
CI=""
for f in azure-pipelines*.yml azure-pipelines*.yaml .azure-pipelines/*.yml .azure-pipelines/*.yaml \
         pipelines/*.yml pipelines/*.yaml .pipelines/*.yml .pipelines/*.yaml; do
  [ -f "$f" ] && grep -q "validate-structure.sh" "$f" && { CI="$f"; break; }
done
[ -n "$CI" ] && echo "CI: ok $CI" \
  || pend "CI sem o validate-structure → azure-pipelines.yml (rode /agentic:config) e build validation na política da main (humano)"
fim
