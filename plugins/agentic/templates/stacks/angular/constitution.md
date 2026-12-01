# Preset de stack — Angular

<!-- Trecho de constitution para frontend Angular, usado pelo /agentic:config junto
     com a seed. Traz só o que é específico da stack: regras gerais (autorização no
     backend, testes de regra de negócio) já estão na seed. Projeto novo: as regras
     entram como estão. Projeto existente: cada regra é conferida no código — segue →
     regra com evidência; diverge → PROPOSTAS (não aplicadas); sem evidência →
     pergunta. Este comentário não vai para a constitution. -->

## Identidade (frontend Angular)

- Versão do Angular: [AJUSTAR: versão do Angular do projeto]
- Estilo de componente: [AJUSTAR: standalone components ou NgModules]
- Pasta do projeto Angular: [AJUSTAR: pasta do `angular.json`, ex.: raiz ou `src/frontend`]

## Frontend Angular — estrutura

1. O código é organizado por feature em `src/app/<feature>/`, dentro da pasta do `angular.json`; serviços e componentes compartilhados ficam em pastas próprias, separadas das features.

## Frontend Angular — regras

2. Componentes não fazem chamadas HTTP diretas: toda comunicação com a API passa por serviços.

## Frontend Angular — testes

3. Testes automatizados com Jest.
4. Todo serviço que acessa a API tem testes.
