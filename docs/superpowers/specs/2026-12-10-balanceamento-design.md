# Balanceamento: tropas mais fracas, inimigos mais fortes — desenho (#209)

**Pedido do John (ajustes do MVP, 08/12/2026):** ajustar vida e ataque, sem mudar a defesa: cavalaria −20%, infantaria −10%, arqueiros −10%, todos os inimigos +25%. Os números novos passam a valer; as metas de tempo para matar (D9 e `docs/STATUS_V0.md`) são refeitas depois do teste.

## Como fica
Vida e ataque, antes → depois (a defesa e todo o resto não mudam):

| Tropa | Vida | Ataque |
|---|---|---|
| Infantaria (−10%) | 200 → 180 | 20 → 18 |
| Arqueiro (−10%) | 90 → 81 | 14 → 12,6 |
| Cavalaria (−20%) | 320 → 256 | 26 → 20,8 |

| Inimigo (+25%) | Vida | Ataque |
|---|---|---|
| Infantaria nível 1 / 2 / 3 | 100 → 125 / 170 → 212,5 / 230 → 287,5 | 12 → 15 / 16 → 20 / 20 → 25 |
| Arqueiro nível 1 / 2 / 3 | 70 → 87,5 / 110 → 137,5 / 180 → 225 | 10 → 12,5 / 13 → 16,25 / 16 → 20 |
| Cavalaria nível 1 / 2 / 3 | 120 → 150 / 200 → 250 / 270 → 337,5 | 14 → 17,5 / 18 → 22,5 / 22 → 27,5 |

- **Os valores ficam exatos, com decimais,** como o percentual manda. O jogo já faz as contas em decimal e só arredonda para mostrar; as cartas do painel do castelo mostram o número arredondado (o ataque 12,6 do arqueiro aparece como 13).
- **"Arqueiros −10%" são os do jogador;** os arqueiros inimigos entram em "todos os inimigos +25%". A torre não está nesta lista (foi ajustada na história própria).

## Metas de tempo para matar
Com os números novos, sete das oito metas de `test_metas_de_status.gd` saem da faixa. O John já decidiu que elas são refeitas depois do teste: cada meta que sair da faixa fica como teste pendente, com o motivo e o número medido, sem apagar a meta nem mudar a faixa. `docs/STATUS_V0.md` ganha a tabela nova e a nota.

## O que não muda
- Defesa, intervalo de ataque, raio, velocidade, bloqueio e custo de todos; regras de combate.

## Como é construído
- Só dados (três fichas de unidade e nove de inimigo), testes e a tabela de status. A âncora do equilíbrio com a fase real é regravada.

## Abordagens
- **A (escolhida): percentuais exatos nos dados.** Nenhuma regra de arredondamento inventada; a tela já arredonda para mostrar.
- B: arredondar os dados para inteiros. A carta mostraria exatamente o dado, mas exigiria uma regra de arredondamento que o John não deu e mudaria os percentuais (12,6 → 13 é −7%, não −10%).

## Critérios de aceite (da issue)
- Vida e ataque: cavalaria −20%, infantaria −10%, arqueiros −10%, inimigos +25%.
- A defesa não muda.
- A tabela de status registra os números novos.
- O John testa no celular e confirma.
