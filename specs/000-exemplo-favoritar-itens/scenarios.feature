# EXEMPLO DE REFERÊNCIA — cenários descrevem comportamento observável,
# nunca estrutura interna (nada de tabela, classe ou endpoint aqui).

Feature: Favoritar itens

  Rule: Favoritos pertencem a um único usuário

    Scenario: Usuário favorita um item
      Given estou autenticado
      And existe um item "Relatório mensal"
      When eu favorito o item "Relatório mensal"
      Then o item "Relatório mensal" deve aparecer na minha lista de favoritos

    Scenario: Favoritos de outro usuário não aparecem para mim
      Given o usuário "Ana" favoritou o item "Relatório mensal"
      And estou autenticado como "Bruno"
      When eu consulto minha lista de favoritos
      Then a lista não deve conter o item "Relatório mensal"

  Rule: Favoritar é idempotente

    Scenario: Favoritar o mesmo item duas vezes
      Given estou autenticado
      And o item "Relatório mensal" já está nos meus favoritos
      When eu favorito o item "Relatório mensal" novamente
      Then a operação deve ser aceita
      And o item deve aparecer uma única vez na minha lista de favoritos

  Rule: Existe um limite de favoritos por usuário

    Scenario: Usuário atinge o limite de favoritos
      Given estou autenticado
      And eu já possuo 200 itens favoritados
      When eu tento favoritar mais um item
      Then a operação deve ser recusada
      And devo receber uma mensagem informando o limite

  Scenario: Item excluído some dos favoritos
    Given estou autenticado
    And o item "Relatório mensal" está nos meus favoritos
    When o item "Relatório mensal" é excluído do sistema
    Then minha lista de favoritos não deve conter "Relatório mensal"

  Scenario: Usuário não autenticado não acessa favoritos
    Given não estou autenticado
    When eu tento consultar a lista de favoritos
    Then o acesso deve ser negado
