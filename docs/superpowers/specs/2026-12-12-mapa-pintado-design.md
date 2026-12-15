# Mapa pintado no jogo — desenho (#255, release #264)

**Pedido do Arthur:** o mapa do jogo com a cara da referência de arte (vale verde, rio, castelo medieval). A arte foi produzida em seis lotes numa cena de protótipo e aprovada por ele em 11/12/2026 ("Ok, aprovado o mapa"); no mesmo dia ele autorizou levar para a versão em teste, depois da prova na exportação web, que deu positiva.

## Como é hoje
- A tela desenha o mapa com formas lisas: chão e mar de uma cor, faixas das rotas, discos dos pontos de torre, a meia-lua do castelo e o castelo como um sprite virado para a câmera (`jogo/telas/partida/vista_do_mapa.gd`).
- A arte nova vive fora do repositório (`C:/sistemas/arte-pixellab/mapa-vale/`) e numa branch de protótipo que lê os arquivos de fora do projeto, o que não funciona na web.

## Como fica
1. **Cenário pintado por fase, só na tela.** Um recurso `CenarioPintado` guarda o que a tela precisa para desenhar a fase pintada. Ele mora junto da arte, em `res://arte/cenarios/<id da fase>/cenario.tres`, e a tela o carrega pelo id da fase. Fase sem cenário (as de fábrica, usadas nos testes de regra) é desenhada como hoje. O núcleo não muda e não conhece arte.
2. **O chão é a pintura.** Um plano no chão com a textura projetada da pintura (760×2040), sem luz, sem filtro, com descarte de transparência. As faixas das rotas, a meia-lua e a borda do castelo deixam de ser desenhadas quando há cenário (ficam escondidas, não apagadas), porque já estão na pintura.
3. **Reserva verde.** O chão liso continua por baixo, com uma cor próxima da grama da pintura, para as telas em que a câmera enxerga além da pintura (tablet, 1440 de altura).
4. **Pontos de torre como sprite.** A pintura não tem os discos. O jogo desenha o disco de arenito de cada ponto de torre com um sprite deitado no chão, no lugar que as regras disserem. Assim a pintura não fica errada quando um ponto de torre mudar.
5. **Castelo novo e enfeites.** O castelo K4 (mesma proporção e mesma altura do atual, 18 de largura) entra no lugar do castelo de hoje quando há cenário. Duas tochas ao lado do portão e duas tendas nas laterais entram como sprites, desde que não cubram unidades nem rota (medido por teste); o enfeite que cobrir sai.
6. **Água animada pelo relógio da partida.** Um shader pequeno no material do chão anima o rio, a cachoeira e o riacho em passos de pixel inteiro, 6 quadros por segundo. O tempo é o tempo de jogo: para na pausa e anda em dobro no 2x, como as unidades. A água pode ser desligada: desligada, o chão usa o material simples, sem shader.
7. **O que se desenha por cima continua legível:** a rota tracejada do chamador da onda, os véus de alcance e os avisos ganham contorno ou cor que apareça sobre a terra marrom, a grama e a água.

## Decisões do construtor
- **Trava de geometria:** o cenário grava a geometria em que foi pintado (rotas, portão, limites, centro e raio do castelo, largura da rota). Um teste compara com a fase de verdade e falha quando alguém mexer numa rota, dizendo que a pintura precisa ser refeita. Os pontos de torre ficam fora da trava, porque são sprites.
- **Água ligada por padrão, com chave na URL** (`?agua=0` desliga), no molde do `?carga=N` que o jogo já tem. Serve para medir no celular com e sem água, na mesma versão. O custo no celular não foi medido: na placa do PC é desprezível, mas desenhando por software cai de 52 para 36 quadros por segundo.
- **Importação fixa:** sem compressão com perda, sem mipmaps e `detect_3d/compress_to=0`, em todas as artes do cenário; um teste confere. A máscara da água guarda dados nos canais e não pode ser tratada como cor.
- **As unidades continuam as de hoje** (gregas e troianas). O tema da fase no GDD está num pedido de resposta para o John (#256); nenhuma regra de jogo muda.
- **Os roteiros que produzem a textura** (projeção, máscara, ladrilhos) ficam fora do repositório, com o caminho e o comando anotados no registro de origem.

## O que não muda
- `jogo/nucleo/` inteiro, os dados das fases, o toque, a seleção, as regras do castelo (a regra de não cobrir tropas no portão continua valendo e sendo testada), a câmera e o enquadramento.
- O desenho das fases de fábrica e dos testes que as usam.

## Riscos conhecidos
- A pintura fica presa à geometria das rotas de hoje: mudar rota pede repintura (a trava avisa).
- Tablet: nas laterais aparece a reserva verde lisa; a emenda com a pintura é visível. O polimento de tablet já está no backlog (#222).
- Desempenho da água em celular fraco, não medido.
- Unidades passam "por cima" de árvores pintadas deitadas no chão, perto das bordas do mapa.

## Abordagens
- **A (escolhida): recurso de cenário só da tela, escolhido pelo id da fase.** Núcleo limpo, fases de fábrica intactas, e uma fase nova ganha cenário só pondo a pasta.
- B: campo de cenário na ficha da fase. Traz arte para dentro do núcleo e de toda cópia da ficha.
- C: trocar o desenho para sempre, sem o caminho liso. Quebra os testes de regra que montam a tela com fases de fábrica e tira a reserva.

## Critérios de aceite (da frente de arte, #255)
- O mapa do jogo, na tela do celular, é reconhecível como a referência.
- As três rotas, os pontos de torre, o portão e o castelo ficam onde as regras os põem; nenhuma regra de jogo muda.
- Cada arte que entra tem registro de origem; arte bruta fica fora do repositório.
- O jogo não fica mais lento com o cenário novo, medido no navegador do PC e num celular.
- A suíte do jogo continua verde.
