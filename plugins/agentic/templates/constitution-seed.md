# Constitution

<!-- Seed da constitution: base para o /speckit.constitution, conduzido pelo
     /agentic:config (manual §3.1). Os trechos marcados para ajuste viram regras
     do projeto; a validação reprova marcadores não preenchidos. Toda regra deve
     ser objetiva e verificável. Este comentário não vai para a constitution. -->

## Identidade do projeto

- Stack: [AJUSTAR: linguagens, frameworks, banco, nuvem]
- Estilo arquitetural: [AJUSTAR: ex. monólito modular / microserviços / serverless]

## Arquitetura

1. Lógica de domínio não depende de infraestrutura (frameworks, banco, filas).
2. Controllers/handlers de entrada não contêm lógica de negócio.
3. Padrões existentes do projeto têm preferência sobre padrões novos.
4. Decisões estruturais são registradas como ADR em `docs/adr/` antes da implementação.
5. [AJUSTAR: regras de dependência entre módulos/camadas do seu projeto]

## Segurança

6. Segredos nunca entram no controle de versão nem em prompts; usar [AJUSTAR: cofre/secret manager da empresa].
7. Toda operação exposta exige autenticação e autorização explícitas; não autenticado recebe recusa padrão, autenticado sem permissão recebe negação explícita.
8. Autorização de verdade fica no backend; restrição de UI é apenas experiência de usuário.
9. Mudanças em autenticação, autorização, criptografia ou tratamento de dados pessoais exigem revisão humana de segurança antes da implementação (Trilha 3).

## Banco de dados

10. Toda mudança de schema é feita por migração versionada.
11. Operações destrutivas (DROP, DELETE em massa, alteração irreversível) nunca são executadas por agente.

## Testes

12. Toda regra de negócio tem teste automatizado; bugs ganham primeiro um teste que reproduz o problema.
13. A suíte completa deve passar antes de qualquer PR; evidências (números N/N) constam no PR.
14. Cenários de aceite descrevem comportamento observável, nunca estrutura interna.

## API e contratos

15. Contratos de API são explícitos e versionados; breaking change exige aprovação humana registrada.
16. [AJUSTAR: padrão de erro/paginação/nomenclatura da empresa]

## Desenvolvimento com IA

17. O agente não inventa regras de negócio: ambiguidade gera CLARIFICATION REQUIRED, e a resposta é incorporada à spec.
18. O agente não decide sozinho: regra de negócio, arquitetura, segurança, ações destrutivas ou de produção.
19. O agente trabalha a partir dos artefatos versionados (specs, ADRs, constitution), nunca apenas do histórico de conversa.
20. Toda afirmação de sucesso é acompanhada da saída real de build/testes.

## Git e processo

21. Ninguém (humano ou agente) comita direto na branch principal; todo merge passa por PR com aprovação humana e CI verde.
22. PRs das Trilhas 2–4 referenciam a spec correspondente em `specs/`.
23. Comportamento muda? A spec muda primeiro (ou no mesmo PR) — código e spec não divergem.
24. [AJUSTAR: convenção de branch/commit da empresa]

## Observabilidade e operação

25. [AJUSTAR: exigências mínimas de log/métrica/tracing da empresa]
