# Marco 1 · N16 · A ordem de mover é inviolável (#157) · Plano

> História de núcleo da pilha do Marco 1 (épico #57). Aplica três decisões do John de 05/12 à noite, que **mudam regra**: #142 (opção C), #143 (opção B) e #145 (opção C). Diferente da N15, aqui valores esperados de testes mudam, mas só onde a regra nova explica. Decisões marcadas [C] são do construtor; [P, #156] aguarda o John e segue a opção A.

**Goal:** a tropa que recebe ordem de mover vai até o destino sem parar por inimigo nenhum; enquanto anda está fora do combate; ao chegar, luta com quem estiver no raio. Saem do núcleo a "luta no caminho" e a lista de inimigos de quem a tropa recua.

**Architecture:** uma regra só, num lugar só: "tropa em marcha não participa do combate". As medidas do passo (`MedidasDoPasso`) passam a ter grupos só de tropas paradas no ponto de defesa; quem decide bloqueio, presa e mira nunca vê unidade de tropa em marcha. A ordem (`Retirada.soltar`) continua encerrando o combate da tropa na hora. O resto da `Retirada` (lista, poda, luta no caminho) é apagado.

**Spec:** as decisões, com as palavras do John:
- #142 (C): "O comando do jogador é inviolável, deve ser seguido sem questionamentos: mesmo que tenha inimigo no caminho, a tropa vai para o local ordenado. Se o movimento do jogador não for feito de forma a barrar um inimigo, esse inimigo não será bloqueado e continuará avançando até o castelo. Cabe ao jogador o local e a movimentação da sua tropa."
- #143 (B): "Chegando ao destino, a tropa ataca quem estiver dentro do seu raio." (a opção escolhida aceita que dá para abusar com ordens repetidas)
- #145 (C): "andando, a tropa não para por inimigo nenhum; parada no ponto, os arqueiros atiram em qualquer rota, como já decidido."
- Continuam valendo: #66 e #129 (a tropa que recua não é atacada por quem ela soltou; agora isso sai da regra geral abaixo), GDD §11.2 e §11.5 (a ordem encerra o combate, sem lentidão, ataque de oportunidade, custo ou recarga; o intervalo de ataque continua contando), GDD §11.7 (flecha no ar continua depois da ordem).
- Desenho: `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 7 ("Retirada", "Luta no caminho", "Arqueiro inimigo não atira em quem está recuando", "Arqueiros") e a tabela "O que depende do John".

## A regra, por inteiro

1. **Em marcha** é a tropa em campo fora do ponto de defesa (`not tropa.esta_no_ponto(mapa)`). Vale também para a recém-comprada, do portão até a bandeira.
2. **A ordem** (mover a tropa) encerra o combate dela na hora, como hoje: as unidades ficam sem alvo e sem mira, os inimigos que elas bloqueavam ficam livres e quem tinha unidade dela como presa a esquece. Nada entra em lista nenhuma.
3. **Em marcha, a tropa anda todo passo**, sem exceção, e as unidades se reagrupam no bloco como hoje.
4. **Em marcha, a tropa está fora do combate** [P, #156, opção A]:
   - as unidades dela não bloqueiam, não ajudam, não revidam e não atiram;
   - nenhum inimigo toma unidade dela como presa, nenhum arqueiro inimigo mira nela e nenhum inimigo para ou sai do caminho por causa dela;
   - a flecha que já estava no ar (dela ou contra ela) segue o voo e acerta, com o dano e a contagem de sempre.
5. **Ao chegar** (`TROPA_CHEGOU`), ela é uma tropa parada como outra qualquer a partir da decisão de bloqueios seguinte: bloqueia, ajuda e atira em quem estiver no raio dela, inclusive em quem tinha soltado.
6. **A ordem para onde ela já está** encerra o combate e, como ela já está no ponto, na decisão seguinte ela volta a lutar com quem estiver no raio (os vínculos são refeitos pela regra normal de bloqueio). Não há proteção contra ordens repetidas (#143, opção B).
7. **Registro:** tropa em marcha não conta em "passaram sem bloqueio" (já é assim) nem faz inimigo contar em "atacaram sem bloqueio".

## Global Constraints

- TDD: cada regra acima entra com teste que falha antes. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- Núcleo puro: `jogo/nucleo/` sem nó, cena, relógio de parede, sorteio sem semente ou arquivo.
- Testes de regra criam a ficha no próprio teste (não leem `.tres`).
- Valor esperado de teste antigo só muda se a regra nova explica; cada mudança vai para o relatório com o valor de antes, o de depois e o porquê. Teste que só existia para a regra apagada (luta no caminho, lista de quem recua, poda) é apagado ou reescrito pela regra nova; diga qual foi o destino de cada arquivo.
- Nenhum número de balanceamento muda.
- Nenhum caso de carga piora (meça 3× antes e 3× depois; os scripts da N15 estão em `C:/Users/arthu/AppData/Local/Temp/claude/s/053136352415/scratchpad/n15/`, `carga.gd` e `partidas.gd`; copie para a sua pasta e adapte).
- A tela (`jogo/telas/`) muda o mínimo: só o que deixar de compilar.
- Commits citam `#157`.

## Review Focus

- Não existe caminho em que a tropa em marcha pare: com inimigo no caminho, encostado, no raio dos arqueiros dela, com unidade dela no raio de um arqueiro inimigo, ou com unidade que tinha alvo na hora da ordem.
- O passo exato da chegada: em que passo ela chega e em que passo volta a bloquear e a atirar; o teste fixa os dois.
- Flechas no ar dos dois lados depois da ordem.
- Nenhum estado velho: `alvo`, `mira`, `presa`, `bloqueador`, `ao_alcance_de` e o que mais guardar vínculo com unidade de tropa que entrou em marcha.
- A partida continua reproduzível: duas execuções iguais, replay igual.

---

## Task 1 · A tropa em marcha fica fora do combate

**Arquivos:** `jogo/nucleo/combate/medidas_do_passo.gd`, `combate.gd`, `presas.gd`, `arqueiros.gd`, `retirada.gd`, `passagens.gd`; `jogo/nucleo/sistemas/tropas.gd`; `jogo/nucleo/partida/tropa.gd`; testes em `jogo/testes/nucleo/combate/` (novo `test_tropa_em_marcha.gd`; os de `test_luta_no_caminho.gd`, `test_retirada.gd` e `test_ordem_durante_o_combate.gd` são reescritos ou apagados).

**O que sai:** `Tropa.lutando_no_caminho`, `Tropa.recuando_de`, `_recuando`, `recua_de`, `recuar_de`, `deixar_de_recuar`; `Retirada.podar`, `marcar_quem_luta`, `esquecer`, `_ao_alcance`, `_com_outra_tropa`, `_tropas_no_raio`, `_alguma_parada_recua`; nos grupos das medidas, tudo o que mede a tropa "de onde ela está" quando anda. Da `Retirada` sobra a ordem (`soltar`), sem lista. Se a classe ficar com uma função só, decida se ela continua ou se a função vai para onde é chamada, e diga no relatório.

**O que muda:** as medidas do passo só têm grupos de tropas no ponto de defesa; `Tropas.mover` não tem mais a exceção de quem luta no caminho.

**Testes** (cada um com a tropa criada no teste, numa fase pequena):
- tropa de infantaria mandada por um trecho com um inimigo corpo a corpo vindo no sentido contrário: os dois se cruzam; ela chega no mesmo passo em que chegaria sem inimigo nenhum; a vida dos dois não muda; o inimigo não fica bloqueado em nenhum passo e o `s` dele cresce todo passo;
- tropa de arqueiros em marcha com inimigos no raio, na rota dela e em outra: nenhuma flecha nasce enquanto ela anda, e ela não para;
- arqueiro inimigo com unidade de tropa em marcha no raio dele: não mira, não atira e anda todo passo;
- inimigo corpo a corpo com raio (decisão #64) e unidade de tropa em marcha dentro do raio: não toma presa, não sai do caminho, não conta em "atacaram sem bloqueio";
- ordem no meio do combate: no passo da ordem o inimigo bloqueado fica livre e anda; a flecha que o arqueiro dela lançou antes da ordem ainda acerta; a flecha inimiga que já voava contra uma unidade dela acerta e, se matar, conta na perda como sempre;
- chegada: fixe o passo N em que `TROPA_CHEGOU` sai e mostre que no passo N + 1 ela bloqueia o inimigo que está no raio, inclusive um que ela tinha soltado na ordem (#143); com arqueiros, que a primeira flecha sai no passo N + 1 se a espera já zerou;
- ordem para o lugar onde ela já está: o combate acaba no passo da ordem e é retomado na decisão seguinte;
- duas ordens seguidas no meio do caminho: ela segue para o último destino, sem parar;
- tropa parada ao lado de uma tropa em marcha: a parada bloqueia e atira normalmente; o inimigo bloqueado pela parada não é afetado pela passagem da outra;
- tropa recém-comprada passa por inimigos perto do portão sem lutar e chega à bandeira;
- o intervalo de ataque das unidades continua contando em marcha (GDD §11.5): unidade que bateu um passo antes da ordem não bate de novo antes do intervalo, mesmo chegando.

## Task 2 · As consultas da tropa

**Arquivos:** `jogo/nucleo/partida/tropa.gd`; teste em `jogo/testes/nucleo/partida/test_tropa.gd`.

- `Tropa.situacao(mapa) -> StringName` devolve só `&"parada"` (no ponto de defesa) ou `&"andando"`. Os valores `lutando_no_caminho` e `recuando` deixam de existir.
- `Tropa.centro_do_alcance(mapa) -> Vector2` devolve sempre o ponto de defesa (`mapa.ponto_de(ponto_de_defesa)`): o alcance da tropa vale onde ela defende, e em marcha ela não tem alcance em uso [C].
- `alcance_de_quem_atira()` e `alcance_do_corpo_a_corpo()` não mudam.

## Task 3 · Partidas inteiras, carga e registro

- Rode as partidas inteiras de teste (roteirizadas e da praia) antes e depois. Onde o registro mudar, explique pela regra (por exemplo: "a tropa mandada rota acima não para mais no inimigo do passo 412"). Atualize os valores esperados dos testes só nesses casos.
- Testes de carga: o caso das "listas grandes" deixa de existir com a lista; troque por um caso de muitas tropas em marcha cruzando 60 inimigos (deve ser dos mais leves) e mantenha os outros. Tabela antes e depois no relatório.
- Confira que nenhum contador do registro dependia da luta no caminho; se dependia, diga o que foi feito.

## Task 4 · O desenho

**Arquivo:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`.

- Seção 7: o item "Retirada" é reescrito pela regra deste plano (curto: a ordem encerra o combate; não há lista); o item "Luta no caminho" vira "Tropa em marcha", com as palavras do John e as decisões #142, #143 e #145; o item "Arqueiro inimigo não atira em quem está recuando" passa a dizer que ele não atira em tropa em marcha [P, #156]; nos itens dos arqueiros e das presas, sai "andando, da posição atual".
- A frase do movimento em bloco ("No caminho, a tropa que encontra um inimigo para inteira...") é trocada pela regra nova.
- Tabela "O que depende do John": saem as linhas #142, #143 e #145 (decididas; cite-as no texto da regra) e entra a do #156 ("Tropa em marcha pode ser atacada?", o jogo segue a A).
- Comentários do código que citam a regra antiga são corrigidos; onde a regra depende do #156, a marca é `[P, #156]`.
