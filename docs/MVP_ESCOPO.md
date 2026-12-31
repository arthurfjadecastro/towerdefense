# Escopo do MVP · v1.0

| Campo | Valor |
|---|---|
| Status | **Fechado** — decisões D1 a D11 confirmadas por Arthur e John em 2026-12-03/04 (seção 4) |
| Base | GDD v0.10 §2, §18 e §19 + documento "Propostas P0" (claude.ai); desde 2026-12-16, os Marcos 2 e 3 seguem o GDD v0.11 §3 (D12) |
| Data | 2026-12-01 |
| Quem aprova | Arthur ou John (qualquer um dos dois) |

**Papel deste arquivo:** é a fonte única do **recorte** do MVP (o que entra, o que fica fora, em que ordem e como se mede). As **regras** do jogo continuam no GDD. Se os dois discordarem, o GDD vale para regra e este arquivo vale para escopo.

---

## 1. Objetivo do MVP

Responder a uma pergunta: **produzir tropas no castelo é uma decisão interessante, e não uma tarefa cansativa?** (GDD §2.5)

O MVP passa se, no teste completo, a maioria dos testadores:

1. pede para jogar de novo sem sugestão;
2. sabe explicar por que perdeu;
3. diz que repor tropas foi uma escolha, não uma obrigação.

Se dois desses sinais falharem, o núcleo muda antes de seguir (GDD §2.5).

## 2. Plataforma e forma de teste

- Godot, tela vertical, offline (GDD §2.6).
- **Build de teste:** versão web publicada no GitHub Pages a cada mudança no branch principal, aberta pelo navegador do celular; cada PR tem o seu link em `/pr-<n>/`. Só o link web nos testes; o APK Android vem quando a base estiver consolidada (D8, #47).

## 3. O que entra, por marco

O MVP é construído em 3 marcos (Propostas P0, P0-01). Cada marco termina com um teste.

### Marco 1 · Núcleo de combate e produção

| Entra | GDD |
|---|---|
| Fase "praia de Troia": 3 rotas, 10 ondas, cerca de 15 min | §2.2, §10 |
| Inimigos fracos com 3 níveis, espelhando infantaria, arqueiro e cavalaria; cada um tira 1 vida | §2.2, §12 |
| Castelo com 20 vidas, estrelas por vidas restantes | §3.4 |
| Economia: Comida e Ouro (renda por tempo, abate, retorno de 15%) | §4 |
| Tropas: montagem 2–10 unidades, compra instantânea, Repetir última tropa, presets | §5.1 |
| Movimento coletivo em bloco único | §5.2, §5.3 |
| Combate completo do §11 (raios, bloqueio, arqueiros, retirada, fórmula de dano) | §11 |
| Torre: 1 tipo, 2 flechas, pontos fixos, trava de alvo, **1ª e 2ª evolução** (D2) | §9 |
| Sinalizador e antecipação de onda | §3.1, §4.3 |
| Pausa de menu, pausa tática, aceleração 2x | §3.2 |
| Registro automático da partida para o teste | P0-08 |

**Teste do Marco 1:** só os produtores, John e Arthur (D7). **A testadora do §18 não joga ainda.**

### Marco 2 · Eras, catapulta, herói e chefe

Referências ao GDD v0.11 (D12).

| Entra | GDD v0.11 |
|---|---|
| 3 eras do castelo (Fundação, Fortificação e Conquista), pagas com Ouro, com a aba Eras e Tecnologias só com as eras | §6.4, §6.5 |
| Teto de tropas em campo: 50, 60 e 80, com a tecnologia da Fortificação (300 de Ouro) e a da Conquista (200); contador no HUD. As outras tecnologias seguem fora do MVP e aparecem na tela só com "Em breve" | §6.6 |
| Vantagem entre tropas: infantaria vence cavalaria, cavalaria vence arqueiro, arqueiro vence infantaria | §7.5 |
| 1ª e 2ª evolução das 3 linhas de tropa na própria carta, +20% de Comida por evolução; bloqueio 2 na 2ª evolução de infantaria e cavalaria | §7.6, §7.7 |
| A 2ª evolução das torres exige a Fortificação | §8.3 |
| Catapulta, segundo tipo de torre | §8 |
| Cartas de tropa com imagem, emblema, cor e três status | §7.2 |
| Heitor, sem poderes, bloqueia 2, retrato no HUD, move como tropa, sem junção, respawn de 60 s por 150 de Favor | §9.1 |
| Favor Divino: 1 por segundo, início 100, reviver 150 | §5.5 |
| Aquiles, sem poderes, como chefe na última onda; derrota imediata se chegar ao castelo | §4.4, §10.3 |
| Sinalizador mais visual na onda crítica | §4.1 |
| Som: música de base da batalha e efeitos (avisos e combate), com um botão para cada no menu de pausa | §14.1 |

**Teste do Marco 2:** o Ouro vira disputa entre torre, era e evolução?

### Marco 3 · Tutorial e venda de torre — **MVP completo**

| Entra | GDD v0.11 |
|---|---|
| Venda de torre com retorno de 30% | §8.1 |
| Tutorial com dicas dentro da fase | §14.3 |

**Teste do Marco 3:** teste completo do GDD v0.11 §3.6; entram novos testadores pontuais (D7).

## 4. Decisões incorporadas a este escopo

| # | Decisão | Valor adotado | Status |
|---|---|---|---|
| D1 | MVP em 3 marcos, teste ao fim de cada | Seção 3 | ✅ Arthur e John, 2026-12-04 (#25) |
| D2 | Evolução da torre entra no MVP | 1ª e 2ª, Marco 1 | ✅ Arthur e John, 2026-12-04 (#26) |
| D3 | Valor dos níveis do inimigo fraco no orçamento de ondas | **1 / 2 / 3 pontos** | ✅ Arthur e John, 2026-12-04 (#27) |
| D4 | Espera entre ondas | 75 s fixos no 1º teste; **60 s** desde 2026-12-12 (partida mais curta, ~10 min; 45 s foi testado e ficou duro demais) | ✅ Arthur e John, 2026-12-04 (#28); 60 s: ✅ John, 2026-12-12 (#264) |
| D5 | Bandeira | **Revogada:** a bandeira de ponto de encontro sai do MVP; a tropa comprada para na frente do castelo | ✅ John, 2026-12-23 (#260); antes: Arthur e John, 2026-12-04 (#29) |
| D6 | Comandos durante a espera | Todos liberados: todo comando vale em tempo de partida, com ou sem onda ativa. A pausa só deixa ver o mapa e o HUD, sem ação do jogador | ✅ Arthur e John, 2026-12-04 (#30) |
| D7 | Testadores | Marco 1: só os produtores (John e Arthur); Marco 3: entram novos testadores pontuais | ✅ Arthur e John, 2026-12-04 (#31) |
| D8 | Build de teste | Web no GitHub Pages, só o link web nos testes; APK quando a base estiver consolidada | ✅ Arthur e John, 2026-12-04 (#32, #47) |
| D9 | Metas de status (tempo para matar) | Referência: 5 a 7 s para matar no caso base (infantaria contra inimigo fraco nível 1); demais casos na #21 | ✅ John, 2026-12-04 (#33) |
| D10 | Perspectiva do jogo: 2D, 2,5D ou 3D | **2,5D**: cenário 3D com personagens 2D ou câmera inclinada; migração para 3D possível depois | ✅ Arthur e John, 2026-12-04 (#23) |
| D11 | Versão do Godot e renderizador | **Godot 4.7.2 estável + Compatibility** (o link no celular, web, exige o Compatibility); migrar para a 4.8 quando sair estável | ✅ Arthur e John, 2026-12-04 (#24) |
| D12 | Marcos 2 e 3 pelo GDD v0.11 | Herói, retrato no HUD e Favor passam do Marco 3 para o Marco 2, junto com catapulta, chefe Aquiles e cartas novas; venda de torre no Marco 3 (#271, #281) | ✅ John, 2026-12-15 (refinamento do Marco 2) |
| D13 | Teto de tropas em campo entra no MVP | 50 no começo; 60 e 80 com a tecnologia de cada era (300 e 200 de Ouro; a última dava 70 até 31/12/2026, e custava 500 até 28/12/2026 e 300 até 29/12/2026) | ✅ John, 2026-12-26 (#284) |
| D14 | Vantagem entre tropas entra no MVP | +50% de ataque contra quem se vence e −40% contra quem vence, dos dois lados; fora Heitor, Aquiles e torres | ✅ John, 2026-12-26 (#284) |
| D15 | Som entra no MVP, em pacote pequeno | Música de base da batalha e efeitos separados (avisos, combate e, desde 27/12/2026, a voz das tropas e do herói e o toque no castelo e nas torres), cada um com o seu botão; sons dos botões e música do menu seguem fora | ✅ John, 2026-12-26 (#284) |
| D16 | Versão âncora do equilíbrio | **`3787f47`** (`v0.1.0 · 3787f47`): é o padrão para comparar toda mudança de equilíbrio e a versão para onde voltar se uma mudança não agradar. Partida de referência (2026-12-29): vitória, 3 estrelas, 20 vidas, 9 min 46 s, 832 abates, 36 compras de tropa, 259 unidades perdidas, eras II e III, limite de 70, as 6 evoluções de tropa e 3 torres no nível máximo. Trocar de âncora só por decisão registrada aqui | ✅ John, 2026-12-29 (#284) |
| D17 | Lutas longas, em teste | 801 inimigos (832 na âncora), em pelotões de até 12 que chegam sem muita espera, com 1 a 3 inimigos avulsos entre eles até o Aquiles cair (contados nos 801; nas ondas 8 a 10 saem dos pelotões); 2 vezes a vida dos dois lados e o ataque das torres (4 vezes ficou demorado); Aquiles com o dobro da vida e 60 de recuperação na fúria; Heitor com 2.016 de vida e 60 de ataque; abate com 110% da Comida e 60% do Ouro da ficha; eras com 50 e 250 abates. Objetivo: menos compras e batalhas que duram. Se não agradar, volta a âncora (D16) | ✅ John, 2026-12-29 (#284), para testar |

Ao confirmar, troque ⚠ por ✅ e registre quem confirmou e quando.

## 5. Fora do MVP

Tudo do GDD §2.3 e §20 fica fora, sem descarte: deuses, Poder Divino e Unidade Mitológica; habilidades de herói e segundo herói; inimigos fortes, elites e chefes; ramificações finais de tropa e torre; tipos de dano; formação e postura; tropa extra; campanha e mapa; fases livres; tela de preparação; Melhorias e estrelas gastáveis; XP de herói; diamantes, loja e monetização; filmes; online; sons dos botões e música do menu.

**Regra de escopo (GDD §2):** nada novo entra no MVP sem critério de validação próprio. Ideia nova que é ajuste ou correção do marco atual entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente`; se não é do marco atual, vai para `futuro` (ver [ROADMAP.md](ROADMAP.md), seção "Como o roadmap se adapta").

## 6. Pronto para teste (vale para cada marco)

- Joga-se a fase inteira no celular, pelo link de teste, sem travar.
- Todas as regras do marco têm teste automático passando (P0-07).
- O registro da partida grava o que o roteiro de teste pede (P0-08).
- Itens do marco fechados no GitHub com link para o commit ou PR.
