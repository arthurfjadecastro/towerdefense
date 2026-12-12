# Chamador da onda: sem destaque na rota e com a rota tracejada ao tocar — desenho (#206)

**Pedido do John (ajustes do MVP, 08/12/2026):** remover o destaque em vermelho da rota em que a onda vai começar, mostrando apenas o chamador. Ao tocar no chamador, mostrar a rota em linha tracejada e manter a quantidade e o tipo dos inimigos.

"Chamador" é o sinalizador de hoje: o botão quadrado no começo de cada rota da próxima onda ("B / Iniciar", "B / 12").

## Como é hoje
- Enquanto os sinalizadores estão à vista, as rotas da próxima onda ficam num tom quente (#996147) e a travessia delas sobe 0,02 u (`VistaDoMapa.destacar_rotas`, chamado só por `sinalizadores.gd`).
- Um toque no sinalizador abre o painel da onda (inimigos por rota, botão Começar ou Antecipar). Dois toques rápidos começam ou antecipam a onda.

## Como fica
1. **Nenhuma rota muda de cor nem de altura por causa da próxima onda.** Saem `destacar_rotas`, `COR_DA_ROTA_DESTACADA` e a subida da travessia destacada. Só os sinalizadores mostram onde a onda entra.
2. **Um toque no sinalizador abre o painel, como hoje, e mostra a rota daquele sinalizador em linha tracejada,** do começo da rota até o portão do castelo (rota + travessia).
3. **O tracejado vive junto com o painel da onda.** Some quando o painel fecha por qualquer motivo: botão Fechar, toque no vazio, abrir o castelo ou um card de torre, selecionar tropa, pausa tática, a onda começar, o sinalizador sumir, fim da partida. Tocar no sinalizador de outra rota troca o tracejado para essa rota. Se a próxima onda muda com o painel aberto e a rota mostrada não faz parte da nova, o tracejado some.
4. **Dois toques rápidos** continuam começando ou antecipando a onda; o painel fecha e não sobra tracejado.
5. **O painel da onda não muda:** continua com a quantidade e o tipo dos inimigos por rota.

## Decisões de tela (minhas; o John confere no celular)
- Só a rota do sinalizador tocado fica tracejada, mesmo quando a onda usa duas ou três rotas (o pedido diz "a rota"; o painel já lista todas).
- Tracejado: traços de 1,5 u de comprimento e 0,6 u de largura, com vão de 1,0 u, no eixo da rota; cor creme clara `Color(0.93, 0.89, 0.72)`, opaca, sem luz; altura y = 0,045 (acima das rotas e travessias, abaixo do caminho da seleção em 0,06 e do marco do portão em 0,07). Parado, sem animação.
- Cada trecho reto da rota é tracejado por conta própria, com os traços centrados no trecho.

## Como é construído
- Peça nova de tela `DesenhoDaRotaDaOnda` (`jogo/telas/partida/desenho_da_rota_da_onda.gd`), no molde de `DesenhoDaSelecao.Caminho`: uma caixa por traço, malha e material compartilhados, nós reaproveitados; criados no primeiro uso, escondidos depois. Sem MultiMesh, sem uniform por instância, sem trabalho por quadro.
- A tela da partida mostra o tracejado no toque simples e o esconde sempre que o painel da onda deixa de estar aberto ou a rota mostrada sai da próxima onda.

## Abordagens
- **A (escolhida): tracejado preso ao painel da onda.** Um estado só para o jogador entender ("abri o chamador, vejo a rota"), e todo jeito de fechar o painel já existe e é testado.
- B: tracejado com tempo próprio (some depois de alguns segundos). Mais um relógio de tela e o jogador perde a rota enquanto lê o painel.
- C: tracejar todas as rotas da onda ao tocar em qualquer sinalizador. Contraria "a rota" do pedido e triplica as peças na tela.

## O que não muda
- Regras do núcleo (ondas, antecipação, prêmio), o toque duplo, os textos e a posição dos sinalizadores, o aviso de vida perdida (`TravessiaVermelha`, que é outra coisa).
- O GDD §3.1 diz que o sinalizador "mostra o ponto de início e o caminho"; passa a mostrar o caminho ao toque. A frase do GDD é ajustada no fim do pacote, com os outros ajustes homologados.

## Critérios de aceite (da issue)
- A rota da próxima onda não fica mais em vermelho; só o chamador aparece.
- Ao tocar no chamador, a rota aparece em linha tracejada.
- O painel do chamador continua mostrando quantidade e tipo dos inimigos.
- O John testa no celular e confirma.
