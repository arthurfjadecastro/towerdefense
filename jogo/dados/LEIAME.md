Dados do jogo (valores e configurações) em arquivos e `Resource`s sem lógica de tela: não dependem de cenas nem de nós.

## Onde ajustar cada número

| Quero mudar | Arquivo |
|---|---|
| Algo para todos de uma vez (vida, ataque ou defesa de todos os inimigos ou de todas as tropas, o que o abate rende, custo das tropas, ataque, raio ou custo da torre, mínimo e máximo de unidades por tropa) | `balanceamento.tres`: multiplicadores sobre as fichas, 1 = como está na ficha |
| O ritmo e a economia da fase (vidas do castelo, estrelas, espera entre ondas, aumento por onda, recursos iniciais, renda, retorno, extra da antecipação) | `fases/<fase>.tres`, no bloco do começo, logo depois do nome |
| As ondas da fase (que inimigos, quantos, por qual rota; `duracao`: segundos até a onda seguinte, sem ela vale a espera da fase; `rota_pesada`: a rota que a tela avisa como ataque pesado) | `fases/<fase>.tres`, nos `onda_N` |
| As eras do castelo (nome, custo em Ouro, abates que pede (`abates_para_evoluir`, somados desde o começo; 0 = nenhum), segundos da obra, o que libera) | `eras/<era>.tres`; quais eras a fase usa, no `eras` do `fases/<fase>.tres` |
| O teto de tropas em campo: quantas no começo; e, por era, quantas depois de comprar a tecnologia e o Ouro dela | `teto_de_tropas` no `fases/<fase>.tres` (0 = sem teto); `teto_de_tropas` e `custo_do_teto` no `eras/<era>.tres` (0 = a era não tem essa tecnologia) |
| Até quantas unidades uma tropa pode ficar juntando outras | `limite_da_juncao` no `fases/<fase>.tres` (0 = sem limite) |
| A evolução das tropas: custo em Ouro de cada evolução e o bloqueio depois dela | `unidades/<tropa>.tres`, em `custos_das_evolucoes` e `bloqueios_das_evolucoes` |
| A vida, o ataque e a defesa de cada evolução de tropa (20% a mais que o inimigo do nível correspondente; o ataque do arqueiro, 20% a menos) | `unidades/<tropa>.tres`, em `vidas_das_evolucoes`, `ataques_das_evolucoes` e `defesas_das_evolucoes`; sem eles, a base vezes `1 + ganho_por_evolucao_de_tropa` do `fases/<fase>.tres` (sem a linha, 0,15) |
| Quanto sobe a Comida a cada evolução de tropa (+20%) | `fases/<fase>.tres`, em `aumento_de_comida_por_evolucao_de_tropa` (sem a linha, 0,2) |
| Que era uma evolução da torre exige | `torres/torre.tres` ou `torres/catapulta.tres`, no `era_exigida` do nível (0 = nenhuma; 2 = Fortificação) |
| A catapulta: dano da pedra em cada inimigo da área (`ataque_por_flecha`), raio da área (`area`), raio interno (quem está mais perto não é mirado), pedras por disparo (`flechas_por_disparo`), tempo de voo (`segundos_de_voo`) e pausa entre as pedras | `torres/catapulta.tres`; quais torres a fase oferece, em `torre` e `outras_torres` do `fases/<fase>.tres` |
| O herói (Heitor, #277): vida, ataque, defesa, bloqueio, raio, velocidade e a vida que regenera por segundo (`regeneracao_por_segundo`) | `herois/heitor.tres`; qual herói a fase usa, em `heroi` do `fases/<fase>.tres` |
| O Favor e a volta do herói: Favor no começo, renda por segundo (a partir da primeira onda), espera depois da queda e Favor para reviver (volta sozinho) | `fases/<fase>.tres` (`favor_inicial`, `renda_de_favor_por_segundo`, `segundos_para_reviver`, `favor_para_reviver`) |
| O chefe (Aquiles, #278): vida, ataque, defesa, abate, fúria (`furia_abaixo_de` e os três `_em_furia`); força e abate não crescem por onda | `inimigos/aquiles.tres`; em que onda e rota ele entra, no grupo do `aquiles` na `onda_10` do `fases/<fase>.tres` (sempre no último bloco da rota) |
| Uma unidade só (valor base) | `unidades/<tropa>.tres`, `inimigos/<inimigo>.tres`, `torres/torre.tres` ou `torres/catapulta.tres` |

O `Catalogo` (`catalogo.gd`) aplica o `balanceamento.tres` ao carregar as fichas e a fase: o jogo usa o valor da ficha vezes o multiplicador, e os números inteiros (custos, Comida e Ouro do abate) arredondam para cima.
