# Esteira · Pendências e menu do "oi" em tabela (#193) · Plano

> **Para quem executa:** use superpowers:subagent-driven-development ou superpowers:executing-plans, tarefa por tarefa, com TDD.

**Goal:** a lista do que espera a pessoa sai numa tabela Markdown de três colunas (Issue, Atividade, Onde fica), no comando `pendencias` e no `painel` (o menu do "oi"), para o Arthur e para o John, e as issues atribuídas à pessoa passam a aparecer nela.

**Architecture:** a tabela é montada pelo `tools/esteira` (determinístico, com testes), não pelo modelo: as skills só mostram a saída. `Item` (em `tools/esteira/painel.py`) deixa de carregar um texto pronto e passa a carregar os campos da linha; uma função única desenha a tabela e é usada pelos dois comandos. Só leitura: nada novo é escrito no GitHub e nenhuma chamada nova à API é feita (usa o que o `Painel` já coleta).

**Tech Stack:** Python 3 (só biblioteca padrão), `unittest`. Suíte: `python -m unittest discover -s tests -t .` na raiz do repositório.

**Spec:** issue #193 (critérios de aceite) e este plano. Decisões marcadas [C] são de quem planejou, por pedido de autonomia do Arthur; estão registradas na issue.

## Global Constraints

- Tudo em português (código, nomes, comentários, textos de tela, commits). Commits citam `#193`.
- TDD: teste falhando antes do código. A suíte inteira termina sem falha nem erro.
- Nenhum item é inventado: cada célula sai de dado que o `Painel` já tem (etiquetas, milestone, responsáveis, bloqueios, PRs, pedidos). Sem dado, a célula diz o que falta (`Sem sprint`), nunca um palpite.
- Comandos de leitura continuam sem escrever no GitHub e sem chamadas novas à API.
- Funciona igual no PC e em sessão na nuvem (`CLAUDE_CODE_REMOTE=true`).
- Não mexer em: `jogo/`, `GGD oficial/`, `docs/ROADMAP.md`, `docs/MVP_ESCOPO.md`.
- Não encerrar processos da máquina pelo nome.

## O desenho [C]

### A linha da tabela

`Item` passa a ter: `numero: int | None`, `link: str`, `atividade: str`, `onde: str`, `grupo: int` (0 agora, 1 sem sprint, 2 futuro) e a `chave` que já existe. `texto` continua existindo como propriedade (`f'{atividade}'` com o `#numero` quando houver), porque alertas e resumos antigos o usam.

Formato exato:

```
| Issue | Atividade | Onde fica |
|---|---|---|
| [#53](https://github.com/.../pull/53) | Homologar: Briefing identifica o autor de cada commit (#19) | Agora · PR em homologação |
```

- `|` dentro de título vira `/`; quebra de linha vira espaço.
- A atividade é cortada em 80 caracteres com `…` (cabe no celular).
- Item sem número (alerta) **não** entra na tabela: sai como linha antes dela, como hoje.
- Ordem: `grupo`, depois a `chave` de hoje (prioridade e número).

### Atividade: verbo no começo

| Origem (texto de hoje) | Atividade |
|---|---|
| `PR do John para revisar: #N título` | `Revisar o PR do John: título` |
| `Para homologar: #N título` | `Homologar: título` |
| `Decisão pedida a você: #N título` | `Decidir: título` |
| `Pronta para autorizar: #N título` | `Autorizar: título` |
| `Atribuída a você: #N título` | `Fazer: título` |
| `Seu PR precisa de ajustes: #N título` | `Ajustar o seu PR: título` |
| itens de pedido (`_itens_de_pedidos`) | o mesmo texto de hoje, reescrito para começar por verbo (`Responder: …`, `Registrar: …`, `Resolver o conflito: …`), mantendo a recomendação quando houver |

### Onde fica: só de dados

Partes separadas por ` · `, na ordem:

1. Quando:
   - etiqueta `futuro` → `Futuro` (grupo 2);
   - PR, pedido, ou issue no milestone da sprint atual → `Agora` (grupo 0);
   - issue em outro milestone → o título do milestone (grupo 1);
   - issue sem milestone e sem `futuro` → `Sem sprint` (grupo 1).
2. Marco, se a issue tem etiqueta `marco-N` → `Marco N`.
3. O que é:
   - PR para homologar → `PR em homologação`; PR do John → `PR do John`; PR com `refazer` → `PR em ajuste`;
   - pedido → `pedido de resposta`;
   - issue → a etapa dela (`entrada`, `refinando`, `pronto-para-agente`, …), se tiver.
4. `bloqueada por #5, #6`, numa parte só, com as dependências abertas (`bloqueios(p, issue)`).

Exemplos: `Agora · Marco 1 · refinando`, `Futuro`, `Sem sprint · entrada`, `Agora · PR em homologação`.

### Issues atribuídas à pessoa

Hoje só o John vê `Atribuída a você`, e só para issues da sprint. Passa a valer para os dois, olhando as issues da sprint **e** `p.abertas` (todas as abertas), sem repetir número já listado por outra regra e sem os pedidos:

- John: como hoje, qualquer etapa.
- Arthur (`arthurfjadecastro`): só as que pedem ação dele, isto é, fora das etapas `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado` e `aprovado-arthur` (nessas, o que espera por ele já aparece como PR para homologar ou o trabalho é do agente).

Com o GitHub lento (`p.abertas` vazio), a regra usa só o que há: não avisa nem inventa.

### Onde a tabela aparece

- **`pendencias`:** `O que está com você`, os avisos de erro, as linhas de alerta (itens sem número, como bullets), a tabela, e o resto igual a hoje (`Avisos leves`, `Issues abertas da sprint, por etapa`). Sem itens: `Nada esperando você agora.`
- **`painel`:** a linha `ESPERANDO VOCÊ     N itens` (sem o resumo de três itens) fica onde está; a tabela entra depois do bloco de cabeçalho e antes do menu numerado, com no máximo 8 linhas e, se sobrar, a linha `… e mais N: diga "pendências"`. Os alertas continuam nas linhas `ALERTA`.

## Review Focus

- Título com `|`, com quebra de linha, muito longo ou vazio não quebra a tabela.
- Issue atribuída ao Arthur em `homologacao` não aparece como `Fazer` (apareceria em dobro com o PR).
- Mesma issue por duas regras (atribuída e `Pronta para autorizar`) aparece uma vez só.
- GitHub indisponível: a saída ainda é legível, sem tabela vazia nem cabeçalho solto.
- A ordem põe `Agora` antes de `Sem sprint` e de `Futuro`, e dentro do grupo respeita a prioridade.

---

## Task 1 · A linha e a tabela

**Arquivos:** `tools/esteira/painel.py`; testes em `tests/esteira/test_painel.py`.

**Interfaces (produz):**
- `Item(numero, link, atividade, onde, grupo=0, chave=(-1, 0))`, com `Item.texto` como propriedade.
- `tabela(itens: list[Item], limite: int | None = None) -> list[str]`: as linhas da tabela (cabeçalho incluído) só com os itens que têm número; lista vazia se não houver nenhum; com `limite`, corta e acrescenta `… e mais N: diga "pendências"`.
- `onde_fica(p: Painel, issue: dict) -> tuple[str, int]`: o texto e o grupo de uma issue.

**Testes:** uma linha por formato da tabela acima; escape de `|` e de quebra de linha; corte em 80; item sem número fica de fora; `limite`; `onde_fica` para cada caso de "Quando" (futuro, sprint atual, outro milestone, sem milestone), com e sem `marco-N`, com etapa, com bloqueio; a ordem por grupo e chave.

Depois, `_esperando` e `_itens_de_pedidos` passam a construir os `Item` novos com as atividades e o "Onde fica" das tabelas acima. Os testes que comparavam os textos antigos mudam para os novos: liste cada um no relatório, com o que media antes e o que mede agora.

## Task 2 · Issues atribuídas

**Arquivos:** `tools/esteira/painel.py`; `tests/esteira/test_painel.py`.

**Testes:** Arthur vê `Fazer: …` para issue aberta atribuída a ele em `entrada`, em `refinando`, com `futuro` (grupo 2) e sem etapa; não vê para as cinco etapas excluídas; não vê pedido; não repete issue já listada como `Pronta para autorizar` ou `Decidir`; issue fora da sprint (só em `p.abertas`) aparece; John continua vendo as da sprint em qualquer etapa e passa a ver as de fora da sprint; com `p.abertas` vazio nada quebra.

## Task 3 · Os dois comandos

**Arquivos:** `tools/esteira/cli.py` (`_pendencias`), `tools/esteira/painel.py` (`renderizar`); testes em `tests/esteira/test_cli.py` e `tests/esteira/test_painel.py`.

**Testes:** `pendencias` com alertas e itens: alertas como bullets antes, tabela depois, resto igual; sem itens: `Nada esperando você agora.` e nenhuma linha de tabela; com erro do GitHub: aviso e nenhuma tabela vazia. `painel`: linha `ESPERANDO VOCÊ     N itens`, tabela antes do menu, 8 linhas no máximo e a linha de "mais N" com 9 ou mais itens; sem itens: sem tabela; o menu numerado continua começando em `1.` depois de uma linha em branco.

## Task 4 · Skills e documentação

- `.claude/skills/pendencias/SKILL.md` e `.claude/skills/menu/SKILL.md`: dizer que o bloco do que espera a pessoa vem numa tabela pronta (Issue, Atividade, Onde fica), que ela é mostrada como veio, sem reescrever linhas, e o que cada coluna quer dizer. Conferir `.claude/skills/scrum-master/SKILL.md` e `.claude/skills/briefing/SKILL.md`: mudar só se descreverem o formato antigo.
- `docs/TUTORIAL.md`: onde houver exemplo da saída antiga do menu ou das pendências, trocar pelo novo. Se o tutorial tiver uma lista do que cada comando mostra, acrescentar a tabela.
- Rodar de verdade, a partir desta pasta, `python tools/esteira.py pendencias --pessoa Arthur` e `python tools/esteira.py painel --pessoa Arthur` e colar a saída no relatório (se o GitHub estiver lento, dizer isso e tentar de novo depois; não inventar saída).
