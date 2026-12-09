# Arquitetura

## Camadas (MVVM)

Cada feature fica em `app/lib/features/<dominio>/<feature>/` e tem quatro camadas:

```
View → Viewmodel → UseCase → Repository → DioProvider → biblia_api
```

| Camada | Arquivo | Responsabilidade |
|---|---|---|
| **View** | `ui/<feature>_view.dart` | Só layout. Ouve o viewmodel com `ListenableBuilder`, traduz as chaves com `AppLocalizations.of(context).translate(...)` e mostra erros (SnackBar ou `DialogBottomSheetWarning`). |
| **Viewmodel** | `ui/<feature>_viewmodel.dart` | `ChangeNotifier` que guarda o estado da tela e expõe `Command`s. Chama o use case e notifica; não tem regra de negócio. |
| **Use case** | `use_case/<feature>_usecase.dart` | Regras de negócio: validações, regex, criptografia, gravação de sessão, filtros e conversão de erros da API em chaves de tradução (`HandledException(message: 'chave')`). |
| **Repository** | `repository/<feature>_repository.dart` (contrato) e `_repository_impl.dart` | Chama o endpoint com `DioProvider.of(ApiCore.x).request(...)` e converte o JSON no model. Resposta em formato inesperado vira `respostaApiInvalida` ou `formato<X>Invalido`. |

Os models ficam em [`app/lib/data/model/`](../../app/lib/data/model), com `fromJson` e `toJson` escritos à mão. O `fromJson` aceita as chaves em camelCase (`oracNome`) e em snake_case (`orac_nome`).

## Fluxo de uma ação

1. A view chama `viewModel.xCommand.execute(...)`.
2. O [`Command`](../../app/lib/config/command.dart) (`Command0`, sem argumento, ou `Command1<T, A>`, com um argumento) marca `running`, impede execução dupla e chama a função do viewmodel.
3. O viewmodel chama o use case, atualiza o estado e chama `notifyListeners()`.
4. O use case aplica as regras e chama o repository.
5. O repository devolve um `Result<T>`: `Ok(value)` ou `Error(exception)`.
6. A view ouve o command (`addListener` no `initState`), mostra o erro traduzido e chama `clearResult()`.

A mensagem de erro sai da exceção. `HandledException.message` e `HttpServiceException.message` são chaves de tradução; sem mensagem, usa-se `kDefaultAppError`.

## Injeção de dependências e rotas

- [`config/dependencies.dart`](../../app/lib/config/dependencies.dart): registra o `AppConfig` e os repositories no `GetIt` (`locator`) como `registerLazySingleton<XRepository>(() => XRepositoryImpl())`.
- [`routing/router/*_router.dart`](../../app/lib/routing/router): cada grupo de rotas cria o viewmodel e o use case no `builder` do `GoRoute`, pegando o repository do `locator`. As constantes de caminho ficam em [`routing/routes.dart`](../../app/lib/routing/routes.dart) e o `GoRouter` é montado em [`routing/router.dart`](../../app/lib/routing/router.dart).
- [`config/providers.dart`](../../app/lib/config/providers.dart): registra só o `AppConfig` (tema, idioma e preferências da leitura) como `ChangeNotifierProvider`.

## Estado global

| Classe | Onde | Conteúdo |
|---|---|---|
| `AppSession` | `commons` | Configuração de `GET /v1/configuracao-app`: `cryptKeyB64` (chave AES da senha) e `accessTokenId` (header `x-access-token`). Lida no `main` pelo `ConfiguracaoAppUseCase`, não depende do usuário e não é limpa no logoff. |
| `AuthSession` | `commons` | Token e `usuaId` do login, usados nos headers `loggedUser` e `loggedArea`. É gravada pelo `LoginUseCase` e limpa no logoff. |
| `UsuarioSession` | [`config/usuario_session.dart`](../../app/lib/config/usuario_session.dart) | Detalhe do usuário logado. |
| `AppConfig` | [`config/app_config.dart`](../../app/lib/config/app_config.dart) | Tema do app (`TemaApp`: sistema, claro, creme ou escuro), idioma, versão da Bíblia e preferências da leitura, persistidos no secure storage (`kColorScheme`, `kSelectedLanguage`, `kSelectedBibleVersion` e as chaves `kReading*`). O `MaterialApp` usa `AppTheme.creme` como tema claro quando o tema é creme. Toda troca de tema do app oferece as quatro opções e grava com `setTema`: o `ThemeModeButton` (menu na AppBar), o sheet "Tema" da home e a primeira tela da apresentação (as duas últimas com o [`TemaSeletor`](../../app/lib/config/tema_seletor.dart)). Os use cases veem o `AppConfig` só pelas interfaces [`VersaoPreferencia`](../../app/lib/config/versao_preferencia.dart), [`TemaPreferencia`](../../app/lib/config/tema_preferencia.dart), `UltimoCapituloPreferencia` e `LeituraPreferencia`. O tema só da leitura (`temaLeitura`) é separado do tema do app. |

## Leitura offline

A leitura da Bíblia (`/biblia-leitura`) funciona sem conexão: o usuário lê, marca capítulos e versículos como lidos e indica versículos, e tudo é enviado à API quando a conexão volta. O código fica em [`biblia_leitura/offline/`](../../app/lib/features/biblia/biblia_leitura/offline) e em [`data/local/`](../../app/lib/data/local).

```
Viewmodel → UseCase → Repository offline ─┬→ Repository da API → DioProvider
                                          └→ LeituraLocalStore → BancoLocal (SQLite)
                         LeituraSincronizacao → Repositories da API (envia as pendências)
```

- **Decorators.** `BibliaLeituraRepositoryOffline`, `VersiculoReacaoRepositoryOffline` e `VersiculoIndicacaoRepositoryOffline` implementam os mesmos contratos e são os registrados no `locator`; os use cases e o viewmodel não sabem se há conexão. Cada um recebe o repository da API (`api`).
- **Histórico de leitura.** A tela `/historico-leitura` ([`features/historico_leitura`](../../app/lib/features/historico_leitura)) não chama a API direto: o `HistoricoLeituraRepositoryImpl` recebe o `BibliaLeituraRepository` do `locator` e usa o `lidos` dele, então segue as mesmas regras de cache e pendências abaixo.
- **Leituras.** Versões, testamentos, livros, índice e progresso (`lidos`): consulta a API e guarda a resposta na tabela `cache`; sem resposta, usa a guardada. Capítulos: lê do aparelho se já estiverem salvos (abertos antes ou versão baixada), senão busca e salva. Com o aparelho sem rede (`Conectividade`, pelo `connectivity_plus`), nem chama a API, para não esperar o timeout.
- **Gravações (local-first).** Marcar lido e indicar gravam nas tabelas `reacao` e `indicacao` (uma linha por usuário e versículo, com `pendente = 1`) e pedem a sincronização; a tela mostra o estado do aparelho na hora. Guarda-se o estado final, não a sequência de toques: marcar e desmarcar várias vezes offline vira no máximo uma gravação. O progresso offline é o da API somado à diferença entre o que está no aparelho e o último estado conhecido na API (`lido_servidor`).
- **Só com o texto no aparelho.** As gravações offline exigem o versículo na tabela `versiculo` (para saber o capítulo). Versículo nunca aberto na leitura (ex.: o do dia, no card da dashboard) vai direto à API, como antes.
- **Sincronização (`LeituraSincronizacao`).** Roda ao voltar a conexão, ao voltar o app ao primeiro plano, depois de cada gravação, ao abrir a leitura e pelo ícone da AppBar; uma por vez. Capítulo inteiro com a mesma marcação vai num só `PUT /v1/versiculo-reacao/capitulo`. Nos demais casos consulta o que a API tem antes de gravar, porque `versiculo_reacao` e `versiculo_indicacao` não têm chave única por usuário e versículo e um POST repetido duplicaria. Resposta da API que chega durante o envio não sobrescreve a linha (`sincronizado_em` > início da consulta), e a linha só sai de pendente se não mudou durante o envio (`versao`).
- **Erros na sincronização.** Sem rede, 429 ou sessão vencida (`tokenInvalido`, 401/403): para e espera. 5xx: tenta até `LeituraSincronizacao.maxTentativas` vezes e descarta. Outros 4xx: descarta e volta ao estado da API (a tela recarrega o progresso).
- **Indicação offline.** Recebe o id provisório `-versId` até sincronizar; os destinatários só podem ser escolhidos depois (`indicacaoAguardandoSincronizacao`), porque dependem do `vindId` e da busca de usuários.
- **Download.** "Baixar para ler offline", abaixo da versão, busca a versão livro a livro (`GET /v1/biblia/livro/:versaId/:livrId`) e continua de onde parou se for interrompido.
- **Logoff.** Não apaga nada: a leitura offline continua liberada em nome de quem saiu. Os dados já sincronizados de um usuário (cache e marcações) só saem do aparelho quando outro usuário entra; as pendências ficam e são enviadas quando ele entrar de novo.
- **Sem login (`AcessoOffline`, [`config/acesso_offline.dart`](../../app/lib/config/acesso_offline.dart)).** A sessão (`AuthSession`) só existe em memória, então o aparelho guarda o último usuário que entrou (`kOfflineAccessUser`, gravado a cada login e mantido no logoff). Com ele e ao menos uma versão baixada, a leitura abre sem login: a home sempre mostra o cartão "Ler a Bíblia offline" (antes de liberar, ele explica como liberar e leva ao login), o login mostra o mesmo atalho quando já liberado e o `authRedirect` libera `kOfflineRoutes` (leitura, configurações de leitura, versão, voz, histórico e anotações). Sem sessão a API não é chamada (`apiDisponivel` nos repositories offline): tudo vem do aparelho, em nome do usuário guardado, e as marcações ficam pendentes até ele entrar; o login dispara as duas sincronizações. Baixar versão e o dicionário exigem a sessão. A AppBar da leitura mostra o estado "leitura offline" e oferece o login.
- **Conexão (`Conectividade`).** Sem Wi-Fi nem dados móveis é offline na hora; com rede, `testarConexaoApi` faz um `GET` na raiz da API (5 s) e só conta como online se ela responder (Wi-Fi sem internet ou API fora do ar contam como offline). Offline, testa de novo a cada 30 s e ao voltar o app ao primeiro plano. O `main` testa antes do `runApp` e, offline, nem chama `GET /v1/configuracao-app`.
- **Aviso.** `AvisoConexao` ([`config/aviso_conexao.dart`](../../app/lib/config/aviso_conexao.dart)), no `builder` do `MaterialApp`, mostra uma faixa no topo de todas as telas enquanto estiver offline; tocar testa a conexão de novo.
- **Traduções.** `TraducaoRepositoryCache` guarda as traduções na tabela `cache`; offline (ou se a API falhar) usa as guardadas.

### Marca-texto, anotações e tags

Ficam no aparelho (secure storage, uma chave por capítulo e versão: `MarcaTextoArmazenamentoLocal` e `AnotacaoArmazenamentoLocal`) e valem com ou sem login. Com login, a `MarcacaoSincronizacao` ([`offline/marcacao_sincronizacao.dart`](../../app/lib/features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart)) as leva para a conta (`/v1/leitura-marcacao` e `/v1/leitura-tag`), para valerem em outros aparelhos.

- **Local primeiro.** A leitura recebe do `locator` os armazenamentos sincronizados (`MarcaTextoArmazenamentoSincronizado` e `AnotacaoArmazenamentoSincronizado`): gravam no aparelho e marcam o capítulo (ou as tags) como pendente em `MarcacaoPendencias` (`kReadingSyncPending`, `kReadingSyncTagsPending`).
- **Envio.** Cada capítulo pendente vai inteiro (marca-texto e anotações) num `PUT`; as duas listas vazias apagam o capítulo na API. Sem rede, sessão vencida, sem consentimento (403) ou 5xx: a pendência espera. 400: sai da fila (continua só no aparelho).
- **Recebimento.** Depois do envio, as marcações da API substituem as do aparelho nos capítulos sem pendência; capítulo que não está mais na API é apagado aqui. Quando algo muda, `versao` cresce e os ouvintes são avisados.
- **Dono.** `kReadingSyncUser` guarda o usuário das marcações do aparelho. Na primeira sincronização, o que foi feito sem login vai para a conta; se era de outro usuário, é apagado antes de receber as do novo.
- **Quando roda.** Ao abrir o app, quando a conexão volta, ao voltar ao primeiro plano, a cada gravação e ao abrir "Minhas anotações"; uma por vez.
- **Banco.** As tabelas `biblia.leitura_marcacao` e `biblia.leitura_tag` vêm de `biblia_api/files/database/leitura_marcacao.sql`.

## Proteção de rotas

O `redirect` do `GoRouter` chama `authRedirect` ([`routing/auth_guard.dart`](../../app/lib/routing/auth_guard.dart)):

- Sem login, só `/home`, `/login` e `/registro` abrem; as demais rotas (e `/`, que não tem tela) vão para `/home`.
- Sem login, com a leitura offline disponível (`AcessoOffline.disponivel`), também abrem as rotas de `kOfflineRoutes`.
- Com login, `/`, `/home` e `/login` vão para `/dashboard`.

## Traduções

[`l10n/app_localizations.dart`](../../app/lib/l10n/app_localizations.dart) carrega todas as traduções de `GET /v1/traducao` quando o app abre. Idiomas suportados: `pt-BR`, `es-ES` e `en-US`.

- `translate(chave)` procura pela `trad_chave` ou pelo texto em pt-BR, sem diferenciar maiúsculas, acentos ou espaços.
- Chave sem tradução aparece na tela como a própria chave. Isso facilita encontrar o que falta.
- Toda tradução nova precisa de script SQL. Veja [desenvolvimento.md](./desenvolvimento.md#traduções).

## Menu e ícones

A dashboard monta a `NavigationBar` com os menus de `GET /v1/menu`. Menus com filhos abrem um bottom sheet com `QuickCard`s. O ícone vem de `menu_icone`, uma chave do Material Design Icons (ex.: `book-open-variant`), resolvida em [`config/icons_map.dart`](../../app/lib/config/icons_map.dart). Os cards também usam o `IconsMap`, com um ícone do Material como reserva caso a chave não esteja mapeada. O menu de mensagens (rota `/mensagem-lista`, ou o pai dele) leva um badge com a quantidade de mensagens não lidas (`GET /v1/mensagem-usuario/nao-lidas`); veja a dashboard em [mapa.md](./mapa.md).

## Convenções

- Regras de negócio só no use case; a view nunca valida.
- Mensagens para o usuário são sempre chaves de tradução, nunca textos fixos.
- Cada card da dashboard tem viewmodel próprio, criado no `CommonRouter` e passado à `DashboardView`.
- Comentários e nomes em português, como no restante do projeto.
- Formatação: `dart format -l 120`. Lints: `flutter_lints`.

## Pontos de atenção conhecidos

- **Configuração na abertura:** a chave de criptografia e o access token vêm de `GET /v1/configuracao-app` (sem headers de acesso). Se a chamada falhar no `main`, as rotas `basicInfo` (traduções, login, registro) saem com `x-access-token` vazio; login e registro tentam ler a configuração de novo antes de criptografar a senha.
- **Hosts:** `kDesHost` é `localhost` (no emulador Android o `DioProvider` troca por `10.0.2.2`) e `kPrdHost` é um IP externo. O `DioProvider` usa `prd` em release e `des` nas demais builds.
- **HTTP sem TLS:** a API responde em `http`. O Android (a partir do 9) e o iOS (ATS) bloqueiam `http` em release sem configuração extra (`usesCleartextTraffic` / `NSAppTransportSecurity`), que hoje não existe no projeto. O ideal é servir a API em `https`.
