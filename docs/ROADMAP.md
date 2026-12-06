# Roadmap · Tower Defense Tactics

Este arquivo diz **para onde vamos e em que ordem**. O dia a dia (quem faz o quê, o que está aberto) fica nas issues do GitHub. O briefing diário junta os dois.

| Fonte | Responde | Onde |
|---|---|---|
| Este arquivo | Marcos, sprint atual, objetivo, o que vem depois, ajustes feitos | `docs/ROADMAP.md` |
| Escopo do MVP | O que entra e o que fica fora | [`docs/MVP_ESCOPO.md`](MVP_ESCOPO.md) |
| Issues + milestone | Tarefas, responsável, status, links | GitHub → Issues (milestone = sprint) |
| GDD | Regras do jogo | `GGD oficial/` |
| Tutorial da esteira | Como trabalhar: comandos, etiquetas, roteiros, primeiros passos | [`docs/TUTORIAL.md`](TUTORIAL.md) |

---

## Marcos do MVP

O MVP tem três marcos (`docs/MVP_ESCOPO.md`, seção 3). Cada marco termina com um teste, e o seguinte só começa depois do veredito desse teste.

| Marco | Objetivo | Sai quando | Status |
|---|---|---|---|
| 1 · Núcleo | Combate, economia, torre e produção de tropas jogáveis | Teste do Marco 1 feito e registrado | **Em andamento**: jogável no link, falta o teste |
| 2 · Eras | Eras e evoluções; Ouro vira disputa | Teste do Marco 2 feito | Planejado |
| 3 · MVP completo | Herói, Favor, tutorial | Teste completo do GDD §2.5 com veredito | Planejado |

A preparação (decisões do escopo, projeto Godot, link de teste) foi feita dentro da Sprint 1 do Marco 1. Não existe mais "Marco 0".

---

## Marcos e sprints: a sequência

**Como funciona:** cada marco tem sprints de 1 a N. Não se sabe de antemão quantas: a sprint seguinte nasce do que a anterior mostrou. Cada sprint tem um **ponto de ouro**: a cena que, quando acontece, diz que a sprint cumpriu o que prometeu. Só a sprint atual tem data.

### Marco 1 · Núcleo de combate e produção

| Sprint | Ponto de ouro | Situação |
|---|---|---|
| 1 · Construir o núcleo | Abrir o link no celular e jogar a praia de Troia inteira, da primeira tropa até a tela de resultado | Em execução; ponto de ouro atingido |
| 2 · Testar e ajustar o núcleo | Arthur e John jogam a mesma versão, seguem o roteiro e dão o veredito do Marco 1: produzir tropas é escolha ou tarefa? | Planejada |

### Marco 2 · Eras e evoluções

| Sprint | Ponto de ouro | Situação |
|---|---|---|
| 3 · Eras do castelo | O jogador junta Ouro, sobe o castelo de era e sente que isso custou uma torre | Horizonte |
| 4 · Evoluções das tropas | O jogador evolui infantaria, arqueiro e cavalaria, e o Ouro vira disputa entre torre, era e evolução. Fecha com o teste do Marco 2 | Horizonte |

### Marco 3 · Herói, Favor e tutorial (MVP completo)

| Sprint | Ponto de ouro | Situação |
|---|---|---|
| 5 · Heitor e o Favor Divino | O herói entra em campo, segura dois inimigos, morre, e o jogador decide se gasta Favor para trazê-lo de volta | Horizonte |
| 6 · Tutorial e teste completo | Uma pessoa que nunca viu o jogo joga só com as dicas da fase, e o teste completo dá o veredito do MVP | Horizonte |

A divisão dos Marcos 2 e 3 em duas sprints cada é estimativa: pode ser uma ou três. O Marco 1 pode ganhar uma Sprint a mais se o ajuste do núcleo não couber na Sprint 2.

---

## Sprint atual

<!-- O briefing lê esta seção. Mantenha o formato "- Campo: valor". -->

- Sprint: 1
- Datas: 2026-12-01 a 2026-12-07
- Marco: 1 · Núcleo
- Objetivo: abrir o link no celular e jogar a praia de Troia inteira, da primeira tropa até a tela de resultado
- Milestone no GitHub: Sprint 1
- Etapa: execução
- Bloqueios conhecidos: nenhum. Falta a correção dos botões em cima da rota (#180) e a homologação dos PRs

### Itens da Sprint 1

As issues estão no GitHub: a preparação no milestone **Sprint 1** (épico #17) e a construção do núcleo no épico #57.

| Nível | Título | Situação |
|---|---|---|
| Épico | Preparação do Marco 1 (#17): decisões D1 a D11, projeto Godot e link de teste, greybox do mapa, tabela de status v0, roteiro do teste, hipóteses H-01 a H-15 | Feito; PRs #53 a #56 esperam homologação |
| Épico | Marco 1 jogável (#57): os 11 itens do Marco 1 do escopo, com teste automático, e a fase conferida do começo ao fim | Feito, numa pilha de PRs (#61 a #165); espera homologação |
| Correções do teste | Tocar na torre com tropas ao lado (#163); botão Confirmar na compra (#166, pedido do John); plural, painel da onda e telas altas (#168); desempenho medido no registro (#169) | Feitas (PRs #165, #174, #175, #176) |
| Correção do teste | Botões de ação fora das rotas (#180, achado do Arthur no celular) | Em andamento |
| Tarefa técnica | Suíte de testes mais rápida (#170) | Feita (PR #182) |
| GDD | Decisões de dezembro no texto do GDD v0.10 (PRs #126, #127, #134) | Feito; espera homologação |

Etapas de uma sprint, nesta ordem: **planejamento → execução → revisão → fechada**.

---

## Próxima sprint: Sprint 2 · Testar e ajustar o núcleo (Marco 1)

**Ponto de ouro:** Arthur e John jogam a mesma versão, seguem o roteiro e dão o veredito do Marco 1.

**De onde ela vem:** do teste da Sprint 1. O jogo faz o que o GDD diz; jogando, o John e o Arthur pediram regras diferentes em três pontos. Regra nova não é correção: entra aqui, com as perguntas respondidas.

| # | História | Issue | Depende de |
|---|---|---|---|
| 1 | Como produtores, queremos jogar a mesma versão do Marco 1 e registrar o veredito das hipóteses, para decidir se o núcleo segue | a registrar na abertura da sprint | Versão de corte do Marco 1; roteiro do teste (PR #56) |
| 2 | Como gestores, queremos o Marco 1 homologado e na principal, para a pilha de PRs não ficar aberta | a registrar na abertura da sprint | Decisão do Arthur sobre como homologar a pilha |
| 3 | Como gestores, queremos o GDD v0.11 juntado com as decisões de dezembro, para ter uma fonte só das regras | #125 | O John subir a v0.11 |
| 4 | Como jogador, quero as tropas mandadas ao mesmo ponto em fila dentro da rota, para nenhuma ficar na área fora do caminho | #177 | Pedidos #171, #178 e #179 |
| 5 | Como jogador, quero as tropas dentro da rota e a luta dividida em duelos, para enxergar quem luta com quem | #167 (duas histórias: os lugares e a repartição da luta; mostrar quem luta com quem) | Pedidos #172 e #173, mais três perguntas ainda por fazer; um protótipo para ver no celular antes de virar regra |
| 6 | Antecipar a onda fora da janela de 15 segundos | pedido #181 | Só vira história se o John mudar a regra |

Os números de desempenho do celular entram pela história 1: o registro da partida já mede (#169).

---

## Depois da Sprint 2 (horizonte, não compromisso)

| Horizonte | O que | Gatilho para começar |
|---|---|---|
| Marco 2 | Sprints 3 e 4: eras do castelo; evoluções das tropas | Veredito do teste do Marco 1 |
| Marco 3 | Sprints 5 e 6: Heitor e Favor; tutorial e teste completo | Veredito do teste do Marco 2 |

Datas só existem para a sprint atual. As demais ganham data quando entram como sprint.

---

## Como o roadmap se adapta

O roadmap muda por evidência, não por calendário. Três momentos mexem nele:

### 1. Todo dia, no briefing (só aponta, não muda)

O briefing compara o andamento com o tempo e avisa quando:

- passou da metade da sprint e menos de um terço dos itens fechou;
- um item está `bloqueado` há mais de 2 dias;
- uma decisão pendente trava um item da sprint;
- o link de teste está quebrado (último build falhou).

Quem decide o ajuste são vocês.

### 2. Quando chega uma ideia ou mudança no meio da sprint

| Situação | Para onde vai |
|---|---|
| Corrige algo que o marco atual prometeu e é pequeno | Entra na sprint atual, registrado no item afetado |
| É regra nova ou mudança de regra que saiu do teste do marco atual | Sprint seguinte **do mesmo marco**, com as perguntas respondidas por quem decide a regra |
| É assunto de outro marco (eras, evoluções, herói, Favor, tutorial) | Vai para o marco dele: issue com label `futuro`, sem milestone, até a sprint daquele marco abrir |
| Não é do MVP (`docs/MVP_ESCOPO.md`, seção 5) | Issue com label `futuro`. Não entra em sprint nenhuma do MVP |
| Muda o objetivo do marco | Para tudo e decide junto: replanejar ou adiar |
| Tem dúvida real se funciona | Vira hipótese a testar (label `hipotese`) |

**A pergunta de fechamento do escopo.** Antes de fechar uma sprint, e sempre que chegar um pedido novo, o Scrum Master pergunta: "isto é do marco atual e desta sprint?". Se for correção do que o marco prometeu, volta para a sprint. Se não for, é realocado pela tabela acima, e a sprint fecha com o escopo dela. Quem decide a realocação são o Arthur e o John; o Scrum Master aponta e propõe.

### 3. No fechamento da sprint (`/fechar-sprint`)

1. Fecha o milestone; o que ficou aberto volta para o backlog ou vai para a próxima sprint, com o motivo.
2. Registra o que se aprendeu (testes, surpresas).
3. Revê o horizonte acima: muda a ordem se a evidência pedir.
4. Abre a próxima sprint: objetivo, itens e milestone.
5. Acrescenta uma linha no histórico abaixo.

**Regra dos testes de marco:** se um teste derruba uma hipótese principal (H-01 a H-03), o próximo marco **não começa**. A próxima sprint volta ao núcleo.

---

## Histórico de ajustes

| Data | Sprint | O que mudou | Por quê |
|---|---|---|---|
| 2026-12-06 | 1 | Sai o Marco 0: a preparação fica dentro da Sprint 1 do Marco 1. Cada marco passa a ter sprints de 1 a N, cada uma com um ponto de ouro. Entra a visão das sprints 1 a 6, as histórias previstas da Sprint 2 e a regra de onde colocar o que chega de novo | A Sprint 1 construiu o Marco 1 inteiro, e o teste dele trouxe pedidos de regra nova (fila, duelos, antecipação). Pedido do Arthur (#183) |
| 2026-12-03 | 1 | Esteira publicada; Sprint 1 criada no GitHub; a história "decisões D1–D11" virou 11 pedidos de resposta; "Revisão crítica de gameplay" no backlog futuro (#34) | Publicação da esteira (#1) |
| 2026-12-01 | 1 | Roadmap criado; MVP em 3 marcos + preparação | Propostas P0 e escopo v1.0 |
