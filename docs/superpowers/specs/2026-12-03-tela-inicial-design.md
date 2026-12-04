# Projeto Godot e tela inicial · desenho

Issue: #18 · Como jogador, quero abrir o jogo pelo link no celular para testar cada versão.
Decisões que valem aqui: D10 = 2,5D (#23), D11 = Godot 4.7.2 + Compatibility (#24), D8 = build web no GitHub Pages (#32).
Data: 2026-12-03 · Conversa com o Arthur.

## Intenção

Nascer o projeto do jogo já organizado (módulos, regras separadas do visual, testes) e ter, desde o primeiro dia, um link que Arthur e John abrem no celular para testar cada versão. A tela inicial é a primeira coisa que o link mostra. Ela não tem jogo por trás ainda.

## Objetivos

- Projeto Godot 4.7.2, renderizador Compatibility, na pasta `jogo/` do repositório.
- Tela inicial em pé (retrato), com a arte de referência como fundo provisório, a placa do título "Tower Defense Tactics", os botões Jogar, Configurações e Créditos, e a versão no rodapé.
- Cada botão responde ao toque e abre uma tela "Em breve" com botão Voltar.
- Testes automáticos do Godot (GUT) rodando no terminal e no GitHub.
- A cada push no `main`, o GitHub roda os testes, exporta para web e publica na raiz do GitHub Pages (o "link do dia").
- Cada PR de branch do próprio repositório publica em `/pr-<n>/` (o "link do PR", usado na homologação) e o link some quando o PR fecha.

## Fora do escopo

- Login, contas, usuário (não está no MVP; se vier, entra pelo `novo`).
- Mapa, combate, mecânicas, qualquer coisa do 2,5D (D1–D9 ainda abertas).
- Configurações e Créditos de verdade (só "Em breve").
- Arte final, logo final, sons, música, APK Android.

## Anti-objetivos (falharia mesmo funcionando)

- Regra de jogo dentro de script de cena.
- Título ou botões cortados em algum celular em pé.
- Versão no rodapé que não corresponde ao commit publicado.
- Código de terceiros copiado para dentro do projeto além do framework de testes.

## Restrições

- Godot 4.7.2 estável, renderizador Compatibility (o único que roda no navegador).
- Export web **sem threads** (a opção "Thread Support" desligada): o GitHub Pages não deixa configurar os cabeçalhos COOP/COEP que a versão com threads exige.
- O branch principal é o `main` (padrão do repositório; os PRs apontam para ele).
- Origem do Pages: branch `gh-pages` com subpastas, como já decidido no desenho da esteira (`2026-12-01-esteira-design.md`, seção 10, decisão C4). O modo "GitHub Actions" substitui o site inteiro a cada deploy e não comporta os links por PR.
- A arte em `arte/referencias/tela-inicial/` é referência e fica fora de `jogo/`, então o Godot nunca a importa (não precisa de `.gdignore`). O fundo usado no jogo é uma **cópia** de `fundo-sem-botoes.png` dentro de `jogo/`, marcada como provisória.
- A arte tem o logo "MYTHOLOGY DEFENSE" desenhado; o nome do jogo é "Tower Defense Tactics".
- O Godot não está instalado no PC do Arthur; a instalação faz parte do trabalho.
- O CI atual (`.github/workflows/testes.yml`) roda os testes Python da esteira; ele continua como está.
- Processo: TDD, verificação antes de dizer pronto, revisão antes do merge (CLAUDE.md).

## Abordagens consideradas

| | Abordagem | Troca | Escolha |
|---|---|---|---|
| A | Por funcionalidade, regras separadas do visual (`nucleo/`, `telas/`, `compartilhado/`, `dados/`) | Cada tela é um módulo fechado; regras testáveis sem cena e portáveis para 3D ou outro motor. Pede disciplina | **Escolhida** (recomendação aceita pelo Arthur) |
| B | Por tipo de arquivo (`scenes/`, `scripts/`, `assets/`) | Familiar, mas espalha cada funcionalidade e mistura regra com visual | Descartada |
| C | Modelo pronto da comunidade (menu, config, créditos) | Rápido, mas muito código e decisões de terceiros, ruim para TDD | Descartada |

Fundo da tela: **arte de referência como fundo provisório** (escolhido) em vez de greybox. Logo: **placa do Godot com o título por cima** do logo da arte (escolhido) em vez de editar a imagem.

## O que foi decidido

### Estrutura

```
jogo/
  project.godot
  principal.tscn / principal.gd   cena raiz que troca as telas
  nucleo/              regras puras, sem nós de cena (vazio por agora, com LEIAME)
  telas/
    tela_inicial/      tela_inicial.tscn, tela_inicial.gd
    em_breve/          em_breve.tscn, em_breve.gd
  compartilhado/
    versao/            versao.gd (lê a versão do build)
    tema/              tema.tres (fontes, cores, botões)
  arte/provisoria/     fundo_tela_inicial.png (cópia da referência)
  dados/               números do jogo (vazio por agora, com LEIAME)
  testes/              testes GUT, espelhando as pastas acima
  addons/gut/          framework de testes
```

Regra da estrutura: nada em `nucleo/` depende de nós, cenas ou do motor além de tipos básicos; telas só falam com o núcleo por funções.

### Tela inicial

```
┌──────────────────────┐
│  (deuses ao fundo)   │
│ ┌──────────────────┐ │
│ │  TOWER DEFENSE   │ │  placa do Godot sobre o logo da arte
│ │     TACTICS      │ │
│ └──────────────────┘ │
│  (cidadela, trilha)  │
│ ┌──────────────────┐ │
│ │      JOGAR       │ │  botão grande
│ └──────────────────┘ │
│   [ CONFIGURAÇÕES ]  │
│   [   CRÉDITOS    ]  │
│       v0.1.0 · a1b2c3d│  versão do build
└──────────────────────┘
```

- O jogo é sempre em pé (retrato), resolução base 1080 × 1920. Decisão do Arthur: travado em retrato e em tela cheia.
- Celulares-alvo do teste: o **iPhone do Arthur (Safari)** e o **Android do John (Chrome)**. Os dois precisam abrir o link.
- Tela cheia e trava em retrato no web: o export liga o modo **app da tela de início** (PWA do Godot) com `display = fullscreen` e `orientation = portrait`. Ao "Adicionar à Tela de Início" (iPhone) ou "Instalar app" (Android), o jogo abre em tela cheia e em pé. Aberto no navegador comum, ocupa toda a área em pé disponível.
- Celular deitado ou computador (no navegador não dá para travar; o Arthur disse que tanto faz): a tela em pé fica centralizada com faixas escuras nas laterais.
- No app Android (futuro), a orientação fica travada em retrato nas configurações do projeto.
- A arte cobre a tela inteira (corta as sobras nas bordas quando a proporção do celular for diferente de 9:16).
- Título, botões e rodapé ficam numa área segura que sempre cabe na tela visível, em qualquer proporção de celular em pé, respeitando o recorte da câmera e as barras do sistema.
- A placa do título cobre o logo da arte na posição dele.
- O título diminui até caber inteiro na placa, e as margens usam o maior entre 5% / 6% da tela e a área segura real do aparelho.
- Botões com tamanho de toque confortável (pelo menos 48 dp de altura).

### Navegação

- Jogar, Configurações e Créditos abrem a tela "Em breve", que mostra o nome do que foi tocado e um botão Voltar.
- Voltar retorna à tela inicial.

### Versão

- Formato no rodapé: `v<versão> · <commit curto>`. Ex.: `v0.1.0 · a1b2c3d`.
- `<versão>` vem do `project.godot` (`application/config/version`), começando em `0.1.0`.
- No GitHub, antes do export, o workflow grava o commit curto num arquivo que o jogo lê. Sem esse arquivo (rodando no PC), o rodapé mostra `v0.1.0 · dev`.

### Publicação

- Novo workflow do jogo no GitHub: baixa o Godot 4.7.2 e os modelos de export, roda os testes GUT, exporta o preset web e publica na branch `gh-pages`.
  - Push no `main`: publica na raiz (link do dia), sem apagar as pastas `pr-<n>/`.
  - PR de branch do próprio repositório (aberto ou atualizado): publica em `pr-<n>/`.
  - PR fechado: apaga `pr-<n>/`.
- O build do PR usa o commit da cabeça do PR (não o merge com o `main`), então o rodapé mostra exatamente o código publicado.
- Teste falhando impede a publicação.
- Ligar o GitHub Pages com origem na branch `gh-pages` é um passo único no repositório, feito pelo Arthur com o seu ok.
- O painel da esteira (`tools/esteira/painel.py`) hoje mostra o último run de qualquer workflow no `main`. Ele passa a mostrar o último run do **workflow do jogo**, que é o build. (Decisão do construtor, registrada.)

### Testes (GUT)

- Versão: formatação do rodapé com e sem commit.
- Tela inicial: os três botões existem, estão visíveis e cabem na área visível em proporções de 9:16, 9:19,5 e 9:21 (e 3:4, de tablet em pé); em 16:9 (deitado) a tela em pé fica centralizada e inteira.
- Navegação: cada botão leva à tela "Em breve" com o texto certo; Voltar retorna.
- A verificação de toque real e do link no celular é manual, na homologação do Arthur e do John.

## O que fica para o construtor

- Versão exata do GUT compatível com o Godot 4.7.2 (verificar antes de começar).
- Como baixar o Godot no GitHub (ação pronta ou download direto) e onde instalar no PC do Arthur.
- Fonte, cores e desenho da placa e dos botões (sóbrio, combinando com a arte; provisório).
- Posição exata da placa sobre o logo da arte.
- Nome e formato do arquivo de commit gerado no build.
- Como a troca de telas é feita (troca de cena ou nó raiz que troca filhos), desde que testável.

## Critérios de aceite (da #18)

- Abre pelo link no celular do Arthur (iPhone, Safari) e do John (Android, Chrome), em pé, sem cortar o título nem os botões.
- Adicionado à tela de início, abre em tela cheia e em pé nos dois celulares.
- O botão Jogar responde ao toque.
- A versão do rodapé é a do commit publicado.
