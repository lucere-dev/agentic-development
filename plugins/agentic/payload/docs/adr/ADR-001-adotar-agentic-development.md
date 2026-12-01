# ADR-001: Adotar processo de Agentic Development com especificação como fonte de verdade

Status: Accepted
Data: [AJUSTAR: data da aprovação]
Decisores: [AJUSTAR: nomes]

## Contexto

O time passa a usar agentes de IA (Claude Code) no ciclo de desenvolvimento. Sem processo, o uso de IA tende a prompts longos e irreproduzíveis, decisões de negócio tomadas implicitamente pelo agente, perda de contexto entre sessões e código sem rastreabilidade com os requisitos.

## Decisão

Adotar o processo descrito em `docs/agentic-manual.md`:

- Spec-driven development com Spec Kit (constitution → specify → clarify → plan → tasks → analyze → implement → converge) como espinha dorsal;
- Superpowers (TDD, debugging sistemático, review) como disciplina de execução do agente;
- Quatro trilhas por porte/risco da demanda, com gates humanos definidos;
- Artefatos versionados no repositório como memória do projeto (constitution, specs, ADRs, cenários);
- CI como autoridade final de qualidade; agente apresenta evidências, pipeline verifica.

## Consequências

Positivas: rastreabilidade intenção→código→teste; decisões preservadas entre sessões e pessoas; revisão humana concentrada nos pontos de maior alavancagem; onboarding mais rápido (processo explícito).

Negativas: custo inicial de setup e aprendizado; disciplina de manter specs atualizadas; dependência de ferramentas de terceiros (mitigada por artefatos em Markdown puro, portáveis para qualquer ferramenta).

## Alternativas consideradas

- **IA sem processo (prompt direto):** rápida no início, irrastreável e irreproduzível em time — rejeitada.
- **Processo tradicional sem agentes:** não captura o ganho de produtividade — rejeitada.
