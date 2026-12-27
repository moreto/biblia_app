-- Inativa as traduções que o app não usa mais, para que GET /v1/traducao (só devolve trad_status = true) deixe de
-- retorná-las. Não apaga nada: para voltar atrás, basta trad_status = true nas mesmas chaves. Idempotente.
--
-- Como a lista foi montada (varredura em 11/11/2026, 366 chaves ativas devolvidas pela API):
-- - em uso (332, mantidas): a chave aparece como literal no código do app (app, components, commons e service; 318)
--   ou só no código da API (biblia_api/src; 14), cujos códigos de mensagem o app também traduz
--   (ex.: codigoOtpInvalido, emailJaCadastrado, erroGeralApi, unauthorized);
-- - sem uso (34, abaixo): a chave não aparece em nenhum dos dois códigos.
--
-- Antes de rodar em produção, confira se nenhuma dessas chaves é usada por outro cliente da mesma API.
UPDATE public.traducao
SET trad_status = false, updated_at = now()
WHERE trad_status = true
  AND trad_chave IN (
    -- Empresa e vínculo de usuário à empresa (telas que não existem no app)
    'atualizarEmpresa',
    'cadastrarEmpresa',
    'codigoEmpresa',
    'dadosEmpresa',
    'empresa',
    'empresaAtualizada',
    'empresaCadastrada',
    'falhaConsultarEmpresa',
    'informeCodigoEmpresa',
    'informeCodigoVinculo',
    'informeNomeEmpresa',
    'nenhumaEmpresaCadastrada',
    'nenhumUsuarioVinculado',
    'nomeEmpresa',
    'preenchaNomeParaCriar',
    'vinculando',
    'vincular',
    'vincularEmpresa',
    'vinculeContaEmpresa',
    'vinculoRealizado',

    -- Usuários (lista antiga)
    'atualizarUsuarios',
    'atualizeAntesCadastrar',
    'falhaCarregarUsuarios',
    'formatoUsuarioInvalido',

    -- Login e registro (textos substituídos)
    'efetueRegistro',
    'esqueceu',
    'loginPorSenha',
    'voltarEntraSenha',

    -- Busca de CEP
    'buscaCep',
    'digiteCep',

    -- Gerais
    'fonte',
    'requeridaNaoLocalizada',
    'salvando',
    'salvarAlteracoes',

    -- Repetição da agenda do grupo de leitura: itens que saíram da configuração agendaRepeticao (18/11/2026;
    -- a lista vigente está em traducao_grupo_leitura.sql)
    'naoRepete',
    'diariamente',
    'semanalmente',
    'mensalmente',
    'dia', -- trocado por diaInteiro

    -- Varredura de 26/12/2026: chaves que não aparecem no app nem na API (nem montadas, como idioma_* e pais_*,
    -- nem vindas do banco, como as opções da agenda e do Fale Conosco)
    -- Configurações de leitura sem versão e sem tema (a leitura segue o tema do app)
    'temaDoApp',
    'configuracoesApp',
    -- Limites fixos trocados pelos do plano (arquivosEvento e imagensComunidade)
    'eventoArquivosMaximo',
    'comunidadeImagensMaximo',
    -- Marca-texto: o app usa cor_*
    'marcaTexto_amarelo',
    'marcaTexto_azul',
    'marcaTexto_rosa',
    'marcaTexto_verde',
    'removerMarcaTexto',
    -- Narração e orientação
    'narracaoContinuaDica',
    'nenhumaVozPortugues',
    'telaHorizontal',
    'telaVertical',
    -- Gerais
    'campoMaximo60',
    'campoObrigatorio',
    'entreParaAcessar',
    'funcionalidadeRestritaLogin',
    'naoTemConta'
  );
