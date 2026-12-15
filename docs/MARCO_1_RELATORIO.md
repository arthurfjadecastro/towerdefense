# Marco 1 · Núcleo: relatório

| Campo | Valor |
|---|---|
| Retrato de | 14/12/2026, versão em teste `57fbca9` (último commit às 02:21) |
| Link de teste | https://arthurfjadecastro.github.io/towerdefense/teste/ |
| Situação | **Em ajustes.** Jogável na versão principal desde 09/12; a versão em teste espera o teste e a homologação do Arthur e do John |
| Fontes | Issues e PRs do GitHub, comandos `metricas` e `progresso` da esteira, histórico de commits, `docs/MVP_ESCOPO.md`, `docs/ROADMAP.md`, `docs/MARCO_1_CONFERENCIA.md` |

**Papel deste arquivo:** é um retrato do Marco 1 num dia. O escopo continua no `MVP_ESCOPO.md`, as regras no GDD, o detalhe de cada item entregue no `MARCO_1_CONFERENCIA.md` e o dia a dia nas issues. Os números daqui envelhecem: o John ajustou o balanceamento quatro vezes entre a noite de 13/12 e a madrugada de 14/12.

---

## 1. Resumo

- **O núcleo está construído.** Os 11 itens do escopo do Marco 1 têm jogo e teste automático. Dois saíram por decisão do John (bandeira e presets) e um mudou de regra (a renda por tempo acabou).
- **O marco não fechou.** Falta o que o roadmap chama de ponto de ouro (b): o Arthur e o John jogarem a mesma versão, com o roteiro, e darem o veredito. Ninguém testou a versão atual num celular.
- **Entrou muito além do escopo.** Arte (mapa pintado com água animada, seis unidades animadas, três torres, flechas e impacto), toque por arrasto, junção de tropas, ordem de ataque, contra-ataque e sete pontos de torre.
- **A qualidade segurou.** 1998 testes do jogo e 820 da esteira passando, nenhuma checagem do jogo falhou em 210 execuções, nenhum bug escapou para depois da homologação.
- **O risco de agora é a versão não parar.** Foram 29 ajustes pedidos pelo John em três dias, vários desfazendo o anterior. A homologação vale para uma versão: sem um ponto de parada, o marco não fecha.

---

## 2. Linha do tempo

| Data | O que aconteceu |
|---|---|
| 24/11 | Primeiro commit do repositório |
| 01/12 | Roadmap e escopo do MVP em três marcos |
| 03/12 | Esteira de trabalho publicada (issues, etiquetas, comandos) |
| 04/12 | Decisões D1 a D11 confirmadas pelos dois; projeto Godot com link de teste |
| 05/12 a 08/12 | Construção do núcleo em 43 histórias, numa pilha de PRs |
| 09/12 | **Marco 1 entra na versão principal** (PR #187), com os sprites das unidades. Saem as sprints: a esteira vira Kanban por marcos |
| 09/12 a 10/12 | Primeiro pacote de ajustes do John: 12 histórias (tela, toque, castelo, compra de tropas, ondas em blocos, economia, balanceamento) |
| 11/12 | Ritmo da partida acelerado; bandeira fora das regras. Regra nova da esteira: dentro do marco, pedir e executar; aprovação só na release. Link de teste fixo |
| 12/12 | Mapa pintado no jogo. O John passa a pedir direto pelo celular: arrasto, ordem de ataque, contra-ataque, fila na rota, torres com arte |
| 13/12 | Arte nova das unidades, das torres e dos tiros. Junção de tropas, castelo com portão que abre, sete pontos de torre, torres 1,6 vez maiores |
| 14/12 | Balanceamento em ajuste: vida em dobro e de volta, combate distribuído entre alvos, Comida do abate |

---

## 3. Checklist do escopo

Os 11 itens de `MVP_ESCOPO.md`, seção 3. "Entregue" quer dizer: está no link de teste e tem teste automático passando. A história, o PR e os testes de cada um estão no `MARCO_1_CONFERENCIA.md`.

| # | Item do escopo | Situação | Como está hoje |
|---|---|---|---|
| 1 | Fase "praia de Troia": 3 rotas, 10 ondas, cerca de 15 min | Entregue, com mudança | 537 inimigos em blocos misturados; 60 s entre ondas; fase de 10 a 11 min; 7 pontos de torre (eram 4) |
| 2 | Inimigos fracos em 3 níveis, espelhando as 3 linhas | Entregue | Mais 2% de força por onda |
| 3 | Castelo com 20 vidas e estrelas | Entregue | A vida sai no portão; campo aberto em meia-lua na frente |
| 4 | Economia: Comida e Ouro (renda por tempo, abate, retorno de 15%) | Entregue, **regra mudou** | Sem renda por tempo. Começa com 1.229 de Comida e 750 de Ouro; o resto vem do abate e do retorno |
| 5 | Tropas: montagem de 2 a 10, compra instantânea, Repetir, presets | Entregue, **presets fora** | Painel com 10 lugares e botão Comprar tropa; Repetir carrega a última. Presets saíram por decisão do John (#221) |
| 6 | Bandeira de ponto de encontro e movimento em bloco | **Bandeira fora**; movimento entregue | A tropa comprada espera na frente do portão. Move-se por toque ou por arrasto; tropas se juntam arrastando uma sobre a outra |
| 7 | Combate completo do GDD §11 | Entregue, ampliado | Bloqueio, arqueiros, retirada e fórmula de dano. Entraram ordem de ataque, contra-ataque e combate distribuído entre alvos |
| 8 | Torre: 1 tipo, 2 flechas, pontos fixos, trava de alvo, 2 evoluções | Entregue | 2, 2 e 3 flechas; um arqueiro no topo por flecha |
| 9 | Sinalizador e antecipação de onda | Entregue | Tocar no sinalizador mostra a rota tracejada e o resumo da onda |
| 10 | Pausa de menu, pausa tática e 2x | Entregue | Pausa e velocidade na barra do topo |
| 11 | Registro automático da partida | Entregue | Inclui quadros por segundo em 1x e 2x e travadas |

### O que saiu do marco ou mudou de regra

| O quê | O que era | O que ficou | Quem decidiu |
|---|---|---|---|
| Bandeira de encontro | Tropa nova vai para a bandeira | Sem bandeira; a tropa espera no portão | John (#252). Falta dizer se sai só do Marco 1 ou do MVP (#260) |
| Presets de tropa | No painel do castelo | Fora do Marco 1; guardado como futuro (#227) | John (#221) |
| Renda por tempo | Comida e Ouro por segundo | Zero; só abate e retorno | John (#208) |
| Espera entre ondas | 75 s | 60 s (45 s foi testado e ficou duro) | John (13/12) |
| Duração da fase | Cerca de 15 min | 10 a 11 min | John (13/12) |
| Pontos de torre | 4 | 7 | John (13/12) |
| Tamanho da torre | 3, 4 e 5 u | 4,8, 6,4 e 8 u | John (13/12) |

### O que entrou sem estar no escopo

| O quê | Origem |
|---|---|
| Mapa pintado da fase, com água animada, castelo, tochas e tenda | Arthur (#255) |
| Seis unidades animadas em 8 direções: parado, andar, atacar, defender, morrer | Arthur (#197, refeitas em 13/12) |
| Três torres desenhadas, flecha por origem, voo em arco e impacto | Arthur e John (13/12) |
| Mover tropa por arrasto; juntar duas tropas | John (12/12 e 13/12) |
| Ordem de ataque com espadas cruzadas; contra-ataque a quem atira de longe | John (12/12 e 13/12) |
| Fila na rota e bloco arrumado por classe; arqueiro que atira em marcha | John (12/12) |
| Castelo com escadas e portão que abre | John (13/12) |
| Arquivo único de balanceamento | John (13/12) |

O escopo do MVP deixa arte e som fora (`MVP_ESCOPO.md`, seção 5). A arte entrou por decisão do Arthur; **som continua fora** e não existe no jogo.

---

## 4. Critérios de saída

### Pontos de ouro do roadmap

| Ponto | Situação |
|---|---|
| (a) Abrir o link no celular e jogar a praia inteira, até a tela de resultado | **Atingido** em 09/12 |
| (b) O Arthur e o John jogam a mesma versão, seguem o roteiro e dão o veredito: produzir tropas é escolha ou tarefa? | **Não feito** |

### Pronto para teste (`MVP_ESCOPO.md`, seção 6)

| Ponto | Situação |
|---|---|
| Joga-se a fase inteira no celular, sem travar | **Parcial.** A última conferência registrada num celular é a do Arthur, na versão de 09/12. O John ajusta jogando, mas da versão atual não há registro de partida nem medida de celular; do lado do agente, ela só foi vista no PC e no navegador do PC |
| Todas as regras do marco têm teste automático passando | **Sim.** 1998 testes; 7 ficam pendentes de propósito (as metas de tempo para matar, à espera do balanceamento) |
| O registro grava o que o roteiro pede | **Sim** |
| Itens do marco fechados no GitHub | **Parcial.** 43 histórias fechadas; 14 abertas à espera da release |

### Hipóteses do MVP

As 15 hipóteses (H-01 a H-15) continuam abertas e **nenhuma tem veredito**. As três principais (H-01, repor tropas é decisão; H-02, o jogador sabe por que perdeu; H-03, pede para jogar de novo) são a razão de ser do teste do marco: pelo roadmap, se uma delas cair, o Marco 2 não começa.

Duas já têm indício, sem valer como veredito:

- **H-13 (a conta de 15 minutos fecha):** a fase foi encurtada para 10 a 11 min por decisão do John.
- **H-12 (o celular aguenta a onda 10):** no navegador do PC, 58 a 64 quadros por segundo. Num celular, nunca medido.

---

## 5. Métricas

### Da esteira (`metricas --marco marco-1` e `progresso`)

| Medida | Valor |
|---|---|
| Histórias entregues | 54 de 57 (95%) |
| Histórias homologadas | 43 de 57 (75%) |
| Velocidade | 43 histórias, 80 pontos |
| Tempo de fluxo (mediana) | 70,5 horas, do começo ao fim de uma história |
| Homologação de primeira | 100% |
| Bugs escapados | 0 |
| Build verde | 100% |
| Decisões tomadas | 58 de 63 pedidos de resposta (92%); mediana de 3,5 horas para decidir |

É o primeiro marco: não há marco anterior para comparar. A conta de bugs escapados deixa de fora 2 bugs abertos sem a linha "Relacionada: #n".

### Do repositório

| Medida | Valor |
|---|---|
| Issues | 191 (123 fechadas, 68 abertas); 161 do Arthur, 30 do John |
| PRs | 78: 19 com merge, 58 fechados sem merge, 1 aberto (o do marco, #265) |
| Commits | 232 na linha do marco, 152 deles à frente da versão principal |
| Pedidos diretos no marco (desde 12/12) | 35 commits: 29 do John, 6 do Arthur |
| Código do jogo | 13.897 linhas de GDScript em 106 arquivos |
| Testes do jogo | 34.094 linhas em 135 arquivos (2,5 linhas de teste por linha de jogo) |
| Esteira | 4.019 linhas de código e 8.551 de teste; 16 skills |
| PR do marco (#265) | +22.014 e −4.956 linhas em 337 arquivos |

Os 58 PRs fechados sem merge não são trabalho perdido: são a pilha do marco e os pacotes de ajuste, que entraram consolidados em poucos PRs.

### De qualidade

| Medida | Valor |
|---|---|
| Testes do jogo | 1998 passando, 7 pendentes de propósito (eram 1549 em 06/12) |
| Testes da esteira | 820 passando |
| Checagem do jogo no GitHub | 210 execuções: 204 verdes, 6 canceladas, nenhuma falha |
| Checagem da esteira | 145 execuções, todas verdes |
| Publicação do site | 163 execuções, 1 falha (o site passou de 2 GB com 50 links de teste) |

### De desempenho

| Onde | Resultado |
|---|---|
| Navegador do PC, fase inteira | 58 quadros por segundo em 1x, 55 em 2x; 64 na onda 10 |
| Núcleo no PC, ondas 9 e 10 | 0,97 ms por passo, 61 inimigos em campo |
| Celular | **Não medido.** O registro da partida já traz os números; falta alguém jogar e mandar |

### De arte

| Frente | Como foi feita | Custo |
|---|---|---|
| Unidades, torres e tiros | PixelLab, com as pranchas do pacote Troia Arte V3 | 1.389 gerações |
| Flechas e impacto | Desenhados por roteiro | 0 |
| Mapa pintado | PixelLab, pintura projetada no chão | Não somado neste relatório |

Saldo do PixelLab em 13/12: 1.023 gerações, com renovação em 22/12.

---

## 6. Os números do jogo hoje

Versão `57fbca9`. Servem de referência para o teste; o balanceamento ainda está mudando.

| Item | Valor |
|---|---|
| Começo da partida | 1.229 de Comida, 750 de Ouro, 20 vidas |
| Espera entre ondas | 60 s |
| Renda por tempo | Nenhuma |
| Abate | 70,2% da Comida da ficha, com mais 5% por onda a partir da 7ª; 75% do Ouro |
| Retorno por unidade morta | 15% |
| Inimigos | Mais 2% de força por onda |
| Infantaria | Vida 180, ataque 18, defesa 20, 70 de Comida |
| Arqueiro | Vida 81, ataque 8,8, defesa 0, 50 de Comida |
| Cavalaria | Vida 256, ataque 20,8, defesa 25, 110 de Comida |
| Torre | Construir: 300 de Ouro, 2 flechas de 11,25, raio 6,75. Evoluções: 150 (ataque 14,25, raio 7,875) e 300 (3 flechas) |

---

## 7. Pendências

### Para fechar o marco

| # | Pendência | Com quem |
|---|---|---|
| 1 | Combinar um ponto de parada: a versão que os dois vão testar | Arthur e John |
| 2 | Jogar essa versão no celular, com o roteiro, e mandar o registro | Arthur e John |
| 3 | Homologar a release no PR do marco (#265), cada um pela sua conta | Arthur e John |
| 4 | Aprovar: a versão em teste entra na versão principal (#264) | Arthur |
| 5 | Dar o veredito do marco: produzir tropas é escolha ou tarefa? | Arthur e John |

### Decisões abertas, todas com o John

| Issue | Pergunta | O que trava |
|---|---|---|
| #256 | Tema da fase: Praia de Troia ou vale com rio | O GDD e o nome da fase |
| #257 | Ritmo: a conta era sobre o pacote ou a versão antiga | Nada; o balanceamento já andou |
| #258 | Os 40% das tropas substituem os 50% do movimento | A história do movimento (#204) |
| #259 | Como as tropas se arrumam na frente do castelo | Nada; construído em fileiras |
| #260 | A bandeira sai só do Marco 1 ou do MVP inteiro | O trecho de compra de tropas do GDD |

As #257 e #259 parecem resolvidas na prática pelos ajustes do John, mas ele não as fechou.

### O quadro de issues ficou atrás do jogo

Desde 12/12 os pedidos são executados direto e registrados em commits, não em issues. Com isso, seis issues abertas descrevem coisas que já foram pedidas e feitas, no todo ou em parte:

| Issue | Título | O que já existe no link |
|---|---|---|
| #205 | Avaliar o movimento da tropa por arrasto | Arrasto feito em 12/12 |
| #238 | Ordem de ataque | Feita em 12/12 |
| #237 | Tropa parada contra-ataca quem a ataca de longe | Feito em 12/12 e 13/12 |
| #204 | Movimento das tropas: agrupamento e velocidade | Fila na rota, bloco por classe e 40% de velocidade; a bandeira saiu |
| #167 | Luta dividida em duelos | O combate distribuído de 14/12 vai na mesma direção |
| #235 | Arqueiro só atira em inimigos da própria rota | A conferir com o John |

Cada uma precisa da palavra do John: fecha como atendida, ou diz o que ainda falta.

### Pendências conhecidas do jogo

| Pendência | Situação |
|---|---|
| Barra de vida quase invisível com o inimigo por um fio (#254) | Aberta |
| Tablet: faixas pretas dos lados (#222) | Futuro |
| Torres de nível 3 passam por cima da borda da rota | Consequência do tamanho novo; decisão do John |
| Flecha lançada a menos de um passo do alvo chega sem clarão | Aceito |
| Golpe da infantaria para o sul quase não mostra a lança | Limite da arte gerada |
| "A questão dos personagens" | O Arthur disse em 13/12 que veria depois; ainda não disse qual é |
| GDD do repositório | Ainda fala em bandeira, botão Confirmar e presets no trecho de compra de tropas |
| Escopo do MVP (#189) | Falta atualizar a duração da fase e o Favor |
| Som | Não existe; fora do MVP |

---

## 8. O que vai para os próximos marcos

### Marco 2 · Eras (planejado, sem mudança)

- 3 eras do castelo, pagas com Ouro.
- 1ª e 2ª evolução das 3 linhas de tropa, com 20% a mais de Comida por evolução.
- Bloqueio 2 na última evolução de infantaria e cavalaria.

O painel do castelo já tem a aba Evoluções, que por enquanto só diz "em breve".

### Marco 3 · MVP completo (planejado, sem mudança)

- Herói (Heitor), Favor Divino, retrato no topo da tela e tutorial dentro da fase.
- Teste completo com testadores de fora.

### Saiu do Marco 1 e ficou guardado

| Issue | O quê | Destino |
|---|---|---|
| #225 | Bandeira posicionada arrastando a partir do castelo | Futuro; depende da #260 |
| #227 | Presets de tropa por faixa de recurso | Futuro |
| #167 | Duelos dentro da rota | A decidir com o John |
| #222 | Tela de tablet | Futuro |
| #269 | Arrumação do código do cenário pintado | Futuro |
| #34 | Revisão crítica de gameplay | Futuro |
| #190, #191, #192 | Renomear o repositório, tempo de sessão, login | Futuro |

### Da esteira, ainda em `entrada`

- Limpeza automática dos links de teste (#210).
- Versionamento das releases e aviso de versão nova (#48).
- Homologação de PR sem jogo (#44, #51, #52).
- Aviso de item bloqueado há mais de 2 dias (#223).

---

## 9. Como fomos

### O que funcionou

- **Testes antes do código.** A suíte foi de zero a 1998 testes sem nenhuma checagem do jogo falhar no GitHub e sem bug escapado.
- **Decisão rápida.** 58 pedidos de resposta decididos, com mediana de 3,5 horas entre a pergunta e a decisão; 53 deles em até um dia.
- **Mudar o processo quando ele atrapalhou.** As sprints saíram em 09/12; a aprovação item a item saiu em 11/12. Depois disso o John fez 29 ajustes em três dias, pelo celular, sem esperar ninguém.
- **Um link só.** O link fixo de teste acabou com a troca de endereço a cada mudança.
- **Revisão independente.** Nas duas entregas de arte de 13/12 ela achou defeitos de verdade antes do envio (a reação a golpe que sumia na luta contínua; o clarão em flecha descartada).

### O que atrapalhou

- **A pilha de 50 PRs.** Cada um publicava 42 MB; o site passou de 2 GB e a publicação parou. Levou à limpeza dos links e, depois, ao PR único do marco com link fixo.
- **O teste do marco nunca aconteceu.** O jogo foi ajustado por impressão de quem joga, não pelo roteiro e pelo registro. O sinal está nos commits: Comida +30% e depois −10%; reforço das ondas finais posto e tirado no mesmo dia; vida em dobro e de volta em uma hora.
- **Ninguém mediu no celular** a versão atual, com mapa pintado, água animada e arte maior.
- **O quadro de issues deixou de dizer a verdade.** Com os pedidos indo direto para commits, issues antigas ficaram abertas para coisas já feitas.
- **O GDD ficou para trás** das decisões mais de uma vez.
- **Arte e regra no mesmo dia.** As torres foram refeitas duas vezes em 13/12 porque o tamanho mudou depois da primeira entrega.

### O que levar para o Marco 2

1. **Fechar o marco com o teste, não com a sensação.** Roteiro, celular, registro e veredito antes de abrir o próximo.
2. **Congelar a versão para testar.** Um aviso simples, "parei, pode testar", antes de cada rodada de homologação.
3. **Balancear com o registro.** Ele já mede dano por fonte, abates, vidas por onda e economia; dá para comparar duas versões em vez de sentir.
4. **Manter o quadro vivo.** Pedido direto que atende uma issue fecha a issue no mesmo commit.
5. **Decidir regra antes de pedir arte dela.** Tamanho, pontos e tema primeiro; desenho depois.
6. **Medir no celular cedo.** Uma partida com o registro a cada pacote grande de arte.

---

## 10. Próximos passos, em ordem

1. O John diz que parou de ajustar, ou escolhe a versão candidata.
2. O Arthur e o John jogam essa versão no celular, com o `ROTEIRO_TESTE_MARCO_1.md`, e mandam o registro.
3. Os dois homologam a release; o Arthur aprova; a versão em teste entra na versão principal.
4. O John responde aos cinco pedidos abertos e dá o destino das seis issues desatualizadas.
5. O GDD e o escopo do MVP são atualizados com o que foi decidido.
6. Fechamento do marco (`fechar-marco`): veredito das hipóteses H-01 a H-03, destino de cada issue aberta e abertura do Marco 2.
