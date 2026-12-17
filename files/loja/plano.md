O plano da Comunidade está implementado na API e no App. Ele é cobrado à parte do plano pessoal, e só quem criou a comunidade pode assiná-lo. Os testes passam e o analyze está limpo, mas nada foi executado no banco nem testado em aparelho ou nas lojas. Não fiz commits.

## Como funciona

**Planos do usuário** (com o código de produto nas lojas):

| | Grátis | Premium (`revelata_premium`) | Beta |
|---|---|---|---|
| Anotações | 100 | sem limite | sem limite |
| Capítulos com marcação | 100 | sem limite | sem limite |
| Tags | 5 | sem limite | sem limite |
| Grupos de leitura | 1 | sem limite | sem limite |
| Participantes por grupo | 10 | 100 | sem limite |
| Comunidades criadas | 1 | 5 | sem limite |
| Versões offline | 1 | sem limite | sem limite |

**Planos da comunidade** (`revelata_comunidade`):

| | Comunidade Grátis (padrão) | Comunidade Premium | Comunidade Beta |
|---|---|---|---|
| Membros | 50 | sem limite | sem limite |
| Liderança | 10 | sem limite | sem limite |

- **Ao passar do limite:** a API recusa a gravação com o erro `planoLimite`, informando o recurso e o limite. O App mostra um aviso com o botão "Ver planos", que abre "Meu plano" ou o plano da comunidade.
- **Limites conferidos no próprio aparelho:** anotações, marcações, tags e versões offline ficam primeiro no aparelho, então o App confere esses limites antes de gravar.
- **Onde aparece no App:** a tela "Meu plano" (`/planos`) e "Plano da comunidade" (`/plano-comunidade/:comuId`), aberta pelo novo item "Plano da comunidade" no menu de cada comunidade em "Minhas comunidades".
- **Usuários e comunidades que já existem** recebem Beta e Comunidade Beta, ou seja, nenhum limite.

## O que você precisa fazer

1. **Rodar os scripts no banco:**
   - Na API: `biblia_api/files/database/plano.sql`. Ele renomeia a tabela antiga `public.plano`, que não era usada, para `plano_legado`.
   - No App: `files/database/traducao_plano.sql` (traduções em pt, es e en), `menu_plano.sql` (item "Meu plano" junto de "Minhas anotações") e `funcionalidade.sql` (2 itens novos).
2. **Instalar dependências:** já adicionei `google-auth-library` e `@apple/app-store-server-library` na API, e `in_app_purchase` no App. Rode `flutter pub get` se ainda não rodou.
3. **Configurar as variáveis de ambiente da API:**
   - Google: `GOOGLE_PLAY_SERVICE_ACCOUNT`, `GOOGLE_PLAY_PACKAGE`, `GOOGLE_PUBSUB_AUDIENCE`, `GOOGLE_PUBSUB_EMAIL`.
   - Apple: `APPLE_IAP_ISSUER_ID`, `APPLE_IAP_KEY_ID`, `APPLE_IAP_PRIVATE_KEY`, `APPLE_APP_ID`, `APPLE_ROOT_CERTS`, `APPLE_BUNDLE_ID`.
4. **Criar os produtos nas lojas:**
   - **Google Play:** as assinaturas `revelata_premium` e `revelata_comunidade`, cada uma com os planos básicos `mensal` e `anual`.
   - **App Store:** `revelata_premium_mensal`/`_anual` num grupo de assinaturas, e `revelata_comunidade_mensal`/`_anual` em **outro grupo**. Se ficarem no mesmo grupo, o usuário não consegue assinar os dois planos.
   - **Avisos de cobrança das lojas:** a notificação RTDN do Google (via Pub/Sub, por push) aponta para `POST /api/v1/loja/google`. As notificações V2 da App Store apontam para `POST /api/v1/loja/apple`.
   - **Preço do Premium:** a sugestão continua R$7,90/mês e R$59,90/ano, com 7 dias de teste. O preço da Comunidade ainda está por definir.

## Uma limitação que você precisa saber

Uma mesma conta de loja (Google ou Apple) só consegue manter **uma** assinatura de comunidade por vez. Quem criou duas comunidades e quer pagar as duas precisaria de mais produtos (por exemplo `revelata_comunidade_2`). Também posso conceder o plano manualmente pela loja `manual`.

## Verificações

- **API:**
  - Os 19 testes de planos passam.
  - Na suíte completa, 14 testes falham: são as falhas que já existiam (`readonly`, `recursos`, `versiculoReacaoLeitura`).
  - `tsc`, `eslint` e `npm run docs` passam.
- **App:**
  - `flutter analyze` sem problemas.
  - Todos os 887 testes passam, incluindo 21 novos em `app/test/features/plano/plano_test.dart` e 1 novo de limites na leitura.