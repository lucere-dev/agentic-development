# Roteiro do teste interativo do kit

> Para quem mantém o kit. Cobre o que os testes automáticos (`validate-kit.sh`) não alcançam: o Claude Code de verdade, com uma pessoa respondendo os gates. Faça numa máquina com o Claude Code e o Git configurados. Tempo estimado: 1h30 a 2h.
>
> Entregas cobertas:
> - `/agentic:config` (ADR-005);
> - template de stack .NET + Angular;
> - isolamento por demanda;
> - modo multi-repo;
> - comandos do Spec Kit v1.4.5.

## Preparação (uma vez)

1. Spec Kit homologado e `specify --version` = 1.4.5:
   ```
   uv tool install specify-cli --force --from git+https://github.com/github/spec-kit.git@v1.4.5
   ```
2. Plugin do kit pela `main`:
   ```
   claude plugin marketplace add lucere-dev/agentic-development
   claude plugin install agentic@agentic-development
   ```
   Confira em `/plugin` que o `agentic` está na versão mais recente do `plugin.json`. Para testar um branch antes do merge, use `claude plugin marketplace add lucere-dev/agentic-development#<branch>` e remova o marketplace ao terminar.
3. Crie três repositórios de treino vazios no GitHub, com um commit inicial (README) cada:
   - `treino-specs`;
   - `treino-back`, com uma solução .NET mínima (`dotnet new sln` + `dotnet new webapi -o src/Treino.Api`). O SDK novo cria `.slnx`, e a detecção aceita `.sln`, `.slnx` e `.csproj` em subpastas;
   - `treino-front`, com `ng new treino-front`.

   Clone os três.

Anote o resultado de cada passo na tabela do fim (✅ / ❌ + o que aconteceu).

## A. `/agentic:config` em repositório único (back)

| # | Faça | Confira |
|---|---|---|
| A1 | No `treino-back`, abra `claude` e rode `/agentic:config`. Responda **não** à pergunta de vários repositórios. | Propõe o branch `adota-agentic` e cria com `isolamento.sh`. Os scripts do plugin rodam sem pedir aprovação, ou pedem uma vez. |
| A2 | Siga os passos. | Ele confere os requisitos (git, uv, specify 1.4.5, Superpowers), copia os arquivos do processo e roda `specify init --here --force --non-interactive --integration claude` sem travar. |
| A3 | Na stack. | Detecta **.NET** (`.sln`/`.csproj`) e pede confirmação. Em projeto "novo", a constitution parte da seed mais o preset .NET (Clean Architecture, xUnit), e sobram só versões, ORM/banco e os itens por projeto. |
| A4 | No ADR-001. | Pergunta a data e os decisores e não inventa nomes. |
| A5 | No fechamento. | Roda `validate-structure.sh` e `preflight.sh` e mostra a tabela de pendências. Com tudo preenchido: `ESTRUTURA OK` e `PREFLIGHT OK`. |
| A6 | Rode `/agentic:config` de novo. | Não gera `.kit` ("já iguais ao kit") e mostra só o que falta. |

Comite, abra o PR da adoção no `treino-back` e faça o merge.

## B. Trilhas e isolamento (back)

| # | Faça | Confira |
|---|---|---|
| B1 | Na `main`, com um arquivo modificado sem commit, rode `/agentic:bug "botão salvar não responde"`. | **Para** com `Pendente: alterações não comitadas` e não mexe nos arquivos. |
| B2 | Descarte a modificação e rode de novo. | Cria `bug/<slug>` e pergunta "Quer um worktree para esta demanda?". Responda **não**. |
| B3 | `/agentic:feature "exportar pedidos em CSV"`, respondendo **sim** ao worktree. | O worktree é criado (confira o nome do branch: segue `feature/<slug>`?). Ele avisa sobre `dotnet restore` e arquivos locais e não copia segredos. |
| B4 | Na feature. | Usa `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`... (com **hífen**) e para nos gates (trilha, plan, PR). |
| B5 | Depois do merge do PR da feature, rode `/agentic:config`. | A limpeza lista o branch e o worktree mergeados e só apaga com confirmação. Se houver arquivo fora do git no worktree, pede uma confirmação específica. |

## C. Segundo dev

| # | Faça | Confira |
|---|---|---|
| C1 | Em **outra pasta** (ou outra máquina), clone o `treino-back` e abra `claude` nela. Aceite a pasta como confiável. | O que aparece sobre o marketplace e o plugin `agentic`? Instala, oferece instalar ou não diz nada? **Anote exatamente.** |
| C2 | Se o Superpowers não estiver instalado nessa máquina, o que acontece? | Isso decide se o payload deve ligar o `superpowers@claude-plugins-official` no `settings.json` (ADR-005 §4). |

## D. Modo multi-repo (specs + back + front)

| # | Faça | Confira |
|---|---|---|
| D1 | No `treino-specs`, rode `/agentic:config` e responda **sim** (vários repositórios), papel **specs**. | Grava `.agentic/multirepo.json` com `papel: specs`. Constitution de produto, sem preset de stack. Lembra do CODEOWNERS (`specs/*/contracts/ @...`). |
| D2 | Configure no GitHub o CODEOWNERS de `contracts/` e a proteção da `main` do `treino-specs`. | O `validate-structure.sh` deixa de avisar sobre `contracts/`. |
| D3 | No `treino-specs`, `/agentic:feature "exportar pedidos em CSV, com API"`. | Faz spec, cenários e contrato OpenAPI em `specs/001-*/contracts/`. **Para antes do plan** e termina no PR. Faça o merge. |
| D4 | No `treino-front`, rode `/agentic:config`: sim, papel **codigo**, frente `front`, URL do `treino-specs`. | Detecta **Angular** e roda `sync-spec.sh --testar` com `ACESSO OK`. Rode também no `treino-back` (frente `back`). |
| D5 | No `treino-front`, `/agentic:feature "exportar CSV"` **sem número**. | **Para** e diz que a feature começa no repositório de specs. |
| D6 | `/agentic:feature 001`. | Branch `feature/001`, `SPEC COPIADA`, cópia com cabeçalho de cópia travada e `.origem.json`. Pula `specify`/`clarify` e vai para o plan (gate do time front). |
| D7 | Edite à mão o `spec.md` copiado e rode `./scripts/validate-structure.sh`. | ERRO de cópia editada. Desfaça (`git checkout -- <arquivo>`). |
| D8 | No `treino-specs`, mude a spec 001 por PR e faça o merge. No front, chegue ao converge. | Antes do converge, roda `--verificar` e **para** com `DESATUALIZADA`, propondo puxar de novo e revalidar o plan. |
| D9 | No front, peça uma mudança no contrato da API. | **Para**, e a mudança vai por PR no `treino-specs`, que exige aprovação dos CODEOWNERS. |
| D10 | No `treino-front`, rode `/agentic:modulo "pagamentos"`. | **Para** e orienta rodar no repositório de specs. |
| D11 | No `treino-specs`, rode `/agentic:modulo "pagamentos"`. | Faz a decomposição (visão, domínio, capabilities e feature map) em `docs/product/pagamentos/`, parando nos gates. Não implementa nada. |
| D12 | No `treino-front`, confira a constitution criada no D4. | Ela veio do preset **Angular** (organização por feature na pasta do `angular.json`, Jest), conferido contra o código do `ng new`. |

## Resultado

| Passo | Resultado | Observação |
|---|---|---|
| A1 … D12 | | |

Com a tabela preenchida:
- **❌ em qualquer passo:** vira bug do kit (Trilha 1 no kit, com teste).
- **C1/C2:** a decisão sobre ligar o Superpowers no payload vai para o ADR-005.
- **Tudo ✅:** marque no roadmap "Requisitos e proteções aplicados e piloto com a feature-exemplo" e siga para habilitar os devs.
