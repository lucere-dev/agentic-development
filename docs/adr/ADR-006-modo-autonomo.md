# ADR-006: Modo autônomo opcional — o agente roda sozinho e o humano revisa no fim

Status: Accepted
Data: 2026-12-06
Decisores: Thiago Fernandes

> ADR do kit. Não é copiado para os projetos. Abre uma exceção, só no modo autônomo, à regra "nunca invente regra de negócio" do `CLAUDE.md` do payload.

## Contexto

Hoje `/agentic:feature` tem até 7 paradas para aprovação humana: trilha, spec, arquitetura/ADRs, segurança, plan, "pode implementar" e PR. `/agentic:bug` para para escolher o isolamento e para pedir OK de push e PR. No piloto (Financ, 2026-12-03 a 05), boa parte dessas paradas terminou num "pode seguir".

O humano quer poder **deixar o agente trabalhando sozinho e revisar tudo no fim**, como opção. O processo com gates continua sendo o padrão.

## Decisão

Decisões tomadas pelo humano em 2026-12-06, na conversa de design:

1. **Opcional e por demanda.** O modo é ligado com `--autonomo` em `/agentic:feature` e `/agentic:bug`. Sem a opção, nada muda. `/agentic:modulo` fica fora: o produto dele é a decomposição que o humano aprova.
2. **Uma demanda por vez.** Uma execução leva uma demanda até o PR e termina. Fila de demandas fica para a 5ª melhoria, junto com o K9 (número de spec repetido em paralelo).
3. **Decisão humana vira suposição marcada.** Onde hoje o agente pararia para perguntar (dúvida de regra de negócio, escolha de arquitetura), ele escolhe a opção mais conservadora, registra como suposição e segue. Isso é uma exceção registrada à regra "nunca invente regra de negócio", válida só no modo autônomo.
4. **O gate de segurança vai para o fim.** Demanda que toca autenticação, autorização, criptografia, segredos, dados pessoais ou dinheiro roda inteira, e o PR sai marcado "revisão de segurança pendente — não fazer merge sem ela".
5. **Construção pela opção A:** as skills que já existem ganham a regra autônoma de cada gate. Não há comando novo nem script de execução sem tela.

### O alcance da exceção no `CLAUDE.md` do payload

As decisões 3 e 4 mexem em três regras do `CLAUDE.md` do payload, e não só na de regra de negócio. Com `--autonomo`, e só com ele:
- **"Nunca invente regra de negócio"** → a dúvida vira suposição marcada (formato abaixo).
- **"Aprovar arquitetura" / "decisão estrutural nova exige ADR proposto e aprovação humana"** → o ADR é escrito como `Proposto` e a aprovação humana acontece na revisão do PR, antes do merge.
- **"Mudanças de segurança"** → o agente pode implementar, mas a revisão de segurança humana passa a ser feita no PR, antes do merge (decisão 4).
- **"Comandos orquestradores"** (gates obrigatórios, silêncio não é aprovação) → ganha a ressalva de que, com `--autonomo`, os gates viram registro conforme a tabela abaixo.

Fora dessas quatro, o `CLAUDE.md` vale inteiro no modo autônomo.

### Onde o modo autônomo não roda (1ª versão)

Decisões de quem constrói, marcadas para revisão:
- **Multi-repo** (`.agentic/multirepo.json` presente): `--autonomo` é recusado no início, com o aviso de rodar sem a opção. As paradas próprias do multi-repo (NNN, `sync-spec.sh`, cópia travada, contrato) ficam para outra versão. O piloto não usa multi-repo.
- **Árvore com mudanças não commitadas:** `--autonomo` é recusado no início, com o pedido de commitar ou guardar as mudanças. Assim o agente trabalha na pasta principal, com as dependências e os arquivos locais (`.env`, certificados) que a pessoa já tem. Ele não cria worktree, que nasceria sem eles.

### O que não muda no modo autônomo

- Merge, commit/push na `main`, ações destrutivas ou em produção (DELETE/DROP, deploy, migração em ambiente real, rotação de segredo), apagar branch ou worktree: continuam sempre humanos.
- O agente nunca faz login, cria token ou credencial, nem muda configuração de permissões.
- Conflito com a constitution continua sendo problema crítico (encerra a execução, abaixo).
- O `preflight.sh` continua obrigatório; `Pendente:` encerra a execução.
- A triagem nunca rebaixa a trilha.

### Cada gate no modo autônomo

| Gate de hoje | No modo autônomo |
|---|---|
| Isolamento (`isolamento.sh`, pergunta de branch/worktree) | Cria um branch novo a partir do principal atualizado, na pasta principal (a árvore está limpa, veja acima). Nunca segue num branch `(já mergeado)` ou `(remoto removido)`. |
| Trilha | O agente decide e registra o motivo. Trilha 4 → encerra a execução (módulo fica fora). |
| Spec / clarify | O agente responde às próprias perguntas do `/speckit-clarify` com a opção conservadora e grava cada uma como suposição (formato abaixo) na seção Clarifications do `spec.md`. |
| Arquitetura / ADRs | Escreve o ADR com `Status: Proposto`, segue com a opção recomendada e lista o ADR como suposição. |
| Segurança | Segue. Registra o que a demanda toca e marca o PR (abaixo). |
| Plan / tasks / analyze | Segue sem aprovação; os problemas do `analyze` que pediriam decisão humana viram suposições. |
| "Pode implementar" | Segue. |
| Bug (`/agentic:bug`): checagem de trilha, "não conseguiu reproduzir", sinal de reclassificação | Encerra a execução com relatório (abaixo), recomendando o próximo comando. Não escala sozinho para `/agentic:feature`: reproduzir não é decisão que caiba numa suposição, e trocar de fluxo no meio fica para outra versão. |
| Push e PR | Ligar `--autonomo` já é a autorização para fazer o push **do branch da demanda** e abrir o PR **como rascunho** (`gh pr create --draft`; `az repos pr create --draft true`). Sem CLI logada (`PENDENTE:` no `remoto.sh`), faz só o push e deixa o link de criação no relatório. Sem remoto, o branch fica local. |

**Opção conservadora** é, nesta ordem: a que mantém o comportamento atual; a que faz menos (escopo menor); a mais fácil de desfazer. Ela nunca amplia acesso, apaga dado nem muda contrato público.

### Formato da suposição

```
SUPOSIÇÃO S<n> — revisar
- Pergunta: <o que precisava de decisão humana>
- Escolhido: <opção> (por que é a conservadora)
- Alternativa descartada: <opção>
- Se estiver errada: <o que refazer: arquivos, tasks, testes>
```

### Relatório da execução

- **Trilhas 2 e 3:** `specs/NNN-nome/autonomo.md`, versionado com a feature. **Trilha 1:** seção "Execução autônoma" na descrição do PR (o arquivo do PR já fica em `<git-dir>/agentic/`).
- Conteúdo: trilha e motivo; cada gate com o que foi feito; todas as suposições; o que toca de segurança; evidências finais (N/N testes, status do converge); e, se for o caso, `INTERROMPIDO: <motivo>`.

### O PR

- Título começa com `[autônomo]`, e o PR é aberto como rascunho.
- Seção **"Suposições a revisar"** com a lista S1…Sn (no Azure, se passar dos 4000 caracteres, só os títulos e o caminho do `autonomo.md`).
- Se tocar segurança: **"⚠ Revisão de segurança pendente — não fazer merge sem ela"** no topo da descrição.

### Quando a execução termina antes do PR

Não há a quem perguntar, então "parar" vira **encerrar com relatório**:
- `Pendente:` no preflight ou conflito com a constitution;
- o próximo passo exige uma ação que continua humana (lista acima);
- um teste não roda por falta de ambiente local (segredo, certificado, serviço fora do ar): o agente nunca cria nem copia segredo;
- a suíte não fica verde depois de 3 tentativas de correção da mesma falha, ou o `converge` não chega a CONVERGED em 3 rodadas.

Ao encerrar: commita o que houver no branch da demanda, grava `INTERROMPIDO: <motivo>` no relatório e, se houver CLI, faz push e abre o PR rascunho para o humano ver de manhã.

### Rodar sem ninguém olhando

A sessão do Claude Code fica aberta. Para ela não parar em pedidos de permissão, a pessoa liga um modo de permissão adequado (por exemplo, o modo `auto`) ou uma lista de permissões. Isso é configuração de segurança: o manual e o README documentam as opções; o kit não altera `settings.json` e o agente nunca muda permissões.

### O que muda no kit

- `skills/feature/SKILL.md` e `skills/bug/SKILL.md`: a opção `--autonomo` e a regra autônoma junto de cada gate.
- Payload: `CLAUDE.md` (as quatro ressalvas de "O alcance da exceção", só com `--autonomo`); `docs/agentic-manual.md` (seção "Modo autônomo"). Mudança de payload: os projetos recebem com um novo `/agentic:config`.
- README: como ligar e como deixar a sessão rodando.
- `plugin.json`: versão 1.9.0.
- `validate-kit.sh` cobra: todo `GATE` da skill `feature` tem a sua regra autônoma; `bug` aceita `--autonomo`; PR rascunho; a exceção no `CLAUDE.md` do payload; a seção do manual.

## Alternativas consideradas

- **Parar e esperar na dúvida:** seguro, mas a noite se perde na primeira pergunta.
- **Estacionar a demanda e seguir para outra:** só rende com fila; descartado junto com a fila.
- **Segurança fora do modo autônomo:** descartado; o merge humano já garante que nada chega à `main` sem revisão.
- **Comando novo `/agentic:autonomo` (B):** duas fontes para o mesmo fluxo, que divergem sem ninguém perceber.
- **Script sem tela com `claude -p` (C):** mexe em permissões e ainda precisaria da regra de cada gate. Pode vir depois, por cima desta decisão.

## Consequências

- **Positivas:** uma demanda inteira anda sem ninguém olhando; a revisão humana fica concentrada no PR, com as suposições listadas.
- **Negativas:** suposição errada desperdiça o trabalho feito em cima dela; segurança errada também (mitigado: PR rascunho e merge humano). Mais tokens por demanda sem correção no meio.
- **A observar:** quantas suposições por demanda e quantas o humano rejeita. Se forem muitas, a Trilha 3 pode sair do modo autônomo.

## Fora do escopo

Fila de demandas, K9, `/agentic:modulo`, multi-repo, worktree no modo autônomo, bug que escala sozinho para feature, execução sem sessão aberta (`claude -p`), paralelismo (5ª melhoria).

Depois da aprovação deste ADR, o plano vai para `docs/process/2026-12-06-modo-autonomo-plan.md`. Este ADR faz o papel do documento de design.
