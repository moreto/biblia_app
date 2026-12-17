Sugiro fazer em duas etapas: primeiro a agenda com presença (MVP), depois as recorrências. Seguiria o mesmo padrão das abas da comunidade que já existem (endereços, contatos, liderança).

## Etapa 1: agenda com presença

**Quem pode fazer o quê**
- A liderança (quem está no humanograma) e quem criou a comunidade criam, editam e cancelam eventos.
- Os membros veem os eventos e respondem "Vou", "Talvez" ou "Não vou".
- Eventos marcados como públicos aparecem também para quem não é membro, na tela de detalhes da comunidade.

**Dados**
- Uma tabela `biblia.comunidade_evento` com:
  - título, descrição, início e fim (com fuso horário);
  - um endereço da comunidade ou um local livre;
  - um link opcional, para eventos online;
  - visibilidade (só membros ou público);
  - situação (ativo ou cancelado);
  - quem criou.
- Uma tabela `biblia.comunidade_evento_presenca`, com evento, usuário, resposta e data da resposta.

**No App**
- Uma aba "Eventos" na comunidade, com os próximos e os passados.
- Um card "Próximos eventos" na dashboard, juntando todas as comunidades do usuário.
- "Adicionar à agenda", que gera o arquivo do evento sem precisar de pacote novo.
- Um lembrete local antes do evento, usando o `flutter_local_notifications` que o App já tem.
- Compartilhar o evento.

**Aproveitando o que já existe**
- Ao criar o evento, a liderança pode avisar os membros pelo envio de mensagens que já existe.
- O conteúdo passa pela moderação (denúncia e filtro de termos).
- A LGPD entra na exportação e na exclusão dos dados.
- O plano da comunidade ganha um limite, por exemplo "eventos ativos": 5 no Grátis e sem limite no Premium.

## Etapa 2: eventos recorrentes e extras

- **Recorrência:** a ideia mais simples é guardar a regra (semanal, quinzenal ou mensal, até uma data) e gerar as ocorrências ao listar. Para cancelar ou alterar uma única data, entra uma tabela de exceções. Isso cobre o culto de domingo, a célula de quarta, etc.
- **Ligação com o que já existe:** um evento pode trazer um trecho bíblico com link "Ler na Bíblia", como no card de música, e pode ser ligado a um grupo de leitura.
- **Outros extras:**
  - limite de vagas, com lista de espera;
  - check-in de presença feito pela liderança;
  - um contador de eventos realizados no histórico da comunidade.

## Pontos para você decidir

1. **Aviso aos membros:** hoje o App não tem notificação push, só lembretes locais. Para avisar no momento em que o evento é criado ou cancelado, ou fica o aviso dentro do App (mensagem ou um destaque no card), ou entra push com Firebase Messaging, que é uma tarefa à parte.
2. **Quem cria os eventos:** toda a liderança ou só alguns cargos do humanograma.
3. **Eventos públicos:** se um evento público deve aparecer numa busca de eventos próximos. Isso daria para fazer com a localização (país, estado, município) que a comunidade já tem.
4. **Recorrência:** se entra já no MVP ou fica para a etapa 2. Ela é a parte mais trabalhosa.

Minha recomendação é começar pela etapa 1, sem push e sem recorrência, e com o limite no plano da comunidade. Quer que eu implemente nesse formato ou prefere ajustar algum desses pontos antes?