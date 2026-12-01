# Preset de stack — Angular

<!-- Trecho de constitution para frontend Angular, usado pelo /agentic:config junto
     com a seed. Projeto novo: as regras entram como estão. Projeto existente: cada
     regra é conferida no código — segue → regra com evidência; diverge → PROPOSTAS
     (não aplicadas); sem evidência → pergunta. Os trechos marcados para ajuste são
     definidos por projeto. Este comentário não vai para a constitution. -->

## Frontend Angular — estrutura

- Versão do Angular: [AJUSTAR: versão do Angular do projeto]
- Estilo de componente: [AJUSTAR: standalone components ou NgModules]
- O código é organizado por feature em `src/app/<feature>/`; serviços e componentes compartilhados ficam em pastas próprias, separadas das features.

## Frontend Angular — regras

- Componentes não fazem chamadas HTTP diretas: toda comunicação com a API passa por serviços.
- Restrição de tela (esconder botão, bloquear rota) é só experiência do usuário; a autorização de verdade é feita pela API.

## Frontend Angular — testes

- Testes automatizados com Jest.
- Serviços e componentes com lógica têm testes.
