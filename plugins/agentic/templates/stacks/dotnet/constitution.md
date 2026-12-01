# Preset de stack — .NET (Clean Architecture)

<!-- Trecho de constitution para backend .NET, usado pelo /agentic:config junto com
     a seed. Traz só o que é específico da stack: regras gerais (controllers sem
     regra de negócio, migrações versionadas, segredos, testes de regra de negócio)
     já estão na seed. Projeto novo: as regras entram como estão. Projeto existente:
     cada regra é conferida no código — segue → regra com evidência; diverge →
     PROPOSTAS (não aplicadas); sem evidência → pergunta. As regras de dependência
     abaixo preenchem a regra 5 da seed. Este comentário não vai para a constitution. -->

## Identidade (backend .NET)

- Versão do .NET: [AJUSTAR: versão do .NET do projeto]
- ORM e banco: [AJUSTAR: ORM e banco do projeto]

## Backend .NET — estrutura e dependências

1. A solução segue Clean Architecture com os projetos `*.Domain`, `*.Application`, `*.Infrastructure` e `*.Api`.
2. `*.Domain` não referencia nenhum outro projeto da solução.
3. `*.Application` referencia apenas `*.Domain`.
4. `*.Infrastructure` referencia apenas `*.Application` e `*.Domain`.
5. `*.Api` referencia `*.Application`; referencia `*.Infrastructure` somente para a composição (injeção de dependência).

## Backend .NET — regras

6. Controllers e endpoints validam a entrada e delegam para a `Application`.
7. Acesso a dados acontece somente na `Infrastructure`; as migrações ficam nela.
8. Nenhum segredo em `appsettings*.json` versionado.

## Backend .NET — testes

9. Testes automatizados com xUnit, em projetos `*.Domain.Tests`, `*.Application.Tests` e `*.Api.Tests`.
10. Endpoints da `*.Api` têm testes de integração.
