# Marco 1 · N9c · Retirada e luta no caminho (#116) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Última parte da etapa completa do combate. Decisões marcadas [C] são do construtor; A regra do arqueiro inimigo que não atira em quem recua é a decisão do John no pedido #66 (opção A, 2026-12-05), e o #129 (opção A) confirmou: "A tropa que recua não é atacada pelos inimigos que ela soltou; a retirada sempre funciona."

> **Depois da decisão #64 (N9a):** o inimigo corpo a corpo sem bloqueador para e ataca qualquer unidade do jogador no raio dele (a "presa"), e a N9a deixou uma regra provisória: unidade de tropa andando não serve de presa. Esta história troca essa regra provisória: a unidade de tropa andando **pode** ser presa, menos para os inimigos de `recuando_de` dessa tropa. Onde este plano diz "não o bloqueia, não o ajuda... ele não persegue arqueiro dela", leia também "ele não toma unidade dela como presa".

> **Convenções do núcleo depois da reorganização (N8c):** cada sistema recebe no construtor o que é fixo pela partida inteira e por parâmetro só o que muda a cada chamada; eventos pela classe `Eventos`; `Registro` alterado só por funções `registrar_*` e lido nos testes por `valor_de("título")`; fonte de dano é `Fonte.Tipo`; medidas de formação e de contato vêm da ficha da fase; os comandos da `Partida` passam pela função única de comando dela. Leia o código atual antes de escrever.

**Goal:** a retirada sempre funciona (GDD §11.5): os inimigos que a tropa soltou ao receber a ordem a ignoram enquanto ela recua, inclusive os arqueiros inimigos; e a tropa que anda por ordem do jogador para e luta quando encontra **outro** inimigo no trajeto, seguindo depois até o destino (GDD §5.3).

**O que já existe:** desde a história N8b, a ordem de mover solta as unidades da tropa e os inimigos que elas bloqueavam, e a unidade fora do lugar se reagrupa mais rápido. E desde o combate mínimo, tropa andando não começa bloqueio. Esta história troca essa última regra provisória pela do GDD.

**Architecture:** tudo no `Combate` e no movimento das `Tropas`. A tropa passa a saber de quem está recuando (os inimigos que soltou na última ordem), e isso vale até ela chegar ao destino. Leia o `Combate` inteiro (bloqueio, ajuda, herança, arqueiros, perseguição ao arqueiro) e o `Tropas.mover` antes de escrever.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 6, 7 e 8; GDD §5.3 e §11.5; pedido #66.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. Dano somado no passo e aplicado depois. Tempo em passos. Listas em ordem fixa.
- Nenhum número de balanceamento no código.
- Passos exatos dos testes calculados à mão, com a conta no comentário.
- Os testes das histórias anteriores continuam passando. Os que fixavam a regra provisória ("tropa andando não bloqueia", "tropa andando não atira", "ordem para o próprio ponto: o inimigo é bloqueado de novo no passo seguinte") mudam de valor: atualize-os com a regra nova e diga no relatório quais e por quê.
- O teste de carga do combate continua dentro do limite.
- Commits citam `#116`.

## Review Focus

- A retirada sempre funciona: nenhum inimigo solto volta a prender, bater ou atirar na tropa que recua, até ela chegar.
- "A não ser que outra unidade entre no raio dele": o inimigo solto pode ser bloqueado por **outra** tropa no caminho dele.
- A tropa que encontra outro inimigo no trajeto para **inteira** (controle coletivo), luta, e só volta a andar quando nenhuma unidade dela tem alvo.
- Sem retirada infinita gratuita: o intervalo de ataque continua contando (já vale); ordens repetidas a cada passo não dão dano grátis nem prendem o inimigo sem luta.
- Chegando ao destino, a tropa esquece de quem recuava: se um deles ainda estiver por perto, pode bloqueá-lo de novo.
- Nova ordem no meio da retirada: a lista de quem ela ignora cresce com os que soltar agora, e não perde os de antes.

---

## Task 1 · Os soltos e a tropa se ignoram até ela chegar

**Arquivos:** `jogo/nucleo/partida/tropa.gd`, `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/sistemas/tropas.gd`; teste em `jogo/testes/nucleo/combate/test_retirada.gd`

```gdscript
# Tropa ganha:
var recuando_de: Array[int]     # ids dos inimigos que ela soltou por ordem do jogador; vale até chegar ao destino
```

**Regras** (GDD §11.5):

- Quando a ordem solta a tropa, os ids dos inimigos que tinham vínculo com ela entram em `recuando_de`: os que alguma unidade dela bloqueava ou ajudava a bater, os que perseguiam um arqueiro dela, e os arqueiros inimigos que tinham uma unidade dela ao alcance no momento da ordem.
- Enquanto a tropa não chega ao ponto de defesa novo, vale para cada inimigo de `recuando_de`:
  - a tropa não o bloqueia, não o ajuda a bater e os arqueiros dela não atiram nele;
  - ele não toma unidade dela como presa (nem arqueiro nem outra); e, se é arqueiro inimigo, não atira em unidade dela (decisão #66).
- O inimigo solto segue a rota. Outra tropa pode bloqueá-lo normalmente.
- Quando a tropa chega ao destino (o `TROPA_CHEGOU` dela), `recuando_de` é esvaziada.
- Inimigo morto ou que chegou ao castelo sai da lista.
- Sem lentidão, ataque de oportunidade, custo ou recarga na retirada (GDD §11.5): nada disso existe, e os testes fixam que não existe.

**Testes:**

- Tropa em combate recebe ordem para um ponto 6 u adiante na mesma rota (na direção do castelo, por onde o inimigo vai passar): o inimigo solto passa por ela enquanto ela anda **e** depois, até ela chegar; ela não o prende. Calcule os passos.
- Chegando ao destino com o inimigo ainda ao alcance do ponto novo: no passo seguinte à chegada ela o bloqueia de novo.
- Ordem para o próprio ponto de defesa, com a tropa em combate: a tropa "chega" na hora (já está no ponto), a lista esvazia e o inimigo é bloqueado de novo no passo seguinte. (Esse caso já existia; confirme que continua igual e diga no teste por quê.)
- Outra tropa parada adiante bloqueia o inimigo solto.
- Arqueiro inimigo que atirava na tropa: depois da ordem para longe, para de atirar nela enquanto ela recua, mesmo com unidades dela ao alcance; segue a rota. Chegando ela ao destino dentro do alcance dele, ele volta a atirar.
- Inimigo que perseguia um arqueiro da tropa: depois da ordem, volta à rota e não persegue de novo enquanto ela recua.
- Nenhuma unidade da tropa perde vida entre a ordem e a chegada por causa dos inimigos de `recuando_de` (flechas já lançadas antes da ordem ainda chegam: GDD §11.7).
- Duas ordens seguidas, a segunda soltando outro inimigo: a lista tem os dois.
- Inimigo da lista que morre sai dela.

## Task 2 · No caminho, para e luta

**Arquivos:** `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/sistemas/tropas.gd`; teste em `jogo/testes/nucleo/combate/test_luta_no_caminho.gd`

**Regras** (GDD §5.3: "se a tropa enviada encontra um inimigo no trajeto, ela para e luta; se vencer, segue até o destino"):

- A regra provisória "tropa andando não começa bloqueio" sai. A tropa **andando** também bloqueia, ajuda e atira, com o raio medido da **posição atual** dela (ela ainda não tem ponto de defesa alcançado) [C], menos contra os inimigos de `recuando_de`.
- **A tropa em combate não anda** (controle coletivo, GDD §5.3): enquanto alguma unidade dela tem alvo (bloqueando, ajudando) ou algum arqueiro dela tem inimigo ao alcance e está atirando, a tropa fica parada onde está. Quando ninguém mais tem alvo nem inimigo ao alcance, volta a andar para o ponto de defesa.
- As unidades que saíram para lutar voltam aos lugares no bloco (com o reagrupamento) enquanto a tropa retoma a marcha.
- A tropa só "chega" (`TROPA_CHEGOU`) quando alcança o ponto de defesa.

**Testes:**

- Tropa mandada rota acima, de encontro a um inimigo que desce: quando ele entra no raio dela (medido da posição atual), ela para; uma unidade bloqueia; lutam; morto o inimigo, a tropa volta a andar e chega ao destino. Calcule o passo do encontro (velocidades somadas) e o passo da chegada.
- Enquanto luta, a posição da tropa não muda.
- Dois inimigos seguidos no trajeto: ela para duas vezes.
- Tropa de arqueiros andando: para e atira enquanto há inimigo ao alcance; depois segue.
- A tropa que **recua** de um inimigo (ele está em `recuando_de`) não para por causa dele, mas para por causa de um **outro** inimigo que encontra adiante.
- Tropa andando com inimigo fora do alcance: não para.
- Ordem nova durante a luta no caminho: solta e segue para o destino novo (a retirada vale também aqui).
- Tropa eliminada no caminho: some, e os inimigos seguem.

## Task 3 · Partidas inteiras e o desenho

- Atualize as âncoras das partidas roteirizadas que mudarem (as que têm ordem de movimento com inimigos por perto), com um comentário dizendo que mudaram na N9c por causa da luta no caminho; duas execuções continuam idênticas.
- Partida na praia: compre tropas com a bandeira no portão, comece a onda e **só então** mande as tropas rota acima: elas param, lutam e seguem; sem erro, `abates > 0`, duas execuções idênticas.
- No desenho (`docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`), seção 7: no item "Retirada", troque o texto pelo que ficou valendo (a ordem encerra o combate e solta os inimigos; a tropa e os que ela soltou se ignoram até ela chegar ao destino; no caminho, ela para e luta com outros inimigos); no item do arqueiro inimigo e de quem recua, troque a marca `[P]` por "decidido no #66"; e onde disser que tropa andando não começa bloqueio, tire. Um commit próprio para o documento.
