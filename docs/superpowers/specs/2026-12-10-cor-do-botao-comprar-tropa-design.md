# Botão Comprar tropa com cor de destaque quando dá para comprar — desenho (#234)

**Pedido do John (10/12/2026):** nos testes, o painel de compra ficou difícil de entender por causa do excesso de texto. Até chegarem as imagens, o botão Comprar tropa precisa se destacar pela cor: colorido quando há pelo menos uma tropa nos lugares e apagado quando os lugares estão vazios. Sem recurso, a tropa nem entra no lugar, e a carta continua vermelha como hoje. A cor exata fica para o refinamento.

## Como é hoje
- O botão já fica em dourado quando dá para comprar (2 a 10 unidades e Comida suficiente) e apagado nos outros casos. Mas o dourado é a mesma cor da aba selecionada, então ele não se destaca do resto do painel.
- Com os lugares vazios o botão fica apagado e não compra. Sem Comida, a carta fica vermelha e a unidade não entra no lugar. Depois da compra os lugares esvaziam e o botão volta a apagado.

## Como fica (opção A do pedido de resposta #242, a recomendada, construída enquanto o John responde)
1. **Cor própria quando dá para comprar:** azul, `Color(0.16, 0.42, 0.78)`, com letra clara. Nenhum outro elemento do painel usa azul (as abas são douradas; os lugares ocupados são laranja, verde e vermelho, as cores das unidades). O verde foi descartado: ficava quase igual ao do lugar ocupado por arqueiro e não dava contraste com letra clara.
2. **Quando acende:** quando dá para comprar de verdade, isto é, 2 ou mais unidades nos lugares e Comida suficiente. Com 1 unidade o botão fica apagado e diz "Escolha mais 1 unidade" (a tropa precisa de 2 a 10 unidades; essa regra não muda).
3. **Apagado** com os lugares vazios, com 1 unidade e depois de comprar.

## O que não muda
- Textos do botão e dos motivos, a carta vermelha sem Comida, o mínimo de 2 unidades, o resto do painel.

## Abordagens
- **A (escolhida): acende só quando o toque compra.** Botão aceso que não faz nada confunde.
- B: tropa de 1 unidade passa a valer (opção B do pedido #242). Muda a regra do GDD; fica com o John.

## Critérios de aceite (da issue)
- Com os 10 lugares vazios, o botão Comprar tropa aparece apagado e não compra nada.
- Com pelo menos uma tropa nos lugares, o botão aparece com uma cor de destaque, diferente do resto do painel.
- Sem recurso, a tropa não entra no lugar, e a carta continua vermelha como hoje.
- Ao comprar e esvaziar os lugares, o botão volta a ficar apagado.
