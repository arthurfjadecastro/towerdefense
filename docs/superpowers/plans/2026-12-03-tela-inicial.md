# Projeto Godot e tela inicial · plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** nascer o projeto Godot 4.7.2 organizado em `jogo/`, com a tela inicial (fundo provisório, placa "Tower Defense Tactics", Jogar, Configurações, Créditos, versão no rodapé), testes GUT e publicação web no GitHub Pages (link do dia + link por PR).

**Arquitetura:** uma cena raiz `principal` troca telas filhas (`tela_inicial`, `em_breve`) ouvindo sinais; telas não se conhecem. Regras puras ficam em `nucleo/` (vazio por agora). A versão é montada por uma classe estática pura. Um workflow novo testa, exporta e publica na branch `gh-pages` com subpastas.

**Tecnologia:** Godot 4.7.2 estável (renderizador Compatibility, GDScript tipado), GUT 9.7.1, GitHub Actions, GitHub Pages pela branch `gh-pages`, Python 3.12 (`unittest`) para o painel da esteira.

**Desenho:** `docs/superpowers/specs/2026-12-03-tela-inicial-design.md` (leia junto).

Issue: #18. Branch: `tela-inicial/18`. Commits citam `#18` e terminam com o trailer de coautoria da sessão.

## Restrições globais

- Godot **4.7.2 estável**; renderizador **Compatibility** (`rendering/renderer/rendering_method="gl_compatibility"` e o mesmo para mobile).
- Export web **sem threads**: `variant/thread_support=false`.
- Resolução base **1080 × 1920**, retrato; `display/window/stretch/mode="canvas_items"`, `display/window/stretch/aspect="keep_width"` (celular mais comprido cresce para baixo; deitado, computador e tablet ganham faixas nas laterais); `display/window/handheld/orientation=1` (retrato).
- PWA ligado no preset web: `progressive_web_app/enabled=true`, `progressive_web_app/display=0` (fullscreen), `progressive_web_app/orientation=2` (portrait), `progressive_web_app/ensure_cross_origin_isolation_headers=false`.
- Nome na tela: **Tower Defense Tactics**. Botões: **Jogar**, **Configurações**, **Créditos**. Tela provisória: **"<opção> · Em breve"** com botão **Voltar**.
- Versão: `application/config/version="0.1.0"`; rodapé `v<versão> · <commit curto>`, ou `v<versão> · dev` sem arquivo de commit.
- Estrutura do desenho: `nucleo/` sem dependência de nós ou cenas; telas só se comunicam por sinais.
- Godot no PC do Arthur: `C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe` (fora do repositório). Comando de testes local, a partir da raiz do repositório:
  `"$GODOT" --headless --path jogo -s addons/gut/gut_cmdln.gd -gdir=res://testes -ginclude_subdirs -gexit`
- Pages: `main` publica na raiz sem apagar `pr-*/`; PR do próprio repositório publica em `pr-<n>/`; PR fechado apaga `pr-<n>/`. Teste falhando impede publicar.
- Fora do escopo: login, mapa, mecânicas, configurações/créditos de verdade, arte final, sons, APK.

## Foco da revisão

1. **iPhone com barra do Safari e recorte de câmera:** a área visível é menor que a janela; título e botões não podem encostar no topo nem no rodapé → margens da área segura de pelo menos 5% da altura; teste na Tarefa 3.
2. **Toque duplo rápido em Jogar:** não pode abrir duas telas "Em breve" empilhadas → `principal` mantém uma única tela filha; teste na Tarefa 4.
3. **Arquivo de commit com quebra de linha ou espaços** (o `git rev-parse` grava `\n`): o rodapé não pode mostrar a quebra → `formatar` apara; teste na Tarefa 2.
4. **Abrir o link do PR (`/pr-<n>/`)**: o jogo carrega de uma subpasta; nada pode apontar para a raiz do site → o export usa caminhos relativos (padrão do Godot) e a verificação final abre os dois links.
5. **Publicação no `main` e num PR ao mesmo tempo:** um não pode apagar o outro → `concurrency: pages` sem cancelar, e o passo do `main` preserva `pr-*/`; verificado na Tarefa 6.

---

### Task 1 (Tarefa 1): Godot no PC, projeto vazio e GUT rodando

**Arquivos:**
- Criar: `jogo/project.godot`, `jogo/icon.svg` (ícone padrão do Godot), `jogo/nucleo/LEIAME.md`, `jogo/dados/LEIAME.md`, `jogo/addons/gut/` (do GUT v9.7.1), `jogo/.gutconfig.json`
- Criar: `jogo/testes/test_projeto.gd`
- Modificar: `arte/referencias/tela-inicial/LEIAME.md` (a linha do `.gdignore`: o projeto agora vive em `jogo/`, então `arte/` fica fora dele e não precisa de `.gdignore`)

**Interfaces:**
- Produz: projeto abrindo em `jogo/`; comando de testes das Restrições globais funcionando.

- [ ] **Passo 1: Instalar o Godot no PC** — baixar `Godot_v4.7.2-stable_win64.exe.zip` de `https://github.com/godotengine/godot/releases/download/4.7.2-stable/` e extrair em `C:/Users/arthu/ferramentas/godot/4.7.2/`. Baixar `Godot_v4.7.2-stable_export_templates.tpz` do mesmo lugar e extrair o conteúdo da pasta `templates/` em `%APPDATA%/Godot/export_templates/4.7.2.stable/`. Conferir: `"$GODOT" --version` imprime `4.7.2.stable.official...`.
- [ ] **Passo 2: Copiar o GUT** — baixar o código da tag `v9.7.1` de `bitwes/Gut` e copiar só a pasta `addons/gut` para `jogo/addons/gut`.
- [ ] **Passo 3: Escrever o teste que falha** em `jogo/testes/test_projeto.gd` (`extends GutTest`):

```gdscript
func test_tamanho_base_retrato():
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1080)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1920)

func test_esticar_mantem_largura():
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep_width")

func test_retrato_travado():
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)

func test_renderizador_compatibility():
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")

func test_versao_inicial():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "0.1.0")

func test_nome_do_jogo():
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Tower Defense Tactics")
```

- [ ] **Passo 4: Criar `project.godot` mínimo** (só `config/name`, `config/features=PackedStringArray("4.7")` e o plugin GUT habilitado) e rodar os testes. Esperado: FALHA nos testes de tamanho, esticar, orientação, renderizador e versão.
- [ ] **Passo 5: Completar `project.godot`** com os valores das Restrições globais (incluindo `rendering_method.mobile="gl_compatibility"`). LEIAMEs de `nucleo/` e `dados/`: uma frase cada sobre o que vai ali e a regra de não depender de cenas.
- [ ] **Passo 6: Rodar os testes.** Esperado: 6 passam, 0 falham, e o processo sai com código 0.
- [ ] **Passo 7: Commit** — `git add jogo arte/referencias/tela-inicial/LEIAME.md` · mensagem `Projeto Godot 4.7.2 com GUT (#18)`.

### Task 2 (Tarefa 2): Versão do build

**Arquivos:**
- Criar: `jogo/compartilhado/versao/versao.gd`
- Criar: `jogo/testes/compartilhado/test_versao.gd`
- Modificar: `.gitignore` (acrescentar `jogo/compartilhado/versao/commit.txt`)

**Interfaces:**
- Produz: `class_name Versao` com
  - `const CAMINHO_COMMIT := "res://compartilhado/versao/commit.txt"`
  - `static func formatar(versao: String, commit: String) -> String`
  - `static func atual() -> String` (lê `application/config/version` e o arquivo de commit; sem arquivo, commit vazio)

- [ ] **Passo 1: Teste que falha:**

```gdscript
func test_com_commit():
	assert_eq(Versao.formatar("0.1.0", "a1b2c3d"), "v0.1.0 · a1b2c3d")

func test_sem_commit_mostra_dev():
	assert_eq(Versao.formatar("0.1.0", ""), "v0.1.0 · dev")

func test_commit_com_quebra_de_linha():
	assert_eq(Versao.formatar("0.1.0", "a1b2c3d\n"), "v0.1.0 · a1b2c3d")

func test_commit_so_com_espacos_vira_dev():
	assert_eq(Versao.formatar("0.1.0", "  \n"), "v0.1.0 · dev")

func test_atual_sem_arquivo_no_pc():
	assert_eq(Versao.atual(), "v0.1.0 · dev")
```

- [ ] **Passo 2: Rodar.** Esperado: FALHA (`Versao` não existe).
- [ ] **Passo 3: Implementar `versao.gd`** (`extends RefCounted`). `atual()` usa `FileAccess.file_exists` + `FileAccess.get_file_as_string`.
- [ ] **Passo 4: Rodar.** Esperado: todos passam.
- [ ] **Passo 5: Commit** — `Versão do build no formato v0.1.0 · commit (#18)`.

### Task 3 (Tarefa 3): Tela inicial

**Arquivos:**
- Criar: `jogo/arte/provisoria/fundo_tela_inicial.png` (cópia de `arte/referencias/tela-inicial/fundo-sem-botoes.png`), `jogo/arte/provisoria/LEIAME.md` (diz que é provisória e de onde veio)
- Criar: `jogo/compartilhado/tema/tema.tres`
- Criar: `jogo/telas/tela_inicial/tela_inicial.tscn`, `jogo/telas/tela_inicial/tela_inicial.gd`
- Criar: `jogo/testes/telas/test_tela_inicial.gd`

**Interfaces:**
- Consome: `Versao.atual()`.
- Produz: cena `res://telas/tela_inicial/tela_inicial.tscn`, raiz `Control` (âncoras de tela cheia) com script `class_name TelaInicial` e
  - `signal opcao_escolhida(opcao: String)`, emitido com `"Jogar"`, `"Configurações"` ou `"Créditos"`
  - nós com nome único: `%Fundo` (TextureRect, `STRETCH_KEEP_ASPECT_COVERED`, tela cheia), `%AreaSegura` (MarginContainer, margens de 5% da altura em cima e embaixo e 6% da largura nas laterais, ajustadas em `_ready` e quando a tela muda de tamanho), `%Placa` (PanelContainer com Label "Tower Defense Tactics", sobre o logo da arte), `%BotaoJogar`, `%BotaoConfiguracoes`, `%BotaoCreditos` (Button), `%Rodape` (Label com `Versao.atual()`)

Os testes montam a tela dentro de um `SubViewport` com o tamanho lógico de cada formato de celular (com `keep_width`, a largura lógica é sempre 1080). Função auxiliar no arquivo de teste: `_montar(altura: int) -> TelaInicial`, que cria o SubViewport 1080 × altura, adiciona a tela, espera um frame e devolve a tela.

- [ ] **Passo 1: Testes que falham:**

```gdscript
const ALTURAS := [1920, 2340, 2520]  # 9:16, 9:19,5, 9:21

func test_elementos_dentro_da_area_visivel_em_todos_os_formatos():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var visivel := Rect2(0, 0, 1080, altura)
		for no in [tela.get_node("%Placa"), tela.get_node("%BotaoJogar"),
				tela.get_node("%BotaoConfiguracoes"), tela.get_node("%BotaoCreditos"),
				tela.get_node("%Rodape")]:
			assert_true(visivel.encloses(no.get_global_rect()), "%s cabe em %d" % [no.name, altura])

func test_margem_de_seguranca_no_topo_e_no_rodape():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		assert_gte(tela.get_node("%Placa").get_global_rect().position.y, altura * 0.05)
		assert_lte(tela.get_node("%Rodape").get_global_rect().end.y, altura * 0.95)

func test_botoes_nao_se_sobrepoem_e_sao_grandes():
	var tela := await _montar(1920)
	var j: Rect2 = tela.get_node("%BotaoJogar").get_global_rect()
	var c: Rect2 = tela.get_node("%BotaoConfiguracoes").get_global_rect()
	var r: Rect2 = tela.get_node("%BotaoCreditos").get_global_rect()
	assert_false(j.intersects(c)); assert_false(c.intersects(r))
	assert_gte(c.size.y, 120.0); assert_gt(j.size.y, c.size.y)

func test_fundo_cobre_a_tela():
	var tela := await _montar(2520)
	assert_true(tela.get_node("%Fundo").get_global_rect().encloses(Rect2(0, 0, 1080, 2520)))

func test_textos():
	var tela := await _montar(1920)
	assert_string_contains(tela.get_node("%Placa").find_children("*", "Label")[0].text, "Tower Defense Tactics")
	assert_eq(tela.get_node("%BotaoJogar").text, "Jogar")
	assert_eq(tela.get_node("%BotaoConfiguracoes").text, "Configurações")
	assert_eq(tela.get_node("%BotaoCreditos").text, "Créditos")
	assert_eq(tela.get_node("%Rodape").text, "v0.1.0 · dev")

func test_cada_botao_emite_sua_opcao():
	var tela := await _montar(1920)
	watch_signals(tela)
	tela.get_node("%BotaoJogar").pressed.emit()
	assert_signal_emitted_with_parameters(tela, "opcao_escolhida", ["Jogar"])
	tela.get_node("%BotaoCreditos").pressed.emit()
	assert_signal_emitted_with_parameters(tela, "opcao_escolhida", ["Créditos"])
```

- [ ] **Passo 2: Rodar.** Esperado: FALHA (cena não existe).
- [ ] **Passo 3: Montar a cena, o script e o tema.** Tema sóbrio (pedra escura e dourado, como a referência), fonte padrão do Godot; a placa fica sobre o logo da arte (na referência, o logo ocupa cerca de 25% a 42% da altura da imagem, centrado). Jogar maior que os outros dois botões, como na referência.
- [ ] **Passo 4: Rodar.** Esperado: todos passam.
- [ ] **Passo 5: Olhar a tela.** Rodar o jogo no PC numa janela 540 × 1170 e numa 1280 × 720 (deitado), tirar print de cada uma e conferir: título cobre o logo, nada cortado, faixas laterais no deitado. Mostrar os prints ao Arthur.
- [ ] **Passo 6: Commit** — `Tela inicial com fundo provisório, título e botões (#18)`.

### Task 4 (Tarefa 4): Tela "Em breve" e navegação

**Arquivos:**
- Criar: `jogo/telas/em_breve/em_breve.tscn`, `jogo/telas/em_breve/em_breve.gd`
- Criar: `jogo/principal.tscn`, `jogo/principal.gd`
- Modificar: `jogo/project.godot` (`run/main_scene="res://principal.tscn"`)
- Criar: `jogo/testes/telas/test_em_breve.gd`, `jogo/testes/test_principal.gd`

**Interfaces:**
- Consome: `TelaInicial` e `opcao_escolhida(opcao: String)` (Tarefa 3).
- Produz:
  - `class_name EmBreve` (raiz `Control`): `signal voltar`; `func configurar(opcao: String) -> void` define `%Titulo.text = "%s · Em breve" % opcao`; `%BotaoVoltar` com texto "Voltar" emite `voltar`.
  - `class_name Principal` (raiz `Control`, tela cheia): `var tela_atual: Control`; `func mostrar_tela_inicial() -> void`; `func mostrar_em_breve(opcao: String) -> void`. Sempre um único filho de tela: troca libera o anterior. Abre na tela inicial em `_ready`.

- [ ] **Passo 1: Testes que falham:**

```gdscript
# test_em_breve.gd
func test_titulo_e_voltar():
	var t: EmBreve = add_child_autofree(load("res://telas/em_breve/em_breve.tscn").instantiate())
	t.configurar("Créditos")
	assert_eq(t.get_node("%Titulo").text, "Créditos · Em breve")
	assert_eq(t.get_node("%BotaoVoltar").text, "Voltar")
	watch_signals(t)
	t.get_node("%BotaoVoltar").pressed.emit()
	assert_signal_emitted(t, "voltar")

# test_principal.gd
func test_abre_na_tela_inicial():
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	assert_true(p.tela_atual is TelaInicial)

func test_jogar_abre_em_breve_e_voltar_retorna():
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	assert_true(p.tela_atual is EmBreve)
	assert_eq(p.tela_atual.get_node("%Titulo").text, "Jogar · Em breve")
	p.tela_atual.get_node("%BotaoVoltar").pressed.emit()
	assert_true(p.tela_atual is TelaInicial)

func test_toque_duplo_nao_empilha_telas():
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	var jogar = p.tela_atual.get_node("%BotaoJogar")
	jogar.pressed.emit(); jogar.pressed.emit()
	await wait_physics_frames(2)
	assert_eq(p.get_children().filter(func(c): return c is EmBreve or c is TelaInicial).size(), 1)

func test_cena_principal_do_projeto():
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://principal.tscn")
```

- [ ] **Passo 2: Rodar.** Esperado: FALHA.
- [ ] **Passo 3: Implementar** `em_breve` e `principal`. A troca remove a tela anterior da árvore na hora (`remove_child` + `queue_free`) para o segundo toque não achar a tela velha.
- [ ] **Passo 4: Rodar todos os testes.** Esperado: todos passam.
- [ ] **Passo 5: Commit** — `Tela Em breve e navegação entre telas (#18)`.

### Task 5 (Tarefa 5): Export web com PWA

**Arquivos:**
- Criar: `jogo/export_presets.cfg` (preset `Web`, caminho `../build/web/index.html`)
- Criar: `jogo/testes/test_export.gd`

**Interfaces:**
- Produz: preset chamado exatamente `Web`; `jogo/compartilhado/versao/commit.txt` incluído no export quando existir (`include_filter="compartilhado/versao/commit.txt"`).

- [ ] **Passo 1: Teste que falha** (lê `res://export_presets.cfg` com `ConfigFile`, acha a seção cujo `name == "Web"` e confere): `platform == "Web"`, `include_filter` contém `compartilhado/versao/commit.txt`, e na seção `.options`: `variant/thread_support == false`, `progressive_web_app/enabled == true`, `progressive_web_app/display == 0`, `progressive_web_app/orientation == 2`, `progressive_web_app/ensure_cross_origin_isolation_headers == false`.
- [ ] **Passo 2: Rodar.** Esperado: FALHA.
- [ ] **Passo 3: Criar o preset** (pelo editor ou à mão) com os valores acima; ícones do PWA a partir de `icon.svg`.
- [ ] **Passo 4: Rodar os testes.** Esperado: passam.
- [ ] **Passo 5: Exportar de verdade:** `echo abc1234 > jogo/compartilhado/versao/commit.txt`, depois `"$GODOT" --headless --path jogo --export-release "Web" ../build/web/index.html`. Esperado: `build/web/index.html`, `.wasm`, `.pck` e `manifest.json` criados, sem erro. Servir `build/web` com `python -m http.server` e abrir no navegador do PC: tela inicial aparece com rodapé `v0.1.0 · abc1234`. Depois apagar `commit.txt`.
- [ ] **Passo 6: Commit** — `Export web sem threads, em tela cheia e retrato (#18)`.

### Task 6 (Tarefa 6): Workflow do jogo e publicação no Pages

**Arquivos:**
- Criar: `.github/workflows/jogo.yml`

**Interfaces:**
- Produz: workflow de nome `Jogo`, arquivo `jogo.yml` (o painel usa esse nome na Tarefa 7).

Comportamento:
- Gatilhos: `push` no `main`; `pull_request` com `types: [opened, synchronize, reopened, closed]`.
- `permissions: contents: write`; `concurrency: { group: pages, cancel-in-progress: false }`.
- Job `testes` (não roda em PR fechado): baixa e extrai `Godot_v4.7.2-stable_linux.x86_64.zip`, `godot --headless --path jogo --import`, roda o GUT com o comando das Restrições globais (binário Linux).
- Job `publicar` (`needs: testes`; só em push no `main` ou PR aberto/atualizado de branch do próprio repositório, `github.event.pull_request.head.repo.full_name == github.repository`): instala os modelos de export em `~/.local/share/godot/export_templates/4.7.2.stable/`, grava `git rev-parse --short HEAD` (no PR, o commit da cabeça do PR) em `jogo/compartilhado/versao/commit.txt`, exporta o preset `Web` e publica na branch `gh-pages`:
  - `main`: substitui o conteúdo da raiz pelo build, **preservando** as pastas `pr-*/`.
  - PR: substitui só `pr-<n>/`.
  - A branch `gh-pages` é criada vazia (órfã) se não existir. O commit na `gh-pages` diz o que publicou (`main <sha>` ou `pr-<n> <sha>`).
- Job `limpar` (PR fechado do próprio repositório): apaga `pr-<n>/` da `gh-pages`.
- Arquivo `.nojekyll` na raiz da `gh-pages`.

- [ ] **Passo 1: Escrever o workflow.**
- [ ] **Passo 2: Verificar a sintaxe** com `actionlint` (baixar o binário para `C:/Users/arthu/ferramentas/`). Esperado: nenhum erro.
- [ ] **Passo 3: Commit** — `Workflow do jogo: testes, export web e Pages (#18)`.
- [ ] **Passo 4: Verificação real (depende do push, que só acontece com o ok do Arthur):** abrir o PR, conferir que `testes` e `publicar` passam e que a `gh-pages` ganhou `pr-<n>/` com o rodapé mostrando o commit do PR. Com o ok do Arthur, ligar o Pages: `gh api -X POST repos/{dono}/{repo}/pages -f "source[branch]=gh-pages" -f "source[path]=/"`. Abrir `https://arthurfjadecastro.github.io/towerdefense/pr-<n>/` no navegador.

### Task 7 (Tarefa 7): Painel mostra o build do jogo

**Arquivos:**
- Modificar: `tools/esteira/painel.py:88`
- Modificar: `tests/esteira/test_painel.py` (linhas 43 e 256), `tests/esteira/test_cli.py` (linhas 33 e 205)

**Interfaces:**
- Consome: o arquivo `jogo.yml` (Tarefa 6).

- [ ] **Passo 1: Trocar nos testes** a URL esperada `actions/runs?per_page=1&branch=main` por `actions/workflows/jogo.yml/runs?per_page=1&branch=main`.
- [ ] **Passo 2: Rodar** `python -m unittest discover -s tests -t . -v`. Esperado: FALHA nos testes que dependem do último build.
- [ ] **Passo 3: Trocar a URL** em `painel.py:88`. A resposta tem o mesmo formato (`workflow_runs`).
- [ ] **Passo 4: Rodar a suíte Python.** Esperado: tudo passa.
- [ ] **Passo 5: Commit** — `Painel acompanha o build do jogo (#18)`.

### Task 8 (Tarefa 8): Verificação final

- [ ] **Passo 1:** rodar a suíte GUT e a suíte Python; as duas passam.
- [ ] **Passo 2:** revisão do branch inteiro (`mattpocock-skills:code-review`).
- [ ] **Passo 3:** com o PR aberto e o Pages ligado, mandar ao Arthur e ao John o link `pr-<n>/` para a homologação: abrir no iPhone (Safari) e no Android (Chrome), em pé; tocar Jogar, Configurações, Créditos e Voltar; adicionar à tela de início e abrir em tela cheia; conferir o rodapé com o commit do PR.
