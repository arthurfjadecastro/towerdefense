# Roteiro do teste do Marco 1

| Campo | Valor |
|---|---|
| Status | **Proposta, aguardando a leitura do Arthur e do John** |
| Issue | #22 |
| Quando usar | No fim do Marco 1, com a fase da praia de Troia jogável no link de teste |
| Base | GDD §2.5 e §18; hipóteses H-01 a H-15 (issues #2 a #16); decisão D7 (#31) |
| Data | 2026-12-04 |

**Papel deste arquivo:** diz quem testa o Marco 1, o que observar, o que perguntar e onde anotar. As hipóteses continuam nas issues; o critério de sucesso continua no GDD §2.5.

## 1. O que este teste responde

O Marco 1 testa o núcleo: combate, produção de tropas, economia e torre. A pergunta é a do escopo do MVP: **produzir tropas no castelo é uma decisão interessante, e não uma tarefa cansativa?**

As três hipóteses principais (prioridade L0):

| Hipótese | O que diz | Se for falsa |
|---|---|---|
| H-01 (#2) | Repor tropas é uma decisão, não uma tarefa cansativa | O núcleo muda |
| H-02 (#3) | O jogador sabe explicar por que perdeu | O pilar de clareza falha |
| H-03 (#4) | O jogador pede para jogar de novo sem sugestão | Não há vontade de voltar |

Regra do GDD §2.5: **se dois desses três sinais falharem, o núcleo muda antes de seguir.**

## 2. Quem testa

Só os produtores, **John e Arthur** (decisão D7). A testadora do GDD §18 não joga ainda; novos testadores entram no Marco 3.

Um limite a ter em mente: quem fez o jogo conhece as regras e quer que dê certo. Isso pesa mais na H-02 e na H-03. Por isso este teste serve para achar problemas, não para dar o núcleo como aprovado. A resposta completa do §2.5 vem no teste do Marco 3.

## 3. Antes de começar

- Cada um joga no **próprio celular**, pelo link do dia, em pé.
- Anote a **versão do rodapé** da tela inicial (por exemplo `v0.3.0 · a1b2c3d`). Os dois precisam testar a mesma.
- Cada um joga **sozinho**, sem o outro por perto dando dica.
- Reserve cerca de 45 minutos: duas partidas de uns 15 minutos e as perguntas.

## 4. As partidas

Cada um joga **pelo menos duas partidas inteiras**, até vencer ou perder.

| Partida | Como jogar |
|---|---|
| 1ª | Do jeito que achar melhor. Não use a aceleração 2x |
| 2ª | Livre, com aceleração se quiser |
| 3ª em diante | **Só se der vontade.** Ninguém convida. Anote se jogou e por quê (é a H-03) |

Se vencer as duas sem perder vidas, jogue uma terceira deixando uma rota sem defesa, para existir uma derrota a explicar (H-02).

## 5. O que anotar durante a partida

Quem joga não para para escrever. As anotações saem de duas fontes: o registro automático da partida (seção 8) e o que a pessoa lembra logo depois.

Logo depois de **cada partida**, antes de conversar com o outro, anote:

- Venci ou perdi, com quantas vidas.
- Em que momento senti que estava perdendo (ou que estava ganho).
- Alguma coisa que me irritou ou que não entendi.
- Alguma vez que toquei numa coisa e aconteceu outra.

## 6. As perguntas

Responda **por escrito, sozinho**, antes de ler a resposta do outro. Depois comparem.

### 6.1 Perguntas das hipóteses principais

**H-01 · Repor tropas é decisão ou tarefa?**

1. Quando você mandava uma tropa nova, estava escolhendo alguma coisa ou só repetindo? Dê um exemplo de cada, se houver.
2. Em algum momento repor tropas ficou cansativo? Em que onda?
3. Você mudou a composição da tropa ao longo da partida? O que fez você mudar?
4. Quanto usou o Repetir última tropa e os presets? Usou porque era a escolha certa ou para não ter trabalho?

O registro confere a pergunta 4: quantas compras por Repetir, quantas por preset e quantas por montagem nova.

**H-02 · Sabe explicar por que perdeu?** (só para partida perdida ou com vidas perdidas)

5. Com as suas palavras: por que você perdeu (ou perdeu vidas)?
6. Em que momento a partida virou?
7. O que você faria diferente na próxima?

Depois de responder, compare com o registro: a rota por onde os inimigos passaram e a onda em que as vidas caíram batem com a sua explicação? Se a explicação e o registro não baterem, a H-02 falhou naquela partida.

**H-03 · Quer jogar de novo sem ninguém sugerir?**

Esta não tem pergunta: é observação. Anote:

8. Depois da 2ª partida, você abriu uma 3ª por conta própria? No mesmo dia ou em outro?
9. Se não abriu, o que faltou?

### 6.2 Perguntas das outras hipóteses que o Marco 1 já mostra

| Hipótese | Pergunta | O que o registro confere |
|---|---|---|
| H-05 (#6) Bloqueio | Passou inimigo demais pelas suas tropas, ou de menos? Você entendeu por que cada um passou? | Inimigos que passaram por uma tropa, por onda |
| H-06 (#7) Flechada de longe | Quando uma tropa morreu para arqueiros, você percebeu a tempo o que estava acontecendo? | Unidades mortas por inimigo arqueiro |
| H-07 (#8) Torre | Você construiu torre? Foi escolha ou era óbvio? Daria para vencer sem ela? E só com ela? | Dano e abates por fonte (torre, cada tipo de tropa) |
| H-10 (#11) Trava da torre | A torre atacou o alvo errado alguma vez? Isso irritou? | Nada: só a resposta de quem jogou |
| H-08 (#9) Renda por tempo | Valeu mais a pena esperar o recurso juntar ou ir para o combate? | Comida e Ouro ganhos por tempo e por abate |
| H-09 (#10) Três estrelas | Perder até 3 vidas para ter três estrelas parece justo, apertado ou folgado? | Vidas no fim de cada partida |
| H-13 (#14) Quinze minutos | A partida pareceu longa, curta ou certa? | Duração de cada partida |
| H-14 (#15) Toque duplo | Você antecipou alguma onda sem querer? | Antecipações, e quantas por toque duplo |
| H-15 (#16) Pausa tática | Você usou a pausa tática? Ela decidiu alguma coisa? | Vezes e tempo em pausa tática |

Ficam fora deste teste: H-04 (#5), que tem teste próprio no greybox (#20); H-11 (#12), que depende do herói (Marco 3); H-12 (#13), que precisa de teste de carga.

### 6.3 Pergunta livre

10. Se pudesse mudar uma coisa só antes do próximo teste, o que seria?

## 7. Como fechar o teste

1. Cada um responde sozinho (seção 6).
2. Os dois comparam as respostas e os registros das partidas.
3. Para cada hipótese principal, marcam um dos três: **confirmou**, **falhou** ou **não deu para saber**.
4. O resultado de cada hipótese vai como comentário na issue dela (#2, #3, #4 e as demais que tiverem resposta), com a versão testada.
5. Veredito do Marco 1:

| Situação | O que acontece |
|---|---|
| Duas ou três das hipóteses H-01, H-02 e H-03 falharam | O núcleo muda antes de seguir (GDD §2.5). Vira pedido de resposta para os dois |
| Uma falhou | Segue para o Marco 2, com uma issue para o que falhou |
| Nenhuma falhou | Segue para o Marco 2 |

Quem decide o veredito são o Arthur e o John, juntos. Problemas achados fora das hipóteses entram como issue pelo comando `novo`.

## 8. O que o registro da partida precisa gravar

O escopo do MVP pede que o registro automático grave o que este roteiro usa (`docs/MVP_ESCOPO.md`, seção 6; P0-08). A lista é:

| Dado | Para qual hipótese |
|---|---|
| Versão do build, data e duração da partida | Todas; H-13 |
| Resultado (vitória ou derrota) e vidas no fim | H-02, H-09 |
| Vidas perdidas por onda e por rota | H-02 |
| Compras de tropa: quantas por Repetir, por preset e por montagem nova; composição de cada uma | H-01 |
| Inimigos que passaram por uma tropa sem ser bloqueados, por onda | H-05 |
| Unidades do jogador mortas, por tipo de inimigo que matou | H-06 |
| Dano e abates por fonte (torre, infantaria, arqueiro, cavalaria) | H-07 |
| Comida e Ouro ganhos por tempo, por abate e por retorno de unidade morta | H-08 |
| Antecipações de onda, e quantas por toque duplo | H-14 |
| Vezes e tempo em pausa tática; tempo em aceleração 2x | H-15 |

Se algum desses dados não puder ser gravado no Marco 1, a pergunta correspondente fica só com a resposta de quem jogou, e isso é anotado no resultado.
