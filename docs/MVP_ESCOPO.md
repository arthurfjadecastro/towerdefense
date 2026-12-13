# Escopo do MVP · v1.0

| Campo | Valor |
|---|---|
| Status | **Fechado** — decisões D1 a D11 confirmadas por Arthur e John em 2026-12-03/04 (seção 4) |
| Base | GDD v0.10 §2, §18 e §19 + documento "Propostas P0" (claude.ai) |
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
| Bandeira de ponto de encontro, movimento coletivo em bloco único | §5.2, §5.3 |
| Combate completo do §11 (raios, bloqueio, arqueiros, retirada, fórmula de dano) | §11 |
| Torre: 1 tipo, 2 flechas, pontos fixos, trava de alvo, **1ª e 2ª evolução** (D2) | §9 |
| Sinalizador e antecipação de onda | §3.1, §4.3 |
| Pausa de menu, pausa tática, aceleração 2x | §3.2 |
| Registro automático da partida para o teste | P0-08 |

**Teste do Marco 1:** só os produtores, John e Arthur (D7). **A testadora do §18 não joga ainda.**

### Marco 2 · Eras e evoluções

| Entra | GDD |
|---|---|
| 3 eras do castelo, pagas com Ouro, nomes provisórios | §8 |
| 1ª e 2ª evolução das 3 linhas de tropa, +20% de Comida por evolução | §5.7 |
| Bloqueio 2 na última evolução de infantaria e cavalaria | §5.6 |

**Teste do Marco 2:** o Ouro vira disputa entre torre, era e evolução?

### Marco 3 · Herói, Favor e tutorial — **MVP completo**

| Entra | GDD |
|---|---|
| Heitor, sem habilidades, bloqueia 2, respawn 60 s pago com Favor | §6 |
| Favor Divino (1 a cada 2 s, início 100, reviver 150) | §4.5 |
| Retrato do herói no HUD | §6 |
| Tutorial com dicas dentro da fase | §13.1 |

**Teste do Marco 3:** teste completo do §2.5; entram novos testadores pontuais (D7).

## 4. Decisões incorporadas a este escopo

| # | Decisão | Valor adotado | Status |
|---|---|---|---|
| D1 | MVP em 3 marcos, teste ao fim de cada | Seção 3 | ✅ Arthur e John, 2026-12-04 (#25) |
| D2 | Evolução da torre entra no MVP | 1ª e 2ª, Marco 1 | ✅ Arthur e John, 2026-12-04 (#26) |
| D3 | Valor dos níveis do inimigo fraco no orçamento de ondas | **1 / 2 / 3 pontos** | ✅ Arthur e John, 2026-12-04 (#27) |
| D4 | Espera entre ondas | 75 s fixos no 1º teste; **60 s** desde 2026-12-12 (partida mais curta, ~10 min; 45 s foi testado e ficou duro demais) | ✅ Arthur e John, 2026-12-04 (#28); 60 s: ✅ John, 2026-12-12 (#264) |
| D5 | Bandeira | Começa no portão, não é removível, só movida | ✅ Arthur e John, 2026-12-04 (#29) |
| D6 | Comandos durante a espera | Todos liberados: todo comando vale em tempo de partida, com ou sem onda ativa. A pausa só deixa ver o mapa e o HUD, sem ação do jogador | ✅ Arthur e John, 2026-12-04 (#30) |
| D7 | Testadores | Marco 1: só os produtores (John e Arthur); Marco 3: entram novos testadores pontuais | ✅ Arthur e John, 2026-12-04 (#31) |
| D8 | Build de teste | Web no GitHub Pages, só o link web nos testes; APK quando a base estiver consolidada | ✅ Arthur e John, 2026-12-04 (#32, #47) |
| D9 | Metas de status (tempo para matar) | Referência: 5 a 7 s para matar no caso base (infantaria contra inimigo fraco nível 1); demais casos na #21 | ✅ John, 2026-12-04 (#33) |
| D10 | Perspectiva do jogo: 2D, 2,5D ou 3D | **2,5D**: cenário 3D com personagens 2D ou câmera inclinada; migração para 3D possível depois | ✅ Arthur e John, 2026-12-04 (#23) |
| D11 | Versão do Godot e renderizador | **Godot 4.7.2 estável + Compatibility** (o link no celular, web, exige o Compatibility); migrar para a 4.8 quando sair estável | ✅ Arthur e John, 2026-12-04 (#24) |

Ao confirmar, troque ⚠ por ✅ e registre quem confirmou e quando.

## 5. Fora do MVP

Tudo do GDD §2.3 e §20 fica fora, sem descarte: deuses, Poder Divino e Unidade Mitológica; habilidades de herói e segundo herói; inimigos fortes, elites e chefes; ramificações finais de tropa e torre; tipos de dano; formação e postura; tropa extra; campanha e mapa; fases livres; tela de preparação; Melhorias e estrelas gastáveis; XP de herói; diamantes, loja e monetização; filmes; online; som e música.

**Regra de escopo (GDD §2):** nada novo entra no MVP sem critério de validação próprio. Ideia nova que é ajuste ou correção do marco atual entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente`; se não é do marco atual, vai para `futuro` (ver [ROADMAP.md](ROADMAP.md), seção "Como o roadmap se adapta").

## 6. Pronto para teste (vale para cada marco)

- Joga-se a fase inteira no celular, pelo link de teste, sem travar.
- Todas as regras do marco têm teste automático passando (P0-07).
- O registro da partida grava o que o roteiro de teste pede (P0-08).
- Itens do marco fechados no GitHub com link para o commit ou PR.
