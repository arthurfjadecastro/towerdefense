# Marco 1 · T8 · Ajustes da terceira revisão, na tela (#152) · Plano

> História de tela da pilha do Marco 1 (épico #57). Sai da terceira revisão em dois eixos. Vem depois da N15 (que deu ao núcleo as consultas que a tela usa aqui). A lista completa dos achados está em `.superpowers/sdd/marco-1/lote3-padroes-achados.md` e `lote3-regras-achados.md` (leia os dois). Decisões marcadas [C] são do construtor.

**Goal:** a tela com um lugar só que decide o que um toque quer dizer e qual painel está aberto, sem refazer regra do núcleo, sem trabalho repetido a cada quadro; e três correções que o jogador vê: a carta cheia não parece "sem saldo", a carta diz a função da unidade, e o texto da onda não some quando há tropa selecionada.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 10; GDD §5.1, §5.5, §11.1 e §13.

## Global Constraints

- TDD para o que muda de comportamento. O que é só arrumação passa nos testes de tela que existem sem mudar valor esperado; se um teste mudar de forma, a asserção fica igual; diga no relatório.
- `jogo/telas/` não faz conta de regra nem decide regra: usa as consultas que a N15 deu ao núcleo, com estas assinaturas (confira no código antes de usar): `Partida.em_curso() -> bool`, `Partida.pedir_onda(origem: StringName = &"botao") -> StringName`, `Partida.recusa_de_pedir_onda() -> StringName`, `Partida.recusa_de_construir_torre(indice) -> StringName` e `Partida.recusa_de_evoluir_torre(indice) -> StringName` (já juntam pausa e partida encerrada à recusa de `Torres`), `Tropa.alcance_de_quem_atira() -> float` e `Tropa.alcance_do_corpo_a_corpo() -> float` (0 sem ninguém), `Tropa.centro_do_alcance(mapa) -> Vector2`, `Tropa.situacao(mapa) -> StringName` (`parada`, `andando`, `lutando_no_caminho`, `recuando`), `Composicao.motivo_de_nao_caber(unidades, ficha, saldo) -> StringName` (`&""`, `Composicao.CHEIA`, `Composicao.SEM_SALDO`, `Composicao.FICHA_INVALIDA`) e `Projetil.ponto_do_alvo` (o ponto para onde a flecha voa no passo).
- Nada é refeito por quadro sem necessidade: malha, material, texto, nó, lista ou dicionário. Cada correção disso tem um teste que conta (o molde é o `regeracoes()` do `DesenhoDeTorres`).
- `tela_partida.gd` termina **menor** do que começou, e abaixo de 450 linhas.
- Funciona em 1080 × 1920, 2340, 2520 e 1440. Conferência visual no PC e na web.
- Não mexa em `jogo/nucleo/`. Commits citam `#152`.

## Review Focus

- A prioridade do toque é a mesma de antes (tropa; ponto de torre ou torre; ordem para a selecionada; castelo; nada), agora escrita num lugar só.
- Abrir um painel fecha os outros por uma função só; um painel novo no futuro não exige mexer em quatro lugares.
- O rótulo e o estado do botão da onda, do card da torre e das cartas vêm da recusa do núcleo.
- Nenhum quadro parado (nada mudou) reescreve malha, material ou texto.
- A carta cheia e a carta sem saldo são diferentes para o olho e para o teste.

---

## Task 1 · Um lugar para o toque e um para os painéis

- Criar `jogo/telas/partida/roteador_do_toque.gd`: recebe o toque no mapa e decide, na ordem de prioridade, quem trata (seleção de tropa, torres, ordem, castelo, modo bandeira), incluindo o que hoje está repetido (o teste da barra do topo, `castelo_na_tela`). A tela só entrega o toque.
- Criar um `PainelAberto` (enum) e uma função única `abrir(qual)` / `fechar()` que cuida da exclusão entre painel do castelo, card da torre, painel da onda e modo bandeira, e de esconder ou mostrar a barra de ações. `_definir_modo`, `_abrir_o_castelo`, `_ao_abrir_o_card` e `tocar_sinalizador` passam a chamar.
- A tela usa `partida.pedir_onda(origem)` e `recusa_de_pedir_onda()` no lugar de escolher entre começar e antecipar; `partida.em_curso()` no lugar de comparar o estado.
- As ligações seguem um molde só [C]: recebem no construtor a partida, a vista e os nós que usam; expõem `tocar(...) -> bool` quando tratam toque, `atualizar()` por quadro, e avisam abertura e fechamento ao dono dos painéis. O desenho das flechas sai da ligação das torres (não é de torre) para a tela ou para um dono próprio.
- O que os quatro painéis repetem (`_atribuir`, criar botão e rótulo, margens, estilo) vai para um ajudante único (`jogo/telas/partida/pecas_de_painel.gd`).

**Testes:** os de prioridade do toque e de exclusão entre painéis que já existem passam sem mudar; um teste novo por caminho do roteador que ainda não tinha (por exemplo: toque na barra do topo em cada modo); abrir cada painel com cada outro aberto fecha o outro (matriz 4 × 4 num teste só).

## Task 2 · A tela para de refazer regra

- Card da torre: ligado ou desligado e o motivo vêm de `Partida.recusa_de_construir_torre(indice)` / `recusa_de_evoluir_torre(indice)` (mapa de recusa para texto: `sem_ouro` → `Falta Ouro`; `era_insuficiente` → `Exige a 2ª era`; `nivel_maximo` → card de nível máximo). A ligação não compara Ouro nem era.
- Seleção de tropa: o raio vem de `Tropa.alcance_de_quem_atira()` e `alcance_do_corpo_a_corpo()`, e o centro de `centro_do_alcance(mapa)`; a ligação não percorre unidades para achar raio.
- Texto do destino no painel do castelo usa `ResumoDaOnda.nome_da_rota` (ou a função que já dá a letra da rota), não `char(65 + rota)`.
- A contagem por linha na descrição da tropa não supõe três linhas fixas.

## Task 3 · Nada refeito por quadro sem necessidade

- `DesenhoDaSelecao.mostrar_raio`: guarda o último raio e centro; só mexe na malha quando o raio muda e na posição quando o centro muda. Teste com contador.
- `DesenhoDeFlechas`: usa o ponto do alvo que o núcleo grava no `Projetil`; saem os índices de inimigos e unidades montados a cada quadro.
- Textos: barra do topo, texto da onda, rótulo do botão da onda (sem criar `Premio` novo por quadro: guardar pelo passo), sinalizadores, descrição da seleção, destino e custos do painel do castelo, chave do card da torre: cada um guarda o valor de que depende e só formata quando ele muda. Um teste por caso: 10 `_process` sem mudança não refazem o texto (contador), e uma mudança refaz uma vez.
- `DesenhoDeInimigos` e `DesenhoDeTropas`: a cor e o tamanho de cada peça vêm de uma tabela montada uma vez (por linha e nível; por linha e paridade da tropa), não de conta e dicionário por peça por quadro; a posição só é gravada quando muda. `DesenhoDaBandeira` idem.
- `tela._process`: `Time.get_ticks_usec()` só no modo de carga; `recolher_eventos()` sem lista nova por quadro quando não há evento (se isso pedir mudança no núcleo, deixe e relate).

## Task 4 · O que o jogador vê

- **Carta cheia não é carta sem saldo** (GDD §5.1): com `motivo_de_nao_caber == &"sem_saldo"` a carta fica vermelha, como hoje; com `&"cheia"` fica desligada com o tom normal apagado, sem vermelho, e o alto do painel diz `Tropa 10 de 10 · cheia`.
- **Função na carta** (GDD §5.5 e §13): uma linha curta por carta, vinda de um campo novo da ficha? Não: o núcleo não muda nesta história. Use um texto da tela por linha da unidade [C]: infantaria `Linha de frente`; arqueiro `Dano à distância`; cavalaria `Reação rápida`. A carta não pode crescer: se não couber, diminua o detalhe dos atributos para uma linha (`Vida 200 · Atq 20 · Def 20`).
- **A onda continua visível com tropa selecionada** (GDD §13): o texto da seleção sai da linha da onda e vai para uma faixa própria na parte de baixo da área do mapa (no molde da `FaixaDoModo`), que não empurra nada: nem a barra do topo nem os sinalizadores mudam de lugar em nenhuma das quatro alturas. A linha da onda nunca mais é escondida.

**Testes:** carta com a tropa cheia e saldo sobrando: desligada, sem a cor vermelha, e o texto `cheia`; carta sem saldo: vermelha; as três cartas mostram a função; a altura do painel não muda; com tropa selecionada o texto da onda continua visível e igual, e a faixa da seleção mostra a composição; a faixa não cruza a barra de ações, os sinalizadores nem os painéis de baixo (com painel aberto, ela some ou sobe: fixe a regra no teste).

## Task 5 · Conferir com os olhos, no PC e na web

Capturas (PC 540 × 960 e 450 × 975; web 540 × 960), prefixo `t8_`: painel do castelo com a função nas cartas; tropa de 10 montada (cartas cheias, sem vermelho) e depois sem saldo (vermelhas); tropa selecionada com a onda visível no alto e a faixa da seleção embaixo; card da torre sem Ouro. Na web, repita a volta principal com toques de verdade (comprar, selecionar, mandar, construir torre, antecipar) para provar que o roteador não quebrou nenhum toque.
