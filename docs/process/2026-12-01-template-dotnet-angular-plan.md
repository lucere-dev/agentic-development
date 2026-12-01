# Template de stack .NET + Angular — Plano de implementação

> **Para agentes executores:** SUB-SKILL OBRIGATÓRIA: superpowers:executing-plans (execução nativa). Passos com checkbox (`- [ ]`). Suíte: `bash scripts/validate-kit.sh`.

**Objetivo:** o `/agentic:config` usa os presets `.NET` e `Angular`:
- em projeto novo, como ponto de partida da constitution e do overview;
- em projeto existente .NET/Angular, como lista de verificação: diverge → PROPOSTAS.

**Arquitetura:**
- Presets em `plugins/agentic/templates/stacks/{dotnet,angular}/{constitution.md,overview.md}`. Ficam fora do payload e não são copiados para o projeto.
- O Passo 5 do `/agentic:config` detecta a stack e junta seed + preset(s).

**Spec:** [2026-12-01-template-dotnet-angular-design.md](2026-12-01-template-dotnet-angular-design.md) (aprovado em 2026-12-01).

## Restrições globais

- **Branch:** `template-dotnet-angular`, empilhado sobre `adr-005-plugin-autossuficiente` (PR #6). PR com base no branch do #6.
- **Versão do plugin:** `1.1.0` → `1.2.0`.
- **Conteúdo dos presets:** exatamente as regras do design, seção "Conteúdo proposto". `[AJUSTAR]` só em:
  - ORM e banco;
  - versões de .NET e Angular;
  - estilo de componente Angular.
- **Sem padrão corporativo:** nada de "da empresa" ou "corporativo" (checagem existente).
- **Detecção de stack:**
  - `*.sln` ou `*.csproj` → dotnet;
  - `angular.json` → angular;
  - sem código → perguntar, sugerindo os dois.
- **Cabeçalhos** dos presets sem `[AJUSTAR` literal (mesma regra da seed).

## Foco de revisão

1. **Projeto existente que diverge do preset** (ex.: .NET em camadas simples). Nada do preset pode virar regra sem evidência no código; diverge → PROPOSTAS. Checagem textual na Task 1; revisão.
2. **Repositório só com Angular, ou só com .NET.** Usa um preset só. Instrução na Task 3.
3. **Preset com `[AJUSTAR` no cabeçalho** bloquearia o projeto para sempre (lição do PR #6). Teste na Task 1.
4. **Monorepo com o `angular.json` fora da raiz** (ex.: `src/frontend/angular.json`). A detecção procura em subpastas, ignorando `node_modules`. Instrução na Task 3.

---

### Task 1 — Testes (RED) no `validate-kit.sh`

- [ ] Nova seção `-- Presets de stack --`:
  - existem os 4 arquivos;
  - nenhum tem `[AJUSTAR` antes do primeiro `## `;
  - `dotnet/constitution.md` cita `Domain`, `Application`, `Infrastructure`, `Api` e `xUnit`;
  - `angular/constitution.md` cita `Jest`;
  - `absent "$PAY/templates/stacks"`.
- [ ] `config/SKILL.md` cita:
  - `${CLAUDE_PLUGIN_ROOT}/templates/stacks/dotnet`;
  - `${CLAUDE_PLUGIN_ROOT}/templates/stacks/angular`;
  - `angular.json` e `.csproj`;
  - `PROPOSTAS`.
- [ ] O README cita `.NET` e `Angular` em "Instalar num projeto".
- [ ] Rodar e anotar N erros. Commit: `test(kit): presets de stack .NET e Angular`.

### Task 2 — Presets

- [ ] Criar os 4 arquivos com o conteúdo do design. O overview tem as seções atuais:
  - **backend:** projetos e dados;
  - **frontend:** features, serviços e autenticação;
  - **integração:** API, autenticação e CORS.
- [ ] `plugin.json` → `1.2.0`.
- [ ] Commit: `feat(plugin): presets de stack .NET e Angular`.

### Task 3 — `/agentic:config`

- [ ] **Passo 5, detecção** (antes da constitution): procura `*.sln`, `*.csproj` e `angular.json` até 3 níveis, sem entrar em `node_modules`, `bin`, `obj` e `.git`. Mostra a stack detectada e pede confirmação.
- [ ] **Projeto novo:** constitution = seed + regras do(s) preset(s), renumeradas; overview = o do preset (com os dois, junta as seções). Sobram `[AJUSTAR]` só nos itens previstos.
- [ ] **Projeto existente:** cada regra do preset é verificada no código:
  - segue → regra, com evidência;
  - diverge → PROPOSTAS (não aplicadas);
  - sem evidência → `[PENDENTE:]`.
  
  O overview descreve o real, usando as seções do preset como roteiro.
- [ ] Commit: `feat(plugin): /agentic:config usa os presets de stack`.

### Task 4 — Documentação

- [ ] **README, "Instalar num projeto" (passos 4 e 5):** projeto .NET/Angular parte do template da stack; projeto existente é conferido contra ele.
- [ ] **`plugins/agentic/README.md`:** linha `templates/stacks/` na tabela.
- [ ] **Manual §3.1:** uma frase dizendo que, em projeto .NET/Angular, o `/agentic:config` usa o template da stack do kit, e que o que diverge vira proposta.
- [ ] **Roadmap:** linha no histórico.
- [ ] Suíte verde. Commit: `docs: template de stack .NET + Angular`.

### Task 5 — Verificação e PR

- [ ] Suíte → `0 erro(s)`.
- [ ] **Testes negativos:**
  - `[AJUSTAR` no cabeçalho de um preset → ERRO;
  - remover a citação do preset no `config` → ERRO.
- [ ] `claude plugin validate plugins/agentic`.
- [ ] Revisão independente (subagente opus) contra o design e o Foco de revisão. Critical/Important: corrigir com RED→GREEN.
- [ ] Push e PR com base no branch do PR #6. Merge é humano, depois do #6.
