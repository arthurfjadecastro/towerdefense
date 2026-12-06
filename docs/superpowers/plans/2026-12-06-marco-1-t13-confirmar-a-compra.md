# Marco 1 · T13 · Confirmar a compra da tropa (#166) · Plano

> História de tela da pilha do Marco 1 (épico #57). Vem do teste do John no link do PR #165: a compra ficou confusa porque o botão de confirmar diz "Enviar para a rota X" e não parece uma confirmação. Decisões marcadas [C] são do construtor; o John vai testar no celular.

**Goal:** o painel do castelo tem um botão **Confirmar** claro; o jogador entende que comprou, quanto pagou e para onde a tropa vai; e, com a bandeira ainda no portão, entende que a tropa ficou esperando no portão e como mandá-la para uma rota.

**Architecture:** só tela. A regra da compra não muda (o núcleo já cobra só ao confirmar, já deixa a tropa no portão com a bandeira no portão e já a manda para a bandeira quando ela está em outro ponto). Mudam os textos e a disposição do botão no `PainelDoCastelo`, o texto de destino montado na `LigacaoDoCastelo`, e entra um aviso curto no painel depois da compra com a bandeira no portão. Nada de efeito novo no mapa: o John pediu clareza na compra, não um aviso piscando (YAGNI).

**Spec:** issue #166, com as palavras do John: "o botão de confirmar aparece como 'Enviar para a rota X' e não parece uma confirmação da compra (GDD §5.1 pede um botão Confirmar)"; "Com a bandeira no lugar inicial (o portão), a tropa comprada vai para a frente do portão e espera; depois o jogador toca nela e a encaminha para uma rota. Se o jogador marcou a bandeira em outro ponto, a tropa vai sozinha para a bandeira, como um facilitador." GDD §5.1 ("O botão Confirmar só habilita com 2 unidades (máximo 10)"; "a tela mostra o custo acumulado, abatido só ao confirmar") e §13 ("os botões Limpar, Repetir última tropa e Confirmar. Os presets ficam no mesmo painel, com o destino no botão").

## O que muda na tela [C]

1. **O botão de confirmar** (`%BotaoConfirmar`) passa a dizer, em duas linhas:
   - primeira linha, a ação e o preço: `Confirmar (190 de Comida)`; sem unidades na montagem, só `Confirmar`;
   - segunda linha, menor, o destino: `A tropa espera no portão` (bandeira no portão) ou `A tropa vai para a bandeira, na rota A` (B, C).
   Nada mais de "Enviar para ...". O botão liga e desliga pela mesma regra de hoje (2 a 10 unidades e saldo), que vem do núcleo.
2. **Por que o botão está desligado**, numa linha curta junto dele quando desligado e com algo montado: `Mínimo de 2 unidades` (1 unidade montada) ou `Falta Comida` (o saldo não cobre). Sem nada montado, nenhum motivo aparece.
3. **Depois de confirmar com a bandeira no portão**: a linha do alto do painel mostra, até a próxima ação no painel, `Tropa no portão. Feche, toque nela e depois na rota.` (uma linha; se não couber em 1080 de largura, encurte sem perder as três ideias: está no portão, tocar nela, tocar na rota).
4. **Repetir** e os **presets** continuam como são (Repetir compra na hora; o preset carrega a montagem e o jogador confirma). O texto do botão Repetir não muda.

## Global Constraints

- TDD. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda. Se algum critério da issue só puder ser atendido mudando o núcleo, pare e relate.
- A tela não decide regra: ligado e desligado e os motivos vêm das consultas do núcleo (`Composicao.motivo_de_nao_caber`, `Composicao.MINIMO_DE_UNIDADES`, a recusa da compra); o destino vem da bandeira da partida.
- Nada refeito por quadro sem necessidade (contador e teste, como nas outras histórias de tela).
- O painel do castelo não muda de altura; o botão de confirmar mantém pelo menos 120 de altura na base de 1080; os textos cabem sem cortar em 1080 × 1920, 2340, 2520 e 1440.
- `tela_partida.gd` não passa de 450 linhas.
- Os testes que procuram os textos antigos (`Enviar para o castelo`, `Enviar para a rota ...`) mudam para os novos; liste cada um.
- Commits citam `#166`.

## Review Focus

- O botão nunca mostra preço ou destino velho (trocar a bandeira com o painel aberto; montar, limpar, montar de novo; comprar e o saldo mudar).
- O aviso do painel depois da compra some na ação seguinte no painel, e não aparece quando a tropa foi para a bandeira.
- Com várias tropas esperando no portão, cada uma continua tocável e pode ser mandada para qualquer rota (as fileiras do portão).
- O caminho inteiro que o John descreveu funciona por toques: comprar com a bandeira no portão, fechar, tocar na tropa, tocar na rota.

---

## Task 1 · O botão Confirmar

**Arquivos:** `jogo/telas/partida/painel_do_castelo.gd`, `ligacao_do_castelo.gd`; testes em `jogo/testes/telas/partida/test_painel_do_castelo.gd` e `test_painel_do_castelo_na_tela.gd`.

**Testes:** montagem vazia → `Confirmar`, desligado, sem motivo; 1 infantaria → `Confirmar (70 de Comida)`, desligado, motivo `Mínimo de 2 unidades`; 2 infantarias com saldo → ligado, `Confirmar (140 de Comida)`, sem motivo; saldo que não cobre a montagem → desligado, `Falta Comida`; bandeira no portão → segunda linha `A tropa espera no portão`; bandeira na rota B → `A tropa vai para a bandeira, na rota B`; mover a bandeira com o painel aberto troca a segunda linha no quadro seguinte; preset carregado mostra o preço do preset; a altura do painel e a do botão não mudam entre os estados; os textos cabem nas quatro alturas; 10 quadros parados não refazem o texto.

## Task 2 · A tropa que espera no portão

**Arquivos:** `painel_do_castelo.gd`, `ligacao_do_castelo.gd`; testes nos arquivos de teste do painel e em `test_selecao_de_tropa.gd` (ou `test_toque_no_mapa.gd`).

**Testes:** comprar com a bandeira no portão → a linha do alto do painel diz o aviso; tocar numa carta depois disso → o aviso sai e volta a linha da montagem; comprar com a bandeira na rota → sem aviso; o aviso cabe em uma linha nas quatro alturas; o caminho do John por toques na tela: comprar com a bandeira no portão, `Fechar`, tocar na tropa no portão (seleciona), tocar num ponto da rota A (a tropa anda até lá); com três tropas esperando no portão, cada uma é selecionada pelo toque em cima dela e pode ser mandada para uma rota diferente.

## Task 3 · Guia, desenho e conferência com os olhos

- `docs/GUIA_TESTE_MARCO_1.md`, seção "Treinar uma tropa" (e onde mais o texto antigo aparecer): o botão novo, os dois destinos, e o caminho que o John descreveu (comprar com a bandeira no portão, tocar na tropa, tocar na rota).
- `docs/MARCO_1_CONFERENCIA.md`: no item 1.5, a história e a decisão (#166).
- Desenho, seção 10: o botão Confirmar e o aviso do painel depois da compra com a bandeira no portão.
- Capturas `t13_` no PC (540 × 960 e 450 × 975) e na web (540 × 960): painel com 1 unidade (motivo), com 2 (ligado, preço e destino no portão), com a bandeira na rota (destino na rota), depois de confirmar com a bandeira no portão (aviso), e o mapa com a tropa esperando no portão. Na web, compre, feche, toque na tropa e mande-a para uma rota com toques de verdade.
