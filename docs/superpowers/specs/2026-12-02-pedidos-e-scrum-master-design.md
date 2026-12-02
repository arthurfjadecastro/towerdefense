# Pedidos de resposta e Scrum Master · Design

| Campo | Valor |
|---|---|
| Data | 2026-12-02 |
| Status | Aprovado pelo Arthur na conversa ("vamos, pode avançar"); itens **[decisão do construtor]** para conferência |
| Estende | `2026-12-01-esteira-design.md` e `2026-12-01-camadas-ageis-design.md` |

## 1. Intenção

Arthur e John decidem juntos muitas coisas (D10 2D/2,5D/3D, D11 versão do Godot, D1–D9 do escopo, revisões). Hoje uma pendência fica num documento e depende de alguém lembrar de perguntar. Eles querem:

1. **Pedidos de resposta reutilizáveis:** para cada assunto em aberto, a esteira sabe **de quem** precisa resposta, deixa a **mensagem pronta** para cada pessoa (pergunta, opções, recomendação) e registra cada resposta. Quando **todos os que precisam** responderem e concordarem, a decisão é registrada e o que dependia dela é destravado no roadmap. Se discordarem, o conflito é mostrado com opções.
2. **Um Scrum Master** como ponte entre o time de desenvolvimento (Claude, PC 24h) e os stakeholders (Arthur e John): no contato diário identifica, apresenta, propõe e cobra; nunca decide por eles.

**Sucesso:** nenhuma decisão fica parada por esquecimento; cada um vê, ao dizer "oi", exatamente o que só ele pode responder; a decisão chega ao roadmap sem trabalho manual.

## 2. Caminhos considerados

| | Caminho | Decisão |
|---|---|---|
| Scrum Master | **Voz da sessão principal** (definida no `CLAUDE.md` + skill `scrum-master`) | **Escolhido**: conversa direto com a pessoa e mantém o fio |
| Scrum Master | Subagente separado | Descartado: subagentes não conversam com a pessoa e perdem o contexto |
| Scrum Master | Resumo diário postado no GitHub automaticamente | Futuro (depende do PC 24h ou de agendamento); registrado em §9 |
| Onde mora o pedido | **Issue com label `decisao`** e corpo estruturado; respostas como comentários estruturados | **Escolhido**: GitHub é a fonte única, funciona no celular por REST, reusa o padrão da homologação |
| Onde mora o pedido | Arquivo no repositório | Descartado: exigiria commit e PR para cada resposta |

## 3. Pedido de resposta

Issue com labels `decisao` + prioridade (P0–P3), corpo com seções fixas:

```
## Pergunta
<uma frase>

## Opções
- A: <texto>
- B: <texto>
- C: <texto>

## Recomendação
<opção e por quê, em até 3 linhas> (ou "sem recomendação")

## Quem responde
- Arthur
- John

## Regra
todos        (ou: qualquer um)

## Destrava
#12, #15     (histórias que dependem desta decisão; opcional)
```

- **[decisão do construtor]** "Regra: todos" é o padrão (decisão conjunta). "qualquer um" serve para perguntas operacionais.
- Uma história que depende de um pedido tem no corpo a linha `Depende de: #<pedido>` (pode haver várias). O CLI `pedir --destrava` escreve essa linha nas histórias citadas.

## 4. Resposta

- Registrada como comentário com o marcador `<!-- esteira:resposta:v1 -->` e um JSON em comentário HTML (mesmo cuidado de escape da homologação): `{"pessoa", "opcao", "comentario", "quando"}`, seguido de texto legível.
- **Identidade:** como na homologação, o `autor_login` vem do autor do comentário; um login conhecido (Arthur ou John) prevalece sobre o nome declarado. **Só a equipe conta** (revisão final, R3): resposta, registro de decisão e homologação valem só se o autor for Arthur, John ou tiver `author_association` OWNER, MEMBER ou COLLABORATOR; os demais são ignorados com o aviso "Ignorei N comentário(s) de conta fora da equipe".
- Vale a **última** resposta de cada pessoa (pode mudar de ideia).
- `TD_AGENTE=1` recusa responder: o agente do PC nunca responde por um stakeholder.

## 5. Estado de um pedido (calculado, nunca editado à mão)

| Estado | Quando |
|---|---|
| Aguardando | Falta resposta de alguém da lista |
| Em conflito | Regra "todos", todos responderam, opções diferentes |
| Pronto para registrar | Regra "todos" com todos na mesma opção, ou regra "qualquer um" com uma resposta |
| Decidido | Issue fechada com o comentário de registro (§6) |

Na regra "todos", uma pessoa que **não está na lista** pode comentar, mas sua resposta não conta.

## 6. Registrar a decisão e destravar o roadmap

Quando o pedido fica "pronto para registrar", o Scrum Master **propõe** o registro na próxima conversa de qualquer um dos dois (ou de quem está na lista), mostrando a opção escolhida e o que será destravado. Com o "ok":

1. Posta o comentário de registro (`<!-- esteira:decisao:v1 -->`): opção, quem respondeu, data.
2. Aplica `decidido` e fecha a issue.
3. Em cada história de `Destrava`/`Depende de`: comenta "Decisão #n registrada: <opção>"; se não houver outra dependência aberta, a história deixa de aparecer como bloqueada.
4. Se o pedido tiver um código de decisão do escopo no título (ex.: `D10`), o Scrum Master propõe a atualização da linha correspondente do `docs/MVP_ESCOPO.md` (⚠ → ✅, opção, quem, data, link da issue) como mudança de arquivo, pelo fluxo normal (commit no PC; PR na nuvem).

**[decisão do construtor]** O registro pede "ok" mesmo quando todos concordaram: é uma escrita no GitHub, e a regra "nada sem ok" vale. Basta o "ok" de qualquer pessoa da lista.

**Conflito:** o Scrum Master mostra as respostas lado a lado, as consequências de cada opção e propõe: conversar (sugere o que perguntar), escolher uma terceira opção, ou adiar. Nunca escolhe.

## 7. Bloqueio por dependência (validação)

- Painel: uma história com `Depende de: #n` aberto aparece como **bloqueada por #n** em "Andamento" e não é oferecida ao Arthur como "pronta para autorizar".
- Alerta: `pronto-para-agente` numa história com dependência aberta → "#h foi autorizada, mas depende de #n (ainda sem decisão)".
- O PC 24h (Plano 2) nunca pega história com dependência aberta.

## 8. O Scrum Master

**Papel:** facilitador entre o time de desenvolvimento e os stakeholders. Identifica, apresenta, propõe, cobra e protege o processo. **Nunca decide** produto, prioridade ou escopo; nunca responde por um stakeholder.

| Momento | O que faz |
|---|---|
| "oi" (daily) | Em até ~25 linhas: o que avançou desde a última conversa (por pessoa e pelo PC), o que está travado e **por quem**, **os pedidos de resposta desta pessoa** com a mensagem pronta (pergunta, opções, recomendação), alertas, e uma proposta do dia (até 3 itens, priorizando o que destrava o outro) |
| Durante o dia | Ao surgir uma dúvida que só um stakeholder resolve, propõe criar um pedido (`pedir`) em vez de assumir |
| Fechamento da sprint | Conduz review (métricas e o que foi homologado), retrospectiva e planejamento da próxima sprint (o `/fechar-sprint` existente) |
| Sempre | Lembra a regra de ouro; aponta itens sem prioridade ou mal montados; avisa quando um pedido está parado há mais de 2 dias |

**Tom:** direto, em português simples, sem jargão; sempre termina com uma pergunta de ação ("Responde agora a D10?", "Por onde começamos?").

**Implementação:** seção curta "Scrum Master" no `CLAUDE.md` (papel e limites) + skill `scrum-master` (roteiro do daily e da facilitação), usada pelo `menu`. Os dados vêm do painel; o Scrum Master não inventa nada.

## 9. Fora deste desenho

- Resumo diário automático postado no GitHub (Plano 2 ou agendamento).
- Notificações por push.
- Pedidos a pessoas de fora do time.

## 10. Respostas ao revisor do desenho [decisões do construtor]

| # | Pergunta | Decisão |
|---|---|---|
| 1 | `decisao` já existe como sinal solto | Issue `decisao` **com as seções da §3** é um pedido: usa "Quem responde" e substitui a heurística do último comentário (sem duplicar no painel). Issue `decisao` **sem** essas seções mantém o comportamento antigo. No Plano 2, toda dúvida do agente vira pedido completo via `pedir` |
| 2 | Onde o painel acha os pedidos | Uma chamada `issues?labels=decisao&state=open&per_page=100`, independente de milestone. R5 já isenta `decisao` das regras de nível/tamanho/pai. "Parado há mais de 2 dias" vale para todos os pedidos abertos |
| 3 | O que é dependência aberta | Só a linha `Depende de: #n` (pode haver várias, separadas por vírgula). Vale para qualquer issue, não só pedidos. **Aberta = a issue #n está aberta**; fechada por qualquer motivo libera. O painel resolve pela lista de issues abertas que já busca, sem chamadas extras. Número que não aparece entre as abertas é tratado como fechado |
| 4 | Fonte da verdade | O GitHub. Issue aberta → estado calculado das respostas atuais e do corpo atual (editar "Quem responde" ou "Regra" recalcula; mudar de resposta antes do "ok" recalcula). Issue fechada com comentário de registro → Decidido; respostas posteriores são ignoradas. Reaberta → volta a ser calculada; o registro antigo fica como histórico. O comentário de registro grava as respostas e autores (congela) |
| 5 | Identidade e o John no celular | O John responde **pela própria sessão** (o CLI roda na nuvem, só REST). **Nunca se registra resposta de outra pessoa.** `responder` lê a conta atual (`GET user`): login conhecido diferente da pessoa declarada → recusa sem escrever. Na leitura, login conhecido prevalece sobre o declarado; login desconhecido (identidade da nuvem) **da equipe** → vale o declarado, e `responder` avisa que não confirmou a conta. O que a nuvem informa como autor será verificado no ensaio |
| 6 | Opções | `--opcao` precisa ser uma letra listada em "Opções"; texto livre vai em `--comentario`. Uma terceira opção nascida de conversa é acrescentada ao corpo do pedido (escrita, com "ok"). Respostas com letra que deixou de existir são ignoradas, com aviso |
| 7 | Escopo do registro | CLI `registrar-decisao --pedido N --pessoa X` faz §6 passos 1–3 (testável). O passo 4 (escopo) é proposta separada da skill. Se o passo 4 for recusado ou falhar, a decisão continua registrada; o Scrum Master volta a propor. Código da decisão extraído do título por `\bD(\d+)\b` |
| 8 | "Desde a última conversa" | O mecanismo existente do briefing: última visita guardada no PC; 24 h na nuvem; "desde <data>" sob pedido |
| 9 | Limite do daily | No menu, cada pedido ocupa **uma linha** ("D10 · 2D, 2,5D ou 3D? · recomendação: …"). A mensagem completa (pergunta, opções, recomendação) aparece quando a pessoa escolhe responder |
| 10 | Regra "qualquer um" com respostas diferentes | Vale a resposta mais recente entre as pessoas listadas |
| 11 | Idempotência | `registrar-decisao` recusa se já houver comentário de registro ("já registrada por X em …"). O passo 3 é retomável: antes de comentar numa história, verifica se o comentário "Decisão #n registrada" já existe |

## 11. Critérios de aceite

1. `pedir` cria a issue com as seções da §3 e grava `Depende de:` nas histórias de `--destrava`.
2. O "oi" de cada pessoa mostra os pedidos que **ela** precisa responder, com pergunta, opções e recomendação.
3. `responder` registra a resposta (identidade conferida, `TD_AGENTE` recusado) e o estado do pedido muda conforme a §5.
4. Com todos de acordo, o Scrum Master propõe o registro; com "ok", a issue fecha como `decidido` e as histórias dependentes deixam de estar bloqueadas.
5. Com respostas diferentes, o pedido fica "em conflito" e nada é registrado.
6. História com dependência aberta aparece bloqueada e não é oferecida para autorização; autorizar mesmo assim gera alerta.
7. O comportamento é exercitado no repositório de ensaio, com Arthur e John respondendo de verdade (inclusive John pelo celular).
