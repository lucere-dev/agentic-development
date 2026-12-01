# Template de stack .NET + Angular — design

> Status: **proposta, aguardando aprovação humana.** Depois de aprovada, vem o plano (`docs/process/2026-12-01-template-dotnet-angular-plan.md`).

## Por quê

O padrão da casa é .NET (backend) + Angular (frontend). Hoje a constitution e o overview partem de uma seed genérica: em projeto novo, a pessoa define tudo do zero; em projeto existente, o agente descobre tudo do zero. Um template da stack:
- dá um ponto de partida pronto para projeto novo;
- serve de roteiro para enquadrar um projeto .NET/Angular existente.

## Decisões humanas (2026-12-01)

1. Nenhum padrão corporativo imposto: segredos, API, branch/commit e observabilidade continuam por projeto. Já aplicado no PR #6.
2. Template para projetos **novos** .NET Core + Angular.
3. Projetos **existentes**: mantêm o fluxo atual (descrever o que o código já faz). Se forem .NET ou Angular, o agente tenta encaixar no template.
4. O overview segue a mesma lógica.
5. Os dois arranjos de repositório existem: front e back no mesmo repositório, ou em repositórios separados.
6. Backend em **Clean Architecture**.
7. Acesso a dados e banco **variam por projeto**: ficam `[AJUSTAR]`. Só a migração versionada é fixa.
8. Testes: **xUnit** no backend, **Jest** no Angular.

## Abordagens consideradas

| | Abordagem | Troca |
|---|---|---|
| **A (recomendada)** | Dois **presets** independentes, `stacks/dotnet/` e `stacks/angular/`, cada um com um trecho de constitution e um esqueleto de overview. A seed genérica continua a base; o `/agentic:config` detecta a stack e junta seed + preset(s). | Cobre repositório único (os dois presets) e separado (um só) sem duplicar. Exige a lógica de composição na skill. |
| B | Uma constitution completa por combinação (`dotnet-angular`, `dotnet`, `angular`) | Mais simples de ler, mas copia as regras da seed três vezes; elas divergem com o tempo. |
| C | Só orientação no manual, sem arquivos de template | Nada a manter, mas não entrega o "ponto de partida pronto" pedido. |

## Design (abordagem A)

**Onde ficam:** `plugins/agentic/templates/stacks/{dotnet,angular}/{constitution.md,overview.md}`. São do plugin, não do payload: só o `/agentic:config` usa, e eles não são copiados para o projeto.

**Detecção (no `/agentic:config`):**
- `*.sln` ou `*.csproj` → .NET;
- `angular.json` → Angular;
- os dois → ambos;
- projeto novo sem código → pergunta qual stack, com .NET + Angular como sugestão.

**Projeto novo:** a constitution recebe a seed mais as regras do preset. O overview é o do preset. Sobram como `[AJUSTAR]`:
- ORM e banco;
- versões (.NET e Angular);
- os itens por projeto da seed.

**Projeto existente .NET/Angular:** o preset vira **lista de verificação**, sem imposição. A regra de ouro do manual §3.1 continua valendo ("descreva, não melhore"). Para cada regra do preset, o agente verifica no código:
- o código segue → vira regra da constitution, com a evidência;
- o código diverge → vai para **PROPOSTAS (não aplicadas)**, e você decide;
- sem evidência → `[PENDENTE: …]`.

O overview usa as seções do preset como roteiro, mas descreve o que existe.

**Conteúdo proposto (você revisa no PR; nada aqui é regra até aprovar):**

*.NET (Clean Architecture):*
1. Projetos `*.Domain`, `*.Application`, `*.Infrastructure` e `*.Api`, com os testes em projetos `*.Tests` correspondentes.
2. Dependências:
   - `Domain` não referencia nenhum outro projeto da solução;
   - `Application` referencia só `Domain`;
   - `Infrastructure` referencia `Application` e `Domain`;
   - `Api` referencia `Application`, e `Infrastructure` só para a composição (injeção de dependência).
3. Controllers e endpoints não têm regra de negócio: delegam para a `Application`.
4. Acesso a dados só na `Infrastructure`. ORM e banco: `[AJUSTAR]`. Migrações versionadas no repositório.
5. Nenhum segredo em `appsettings*.json` versionado.
6. Testes com xUnit:
   - regras de negócio em testes de unidade de `Domain`/`Application`;
   - integração da `Api` em testes de integração.

*Angular:*
1. Organização por feature (`src/app/<feature>/`). Serviços e componentes compartilhados ficam em pastas próprias.
2. Componentes não fazem chamadas HTTP diretas: usam serviços.
3. Restrição de tela é só experiência do usuário. Autorização de verdade fica na API (repete a regra 8 da seed, do lado do front).
4. Testes com Jest: serviços e componentes com lógica têm testes.
5. Versão do Angular e estilo de componente (standalone ou NgModules): `[AJUSTAR]`.

*Overview:* as seções atuais, com subtítulos da stack:
- backend: os 4 projetos e o banco/ORM;
- frontend: features, serviços e autenticação;
- integração entre os dois: API, autenticação e CORS.

**Validação (`validate-kit.sh`):**
- os presets existem;
- o cabeçalho deles não tem `[AJUSTAR` literal;
- o `/agentic:config` cita os presets e a regra "diverge → PROPOSTAS".

**Plugin:** a versão aumenta.

## Fora do escopo

- Template de CI para .NET/Angular (build, testes, lint): fica para depois.
- Gerar a solução .NET ou o projeto Angular (`dotnet new`, `ng new`). O template descreve regras; não cria código.
- Outras stacks.

## Calls do agente (corrija se discordar)

- As versões de .NET e Angular ficam `[AJUSTAR]`, não fixas no template.
- O conteúdo das regras acima é proposta minha a partir das suas escolhas. A lista final é sua.
- Este trabalho entra num PR próprio, empilhado sobre o PR #6. O #6 já está grande e aguarda seu teste.
