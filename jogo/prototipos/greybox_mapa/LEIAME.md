# Greybox do mapa · PROTÓTIPO DESCARTÁVEL

Issue #20 · hipótese H-04 (#5): **as 3 rotas da praia cabem na tela em pé sem rolar, e as tropas em fileira são fáceis de tocar com o dedo?**

Tudo nesta pasta é descartável: sem regra de jogo, sem dado salvo, sem acabamento. Serve para responder à pergunta acima no celular. A resposta vai para a H-04; este código **não vai para o `main`**. O que for validado é refeito direito, com o processo completo.

## Como abrir

- No celular: o link do PR (`/pr-<n>/`), botão **Jogar**.
- No PC: abrir o projeto `jogo/` no Godot 4.7.2 e rodar; botão **Jogar**.

## O que tem

Três variantes do mapa, trocadas pelas setas da barra de baixo (ou `?variante=A`, `B` ou `C` no link):

| Variante | Câmera | Rotas |
|---|---|---|
| A · De cima | Olhando reto para baixo | Três corredores que se juntam perto do castelo |
| B · Inclinada | Inclinada (2,5D, decisão D10). É a que abre primeiro | Três rotas sinuosas saindo da praia |
| C · Flancos | Mais deitada | Uma rota pelo meio e duas entrando pelas laterais |

Em todas, a câmera é fixa e se ajusta sozinha para o mapa inteiro caber entre o painel de cima e a barra de baixo. Não existe rolagem.

No ponto de defesa há 6 tropas em fileira (duas colunas, três fileiras), de 2 a 10 unidades, com a cor do tipo e um número. O botão **Tropas P / M / G** muda o tamanho delas na tela. O botão **Áreas** desenha a área de toque de cada tropa.

## O teste de toque

1. Escolha a variante e o tamanho das tropas.
2. Toque em **Iniciar teste de toque**.
3. O painel pede uma tropa por vez ("Toque na tropa 4"). São 10 pedidos. Cada pedido aceita um toque só.
4. No fim aparece o resultado: erros em tropa errada, erros no vazio e tempo médio por toque. O botão **Copiar** leva o texto para colar na H-04.

Faça o teste com **Áreas desligado**, segurando o celular como numa partida.

## O que é suposição minha, não regra do jogo

O GDD ainda não fecha as medidas do mapa (§19, "Regras de mapa"). Para o protótipo existir, assumi:

- Chão de 18 × 32 unidades (proporção 9:16), rotas com 3 de largura, unidade com 0,3 de lado.
- Tropa em bloco com até 5 unidades por fileira.
- Área de toque = o bloco da tropa visto pela câmera, mais 16 px de folga (numa tela de 1080 de largura). Em áreas sobrepostas vale a de centro mais perto do toque.
- Painel de cima e barra de baixo ocupam o espaço que o HUD e as cartas ocupariam; no jogo real esse espaço pode mudar.

Se o resultado for ruim, esses são os números a mexer.
