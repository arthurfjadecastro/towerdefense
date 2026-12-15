# Compra de tropas: painel Tropas e Evoluções, 10 espaços e botão Comprar tropa: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** o painel do castelo ganha as abas Tropas e Evoluções, 10 lugares que mostram a montagem (tocar num lugar ocupado remove a unidade) e um botão "Comprar tropa" que é o único caminho de compra (issue #203, pedido do John).

**Arquitetura:** a montagem (classe `Composicao`, do núcleo) passa a ter 10 vagas, com adicionar na primeira vaga livre e remover por posição. Repetir deixa de comprar na hora e passa a carregar a última tropa nas vagas. A tela desenha as vagas em 2 linhas de 5 e troca o Confirmar pelo "Comprar tropa".

**Tecnologia:** Godot 4.7.2 (GDScript), testes com GUT em `jogo/testes/`.

**Desenho:** `docs/superpowers/specs/2026-12-09-compra-de-tropas-design.md` (leia inteiro antes: traz o levantamento com arquivo e linha e os textos exatos; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits.
- Não mudam: custos, saldo, mínimo de 2 e máximo de 10 unidades, o que acontece depois da compra (portão, bandeira), vagas no mapa, números de combate, faixas de balanceamento.
- Sem `MultiMesh` e sem uniformes por instância. Sem animação nova. Área de toque mínima: 120 de lado.
- Alturas de tela que existem em aparelho: 1920 a 3000, com largura 1080.
- Suíte do jogo: `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh` na raiz (antes da primeira vez: `"$GODOT" --headless --path jogo --import`). Hoje: 1709 de 1709. Verde em todo commit, sem `SCRIPT ERROR` e sem aviso novo.
- Teste antes do código (vermelho, verde, refatorar).
- Antes de cada commit: `git status -sb` tem de mostrar o ramo `marco-1/a4-compra-de-tropas` (nunca "HEAD (no branch)"). Não faça `git checkout` de commit nem mude de ramo.
- Commits citam `#203` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Sem acesso de escrita ao GitHub (nada de `gh`, nada de `git push`). Não mexer em `tools/`, `.github/`, `.claude/`, `GGD oficial/`.

## Foco da revisão

1. Buracos nas vagas: remover a vaga do meio e comprar → a tropa sai com as unidades na ordem das vagas, sem buraco, e o custo e o mínimo de 2 contam só as ocupadas. (Tarefas 1 e 2)
2. Nenhum caminho compra além do botão: Repetir, preset, trocar de aba, fechar e reabrir o painel não mudam o saldo nem o número de tropas. (Tarefas 1 e 2)
3. A origem da compra no registro da partida (montagem, preset, Repetir) e o replay: uma partida gravada antes e reproduzida dá o mesmo resultado. (Tarefa 1)
4. Saldo que muda com o painel aberto (renda, abate, compra): o botão de comprar e o motivo acompanham. (Tarefa 2)
5. Painel mais alto: não cobre a barra do topo nem os sinalizadores, de 1920 a 3000; tocar fora continua fechando; a montagem não se perde ao trocar de aba. (Tarefa 2)

---

### Task 1: a montagem em 10 vagas, e Repetir que carrega em vez de comprar

**Arquivos:**
- Modificar: `jogo/nucleo/` (a `Composicao`, `composicao.gd`; o que cuida de Repetir e da origem da compra em `tropas.gd` e na partida), e na tela só o mínimo para a suíte ficar verde (`jogo/telas/partida/ligacao_do_castelo.gd`: Repetir passa a carregar a montagem no painel)
- Testes: `jogo/testes/nucleo/.../test_composicao.gd`, `test_partida_tropas.gd`, e os da tela que afirmavam "Repetir compra na hora"

**Interfaces:**
- Produz (em `Composicao`): `vagas() -> Array` (10 posições; vazia = `null` ou o equivalente que o arquivo já usa), `adicionar(tipo)` (primeira vaga livre), `remover(indice: int)`, a lista compacta de unidades para compra, custo e validação, `carregar(lista)`, `limpar()`.
- Produz (na partida): uma forma de ler a última tropa comprada para carregar na montagem, sem comprar; e a compra que recebe de onde veio (montagem, preset, Repetir) para o registro.
- A Tarefa 2 usa `vagas()`, `remover(indice)` e a leitura da última tropa.

- [ ] **Passo 1: testes do núcleo**

```gdscript
func test_adicionar_ocupa_a_primeira_vaga_livre():
	# vazia; adiciona infantaria, arqueiro, cavalaria → vagas 0, 1, 2
func test_remover_esvazia_so_aquela_vaga():
	# 3 ocupadas; remover(1) → vagas 0 e 2 ocupadas, 1 vazia
func test_depois_de_remover_a_proxima_unidade_entra_no_buraco():
	# continua do anterior; adicionar(cavalaria) → vaga 1 = cavalaria
func test_a_lista_da_compra_sai_na_ordem_das_vagas_sem_buracos():
	# vagas [inf, vazio, arq, cav] → lista [inf, arq, cav]
func test_dez_vagas_ocupadas_recusam_a_decima_primeira(): ...
func test_custo_e_validade_contam_so_as_ocupadas():
	# 1 ocupada + buracos → não é válida; 2 ocupadas com buraco no meio → válida; custo = soma das ocupadas
func test_remover_vaga_vazia_ou_fora_de_0_a_9_nao_faz_nada(): ...
func test_carregar_lista_preenche_a_partir_da_primeira_vaga_e_limpar_esvazia(): ...
```

  E na partida: Repetir não compra (saldo e número de tropas iguais; devolve a lista da última tropa, ou vazia se não houve compra); comprar com a montagem carregada por Repetir, sem alterar, registra a compra como "por Repetir"; alterada, como montagem; o mesmo para preset; reproduzir uma partida gravada dá o mesmo resultado.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente** no núcleo e ajuste a tela no mínimo (Repetir carrega a montagem; o resto do painel fica como está, com o botão Confirmar).
- [ ] **Passo 4: suíte inteira verde.** Os testes da tela que afirmavam "Repetir compra na hora" mudam de propósito: passam a afirmar que Repetir carrega e que a compra vem ao confirmar. Diga quais no relatório.
- [ ] **Passo 5: commit** `Regra: a montagem da tropa tem 10 vagas, e Repetir carrega em vez de comprar (#203)`.

---

### Task 2: o painel com abas, 10 lugares e Comprar tropa

**Arquivos:**
- Modificar: `jogo/telas/partida/painel_do_castelo.gd`, `ligacao_do_castelo.gd`, `pecas_de_painel.gd` (se precisar de peça nova), e o que depender do nome ou da altura do painel
- Testes: `jogo/testes/telas/partida/test_painel_do_castelo.gd`, `test_painel_do_castelo_na_tela.gd`, `test_fase_inteira_na_tela.gd`, `test_presets_guardados_na_tela.gd`, `test_trabalho_por_quadro.gd`, `test_bandeira_e_castelo_no_mapa.gd`, `jogo/testes/test_principal.gd`, e um ajudante de teste só, em `jogo/testes/apoio/`, para montar e comprar tropa pela interface
- Modificar: `docs/GUIA_TESTE_MARCO_1.md` (perto das linhas 79-96) e `docs/MARCO_1_CONFERENCIA.md` (perto da linha 52): dizer só como é agora

**Interfaces:**
- Consome: `Composicao.vagas()`, `remover(indice)`, a lista compacta, a leitura da última tropa (Tarefa 1).

- [ ] **Passo 1: testes** (os textos exatos estão no desenho, seção "Painel (tela)"):
  - abrir o castelo: abas `Tropas` e `Evoluções`, com Tropas selecionada; Bandeira e Fechar continuam; não há mais o título "Castelo" nem o texto "Tropa N de 10";
  - aba Evoluções: mostra `Evoluções das tropas: em breve.`; não tem carta, lugar nem botão de comprar; voltar para Tropas mantém a montagem que estava;
  - 10 lugares em 2 linhas de 5; cada lugar com pelo menos 120 × 120 de área de toque, dentro do painel, em 1080 de largura;
  - tocar numa carta preenche o primeiro lugar vazio com o tipo certo (nome e cor do tipo); tocar num lugar ocupado o esvazia; tocar num lugar vazio não faz nada; lugar vazio mostra o número dele;
  - botão `Comprar tropa`: mostra `Comprar tropa · 280 de Comida` com o custo da montagem; segunda linha com o destino (os textos de hoje) ou o motivo (`Escolha 2 unidades` com zero, `Escolha mais 1 unidade` com uma, `Falta Comida` sem saldo); ligado só com montagem válida e saldo; o saldo mudar com o painel aberto atualiza o botão;
  - só o botão compra: tocar em Repetir, num preset, trocar de aba, fechar e reabrir não mudam o saldo nem o número de tropas;
  - comprar com buraco no meio: a tropa nasce com as unidades na ordem dos lugares, sem o buraco; depois da compra os lugares ficam vazios e o painel continua aberto;
  - Limpar esvazia os 10 lugares; presets e Salvar preset continuam funcionando com os lugares;
  - de 1920 a 3000 (de 20 em 20): o painel aberto, nas duas abas, não cobre a barra do topo nem os sinalizadores; tocar fora fecha.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente.**
- [ ] **Passo 4: atualize os dois documentos.**
- [ ] **Passo 5: suíte inteira verde.**
- [ ] **Passo 6: capturas por `SubViewport`** em 1080 × 1920 e 1080 × 2340 (painel vazio; 7 unidades de tipos misturados com um buraco no meio; pronto para comprar; sem saldo; aba Evoluções), em `C:/sistemas/arte-pixellab/capturas/`, prefixo `compra203_`, olhadas por quem implementa.
- [ ] **Passo 7: commit** `Tela: painel do castelo com abas, 10 lugares e Comprar tropa (#203)`.
