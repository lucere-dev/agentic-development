# Arquitetura — visão geral (backend .NET)

<!-- Esqueleto de overview para backend .NET, usado pelo /agentic:config. Projeto
     novo: descreva a arquitetura pretendida. Projeto existente: descreva o que o
     código JÁ faz, usando estas seções como roteiro — não proponha melhorias.
     Obrigatório antes da primeira feature. -->

## Estilo arquitetural
Clean Architecture. [AJUSTAR: confirmar ou descrever o estilo real]

## Backend — projetos da solução
| Projeto | Responsabilidade |
|---|---|
| `*.Domain` | [AJUSTAR: entidades e regras de domínio] |
| `*.Application` | [AJUSTAR: casos de uso e interfaces] |
| `*.Infrastructure` | [AJUSTAR: persistência, integrações, implementações] |
| `*.Api` | [AJUSTAR: endpoints, autenticação, composição] |

## Dados
[AJUSTAR: ORM, banco, principais entidades, estratégia de migração]

## Integrações externas
[AJUSTAR]

## Fluxos críticos
[AJUSTAR: 2–3 fluxos de maior valor/risco, em texto ou diagrama]
