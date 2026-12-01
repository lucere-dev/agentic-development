# Preset de stack — .NET (Clean Architecture)

<!-- Trecho de constitution para backend .NET, usado pelo /agentic:config junto com
     a seed. Projeto novo: as regras entram como estão. Projeto existente: cada regra
     é conferida no código — segue → regra com evidência; diverge → PROPOSTAS (não
     aplicadas); sem evidência → pergunta. Os trechos marcados para ajuste são
     definidos por projeto. Este comentário não vai para a constitution. -->

## Backend .NET — estrutura

- Versão do .NET: [AJUSTAR: versão do .NET do projeto]
- A solução segue Clean Architecture com os projetos `*.Domain`, `*.Application`, `*.Infrastructure` e `*.Api`; os testes ficam em projetos `*.Tests` correspondentes.
- `*.Domain` não referencia nenhum outro projeto da solução.
- `*.Application` referencia apenas `*.Domain`.
- `*.Infrastructure` referencia apenas `*.Application` e `*.Domain`.
- `*.Api` referencia `*.Application`; referencia `*.Infrastructure` somente para a composição (injeção de dependência).

## Backend .NET — regras

- Controllers e endpoints não contêm regra de negócio: validam a entrada e delegam para a `Application`.
- Acesso a dados acontece somente na `Infrastructure`. ORM e banco: [AJUSTAR: ORM e banco do projeto].
- Toda mudança de schema é uma migração versionada no repositório.
- Nenhum segredo em `appsettings*.json` versionado; segredos vêm da configuração do ambiente ou do cofre do projeto.

## Backend .NET — testes

- Testes automatizados com xUnit.
- Regras de negócio têm testes de unidade em `*.Domain.Tests` ou `*.Application.Tests`.
- Endpoints da `*.Api` têm testes de integração.
