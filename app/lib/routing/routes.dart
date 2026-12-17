// Copyright 2024 The Flutter team. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

abstract final class Routes {
  // access
  static const splash = '/';
  static const home = '/home';
  static const login = '/login';
  static const registro = '/registro';

  /// Apresentação das funcionalidades no primeiro acesso ao dispositivo (também aberta pela home para rever).
  static const apresentacao = '/apresentacao';

  // common
  static const dashboard = '/dashboard';
  static const loggof = '/loggof';

  // admin
  static const notificacao = '/notificacao';
  static const log = '/log';
  static const configuracao = '/configuracao';
  static const menu = '/menu';

  // biblia
  static const bibliaLeitura = '/biblia-leitura';
  static const renomado = '/renomado';

  /// Configurações de leitura, abertas pela AppBar da leitura (o viewmodel da leitura vai no `extra`).
  static const configuracoesLeitura = '/configuracoes-leitura';

  /// Escolha da versão da Bíblia, aberta pelas Configurações de leitura (viewmodel da leitura no `extra`).
  static const versaoBiblia = '/versao-biblia';

  /// Escolha da voz da narração (idioma → país → voz), aberta pelas Configurações de leitura.
  static const vozNarracao = '/voz-narracao';

  /// Versículos de um renomado: `/versiculo-renomado/:renoId` (o `RenomadoModel` pode ir no `extra`).
  static const versiculoRenomado = '/versiculo-renomado';

  /// Indicações de versículo que o usuário recebeu (tela própria, não é aba).
  static const versiculoIndicado = '/versiculo-indicado';

  /// Histórico de leitura do usuário por versão, agrupado por dia (tela própria, não é aba; item do menu Bíblia).
  static const historicoLeitura = '/historico-leitura';

  /// Todas as anotações da leitura, com busca e filtro por tag (tela própria, não é aba; item do menu Bíblia).
  static const minhasAnotacoes = '/minhas-anotacoes';

  /// Busca de texto na Bíblia, na versão da leitura (tela própria, não é aba; item do menu Bíblia).
  static const buscaBiblia = '/busca-biblia';

  // mensagem
  /// Mensagens recebidas pelo usuário (tela própria, não é aba).
  static const mensagemLista = '/mensagem-lista';

  // dicionario
  /// Busca no dicionário com o resultado na mesma página (tela própria, não é aba).
  static const dicionario = '/dicionario';

  // fale conosco
  /// Chamados do usuário no Fale Conosco e envio de nova mensagem (tela própria, não é aba).
  static const faleConosco = '/fale-conosco';

  /// Fila de atendimento do Fale Conosco (tela própria, não é aba; ainda fora do menu, que vai controlar o acesso
  /// pelo perfil).
  static const faleConoscoAtendimento = '/fale-conosco-atendimento';

  // moderação
  /// Fila de moderação de textos (denúncias e filtro de termos; tela própria, não é aba). Só o perfil Administrador
  /// usa: o menu é desse perfil e a API responde 403 `acessoNegado` aos demais.
  static const moderacao = '/moderacao';

  // lgpd
  /// Aceite e revogação dos consentimentos do usuário (LGPD; tela própria, não é aba).
  static const usuarioConsentimento = '/usuario-consentimento';

  // usuario
  /// Meus dados: dados do cadastro (nome, usuário), senha e configurações do usuário (tela própria, com abas).
  static const usuario = '/usuario';

  // configuracoes
  /// Configurações do usuário: troca de senha, biometria, tema, idioma, lembrete de leitura e apresentação (tela
  /// própria; item do menu App). Diferente de [configuracao], a manutenção das configurações do sistema (Admin).
  static const configuracoes = '/configuracoes';

  // grupo de leitura
  /// Grupos de leitura do usuário (dono ou participante), com as abas de participantes, agenda e atividades (tela
  /// própria, com abas).
  static const grupoLeitura = '/grupo-leitura';

  // planos
  /// Meu plano: o plano do usuário, o uso de cada recurso e o Premium à venda nas lojas (menu App, Configurações e o
  /// aviso de limite do plano).
  static const planos = '/planos';

  /// Plano de uma comunidade, cobrado à parte: `/plano-comunidade/:comuId` (menu da comunidade em "Minhas
  /// comunidades" e o aviso de limite de membros e liderança).
  static const planoComunidade = '/plano-comunidade';

  // comunidade
  static const comunidade = '/comunidade';

  /// Todas as comunidades, filtradas por estado e cidade (tela "Encontrar comunidades").
  static const comunidadeLista = '/comunidade-lista';

  /// Comunidades em que o usuário tem vínculo ativo, com o detalhe de cada uma (tela "Comunidades que participo").
  static const comunidadeParticipo = '/comunidade-participo';

  /// Agenda de uma comunidade: `/comunidade-eventos/:comuId?nome=` (menu da comunidade em "Minhas comunidades", detalhe
  /// da comunidade e card "Próximos eventos" da Dashboard).
  static const comunidadeEventos = '/comunidade-eventos';
}
