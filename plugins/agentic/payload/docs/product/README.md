# docs/product/ — artefatos de produto (Trilha 4)

Usado apenas para MÓDULOS inteiros. Para cada módulo, crie uma pasta:

    docs/product/<modulo>/
    ├── vision.md          # problema, personas, resultado esperado
    ├── domain-model.md    # entidades, relações, workflows (proposta do agente + validação humana)
    ├── capabilities.md    # agrupamentos funcionais
    └── roadmap.md         # feature map (F001, F002...) com dependências, fatias verticais e status

Regra: módulo não se implementa — módulo se decompõe. Cada feature do roadmap
vira uma pasta em specs/ e segue a Trilha 2 ou 3. Ver manual, seção 8.
