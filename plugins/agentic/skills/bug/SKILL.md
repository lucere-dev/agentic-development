---
description: Conduz um bug ou ajuste pequeno pela Trilha 1 (reproduzir com teste → causa raiz → corrigir → evidências → PR). Invocação manual.
argument-hint: "descrição do bug + passos de reprodução"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh:*)
---

# /bug — Trilha 1 (bug / feature pequena)

Conduza a demanda abaixo pela Trilha 1 do `docs/agentic-manual.md`, obedecendo `CLAUDE.md` e a constitution.

Mapeamento etapa → skill e hierarquia: manual §2.1. Regras internas das skills que conflitem com este comando cedem. A Trilha 1 não usa brainstorming nem writing-plans — a mini-spec basta.

Demanda: $ARGUMENTS

## Passo 0 — Projeto pronto? (sempre, antes de tudo)

Rode exatamente este comando, sem alterar nada:

bash ${CLAUDE_PLUGIN_ROOT}/scripts/preflight.sh .

Se ele sair com erro, **pare aqui**. Mostre as linhas `Pendente:` como vieram e diga: "O projeto ainda não está pronto para o processo — rode `/agentic:config`." Não ofereça contornar a checagem nem seguir "só desta vez" (ADR-005 do kit). Se sair `PREFLIGHT OK`, siga.

## Checagem de trilha (logo após o Passo 0)

Se a demanda tocar autenticação, autorização, pagamento, dados pessoais ou migração destrutiva, ou exigir decisão arquitetural, **pare**: isso não é Trilha 1. Diga por quê e oriente a rodar `/agentic:feature` (a triagem levará no mínimo à Trilha 3).

**Acompanhamento visual (opcional).** Passada a checagem de trilha, pergunte: "Quer acompanhar o processo visualmente num artifact do claude.ai?". Sim → copie `templates/acompanhamento-visual.html` para um caminho temporário da sessão (nunca dentro do repositório), preencha só o bloco JSON `estado` (trilha `t1`), publique com a ferramenta Artifact e entregue o link; republique o mesmo caminho a cada etapa, gate, contagem de testes ou pendência. Não → siga sem painel. Sem a ferramenta Artifact → diga isso em uma linha e siga. **Privacidade:** o painel leva só status, IDs (FR-xxx, Txxx), caminhos e números — nunca conteúdo da spec, regras de negócio, dados, segredos ou código.

## Fluxo obrigatório

1. **Reproduza antes de corrigir.** Invoque `superpowers:test-driven-development` e escreva um teste automatizado que falhe demonstrando o problema (RED). Se não conseguir reproduzir, pare e pergunte — nunca corrija "no escuro".
2. **Causa raiz.** Invoque `superpowers:systematic-debugging`. Investigue e apresente a causa raiz por escrito antes de qualquer mudança. Proibido chutar correção ou tratar sintoma.
3. **Corrija** com a mudança mínima (GREEN) e refatore se necessário, ainda sob `superpowers:test-driven-development`.
4. **Suíte completa** — invoque `superpowers:verification-before-completion`, rode todos os testes e colete a saída real (N/N). Repita a verificação antes do PR.
5. **Escopo é contrato:** nenhuma mudança fora do escopo do bug. Melhorias descobertas viram sugestão no resumo, não código.
6. **PR pequeno** com a mini-spec de `templates/mini-spec.md` no corpo (o quê, por quê, critérios de aceite, fora de escopo, causa raiz) e as evidências. Aprovação e merge são humanos (não use `superpowers:finishing-a-development-branch`); CI é a autoridade final.

## Sinal de reclassificação

Se durante a investigação a causa raiz revelar requisito errado/ausente, ou o trabalho passar de ~1 dia: pare, explique e recomende reclassificar via `/agentic:feature` (a spec precisa mudar — Trilha 2).
