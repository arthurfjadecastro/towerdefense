# Tutorial da esteira · Arthur e John

Como trabalhamos juntos no Tower Defense Tactics, com o Claude. Este é o único guia: se algo mudar, muda aqui.

Quatro palavras que aparecem aqui:

| Palavra | Quer dizer |
|---|---|
| Issue | Um cartão no GitHub: uma tarefa, ideia ou bug. |
| Etiqueta (label) | Uma marca colada na issue, que diz em que etapa ela está. |
| PR (pull request) | Um pedido: "o trabalho está pronto, olhem e juntem ao jogo". |
| Merge | Juntar o trabalho do PR ao jogo principal (o branch `main`). Branch é uma linha de trabalho separada. |

---

## A esteira

Há dois caminhos, conforme o pedido.

**Pedido do marco atual: o dia a dia.** O Arthur ou o John pedem no chat, por exemplo "aumente o ganho de ouro em 30%", e o Claude executa na hora (comando `ajustar`). Sem etiqueta de autorização, sem pedido de resposta e sem homologação por item. Vale igual no celular.

| # | Etapa | O que acontece |
|---|---|---|
| 1 | Pedir | O Arthur ou o John dizem no chat o que querem mudar no jogo do marco. |
| 2 | Executar | O Claude muda o teste, muda o jogo e roda os testes. Mecânica nova (uma regra que o jogo ainda não tem) ganha antes um desenho de poucas linhas, que quem pediu confirma no chat. |
| 3 | Enviar | O Claude envia para a branch do marco. Cada envio é um commit no PR do marco, que diz o que mudou e quem pediu. |
| 4 | Testes automáticos | Os testes rodam no GitHub. Passaram: o link do marco mostra a versão nova. Falharam: o link continua na versão anterior, e o Claude conserta ou desfaz. |
| 5 | Jogar | Vocês jogam no link do marco e pedem o próximo ajuste. |

**A release do marco: o fim.** Nada do marco entra na versão principal antes dela. Quando os dois acham que o marco chegou lá, o Arthur e o John jogam a última versão e cada um faz a homologação (`homologar`) no PR do marco. Com as duas positivas, o Arthur aprova (`aprovar`) e o marco entra no jogo principal (merge). Veja o roteiro 7.

**Ideia para outro marco ou para depois, e mudança na própria esteira.** Seguem as etapas de sempre:

| # | Etapa | O que acontece | Etiqueta |
|---|---|---|---|
| 1 | Entrada | Alguém conta uma ideia ou bug. Vira uma issue. | `entrada` (ou `futuro`) |
| 2 | Refinar | Escrevemos o que é e como saber que ficou pronto (critérios de aceite). | `refinando` |
| 3 | Próxima | Opcional: o Arthur ou o John marcam a issue como a próxima da fila. | `pronto-para-agente` |
| 4 | Executar | Alguém desenvolve (hoje: Arthur ou John, em sessão própria). | `em-andamento` |
| 5 | Testes automáticos | Os testes do projeto rodam sozinhos. Falhou? Volta para a etapa 4. | `testes-automaticos` |
| 6 | Homologar | Um de nós joga e responde um questionário. | `homologacao`, depois `homologado` |
| 7 | Entrar | O Arthur aprova e o trabalho entra no jogo (merge). | `aprovado-arthur` |

Um PR só pede homologação **depois** que todos os testes automáticos passam. Se a homologação disser "não", volta para a etapa 4 (etiqueta `refazer`).

### O marco e a fila

A esteira é um Kanban: uma fila de atividades, sempre andando. Não há ciclo com data para fechar.

| Palavra | Quer dizer |
|---|---|
| Marco | Um pedaço grande do jogo (1 Núcleo, 2 Eras, 3 MVP completo). O marco atual está escrito num lugar só: a seção "Marco atual" do `docs/ROADMAP.md`. Só se passa para o marco seguinte quando o "Sai quando" dele está cumprido |
| Etiqueta do marco | `marco-1`, `marco-2` ou `marco-3`. É ela que diz de qual marco é a issue |
| Branch do marco | A linha única de trabalho do marco (hoje `versao-em-teste/marco-1`). Todo pedido do marco vai para ela |
| PR do marco | O único PR do marco para a versão principal (hoje o #265). Só entra no jogo principal na release |
| Link do marco | O endereço para jogar a última versão do marco: fixo, `https://arthurfjadecastro.github.io/towerdefense/teste/`, sem o número do PR e o mesmo em todo marco. Cada envio que passa nos testes atualiza o mesmo link, e ele continua no ar depois da release, até o marco seguinte publicar |
| Release | A issue da release do marco (hoje a #264). O PR do marco fecha só ela, e os commits de ajuste citam ela |
| Fila | As issues abertas, por etapa. O `oi` mostra a linha `FILA` com quantas há em cada etapa |
| Próxima da fila | A issue que alguém marcou como a próxima a fazer. O `oi` mostra na linha `PRÓXIMA DA FILA` |

A branch, o PR, o link e a release do marco atual estão na seção "Marco atual" do `docs/ROADMAP.md`. O painel (`oi`) e o comando `testar` mostram o link e o estado da última checagem.

A fila não é porta de entrada: para mudar o jogo do marco, basta pedir no chat. A regra da próxima da fila:

1. Só entra issue aberta com `pronto-para-agente`, posta pelo Arthur ou pelo John.
2. Não entra issue `bloqueado`, nem a que depende de issue ainda aberta ("bloqueada por #n").
3. Não entram épico (`epico`) nem pedido de resposta (`decisao`).
4. Vem primeiro a de maior prioridade: P0, depois P1, P2, P3. Sem prioridade, vem por último.
5. No empate, vem a mais antiga (a de menor número).

Vale para toda issue marcada assim, do marco atual ou sem marco. Fechar um marco é raro e precisa do "ok" dos dois (comando `fechar-marco`).

---

## Regra de ouro

**Dentro do marco atual, o Arthur e o John pedem e o Claude executa na hora. A aprovação fica só na release.**

Decisão do Arthur em 11/12/2026, a pedido do John (#261).

| Quem | Pode | Não pode |
|---|---|---|
| Arthur | Pedir e executar no marco, homologar, aprovar e fazer o merge da release, aprovar mudanças na esteira | — |
| John | Pedir e executar no marco (também pelo celular), ter ideias, refinar, marcar a próxima da fila, homologar a release do marco | Aprovar e fazer merge na versão principal |
| PC 24h (quando existir) | Desenvolver a próxima da fila | Aprovar, fazer merge sozinho |

Os limites:

1. **Nada vai para a versão principal antes da release.** A release é a homologação final dos dois no PR do marco, na última versão, e o merge é só do Arthur. O merge exige a homologação positiva do Arthur e a do John, na versão atual, feitas por contas diferentes do GitHub.
2. **Mudança na própria esteira** (ferramenta, skills, documentos de processo) vai para a versão principal por PR próprio, com a aprovação do Arthur. Nesses PRs vale a regra de antes: o trabalho do John é homologado pelo Arthur.
3. **`aprovado-arthur` e `refazer` continuam do Arthur.** Postas por outra conta, são ignoradas e aparecem como alerta no menu (o `refazer` também entra por uma homologação "não"). Isso é conferido por máquina, não por confiança. A `pronto-para-agente` não é mais restrita: qualquer um dos dois pode pôr, e ninguém precisa esperar por ela para executar um pedido do marco.

### Voz final por área

Combinado em 2026-12-03: quando vocês dois discordam, a palavra final depende do assunto.

| Área | Exemplos | Voz final |
|---|---|---|
| Técnica | Godot, renderizador, ferramentas, arquitetura, build e publicação, esteira | Arthur |
| Negócio e regras do jogo | Regras e números do GDD, escopo de produto, ondas, economia, testadores | John |

Vocês continuam decidindo juntos: a voz final só desempata. Para desempatar, quem ficou com a outra opção muda a própria resposta (`responder a D10`), e o pedido fica pronto para registrar. Ela não muda quem aprova a release (sempre o Arthur). Se o Arthur pede um número ou uma regra de jogo que muda uma decisão do John, o Claude executa e avisa o John no commit. Quando o assunto mistura as duas áreas (por exemplo a D10, 2D ou 3D, que afeta arte e técnica), o Claude pergunta aos dois qual área pesa mais, em vez de supor.

### Arte nova: quem pede e quem gera

Combinado em 2026-12-18 (#296): o Arthur e o John podem pedir arte nova, e o John pede direto, sem passar pelo Arthur e sem teto de gerações.

**Arte nova** é imagem ou animação que entra no jogo como arquivo: personagem, torre, castelo, cenário, efeito desenhado. O que o jogo desenha por código (anéis, barras, linhas, poeira, partículas) não é arte nova: é pedido comum do marco (skill `ajustar`).

**Quem gera** é a sessão do Claude que tem as ferramentas do PixelLab (os nomes delas começam por `mcp__pixellab__`). Hoje só a sessão que o Arthur abre no PC dele tem. Não é o "PC 24h", que ainda não existe.

| Quem pede | Como pede | O que acontece |
|---|---|---|
| Arthur, na sessão com o PixelLab | No chat | O Claude gera na hora e envia para a branch do marco (skill `ajustar`). Sem issue. |
| John, ou qualquer sessão sem o PixelLab (nuvem, celular) | `quero uma arte`, contando o que é, onde aparece no jogo e, se tiver, uma referência (descrição, ou imagem enviada para `arte/referencias/`) | O Claude registra uma issue com o título começando por `Arte:` (skill `novo`) e não desenha nada. |

O que a sessão com o PixelLab faz com um pedido `Arte:`:

1. **Acha o pedido.** No `oi`, ela lista as issues abertas com o título começando por `Arte:` (skill `menu`). Pedido do John vale como pedido para gerar: não precisa do "ok" do Arthur.
2. **Gera e confere.** Gera no PixelLab, confere a arte no tamanho real da tela e envia para a branch do marco. O commit cita a issue `Arte:` e a da release.
3. **Responde na issue** com o link do commit e do arquivo da arte, quantas gerações gastou e o saldo que sobrou. Diz o mesmo ao Arthur no chat.
4. **Deixa a issue aberta** até quem pediu dizer que a arte serviu. Aí fecha, a pedido.

Os limites:

1. **A chave do PixelLab fica só no PC do Arthur.** A sessão na nuvem não tem o PixelLab, e isso é o combinado, não um defeito. Ela não tenta ligá-lo nem oferece isso: nada de formulário para digitar a chave, variável no ambiente da nuvem ou liberação de rede. Se alguém oferecer a chave, ela recusa e registra o pedido `Arte:`.
2. **Sem o PixelLab na sessão, o Claude não desenha no lugar:** nem por script, nem por código. Arte provisória, só se a pessoa pedir uma "provisória" com essa palavra; nesse caso ele faz a provisória (skill `ajustar`) e registra também a issue `Arte:` da arte final.
3. **Só anda com a sessão do PC do Arthur aberta.** Com ela fechada, o pedido espera na issue.
4. **Arte para outro marco ou para depois** entra como issue `Arte:` com a etiqueta `futuro` e espera o marco dela.
5. **Arte que vem com regra nova:** a regra segue o caminho de mecânica nova (skill `ajustar`); a arte, o desta seção.

---

## Primeiros passos: Arthur

Você usa o PC (Windows) e, às vezes, o celular. Faça uma vez.

| # | Passo | Como | Pronto quando |
|---|---|---|---|
| 1 | Ter o projeto | `git clone https://github.com/arthurfjadecastro/towerdefense.git` (ou `git pull`) | A pasta tem `CLAUDE.md` e `docs/` |
| 2 | Identidade dos commits | Na pasta do projeto: `git config user.name "Arthur"` | `git config user.name` mostra "Arthur" |
| 3 | GitHub CLI | Instale o `gh` e rode `gh auth login` com a sua conta | `gh auth status` mostra a sua conta |
| 4 | Python | Python 3.10 ou mais novo | `python --version` |
| 5 | Abrir no Claude Code | Abra a pasta no VS Code, no app desktop ou no terminal (`claude`). Se pedir para confiar no projeto, aceite: isso liga o aviso de início | O Claude abre sem erro |
| 6 | Dizer "oi" | Numa sessão nova | O menu aparece com o seu nome |
| 7 | **Uma vez, com o Claude: configurar o GitHub** | Diga "configurar o GitHub". O Claude mostra o que vai fazer e só aplica com o seu ok | Etiquetas e proteção do `main` criadas |

Sobre o passo 7: a configuração do GitHub (branch `main`, proteção, etiquetas e issues) **ainda não foi aplicada**. Ela será feita uma única vez, com o seu ok. Até lá, as etiquetas podem não existir, e o menu pode mostrar "GitHub indisponível" ou listas vazias. Não é erro seu.

Por que o passo 2 importa: sem ele, o resumo do dia não sabe quem fez cada commit. Em sessões na nuvem o autor aparece como "Claude"; ali o commit leva a linha `Feito-por: Arthur`.

Pelo celular você usa o mesmo caminho do John (veja abaixo), dizendo "Arthur" quando o Claude perguntar.

---

## Primeiros passos: John

Você usa **só o Claude no celular**, em sessões na nuvem. Nada de instalar programa. Este é o roteiro do seu primeiro dia, depois que a esteira estiver publicada no repositório de verdade.

### 1. Uma vez só, no navegador

| # | O que fazer | Pronto quando |
|---|---|---|
| 1 | Abra `claude.ai/customize/plugins` e ative `superpowers` e o plugin do Matt Pocock | Os dois aparecem como ativos |
| 2 | Confira que o app do Claude enxerga o repositório `arthurfjadecastro/towerdefense` | O repositório aparece na lista ao abrir uma sessão nova |

Se já estiver tudo ativo, pule.

### 2. Abrir a sessão e dizer "oi"

1. No app do Claude, abra uma sessão nova **no repositório** `towerdefense`.
2. Escreva `oi`.
3. Se o Claude perguntar "Arthur ou John?", responda `John`. Na nuvem ele não sabe quem você é, então pergunta uma vez por sessão.

### 3. O que você vai ver

```
Olá, John · Marco 1 · Núcleo
VERSÃO EM TESTE    https://arthurfjadecastro.github.io/towerdefense/teste/ · testes passando
ESPERANDO VOCÊ     2 itens
FILA               entrada 3 · refinando 13 · homologacao 5 · futuro 3
PRÓXIMA DA FILA    #7 Exportar o jogo para a web
ANDAMENTO          12 de 20 histórias do Marco 1 entregues · 9 homologadas

| Issue | Atividade | Onde fica |
|---|---|---|
| [#4](https://github.com/.../issues/4) | Responder: D10 · 2D, 2,5D ou 3D? · opções: A, B, C · recomendação: A | Agora · pedido de resposta |
| [#5](https://github.com/.../issues/5) | Responder: D11 · Versão do Godot · opções: A, B · recomendação: A | Agora · pedido de resposta |

1. Testar
2. O que está comigo
...
```

`VERSÃO EM TESTE` é o link fixo do marco (`https://arthurfjadecastro.github.io/towerdefense/teste/`) e o estado da última checagem: `testes passando`; `testes falhando: o link está na versão anterior`; `publicando`; `sem checagem da versão atual: o link pode estar na versão anterior`; `sem checagem concluída`; `estado não pôde ser buscado`. `FILA` conta as issues abertas do repositório inteiro, por etapa: as do marco atual e as sem marco. `PRÓXIMA DA FILA` é a próxima issue que o Arthur ou o John marcaram com `pronto-para-agente`; sem nenhuma marcada, ela diz `nenhuma atividade marcada (dentro do marco, é só pedir)`. Não é porta de entrada: para mudar o jogo do marco, peça no chat (veja "O que você pode dizer"). `ANDAMENTO` mostra quantas histórias do marco atual já foram entregues e quantas já foram homologadas (veja [O marco e a fila](#o-marco-e-a-fila)). É a mesma conta das barras do comando `progresso`. Entregue é a história que já foi enviada para teste: a etapa dela, na tabela de [Etiquetas](#etiquetas), é `testes-automaticos` ou uma das seguintes, ou ela já foi fechada. Homologada é a história na etapa `homologado` ou já fechada. Dentro do marco não há homologação por história, então as homologadas ficam em 0 até a release, quando as histórias do marco fecham. O comando `pendencias` tem outro bloco, `Fila do Marco N, por etapa:`. Ele lista só as issues abertas do marco atual. O que espera você vem numa tabela pronta. O que cada coluna quer dizer está em [A tabela do que espera você](#tabela-do-que-espera-voce). Os números e os nomes mudam de dia para dia; esses exemplos são pedidos de resposta, perguntas que você e o Arthur decidem.

Se não souber o que fazer, escreva `ajuda`. O Claude responde algo assim:

> Próximo passo: responder a D10 (#4) · diga "responder a D10"

### 4. Responder à D10 (e depois à D11)

1. Escreva `responder a D10`.
2. O Claude mostra a mensagem completa: a pergunta, as opções (A, B, C) e a recomendação.
3. Ele pergunta qual opção você escolhe. Diga a letra. Se quiser, deixe um comentário.
4. Ele pergunta se pode registrar ("Registro a opção B como resposta de John?"). Diga `sim`.
5. A resposta fica registrada na conta usada na sessão; o Claude recusa se a conta for de outra pessoa da equipe.
6. Faça o mesmo com `responder a D11`.

Quando você e o Arthur tiverem respondido, o Claude propõe registrar a decisão. Veja "Pedidos de resposta" mais abaixo.

### 5. O que você pode dizer

| Diga | O que acontece |
|---|---|
| `menu` ou `oi` | Mostra o seu dia e as opções |
| `pendências` | Lista o que espera por você numa tabela (Issue, Atividade, Onde fica), com links |
| `aumente o ouro em 30%` (qualquer pedido do marco, ou `ajustar`) | O Claude executa na hora, envia para a branch do marco e avisa quando o link do marco estiver atualizado |
| `tive uma ideia` (ou `novo`) | Registra como issue uma ideia para outro marco ou para depois |
| `quero uma arte` | Registra o pedido de arte numa issue `Arte:`. A sessão do PC do Arthur gera no PixelLab e responde na issue (veja "Arte nova: quem pede e quem gera") |
| `refinar o #N` | Ajuda a detalhar uma issue (nível, prioridade, tamanho) |
| `responder a D10` | Responde a um pedido |
| `testar` | Mostra o que há para jogar e o link. Começa pela versão em teste do marco: o link fixo (`…/towerdefense/teste/`, seção "Marco atual" do `docs/ROADMAP.md`) e o estado da última checagem |
| `homologar` | Conduz a homologação da release do marco (ou de um PR da esteira) e registra o resultado |
| `rastrear o #N` | Mostra de onde veio uma issue e o que a liga a outras |
| `ajuda` | Diz onde você está e o próximo passo |

O que você **não** pode fazer: `aprovar`. Por quê: o merge na versão principal é só do Arthur, na release (veja "Regra de ouro"). A etiqueta `pronto-para-agente` você pode pôr, para marcar a próxima da fila, mas nenhum pedido do marco precisa dela.

### 6. Como o seu trabalho chega ao GitHub

| O que você fez | Para onde vai |
|---|---|
| Pedido do marco (ajuste, correção, mecânica nova) | O Claude faz um commit e envia para a branch do marco. Ela tem um PR só, o PR do marco, que entra no jogo principal na release. Quando os testes do GitHub passam, o link do marco mostra a versão nova: o Claude espera essa checagem e avisa. O link está na seção "Marco atual" do `docs/ROADMAP.md`; o painel e o `testar` mostram o link e o estado da última checagem |
| Ideia, resposta a um pedido, homologação | Direto para issues e comentários no GitHub. Não precisa de PR |
| Mudança na própria esteira (ferramenta, skills, documentos de processo) | Vai para uma branch própria e vira um **PR** para o jogo principal, que o Arthur aprova. Você nunca manda nada direto para o `main` |

Na sua sessão, na nuvem, não há Godot: os testes do jogo rodam no GitHub, e o Claude espera o resultado antes de dizer que a versão está no link. Se o GitHub não deixar a sessão enviar direto para a branch do marco, o Claude envia para a branch da sessão, abre um PR para a branch do marco e junta quando os testes passarem. Você não precisa fazer nada.

Os commits dessas sessões levam a linha `Feito-por: John`, e os de pedido do marco levam também `Pedido de:` com o nome de quem pediu. É assim que o resumo e o PR do marco mostram quem fez e quem pediu o quê.

### 7. Como tirar o melhor da esteira

1. Comece todo dia com `oi`.
2. Responda primeiro os pedidos que esperam você: eles destravam o resto.
3. Para mudar o jogo do marco, peça direto no chat ("aumente o ouro em 30%"). Ideia para depois: `tive uma ideia`, em vez de mandar no WhatsApp.
4. Seja específico nos critérios de aceite: "a torre atira a cada 2 segundos" vale mais que "atira bem".
5. Teste pelo link do marco no celular e peça o próximo ajuste. A homologação (`homologar`) é na release do marco; comentário solto não vale.
6. Na dúvida, diga `ajuda`.
7. Uma coisa por mensagem.

---

## Comandos

Você pode digitar o comando (`/menu`) ou só falar as palavras.

| Comando | Palavras que ativam | Quem usa | O que faz | Escreve? |
|---|---|---|---|---|
| `menu` | oi, bom dia, e aí, menu, o que tem pra hoje | Todos | Mostra o dia e as opções numeradas | Não |
| `briefing` | briefing, o que rolou, onde estamos | Todos | Relatório completo: marco atual, o que mudou, o que testar e o que falta | Não |
| `ajustar` | ajustar, ajuste, aumente, diminua, mude, troque, deixe mais, pode mudar | Arthur e John | Executa na hora um pedido do marco atual, na branch do marco, e confere os testes do GitHub e o link | Commit e envio para a branch do marco |
| `novo` | quero adicionar, tive uma ideia, achei um bug, mudança, quero uma arte | Todos | Para outro marco, para depois ou fora do MVP: pergunta o essencial e cria a issue. Na sessão sem o PixelLab, o pedido de arte nova também entra por aqui, como issue `Arte:` | Cria issue |
| `pendencias` | pendências, o que está comigo, lista | Todos | O que espera por você, numa tabela (Issue, Atividade, Onde fica), com links | Não |
| `progresso` | progresso, como estamos no marco, em que pé estamos, barras | Todos | Barras e percentuais do marco: histórias entregues, homologação, decisões e PRs com testes verdes; mais o que falta | Não |
| `testar` | testar, o que tem pra testar, link de teste | Todos | Links para jogar e o que olhar | Não |
| `homologar` | homologar, testei o #N, homologação | Arthur e John (regra de ouro) | Conduz o questionário e registra no PR: na release do marco, os dois homologam o PR do marco; em PR da esteira, como sempre | Comentário e etiqueta |
| `aprovar` | aprovar, pode fazer merge, ok no #N | **Só o Arthur** | Aprova o PR do marco, na release, ou um PR da esteira (veja abaixo) | Etiqueta ou merge |
| `refinar` | refinar, refinar o #N, detalhar | Arthur e John | Define nível, prioridade, tamanho, pai e hipótese da issue (veja "Níveis e prioridades") | Etiquetas e vínculo de pai, só após o seu sim |
| `rastrear` | rastrear, de onde veio, o que liga o #N | Todos | Mostra de onde o item veio: hipótese, épico, história, tarefas, PR e homologação | Não |
| `metricas` | métricas, como estamos indo (sem skill própria: o Claude roda o comando a partir de `pendencias`; também aparecem ao `fechar marco`) | Todos | Velocidade, tempo de fluxo, homologação de primeira, bugs escapados e build verde | Não |
| `pedir` | preciso que o John decida, pedir decisão, pergunta para os dois | Todos | Cria um pedido de resposta (veja "Pedidos de resposta") | Cria issue |
| `responder` | responder, minha resposta é, responder a D10 | Arthur e John (cada um por si) | Registra a sua resposta num pedido; quando todos responderam, propõe registrar a decisão | Comentário; registro só após o ok |
| `scrum-master` | (entra sozinho no `menu`) | Todos | Facilita o dia: cobra pedidos, mostra o que trava e propõe o próximo passo. Nunca decide | Não |
| `ajuda` | ajuda, help, como avanço, não sei o que fazer | Todos | Diz onde você está e o próximo passo | Não |
| `fechar-marco` | fechar marco, fechar o marco, fim do marco | Todos | Fecha o marco atual e abre o seguinte (raro) | Só após o ok dos dois |

Como o `aprovar` funciona:

| Onde | O que faz |
|---|---|
| Sessão na nuvem (celular) | Só coloca a etiqueta `aprovado-arthur`. **O merge não termina ali.** Hoje ele é concluído depois, no PC do Arthur, dizendo `aprovar` de novo. A marca feita no celular pode não valer, se o GitHub não a registrar como sendo do Arthur. Nesse caso, ponha `aprovado-arthur` pelo app do GitHub ou aprove pelo PC. |
| PC do Arthur | Faz o merge (também ao repetir `aprovar` depois da marca do celular), se os testes estão verdes e a homologação vale. O seu "ok" dito na conversa conta, depois de o Claude conferir que o GitHub é a sua conta. Quando o PC 24h chegar (próximo plano), ele fará esse merge sozinho. |
| Agente do PC | Nunca aprova. |

No PR do marco, o merge exige também a homologação positiva do Arthur e a do John, na versão atual, feitas por contas diferentes do GitHub. A etiqueta `homologado` só entra com as duas.

Comandos que só leem (`menu`, `briefing`, `pendencias`, `progresso`, `testar`, `ajuda`, `rastrear`, `metricas`) nunca mudam nada no GitHub. Se o GitHub estiver fora do ar, eles avisam e mostram o resto.

`ajustar` ou `novo`? Pedido do marco atual (ajuste, correção, mudança no que está em teste) é `ajustar`: o Claude executa na hora. Ideia para outro marco, para depois ou fora do MVP é `novo`: vira issue `futuro`, que é refinada e entra num marco quando chegar a vez.

---

<a id="tabela-do-que-espera-voce"></a>

## A tabela do que espera você

O `oi` e o comando `pendencias` mostram o que espera a pessoa numa tabela pronta, montada pela esteira (o Claude mostra como veio):

| Coluna | O que é |
|---|---|
| Issue | O número, com o link para a issue, o PR ou o pedido |
| Atividade | O que a pessoa faz, começando pelo verbo, e o título. Nos pedidos, termina com as opções e a recomendação, que nunca são cortadas; o título é cortado com `…` para a célula caber em 80 caracteres |
| Onde fica | Quando, o marco e o que é, separados por ` · `. Quando: `Agora` (issue do marco atual, PRs e pedidos), `Sem marco` (issue sem a etiqueta do marco atual) ou `Futuro`. Depois `Marco N`, se a issue tem a etiqueta. Depois o que é: `PR em homologação`, `PR do marco`, `PR do John`, `PR em ajuste`, `pedido de resposta` ou a etapa da issue (`entrada`, `refinando`...). No fim, `bloqueada por #5, #6` quando depende de algo ainda aberto |

Os verbos, nesta ordem: Responder, Registrar, Resolver o conflito (pedidos); Homologar, Revisar o PR do John, Ajustar o seu PR (PRs); Decidir, Fazer (issues). Nenhum verbo libera pedido do marco: ele é executado na hora (veja "Regra de ouro"). `Revisar o PR do John` vale só para PR comum (da esteira); o PR do marco aparece como `Homologar`, para os dois, na release.

Exemplos de "Onde fica": `Agora · Marco 1 · refinando`, `Sem marco · entrada`, `Futuro`, `Agora · PR em homologação`.

A ordem é: o que é de agora, depois o sem marco, depois o futuro; dentro de cada grupo, por prioridade (P0 a P3). As issues atribuídas a você também entram, do marco atual ou não, como `Fazer`. Para o Arthur, só as que pedem ação dele (fora das etapas `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado` e `aprovado-arthur`).

No menu do `oi`, a linha `ESPERANDO VOCÊ     N itens` (ou `1 item`) conta só as linhas da tabela, e a tabela mostra no máximo 8; se houver mais, aparece `… e mais N: diga "pendências"`. O comando `pendencias` mostra todas, sem limite. Alertas (sem número) não entram na tabela: no menu saem nas linhas `ALERTA`, e nas pendências, como itens antes da tabela.

## Etiquetas

Cada issue tem **uma** etiqueta de etapa por vez.

| Etiqueta | Quer dizer | Quem coloca |
|---|---|---|
| `entrada` | Registrada, ainda não refinada | O comando `novo` |
| `futuro` | Fora da fila; fica guardada para depois | `novo`, Arthur ou John |
| `refinando` | Escrevendo o que é e os critérios | Quem refina |
| `pronto-para-agente` | Marcada como a próxima da fila. Opcional: nenhum pedido do marco espera por ela | Arthur ou John |
| `em-andamento` | Alguém está fazendo | Quem desenvolve |
| `testes-automaticos` | PR aberto, testes rodando | Quem desenvolve |
| `homologacao` | Testes verdes; esperando alguém jogar. No PR do marco, só na release. A história do marco fica aqui desde que entra no link de teste até a release: a homologação dela é a da release, não uma por história | Quem desenvolve, só com testes verdes |
| `homologado` | Homologação concluída. No PR do marco, só com a do Arthur e a do John | O comando `homologar` |
| `refazer` | Voltou para a etapa 4, com o motivo | Arthur, ou uma homologação "não" |

Tipo (independente da etapa): `ideia`, `bug`, `mudanca`, `definicao`, `hipotese`, `processo`.
Marco: `marco-1`, `marco-2`, `marco-3`.
Nível, prioridade e tamanho: veja "Níveis e prioridades" abaixo.

Sinais:

| Etiqueta | Quer dizer |
|---|---|
| `decisao` | Pedido de resposta: alguém precisa decidir (veja "Pedidos de resposta"). |
| `decidido` | O pedido foi respondido e a decisão registrada. |
| `bloqueado` | Não dá para seguir. O comentário diz o motivo. |
| `aprovado-arthur` | O Arthur aprovou o PR. Só vale se foi ele quem colocou, depois do último commit do PR. Um "não homologo" tira a etiqueta. |

---

<a id="niveis-e-prioridades"></a>

## Níveis e prioridades

Todo trabalho tem um **nível**, uma **prioridade** e, nas histórias, um **tamanho**. Isso diz o que é grande, o que é urgente e em que ordem a fila anda.

### Os três níveis

| Nível | Etiqueta | O que é | Exemplo |
|---|---|---|---|
| Épico | `epico` | Um objetivo grande, que junta várias histórias | Preparação do Marco 1 |
| História | `historia` | Algo que uma pessoa consegue ver funcionando: "Como jogador, quero… para…" | Abrir o jogo pelo link no celular |
| Tarefa | `tarefa` | Um passo pequeno de uma história | Exportar o jogo para a web |

A ordem é de cima para baixo: a tarefa fica **sob** uma história, e a história fica **sob** um épico. O épico não tem pai.

### Prioridade

| Etiqueta | Quer dizer |
|---|---|
| `P0` | Bloqueia o marco atual ou quebra o jogo |
| `P1` | Necessária para fechar o marco atual |
| `P2` | Próximo horizonte |
| `P3` | Algum dia |

A prioridade é sempre relativa ao marco atual e é revista no fechamento do marco. Entre duas issues com a mesma prioridade, vem primeiro a de número menor. É essa ordem que decide a próxima da fila (veja [O marco e a fila](#o-marco-e-a-fila)).

Hipóteses (`hipotese`) e decisões (`decisao`) são itens de gestão: ficam fora de épico, história e tarefa, então não precisam de nível, prioridade, tamanho nem pai. Só o P0 sem responsável continua valendo para elas.

### Tamanho (só nas histórias)

| Etiqueta | Quer dizer | Peso na velocidade |
|---|---|---|
| `tam-P` | Pequena | 1 |
| `tam-M` | Média | 2 |
| `tam-G` | Grande | 3 |

Se uma história parece grande demais, divida em duas.

### Uma história = um PR

Cada história vira **um** PR, que também fecha as tarefas dela. O PR cita cada issue com a sua própria palavra, por exemplo `Closes #7, closes #8, closes #9`: o GitHub só fecha o número que vem logo depois de cada `Closes`. Um PR que cita duas histórias é recusado: o Claude recusa o questionário e a homologação de um PR que cite duas histórias. Abra um PR para cada.

O PR do marco é o único que junta tudo: ele cita só a issue da release (`Closes #264` no Marco 1), cujos critérios de aceite são os da homologação final. As histórias contidas no marco são fechadas à mão, na release.

### Como refinar

Diga `refinar o #N`. O Claude pergunta, uma coisa por vez: nível, prioridade, tamanho, pai e hipótese (qual `H-xx` a issue ajuda a testar). Mostra o resumo e só grava com o seu sim. Se o pai ainda não foi refinado, ele pede para refinar o pai primeiro e não grava nada.

### Como rastrear

Diga `rastrear o #N`. O Claude mostra a árvore: a hipótese (o porquê), o épico, a história, as tarefas e o PR, com a prioridade, o tamanho e se cada um está aberto ou fechado. Serve para ver o que está solto, sem pai ou sem hipótese.

### Como ver as métricas

Diga "métricas" ou "como estamos indo": o Claude roda `python tools/esteira.py metricas --marco <Etiqueta do "Marco atual" do docs/ROADMAP.md>` (por exemplo `--marco marco-1`) e mostra os números do marco atual, desde a primeira issue dele. No `fechar marco`, antes da retrospectiva o Claude mostra velocidade, tempo de fluxo, homologação de primeira, bugs escapados e build verde, comparados com o marco anterior. "Sem dados" é normal no começo do marco.

### Como ver o progresso

Diga "progresso", "como estamos no marco" ou escolha "Como estamos no marco" no menu do "oi": o Claude roda `python tools/esteira.py progresso --pessoa <Arthur|John>` e mostra barras com percentuais (histórias do marco entregues, homologação do marco, decisões e PRs com testes verdes), seguidas do que falta entregar, dos pedidos esperando decisão e dos PRs com teste falhando. "Sem dados" quer dizer que não há o que contar (ou que o GitHub não respondeu); nenhuma barra é inventada.

### Decisões que travam histórias

Uma issue com a etiqueta `decisao` é uma pergunta que alguém precisa responder. Uma história que **depende** de uma decisão não começa antes dela. Exemplo: a D10 (o jogo será 2D, 2,5D ou 3D?) trava a história de abrir o jogo no celular, porque o projeto Godot depende da resposta. Arthur e John decidem juntos.

---

## Pedidos de resposta

Um **pedido de resposta** é uma pergunta com opções, feita a quem precisa decidir. Ele é uma issue com a etiqueta `decisao` e fica no GitHub. Pedido do marco atual não precisa de pedido de resposta: o Claude executa (veja "Regra de ouro"). O pedido de resposta é para a decisão que alguém queira registrar.

Um pedido tem sempre estas partes: pergunta, opções (A, B, C), recomendação, quem responde (Arthur, John ou os dois), a regra e, se houver, o que ele destrava.

| Regra | Quer dizer |
|---|---|
| `todos` | Todos da lista precisam responder, e a escolha tem de ser a mesma. É para decisão conjunta |
| `qualquer um` | Basta uma resposta. É para pergunta do dia a dia. Se as respostas diferem, vale a mais recente |

Em que estado um pedido pode estar:

| Estado | Quer dizer |
|---|---|
| Aguardando | Falta alguém responder |
| Em conflito | Todos responderam, mas escolheram opções diferentes. O Claude mostra as respostas lado a lado e diz de quem é a voz final pela área do assunto (veja "Voz final por área"); vocês conversam. Ele não escolhe por vocês |
| Pronto para registrar | Todos responderam a mesma opção. Falta o "ok" para registrar |
| Decidido | A decisão foi registrada e o pedido fechado, com a etiqueta `decidido` |

Como funciona:

1. **Criar:** diga `preciso que o John decida` (ou `pedir`). O Claude pergunta o essencial, mostra o pedido pronto e só cria depois do seu "sim". As histórias que dependem da resposta ganham a linha `Depende de: #n`.
2. **Responder:** cada pessoa diz `responder a D10` na sua sessão. A resposta fica na conta de quem respondeu; ninguém responde pelo outro.
3. **Registrar:** quando todos concordam, o Claude pergunta "Posso registrar a decisão?". Com o "ok", ele comenta o resultado no pedido, coloca `decidido`, fecha o pedido e avisa as histórias que dependiam dele.
4. **Escopo:** se a decisão tem código do escopo (por exemplo D10), o Claude propõe separadamente atualizar o `docs/MVP_ESCOPO.md`. É outro "ok".

Se a decisão for registrada e o último passo falhar, a decisão continua valendo; é só pedir de novo para o Claude continuar.

Uma história que depende de um pedido ainda aberto aparece no menu como "bloqueada por #n". Pedido parado há mais de 2 dias é cobrado no menu.

### O Scrum Master

Quando você diz `oi`, o Claude age como **Scrum Master**: o facilitador entre quem desenvolve e quem decide. Ele mostra o que avançou, o que está travado e por quem, os seus pedidos de resposta e uma proposta do dia. Ele **nunca decide** produto, prioridade ou escopo, e nunca responde por você. Sempre termina com uma pergunta, por exemplo "Responde agora a D10?".

---

## Roteiros

Oito situações comuns, prontas para seguir.

### 1. "Aumente o ouro em 30%" (pedido do marco)

| | |
|---|---|
| Quem | Arthur ou John, no PC ou no celular |
| O que dizer | O pedido, direto: `aumente o ganho de ouro em 30%`, `troque o nome da tropa`, `deixe a torre mais rápida`, `conserte a torre que não atira` (ou `ajustar`) |
| O que acontece | O Claude diz se é um ajuste (número, dado ou texto), uma correção (algo que não funciona como deveria) ou uma mecânica nova. Correção: ele reproduz o defeito com um teste antes de consertar. Ajuste: ele muda o teste, muda o jogo, roda os testes, faz o commit com `Pedido de: <seu nome>` e envia para a branch do marco. Mecânica nova: antes ele mostra um desenho de poucas linhas e só segue com o seu "sim". Depois espera os testes do GitHub e diz se passaram. |
| Onde olhar | O link do marco (seção "Marco atual" do `docs/ROADMAP.md`; o painel e o `testar` mostram o link e o estado da última checagem). O rodapé do jogo mostra `v<versão> · <código>`: o Claude diz qual código você deve ver. Se os testes falharam, o link continua na versão anterior e o Claude conserta ou desfaz. |

Não precisa de issue, etiqueta nem autorização. Se o pedido for para outro marco ou para depois, o Claude usa o roteiro 2 em vez deste. Pedido de arte nova tem regra própria: veja "Arte nova: quem pede e quem gera".

### 2. "Tive uma ideia"

| | |
|---|---|
| Quem | Arthur ou John |
| O que dizer | `tive uma ideia` |
| O que acontece | Se a ideia é do marco atual, o Claude propõe executar agora (roteiro 1). Senão, pergunta, uma coisa por vez: o que é, por que importa, como saber que ficou pronto. Mostra o resumo e pede confirmação. Só grava se você disser sim. |
| Onde olhar | O Claude devolve o número e o link da issue. Ela entra como `futuro` (ou `entrada`) e espera o marco dela. |

Depois, para ela entrar no trabalho:

| Passo | O que fazer |
|---|---|
| 1 | Diga `refinar o #N`: nível, prioridade, tamanho, pai e hipótese (veja "Níveis e prioridades"). |
| 2 | Uma história precisa de "Critérios de aceite". Tarefas ficam sob uma história. |
| 3 | Quando ela for do marco atual, basta pedir no chat (roteiro 1). Para marcá-la como a próxima da fila, o Arthur ou o John põem `pronto-para-agente`. |
| 4 | Para ver onde ela se encaixa, diga `rastrear o #N`. |

### 3. "Achei um bug"

| | |
|---|---|
| Quem | Arthur ou John |
| O que dizer | `achei um bug` |
| O que acontece | Bug do que está em teste no marco atual é pedido direto (roteiro 1): o Claude reproduz o defeito com um teste, conserta e envia para a branch do marco. Bug de outra coisa, ou para depois: igual à ideia, mas o tipo é `bug`. Conte o que você fez, o que esperava e o que aconteceu. |
| Onde olhar | Bug do marco: o link do marco, como no roteiro 1. Bug registrado: número e link da issue, com a etiqueta `bug`. |

### 4. "Quero que o PC desenvolva X"

Hoje o PC 24h ainda não funciona (veja a seção abaixo). Enquanto isso, quem desenvolve é você mesmo, numa sessão com o Claude. Se X é do marco atual, não precisa deste roteiro: peça no chat (roteiro 1).

| Passo | Quem | O que fazer |
|---|---|---|
| 1 | Qualquer um | Registrar com `tive uma ideia` |
| 2 | Qualquer um | Refinar: a issue precisa da seção "Critérios de aceite". Peça ao Claude: "vamos refinar a #N" (etiqueta `refinando`) |
| 3 | Arthur ou John | Colocar `pronto-para-agente`, para marcar como a próxima da fila |
| 4 | Quem desenvolve | Desenvolver com o Claude, abrir o PR citando `Closes #N` (uma palavra por issue) |

Quando o PC 24h existir, o passo 4 passa a ser dele.

### 5. "Chegou algo para testar"

| | |
|---|---|
| Quem | Na release do marco, o Arthur e o John, cada um no PR do marco. Em PR da esteira, Arthur ou John (trabalho do John: quem homologa é o Arthur) |
| O que dizer | `testar` para ver o link (o do marco, fixo, está na seção "Marco atual" do `docs/ROADMAP.md`, e o `testar` mostra também o estado da última checagem); depois `homologar` (ou `testei o #N`) |
| O que acontece | O Claude começa mostrando "Versão em teste: <código> (último commit em <data hora> Brasília)" e pergunta "Você testou essa versão?". O código curto é a versão; a hora é a do último commit. Se você testou antes dessa hora, teste de novo. Depois faz **uma pergunta por vez**: cada critério de aceite (sim, não ou parcial), como foi jogar, se funcionou no seu celular, um comentário livre e o veredito. Mostra o resumo e só registra com o seu sim. |
| Onde olhar | Um comentário no PR, com o seu nome e a data. Comentário solto no PR **não vale** como homologação. |

Os três vereditos:

| Veredito | Efeito |
|---|---|
| `homologo` | Aprovado. Etiqueta `homologado`. |
| `ressalvas` | Aprovado, mas o que incomodou vira uma nova issue. |
| `nao` | Volta para a etapa 4 (`refazer`), com o motivo. |

Depois da homologação:

| Trabalho de | Quem homologou | Falta |
|---|---|---|
| PR do marco (release) | Só um dos dois | A homologação do outro, na mesma versão |
| PR do marco (release) | Arthur e John, os dois positivos, na versão atual | O `aprovar` do Arthur no PC faz o merge |
| Arthur ou PC | Arthur | Nada: o veredito dele já vale como ok |
| Arthur ou PC | John | O ok do Arthur: `aprovar` no PC faz o merge. `aprovar` no celular só marca, e o merge fica para o PC (veja "Como o `aprovar` funciona") |
| John | Arthur | Nada: o veredito dele já vale como ok |

Se não houver testes verdes, nada disso libera. O Claude avisa.

### 6. "O PC travou"

Hoje não há PC 24h rodando, então este roteiro é para quando ele existir.

| Passo | O que fazer |
|---|---|
| 1 | Diga `pendencias` ou `menu`: o Claude mostra se há `bloqueado` ou `decisao`. |
| 2 | Leia o comentário na issue: o PC explica o que travou e a quem pergunta. |
| 3 | Se é dúvida: responda no comentário e tire a etiqueta `decisao`. |
| 4 | Se falhou 2 vezes (`bloqueado`): o Arthur olha o erro. Para tentar de novo, o Arthur coloca `refazer`. |
| 5 | Se o PC nem iniciou: o Arthur confere se o PC está ligado e a vigia rodando (veja "Problemas comuns"). |

### 7. "Fim do marco"

| | |
|---|---|
| Quem | Arthur e John (os dois dão o "ok") |
| O que dizer | `fechar marco` (a opção "Fechar o marco" aparece no menu quando o marco atual não tem issue aberta) |
| O que acontece | Primeiro a release: o PR do marco recebe `homologacao`, vocês dois jogam a última versão e homologam (roteiro 5), e o Arthur diz `aprovar` no PC; o PR do marco entra no jogo principal e fecha a issue da release, e as histórias contidas são fechadas à mão. Depois o Claude confere o "Sai quando" do marco, lista o que fechou e o que ficou aberto e mostra as métricas do marco (velocidade, tempo de fluxo, homologação de primeira, bugs escapados, build verde). Depois faz as perguntas da retrospectiva: o que atrapalhou o processo? O que aprendemos? Algum teste mudou o que achávamos? Propõe numa tabela o marco seguinte e o destino de cada issue aberta (fica, passa para o marco seguinte ou vai para `futuro`), sem executar. Quem está na sessão dá o seu ok; o do outro vem de um pedido de resposta para os dois ("Fechar o Marco N?"). Só com os dois ok ele faz o que propôs e atualiza o `docs/ROADMAP.md`. |
| Onde olhar | `docs/ROADMAP.md` (marco atual, marcos do MVP e histórico de ajustes). |

Fechar um marco é raro: o trabalho do dia a dia anda pelos pedidos no chat (roteiro 1) e pela fila.

### 8. "Uma decisão a dois"

| | |
|---|---|
| Quem | Arthur e John |
| O que dizer | Quem tem a dúvida: `preciso que o John decida` (ou `pedir`). Depois cada um: `oi` e `responder a D10` |
| O que acontece | 1) O Claude cria o pedido e mostra o link. 2) Cada um aparece em "ESPERANDO VOCÊ" no `oi` e responde pela própria sessão. 3) Se escolheram a mesma opção, o pedido fica pronto para registrar e o Claude pergunta "Posso registrar a decisão?". 4) Com o "ok", ele registra, fecha o pedido e avisa as histórias. Se escolheram opções diferentes, ele mostra as duas respostas e propõe conversar, escolher uma terceira opção ou adiar |
| Onde olhar | O pedido no GitHub (etiqueta `decisao`, depois `decidido`) |

---

## O PC 24h

**Ainda não está ativo.** Ele chega no próximo plano. Hoje o desenvolvimento é feito por Arthur e John, nas suas próprias sessões com o Claude.

O que é: um programa que roda no PC do Arthur, olha o GitHub a cada 5 minutos **sem gastar IA** e só chama o Claude quando há trabalho.

O que ele **vai fazer**:

| Ação |
|---|
| Pegar **uma** issue por vez, a próxima da fila: a marcada com `pronto-para-agente` de maior prioridade e, no empate, a mais antiga; épico e pedido de resposta não entram (veja [O marco e a fila](#o-marco-e-a-fila)) |
| Desenvolver com o processo completo: plano, testes primeiro, verificação, revisão e PR com `Closes #N` |
| Corrigir sozinho testes que falharam (até 2 tentativas) |
| Retomar o trabalho quando o Arthur ou uma homologação "não" colocar `refazer` |
| Quando houver `aprovado-arthur` do Arthur, fazer o merge no PC (hoje isso é feito pelo Arthur, dizendo `aprovar` no PC) |
| Deixar um resumo em comentário na issue, para o John ver no celular |
| Parar no limite diário de tarefas (padrão: 6) |

O que ele **nunca** fará:

| Nunca |
|---|
| Aprovar (`aprovado-arthur`), marcar `homologado` ou usar `refazer` por conta própria |
| Fazer merge sem aprovação do Arthur |
| Mexer direto no `main`, forçar envio, apagar histórico ou ler senhas |
| Tocar na pasta em que o Arthur trabalha (ele usa uma cópia só dele) |
| Obedecer comentários soltos: só etiquetas contam, e `aprovado-arthur` e `refazer` só valem postas pelo Arthur |

O PC usa a conta do Arthur no GitHub. Por isso uma trava (`TD_AGENTE=1`) faz as sessões dele recusarem aprovar, homologar, refinar, responder e registrar decisões. Os commits dele aparecem como "Agente PC".

---

## Rotina do dia

1. Abra uma sessão e diga `oi`.
2. Leia o menu (cabeçalho com o que espera você) e escolha pelo número ou por palavras.
3. Quer mudar algo no jogo do marco? Peça no chat: o Claude executa e avisa quando o link do marco atualizar. Ideia para outro marco ou para depois? `tive uma ideia`: vira issue `futuro`.
4. Travou? Coloque `bloqueado` com um comentário. Precisa de decisão? `decisao`.
5. Terminou uma mudança na esteira? Abra o PR citando a issue. Os testes rodam; depois peça `homologar`. Pedido do marco não abre PR próprio: vai para o PR do marco.

Limites para não esperar o que não existe:

| Limite | Consequência |
|---|---|
| O aviso automático de início só roda no Claude Code com o projeto aberto | No claude.ai/celular, diga `oi` ou `menu`: funciona igual |
| O "desde a sua última visita" fica guardado na sua máquina | Em outra máquina, mostra as últimas 24 horas |
| O resumo só vê o que está no Git e no GitHub | Conversa de WhatsApp só conta se virar issue ou commit |
| Ainda não há projeto Godot nem link de jogo | O menu mostra "ainda sem build". O resto funciona |

---

## Problemas comuns

| Sintoma | Causa provável | O que fazer |
|---|---|---|
| "oi" não traz o menu | Sessão retomada (não nova), ou projeto não confiado | Abra sessão nova; aceite confiar no projeto; ou diga `menu` |
| O Claude pergunta "Arthur ou John?" | Na nuvem ele não sabe quem você é | Responda; é normal |
| "GitHub indisponível" | Sem internet, ou `gh` sem login (no PC) | No PC: `gh auth login`. Na nuvem: tente de novo daqui a pouco |
| Menu sem etiquetas | A configuração do GitHub ainda não foi aplicada | O Arthur pede "configurar o GitHub" ao Claude |
| Commits como "não identificado" | Passo 2 do Arthur não feito, ou sessão na nuvem sem `Feito-por:` | `git config user.name "Arthur"`; na nuvem, o Claude coloca a linha `Feito-por:` |
| `aprovar` diz que não pode | Testes não verdes, falta homologação válida, a homologação ou a aprovação é de uma versão anterior do PR (chegou commit novo), ou você está na nuvem | Veja a mensagem; na nuvem só marca a aprovação, e o merge é feito depois no PC dizendo `aprovar` de novo |
| O PR mudou depois do seu teste | Alguém enviou algo novo depois de você testar | Abra o link de novo, teste a versão nova e homologue outra vez |
| Parei no meio | O GitHub falhou no meio do registro | Diga "homologar" de novo para o mesmo PR; repetir é seguro |
| Homologação "não vale" para o PR | Num PR da esteira com trabalho do John, quem homologou não foi o Arthur | Nesses PRs, quem homologa o trabalho do John é o Arthur. No PR do marco valem as duas |
| O merge do PR do marco é recusado | Falta a homologação de um dos dois na versão atual, chegou envio novo depois do teste, ou as duas vieram da mesma conta do GitHub | Os dois homologam a última versão, cada um com a sua conta |
| Etiqueta ignorada, com alerta no menu | Alguém sem permissão colocou `aprovado-arthur` ou `refazer` | O Arthur coloca de novo, se for o caso |
| O Claude diz que precisa de autorização para mudar o jogo do marco | Ele seguiu a regra antiga, de antes do marco livre: o painel não tem mais linha de liberação (sem nada marcado, a fila diz `nenhuma atividade marcada (dentro do marco, é só pedir)`) | Diga `ajustar` e o pedido: dentro do marco ninguém espera autorização |
| O link do marco não mudou depois do pedido | Os testes do GitHub ainda estão rodando ou falharam, ou o PR do marco está em conflito com a versão principal (aí o GitHub nem roda os testes) | Veja o estado na linha `VERSÃO EM TESTE` do painel ou no `testar` (`publicando`, `testes falhando: o link está na versão anterior`...). Com falha, o Claude conserta ou desfaz; com conflito, avise o Arthur |
| Nada acontece com `pronto-para-agente` | Ela só marca a próxima da fila, e o PC 24h ainda não existe | Peça no chat (roteiro 1) ou desenvolva numa sessão sua (roteiro 4) |
| Sem link de teste | Ainda não há projeto Godot e publicação | Será a primeira issue da esteira |

Ainda perdido? Diga `ajuda`: o Claude diz onde você está e qual é o próximo passo.

---

## Arquivos envolvidos

| Arquivo | Papel |
|---|---|
| `CLAUDE.md` | Instruções do Claude: comandos, regra de ouro e processo |
| `.claude/skills/` | Um comando por pasta (`menu`, `novo`, `homologar`...) |
| `tools/esteira/` | Os programas que falam com o GitHub |
| `.claude/hooks/briefing.py` | Coleta os dados do resumo no início da sessão |
| `.claude/briefing.json` | Quem é quem: nomes no Git e contas no GitHub |
| `docs/ROADMAP.md` | Marcos, marco atual (com a branch, o PR, o link e a release do marco), a fila e ajustes |
| `docs/MVP_ESCOPO.md` | O que entra e o que fica fora do MVP |
