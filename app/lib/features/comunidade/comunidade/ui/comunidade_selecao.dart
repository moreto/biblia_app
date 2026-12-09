/// Comunidade selecionada, compartilhada pelas abas da tela de comunidades (endereços, contatos e usuários).
///
/// Fica só em memória, enquanto a tela está aberta: escolher uma comunidade numa aba deixa a mesma escolhida nas
/// outras quando elas forem abertas.
class ComunidadeSelecao {
  /// Id da comunidade escolhida; nulo enquanto nenhuma aba carregou ou escolheu.
  int? comuId;
}
