/// Lojas da assinatura (`pass_loja`): Google Play, App Store e o plano concedido sem compra (Beta).
const kPlanoLojaGoogle = 'google';
const kPlanoLojaApple = 'apple';
const kPlanoLojaManual = 'manual';

/// Tipos de plano (`plan_tipo`), assinados e cobrados separadamente: o do usuário e o de cada comunidade.
const kPlanoTipoUsuario = 'usuario';
const kPlanoTipoComunidade = 'comunidade';

/// Códigos dos planos (`plan_codigo`).
const kPlanoGratis = 'gratis';
const kPlanoPremium = 'premium';
const kPlanoBeta = 'beta';
const kPlanoComunidadeGratis = 'comunidadeGratis';
const kPlanoComunidadePremium = 'comunidadePremium';
const kPlanoComunidadeBeta = 'comunidadeBeta';

/// Períodos dos produtos das lojas.
const kPlanoPeriodoMensal = 'mensal';
const kPlanoPeriodoAnual = 'anual';

/// Mensagem da API (403) quando uma gravação passaria do limite do plano, com `recurso` e `limite` no corpo.
const kPlanoLimite = 'planoLimite';

/// A compra já é de outra conta do app (ou de uma comunidade que o usuário não criou).
const kPlanoAssinaturaOutraConta = 'assinaturaOutraConta';

/// Recursos do plano do usuário, na ordem da API. `versoesOffline` é conferido no aparelho (o uso não vem da API).
const kPlanoRecursosUsuario = [
  'anotacoes',
  'capitulosMarcados',
  'tags',
  'gruposLeitura',
  'participantesGrupo',
  'comunidades',
  'versoesOffline',
];

/// Recurso do plano da comunidade: arquivos de cada evento (o limite vale por evento).
const kPlanoRecursoArquivosEvento = 'arquivosEvento';

/// Recurso do plano da comunidade: imagens da comunidade.
const kPlanoRecursoImagensComunidade = 'imagensComunidade';

/// Recursos do plano da comunidade (contados por comunidade; os arquivos, por evento).
const kPlanoRecursosComunidade = [
  'membros',
  'lideranca',
  'eventos',
  kPlanoRecursoArquivosEvento,
  kPlanoRecursoImagensComunidade,
];

/// Gerenciar (cancelar, trocar o período) a assinatura na loja: Google Play (com o pacote) e App Store.
const kPlanoGerenciarGoogle = 'https://play.google.com/store/account/subscriptions?package=br.com.moreto.revelata.app';
const kPlanoGerenciarApple = 'https://apps.apple.com/account/subscriptions';

int? _inteiro(Object? valor) => valor is num ? valor.toInt() : (valor is String ? int.tryParse(valor) : null);

/// Limite de um recurso num plano: [limite] nulo = sem limite, 0 = indisponível no plano.
class PlanoLimiteModel {
  const PlanoLimiteModel({required this.recurso, this.limite, this.uso = 0});

  final String recurso;
  final int? limite;

  /// Quanto se usa (só no plano vigente).
  final int uso;

  /// Sem limite.
  bool get ilimitado => limite == null;

  /// Indisponível no plano (limite 0).
  bool get bloqueado => limite == 0;

  /// Chegou ao limite (não dá para incluir mais).
  bool get esgotado => limite != null && uso >= limite!;

  /// O mesmo limite com outro [uso] (ex.: o uso contado no aparelho).
  PlanoLimiteModel comUso(int uso) => PlanoLimiteModel(recurso: recurso, limite: limite, uso: uso);

  factory PlanoLimiteModel.fromJson(Map<String, dynamic> json) => PlanoLimiteModel(
    recurso: json['recurso'] as String,
    limite: _inteiro(json['limite']),
    uso: _inteiro(json['uso']) ?? 0,
  );
}

/// Produto de um plano numa loja: o id do produto, o plano base (só no Google) e o período.
class PlanoProdutoModel {
  const PlanoProdutoModel({required this.loja, required this.produto, this.planoBase, required this.periodo});

  /// [kPlanoLojaGoogle] ou [kPlanoLojaApple].
  final String loja;
  final String produto;
  final String? planoBase;

  /// [kPlanoPeriodoMensal] ou [kPlanoPeriodoAnual].
  final String periodo;

  factory PlanoProdutoModel.fromJson(Map<String, dynamic> json) => PlanoProdutoModel(
    loja: json['loja'] as String,
    produto: json['produto'] as String,
    planoBase: json['planoBase'] as String?,
    periodo: json['periodo'] as String,
  );
}

List<T> _lista<T>(Object? valor, T Function(Map<String, dynamic>) fromJson) => valor is List
    ? [
        for (final item in valor)
          if (item is Map) fromJson(Map<String, dynamic>.from(item)),
      ]
    : <T>[];

/// Um plano à venda (`GET /v1/plano?tipo=`): o padrão (grátis) e os vendidos nas lojas. O nome no idioma do app é a
/// chave `plano<Codigo>` (ex.: `planoPremium`, `planoComunidadePremium`).
class PlanoModel {
  const PlanoModel({
    required this.planId,
    required this.codigo,
    required this.nome,
    this.descricao,
    this.tipo = kPlanoTipoUsuario,
    this.padrao = false,
    this.limites = const [],
    this.produtos = const [],
  });

  final int planId;
  final String codigo;
  final String nome;
  final String? descricao;

  /// [kPlanoTipoUsuario] ou [kPlanoTipoComunidade].
  final String tipo;

  /// O plano de quem não assina.
  final bool padrao;
  final List<PlanoLimiteModel> limites;
  final List<PlanoProdutoModel> produtos;

  /// Chave de tradução do nome.
  String get chaveNome => PlanoModel.chave(codigo);

  /// Chave de tradução do nome do plano [codigo] (`plano<Codigo>`).
  static String chave(String codigo) =>
      codigo.isEmpty ? 'plano' : 'plano${codigo[0].toUpperCase()}${codigo.substring(1)}';

  factory PlanoModel.fromJson(Map<String, dynamic> json) => PlanoModel(
    planId: _inteiro(json['planId'])!,
    codigo: json['planCodigo'] as String,
    nome: json['planNome'] as String,
    descricao: json['planDescricao'] as String?,
    tipo: json['planTipo'] as String? ?? kPlanoTipoUsuario,
    padrao: json['planPadrao'] == true,
    limites: _lista(json['planLimites'], PlanoLimiteModel.fromJson),
    produtos: _lista(json['planProdutos'], PlanoProdutoModel.fromJson),
  );
}

/// O plano agora (`GET /v1/plano/vigente` do usuário ou `GET /v1/plano/comunidade/:comuId`): o plano, a assinatura
/// que dá direito (nula no plano grátis), o id para as compras ([contaLoja]) e o uso de cada recurso. No plano da
/// comunidade, [comuId], [comuNome] e [dono]; o [contaLoja] só vem para quem criou a comunidade.
class PlanoVigenteModel {
  const PlanoVigenteModel({
    required this.codigo,
    required this.nome,
    this.loja,
    this.situacao,
    this.produto,
    this.fim,
    this.renovacao = false,
    this.contaLoja,
    this.comuId,
    this.comuNome,
    this.dono = false,
    this.limites = const [],
  });

  final String codigo;
  final String nome;

  /// Loja da assinatura: [kPlanoLojaGoogle], [kPlanoLojaApple] ou [kPlanoLojaManual] (concedido); nula no grátis.
  final String? loja;

  /// `ativa` ou `carencia` (cobrança falhou, ainda com direito).
  final String? situacao;
  final String? produto;

  /// Até quando dá direito (a próxima renovação); nulo = sem prazo.
  final DateTime? fim;

  /// Renovação automática ligada.
  final bool renovacao;

  /// Id enviado à loja na compra (uuid): o do usuário ou o da comunidade.
  final String? contaLoja;

  /// Plano da comunidade: a comunidade (nulo no plano do usuário).
  final int? comuId;
  final String? comuNome;

  /// Plano da comunidade: o usuário criou a comunidade (só ele assina o plano dela).
  final bool dono;
  final List<PlanoLimiteModel> limites;

  /// Chave de tradução do nome.
  String get chaveNome => PlanoModel.chave(codigo);

  /// Plano de uma comunidade.
  bool get daComunidade => comuId != null;

  /// Sem assinatura (o plano grátis do tipo).
  bool get gratis => loja == null;

  /// Assinatura comprada numa loja (Google Play ou App Store), que se gerencia na loja.
  bool get assinaturaNaLoja => loja == kPlanoLojaGoogle || loja == kPlanoLojaApple;

  /// Plano concedido sem compra (Beta).
  bool get concedido => loja == kPlanoLojaManual;

  /// Com a cobrança pendente na loja (ainda com direito, por pouco tempo).
  bool get emCarencia => situacao == 'carencia';

  /// O limite do [recurso] (sem a linha: sem limite).
  PlanoLimiteModel limite(String recurso) =>
      limites.where((l) => l.recurso == recurso).firstOrNull ?? PlanoLimiteModel(recurso: recurso);

  factory PlanoVigenteModel.fromJson(Map<String, dynamic> json) => PlanoVigenteModel(
    codigo: json['planCodigo'] as String? ?? kPlanoGratis,
    nome: json['planNome'] as String? ?? '',
    loja: json['passLoja'] as String?,
    situacao: json['passStatus'] as String?,
    produto: json['passProduto'] as String?,
    fim: json['passFim'] is String ? DateTime.tryParse(json['passFim'] as String) : null,
    renovacao: json['passRenovacao'] == true,
    contaLoja: json['contaLoja'] as String?,
    comuId: _inteiro(json['comuId']),
    comuNome: json['comuNome'] as String?,
    dono: json['dono'] == true,
    limites: _lista(json['limites'], PlanoLimiteModel.fromJson),
  );
}
