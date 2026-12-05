# Marco 1 · N14 · Os presets ficam guardados no aparelho (#138) · Plano

> História da pilha do Marco 1 (épico #57). Aplica a **decisão do John no pedido #135 (opção B, 2026-12-05)**: "Fica guardado no aparelho. A próxima partida já começa com os presets que o jogador salvou." Completa a decisão #92. Decisões marcadas [C] são do construtor.

**Goal:** o preset que o jogador salva é gravado no aparelho na hora; a próxima partida (e a próxima vez que o jogo abrir) já começa com ele.

**Architecture:** o núcleo continua puro: não lê nem grava arquivo. Uma classe nova da camada da tela, `GuardaDePresets`, sabe ler e gravar um arquivo pequeno em `user://`. Quem abre a partida de verdade (`Principal`) diz à `TelaPartida` onde fica o arquivo; a tela, antes de criar a `Partida`, monta uma **cópia** da ficha da fase com os presets guardados, e grava de novo sempre que um `salvar_preset` é aceito. Sem caminho informado (é o caso de todos os testes de tela que já existem), nada é lido nem gravado.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 1 (camadas) e 8; GDD §5.1; pedidos #92 e #135.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda de natureza: nada de `FileAccess`, `user://` ou `JSON` de arquivo dentro dele.
- A ficha da fase que vem do catálogo é compartilhada: **nunca** altere a original; trabalhe numa cópia.
- Os testes não podem depender do que estiver guardado na máquina de quem roda: usam um arquivo próprio em `user://` com nome de teste e o apagam no fim; e a `TelaPartida` sem caminho informado não toca em arquivo.
- Arquivo estragado, vazio, de outra versão ou com unidade desconhecida nunca derruba o jogo: o preset correspondente começa vazio.
- Conferência no PC e na web (com o jogo fechado e aberto de novo).
- Commits citam `#138`.

## Review Focus

- A ficha da fase do catálogo fica intacta depois de uma partida com presets guardados (uma segunda tela, sem caminho, começa com os presets vazios).
- Gravação só depois de comando aceito; comando recusado não grava.
- Arquivo estragado: partida começa vazia e o próximo salvar conserta o arquivo.
- Na web, o que foi salvo sobrevive a fechar e abrir a página.
- Composição guardada que deixou de ser válida (menos de 2, mais de 10, unidade que não existe mais): preset vazio.

---

## Task 1 · `GuardaDePresets`

**Arquivos:** criar `jogo/telas/guarda_de_presets.gd`; teste em `jogo/testes/telas/test_guarda_de_presets.gd`

```gdscript
class_name GuardaDePresets extends RefCounted
## Lê e grava os presets do jogador no aparelho. Não conhece a partida.
const VERSAO := 1
## Devolve uma lista por preset; cada uma com os ids das unidades (`FichaUnidade.id`), na ordem.
## Arquivo que não existe, estragado ou de outra versão: lista vazia.
static func ler(caminho: String) -> Array[PackedStringArray]
## Grava as listas de ids. Devolve falso se não conseguiu (e não levanta erro).
static func gravar(caminho: String, presets: Array[PackedStringArray]) -> bool
```

Formato do arquivo (JSON, uma linha): `{"versao": 1, "presets": [["infantaria", "infantaria"], [], ["arqueiro", "arqueiro", "cavalaria"]]}`.

**Testes:** gravar e ler devolve o mesmo; arquivo que não existe → lista vazia; texto que não é JSON → vazia; JSON sem a chave `presets`, com `presets` que não é lista, ou com item que não é lista de textos → vazia (ou o item vira lista vazia: fixe a regra no teste); `versao` diferente de 1 → vazia; gravar num caminho impossível devolve falso sem erro. Cada teste usa um arquivo `user://teste_guarda_<nome>.json` e o apaga no fim.

## Task 2 · A partida começa com o que está guardado, e grava ao salvar

**Arquivos:** `jogo/telas/partida/tela_partida.gd` (o mínimo: receber o caminho e pedir a ficha com os presets guardados antes de criar a partida), criar `jogo/telas/partida/presets_do_jogador.gd` (junta a guarda, o catálogo e a ficha da fase), `jogo/telas/partida/ligacao_do_castelo.gd` (avisar quando um salvar foi aceito), `jogo/principal.gd` (passar o caminho de verdade); testes em `jogo/testes/telas/partida/test_presets_do_jogador.gd` e `test_presets_guardados_na_tela.gd`

```gdscript
class_name PresetsDoJogador extends RefCounted
const CAMINHO_PADRAO := "user://presets.json"
## Uma **cópia** da ficha da fase com os presets guardados em `caminho`. Os nomes e a quantidade
## de presets são os da fase; o que está guardado preenche, na ordem, os que forem válidos
## (`Composicao.valida`, com unidades das `cartas`); o resto fica como na fase.
static func aplicar(fase: FichaFase, cartas: Array[FichaUnidade], caminho: String) -> FichaFase
## Grava os presets atuais da partida.
static func guardar(tropas: Tropas, caminho: String) -> bool

# TelaPartida ganha:
var caminho_dos_presets := ""     # vazio: não lê nem grava (o padrão, e o que os testes usam)
```

- `Principal`, ao abrir a partida, define `caminho_dos_presets = PresetsDoJogador.CAMINHO_PADRAO`.
- A tela, com caminho informado, cria a `Partida` com `PresetsDoJogador.aplicar(...)`; sem caminho, como hoje.
- Quando o comando `salvar_preset` é **aceito** e há caminho, a tela (pela ligação do castelo) chama `PresetsDoJogador.guardar`. Falha ao gravar não quebra nada nem avisa o jogador [C].
- Os presets valem para o jogo todo, não por fase [C] (só há uma fase no Marco 1).
- Não há botão de apagar preset: salvar por cima troca [C].
- `tela_partida.gd` está perto de 500 linhas: o que couber em `presets_do_jogador.gd` e na ligação fica lá.

**Testes:**

- `aplicar` com arquivo que não existe: devolve cópia com os presets da fase (vazios na praia); a ficha original não é o mesmo objeto.
- `aplicar` com `[["infantaria","infantaria"], [], ["arqueiro","arqueiro","cavalaria"]]`: presets 0 e 2 preenchidos com as fichas das cartas, o 1 vazio; os nomes são os da fase; a ficha original da fase continua com os três vazios.
- Guardado com unidade desconhecida, com 1 unidade só, ou com 11: esse preset fica vazio; os outros valem.
- Guardado com mais listas que a fase tem presets: as que sobram são ignoradas.
- `guardar` e depois `aplicar` devolvem a mesma composição.
- Tela com caminho de teste: montar 2 infantarias, salvar no preset 0 → o arquivo existe e tem a composição; uma **segunda** tela criada com o mesmo caminho começa com o preset 0 preenchido e o botão com o custo; uma terceira tela **sem** caminho começa com os três vazios (a ficha do catálogo ficou intacta).
- Salvar recusado (em pausa tática) não grava: o arquivo não muda.
- Arquivo estragado no caminho: a tela abre com os três vazios, sem erro; salvar um preset conserta o arquivo.
- `Principal`: ao abrir a partida, a tela recebe `CAMINHO_PADRAO` (teste sem gravar: só confere a propriedade).

## Task 3 · O desenho

No desenho do Marco 1 (commit próprio): na parte das camadas, diga que guardar e ler o que é do jogador (presets) é da camada da tela, nunca do núcleo; na tabela "O que depende do John", acrescente ou ajuste a linha dos presets: **Decidido no #92 (opção C) e no #135 (opção B):** começam vazios; o que o jogador salva fica guardado no aparelho.

## Task 4 · Conferir no PC e na web

- PC: abrir o jogo, salvar um preset, voltar à tela inicial, jogar de novo → o preset está lá. Capturas com o prefixo `n14_`.
- **Web, o que importa:** salvar um preset, **fechar e abrir a página de novo** (o mesmo perfil do navegador) e conferir que o preset continua. O `web_captura.mjs` usa um perfil temporário novo a cada execução: acrescente a ele uma opção para usar uma pasta de perfil fixa (ou um passo de recarregar a página), sem mudar o comportamento padrão, e use-a. Se o que foi gravado **não** sobreviver na web (o Godot guarda `user://` no navegador e precisa sincronizar), investigue e corrija na `GuardaDePresets` (por exemplo, fechando o arquivo e pedindo a sincronização); se não houver jeito no export atual, pare e relate com o que descobriu.
- Apague `user://presets.json` do PC no fim da conferência, para não deixar lixo na máquina.
