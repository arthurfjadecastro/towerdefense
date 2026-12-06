# Marco 1 · T7 · Leituras do combate e o registro na tela (#117) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** o jogador consegue **ler** o que está acontecendo e explicar por que perdeu (hipóteses H-02 e H-06): barras de vida em quem está ferido, aviso claro quando uma tropa leva flechada de longe, aviso de por qual rota a vida do castelo caiu, e o registro da partida disponível no fim, em texto que dá para selecionar e copiar (P0-08).

**Architecture:** a tela continua sem regra. O núcleo ganha um evento para a flechada que acerta uma unidade (hoje não sai evento disso), e a tela para de jogar os eventos fora: passa a distribuí-los para quem desenha os avisos. As barras de vida são um desenho só (um `Control` com um `_draw`), não um nó por barra. O que depende de relógio de parede (data, tempo em pausa, tempo em 2x) é medido pela tela, não pelo núcleo.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 5, 10 e 11; GDD §3.4 (feedback das vidas), §11.4 ("a tela precisa deixar claro quando uma tropa está sendo atingida de longe") e §13; roteiro de teste do Marco 1 (PR #56), seção 8.

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida; `jogo/nucleo/` não usa relógio de parede.
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo.
- Sem `MultiMesh`. Barras de vida num desenho só. Textos em português, só com caracteres comuns.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#117`.

## Review Focus

- Barra de vida some quando o dono morre ou volta à vida cheia; nenhuma barra sem dono.
- 60 inimigos e 100 unidades feridos ao mesmo tempo: o desenho das barras não cria nó por barra nem trava o quadro.
- Evento perdido: vários passos num quadro (2x) não podem engolir o aviso de flechada ou de vida perdida.
- Aviso de flechada some sozinho depois do tempo, e reaparece se a tropa for atingida de novo.
- Registro: o texto mostrado é o da partida que acabou, com as linhas da tela (data, versão, pausas) no fim; copiar falhando não quebra a tela.

---

## Task 1 · Evento de flechada em unidade (núcleo)

**Arquivos:** `jogo/nucleo/partida/evento.gd`, o ponto do núcleo em que a flecha de um inimigo chega numa unidade (leia `combate.gd` e `projeteis.gd`), teste no arquivo de testes dos arqueiros inimigos

`Evento.Tipo` ganha `UNIDADE_ATINGIDA_DE_LONGE`: `valor` = id da unidade atingida; `inimigo` = id do atirador (0 se ele já não existe); `rota` = rota do atirador. Sai uma vez por flecha que chega numa unidade do jogador. Nenhuma regra muda.

**Testes:** flecha de arqueiro inimigo chegando numa unidade emite o evento com os três campos; golpe corpo a corpo não emite; flecha da torre e de arqueiro do jogador não emitem; flecha que some no ar não emite.

## Task 2 · Barras de vida

**Arquivos:** criar `jogo/telas/partida/barras_de_vida.gd`; modificar `tela_partida.gd`; teste em `jogo/testes/telas/partida/test_barras_de_vida.gd`

```gdscript
class_name BarrasDeVida extends Control
## Uma barra pequena acima de cada unidade e de cada inimigo **ferido** (vida abaixo da cheia).
func atualizar(unidades: Array[Unidade], inimigos: Array[Inimigo], vista: VistaDoMapa, mapa: Mapa) -> void
func barras() -> Array[Dictionary]     # para os testes: { "centro": Vector2, "fracao": float, "do_jogador": bool }
```

- Um `Control` em tela cheia, que não recebe toque (`MOUSE_FILTER_IGNORE`), com um único `_draw`.
- Barra de 44 × 8 px (na base de 1080), centrada 14 px acima do topo da peça na tela; fundo escuro `Color(0, 0, 0, 0.6)`; frente verde `Color(0.3, 0.85, 0.35)` para o jogador e vermelha `Color(0.9, 0.3, 0.25)` para os inimigos, com a largura proporcional a `vida ÷ ficha.vida`.
- Só aparece para quem está ferido. Quem está com a vida cheia não tem barra (menos poluição).
- A posição do inimigo é a posição real dele (use a função de ponto do inimigo, que já considera o desvio para fora da rota).

**Testes:** ninguém ferido → nenhuma barra; uma unidade com 60 de 100 → uma barra do jogador com fração 0,6, centrada acima da posição dela na tela; um inimigo com 25 de 100 → fração 0,25, do lado inimigo; o ferido morre (sai da lista) → a barra some no próximo `atualizar`; 100 unidades e 60 inimigos feridos → 160 barras e nenhum filho criado no `Control` (`get_child_count()` não muda); vida acima da cheia ou negativa não gera barra fora de 0 a 1.

## Task 3 · Avisos: flechada de longe e vida perdida

**Arquivos:** criar `jogo/telas/partida/avisos_do_combate.gd`; modificar `tela_partida.gd`, `desenho_de_tropas.gd`; teste em `jogo/testes/telas/partida/test_avisos_do_combate.gd`

A tela passa a entregar os eventos recolhidos a cada quadro para `AvisosDoCombate.receber(eventos, partida)`, em vez de descartá-los.

- **Flechada de longe** (H-06; GDD §11.4): para cada `UNIDADE_ATINGIDA_DE_LONGE`, a tropa da unidade fica "sob flechas" por 2,0 s de tempo real (o tempo recomeça a cada nova flechada):
  - o número da tropa fica vermelho (`Color(1, 0.3, 0.25)`) e ganha o texto `Flechas!` ao lado (por exemplo `3 Flechas!`);
  - uma linha fina vermelha liga, no chão, a tropa ao atirador enquanto o aviso dura e o atirador existe (para o jogador ver **de onde** vem: "cabe ao jogador mover a tropa até ele");
  - `DesenhoDeTropas` ganha `marcar_sob_flechas(ids_das_tropas: Array[int])`.
- **Vida perdida** (H-02; GDD §3.4): para cada `INIMIGO_CHEGOU` com vidas tiradas:
  - o texto das vidas na barra do topo fica vermelho por 1,0 s;
  - no **portão** (onde a vida é tirada desde a N12, decisão #83) aparece um marcador vermelho no chão (disco de 2 u) por 1,5 s, com o texto `-1` acima, e a travessia da rota por onde ele veio (do fim da rota ao portão) pisca em vermelho pelo mesmo tempo, para dar para ver de que rota veio;
  - a tela guarda quantas vidas caíram por rota e mostra na tela de resultado uma linha `Vidas perdidas por rota: A 3, B 0, C 4` (a tela de resultado ganha essa linha no resumo).
- Os tempos dos avisos contam em tempo real (o `delta` do quadro), para durarem o mesmo em 1x e em 2x, e ficam parados em pausa.
- `AvisosDoCombate` expõe o que os testes precisam: quais tropas estão sob flechas, quais rotas estão marcadas, as linhas até os atiradores.

**Testes:** evento de flechada na unidade 2 (da tropa 1) → tropa 1 sob flechas, número vermelho com `Flechas!`, linha até o atirador; depois de 2,0 s de `_process` sem novo evento → some; nova flechada com 1,5 s decorridos → o tempo recomeça; atirador morto → a linha some e o aviso dura até o fim do tempo; em pausa o tempo não corre; `INIMIGO_CHEGOU` na rota 2 com 1 vida → vidas em vermelho por 1,0 s, marcador no portão por 1,5 s com `-1` e a travessia da rota 2 em vermelho, contador da rota 2 em 1; chegada com 0 vidas tiradas (as vidas já estavam em zero) não marca; três chegadas no mesmo quadro (vários passos em 2x) contam três; a tela de resultado mostra a linha por rota com as letras A, B e C.

## Task 4 · O registro na tela

**Arquivos:** criar `jogo/telas/partida/registro_na_tela.gd`; modificar `tela_partida.gd`, `tela_de_resultado.gd`; teste em `jogo/testes/telas/partida/test_registro_na_tela.gd`

- A tela mede o que é relógio de parede: quantas vezes e por quanto tempo houve pausa tática e pausa de menu, e por quanto tempo a partida correu em 2x (segundos reais, somando o `delta` do quadro conforme o estado do relógio).
- `RegistroNaTela.texto(partida, medidas_da_tela, versao, data) -> String`: o `partida.registro.como_texto()` e, depois de uma linha em branco, as linhas da tela:

```
versão: v0.1.0 · a1b2c3d
data: 2026-12-05 14:32
pausas táticas: 3
tempo em pausa tática em segundos: 41
pausas de menu: 1
tempo em pausa de menu em segundos: 12
tempo em 2x em segundos: 95
vidas perdidas por rota: A 3, B 0, C 4
```

  A versão vem de `Versao.atual()`; a data é passada pela tela (`Time.get_datetime_string_from_system`), para o teste poder fixar.
- Na tela de resultado, o botão `Registro da partida` (`%BotaoRegistro`) abre um painel com o texto num campo de texto só de leitura **selecionável** (`%TextoDoRegistro`), um botão `Copiar` (`%BotaoCopiarRegistro`, que chama `DisplayServer.clipboard_set`) e `Fechar`. Copiar pode falhar no celular: o texto selecionável é a saída garantida.
- Ao terminar a partida, o texto também é gravado em `user://registro_da_partida.txt` (sobrescreve o anterior). Falha ao gravar não quebra a tela.

**Testes:** as medidas: 3 pausas táticas de 2 s cada (em `_process` com delta fixo) → 3 e 6; 1 s em 2x → 1; nada conta com a partida encerrada; `texto(...)` com valores fixos devolve o registro seguido das oito linhas da tela, no formato acima; na tela de resultado, `%BotaoRegistro` abre o painel com o texto; o campo é só de leitura; `Fechar` esconde; ao terminar a partida o arquivo `user://registro_da_partida.txt` existe e contém a linha da versão (apague o arquivo no fim do teste).

## Task 5 · Dar para contar quem ataca a mesma unidade

**Arquivos:** `jogo/telas/partida/desenho_de_inimigos.gd`; teste em `jogo/testes/telas/partida/test_desenho_de_inimigos.gd`

Desde a história do bloqueio completo (decisão #64), vários inimigos podem atacar a mesma unidade e, no núcleo, ficam todos no mesmo ponto (`inimigo.pos`). Na tela o jogador vê um inimigo onde há oito e não entende por que a tropa morreu. Isto é só desenho: o núcleo não muda.

- **Espalhar quem tem a mesma presa** [C]: os inimigos fora do caminho com a mesma `presa` são desenhados em volta do ponto real, em lugares fixos por ordem de id: o primeiro no ponto; os seguintes num círculo de 0,9 u de raio em volta dele, de 60 em 60 graus (até 6); um segundo círculo de 1,8 u, de 30 em 30 graus, para os seguintes. O lugar de cada um não muda enquanto a lista de quem ataca aquela presa não mudar (quando muda, cada um vai para o lugar novo suavemente, em 0,2 s).
- **Sem salto ao sair do caminho e ao voltar:** hoje a peça do inimigo no caminho tem um deslocamento de faixa e a de fora do caminho não; a troca dá um salto de lado. A peça passa a ir de um ponto ao outro suavemente (0,2 s de tempo real), nos dois sentidos.
- Barras de vida, flechas e avisos usam o ponto **desenhado** do inimigo (o `DesenhoDeInimigos` expõe `ponto_desenhado(id) -> Vector3`), para a barra não ficar longe da peça.

**Testes:** oito inimigos com a mesma presa e o mesmo `pos` → oito peças em oito pontos diferentes, nenhum a menos de 0,5 u de outro, todos a no máximo 1,8 u do ponto real; a ordem dos lugares é a dos ids; tirando um do meio, os outros mudam para os lugares novos sem teleporte (depois de um `_process` de 0,05 s nenhum andou mais que um quarto do caminho); um inimigo que sai do caminho não muda mais que 0,3 u de posição num quadro de 0,016 s; `ponto_desenhado` devolve o ponto da peça; com 60 inimigos fora do caminho o desenho não cria nó novo por quadro.

## Task 5b · A tropa selecionada: o raio e se ela está andando

**Arquivos:** `jogo/telas/partida/selecao_de_tropa.gd`, `jogo/telas/partida/desenho_da_selecao.gd`; testes nos arquivos de teste da seleção

Pelas decisões #142, #143 e #145 (história N16), a tropa em marcha vai até o destino sem parar e não luta até chegar. O raio dela vale onde ela defende: a tela continua desenhando o raio no ponto de defesa (o destino), e passa a dizer quando a tropa ainda está a caminho.

- **Centro do raio:** sempre o ponto de defesa, que é o que `Tropa.centro_do_alcance(mapa)` devolve depois da N16. A tela não calcula nada.
- **Um círculo só, com o maior raio** (decidido no #149, opção B): `max(Tropa.alcance_de_quem_atira(), Tropa.alcance_do_corpo_a_corpo())`, como a tela já mostra hoje. Nada de malha refeita por quadro (contador, como na história T8).
- **O que ela está fazendo**, no texto da seleção, depois da composição [C]: `· andando (não luta até chegar)` quando `Tropa.situacao(mapa) == &"andando"`; parada no ponto, nada a mais. O texto aparece na faixa da seleção criada na história T8.

**Testes:** tropa parada no ponto → raio no ponto de defesa e texto sem estado; mandada para longe → o raio aparece no destino desde o primeiro quadro e não se mexe enquanto ela anda, e o texto diz `andando (não luta até chegar)`; ao chegar, o texto volta ao normal; tropa mista → um círculo só, com o raio dos arqueiros (o maior); tropa só de infantaria → um círculo com o raio do corpo a corpo; 10 quadros sem mudança não regeneram malha.

## Task 6 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. combate em andamento com barras de vida nos feridos dos dois lados;
2. uma tropa sob flechas de um arqueiro inimigo fora do raio dela: número vermelho com `Flechas!` e a linha até o atirador (monte a cena no script do PC com uma fase de teste);
3. um inimigo chegando ao castelo: o marcador vermelho no fim da rota, o `-1` e as vidas em vermelho;
4. a tela de resultado com a linha das vidas por rota e o painel do registro aberto;
4b. uma tropa de 2 infantarias no portão atacada por uma onda de 10: dá para contar quantos inimigos batem em cada unidade;
5. na web: uma partida real até perder algumas vidas, e a captura do registro aberto no fim.

Confira: as barras são legíveis sem cobrir as unidades; o aviso de flechas chama a atenção sem depender só da cor (há o texto); dá para dizer por qual rota a vida caiu; o texto do registro cabe e rola.
