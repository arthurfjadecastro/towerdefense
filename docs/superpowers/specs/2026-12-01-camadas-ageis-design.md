# Camadas ágeis da esteira · Design

| Campo | Valor |
|---|---|
| Data | 2026-12-01 |
| Status | **Aprovado pelo Arthur** ("labels; o que já decidimos podemos seguir em frente"). Itens marcados **[decisão do construtor]** foram decididos por Claude dentro desse aval e ficam para conferência |
| Estende | `docs/superpowers/specs/2026-12-01-esteira-design.md` (a esteira). Tudo de lá continua valendo |

---

## 1. Intenção

Arthur e John querem que a esteira tenha os níveis do ágil (épico, história, tarefa), **prioridade** e **tamanho**, com **rastreabilidade** de ponta a ponta, para conduzir o projeto conforme o jogo cresce. Querem também que o próprio processo **melhore a cada sprint**, porque "ele é vivo".

**Sucesso:** a qualquer momento, cada um sabe o que é mais importante agora (prioridade), a que objetivo maior uma tarefa serve (nível), de onde veio uma mudança e o que a prova (rastreabilidade). A cada sprint o time vê números simples de desempenho e escolhe pelo menos uma melhoria de processo.

## 2. Práticas de mercado que embasam o desenho

| Prática | Fonte | Onde entra |
|---|---|---|
| Toda sprint termina com o jogo jogável | Scrum para jogos (Clinton Keith), [notas CS 415](https://cs.ccsu.edu/~stan/classes/CS415/notes/02-Scrum.html) | Link do dia e link por PR (esteira §10) |
| Review de sprint como playtest; "inspecionar e adaptar" | [Unity Learn](https://learn.unity.com/tutorial/why-agile.md?language=en) | Homologação (esteira §5.1) + `/fechar-sprint` |
| Funcionalidades escolhidas pelo valor para o jogador | [notas CS 415](https://cs.ccsu.edu/~stan/classes/CS415/notes/02-Scrum.html) | História escrita como "Como jogador, quero…" |
| Fatias verticais priorizadas cedo | [Game Developer](https://gamedeveloper.com/design/paper-burns-game-design-with-agile-methodologies) | Épicos = marcos do MVP |
| Hierarquia nativa por sub-issues | [GitHub REST: sub-issues](https://docs.github.com/en/rest/issues/sub-issues) | Ligação épico → história → tarefa |

## 3. Decisões tomadas

| # | Decisão | Origem |
|---|---|---|
| A1 | Níveis épico → história → tarefa | Arthur |
| A2 | Prioridade P0 · P1 · P2 · P3, relativa ao marco atual | Arthur (mesmo vocabulário das Propostas P0) |
| A3 | Tamanho P · M · G | Arthur |
| A4 | Rastreabilidade hipótese → épico → história → tarefa → PR → testes → homologação | Arthur |
| A5 | Melhoria contínua com métricas e ao menos 1 melhoria de processo por sprint | Arthur |
| A6 | Níveis marcados por **labels** (não pelos tipos nativos do GitHub, ainda não testados no repositório) | Arthur |
| A7 | Ligação entre níveis por **sub-issues nativas** (REST) | Arthur (proposta aceita) |

## 4. Labels novos

| Grupo | Labels | Regra |
|---|---|---|
| Nível | `epico`, `historia`, `tarefa` | Exatamente um por item refinado |
| Prioridade | `P0`, `P1`, `P2`, `P3` | Exatamente um por item refinado |
| Tamanho | `tam-P`, `tam-M`, `tam-G` | Exatamente um por **história** |
| Natureza | acrescenta `processo` aos existentes (`ideia`, `bug`, `mudanca`, `definicao`, `hipotese`) | Melhorias do próprio processo |

**Item refinado** = qualquer issue aberta que saiu de `entrada`/`futuro` (está em `refinando` ou além). Ideias cruas não precisam de nível nem prioridade. **[decisão do construtor]**

Significado da prioridade (vale para o marco atual; revista no `/fechar-sprint`):

| Prioridade | Significa |
|---|---|
| P0 | Bloqueia o marco atual ou quebra o jogo |
| P1 | Necessária para fechar o marco atual |
| P2 | Próximo horizonte |
| P3 | Algum dia |

## 5. Os níveis e como trabalham juntos

| Nível | O que é | Pai | Quem homologa | Como fecha |
|---|---|---|---|---|
| Épico | Pedaço grande do jogo (normalmente um marco ou sistema) | — | — | Fechado à mão quando todas as histórias fecham (o `/fechar-sprint` sugere) |
| História | "Como jogador, quero X para Y" + critérios de aceite. Bug que muda o que o jogador vê também é história | Épico (recomendado; ausência gera aviso, não bloqueio) | **Gestores, pela homologação** | Pelo PR, via `Closes #n` |
| Tarefa | Passo técnico de uma história | História (**obrigatório**) | Ninguém: testes automáticos | Pelo mesmo PR da história |

**Uma história = uma branch = um PR. As tarefas da história são fechadas pelo mesmo PR** (`Closes #historia, Closes #t1, Closes #t2`). **[decisão do construtor]** Motivo: a regra de ouro e a homologação continuam por PR, exatamente como já estão no código. Nada muda na trava do merge.

## 6. Refinar

O passo `refinando` (esteira §5) ganha um comando próprio.

- Skill `refinar` (gatilhos: "refinar", "refinar o #N", "detalhar"): pergunta nível, prioridade, tamanho (se história), pai e, para histórias, a frase "Como jogador, quero… para…" e os critérios de aceite. Mostra o resumo e pede confirmação.
- CLI `refinar --issue N --nivel {epico|historia|tarefa} --prioridade {P0..P3} [--tamanho {P|M|G}] [--pai M] [--hipotese H-xx]`:
  - troca `entrada`/`futuro` por `refinando`; aplica nível, prioridade e tamanho, removendo os conflitantes;
  - liga ao pai como sub-issue (`POST repos/{repo}/issues/{pai}/sub_issues` com o `id` da issue, `replace_parent: true`);
  - com `--hipotese`, acrescenta ao corpo a linha `Hipótese: H-xx` (se ainda não houver);
  - recusa, sem escrever, combinações inválidas: tarefa sem pai; pai que não seja do nível acima (tarefa → história, história → épico); tamanho fora de história.
- `novo` ganha `--tipo processo`.

## 7. Validação contínua ("valide")

Regras puras em `regras.py`, usadas pelo painel e pelo CLI:

| Regra | Onde aparece |
|---|---|
| Item refinado sem nível ou sem prioridade | Alerta no menu de quem o criou e do Arthur |
| Mais de um nível ou mais de uma prioridade | Alerta |
| História sem tamanho | Alerta |
| Tarefa sem história-pai | Alerta |
| História sem épico | Aviso leve (só no `pendencias`) |
| P0 aberto sem responsável | Alerta no menu dos dois |

## 8. Prioridade no dia a dia

- `pendencias` e "Esperando você" ordenam por prioridade (P0 primeiro), depois pelo número.
- O cabeçalho do menu ganha a linha `P0 ABERTOS  <n>: <títulos>` quando houver.
- O PC 24h (Plano 2) pega a tarefa autorizada de **maior prioridade**, e não mais a mais antiga. **[decisão do construtor]**

## 9. Rastreabilidade

CLI `rastrear --issue N` (skill `rastrear`, gatilhos: "rastrear", "de onde veio", "o que liga o #N") imprime, para qualquer item:

```
Hipótese H-01 (do GDD §2.5)
└─ Épico #3  Combate e produção de tropas · P1
   └─ História #7  Como jogador, quero montar uma tropa… · P1 · tam-M
      ├─ Tarefa #8  Regra de bloqueio garantido · fechada
      └─ Tarefa #9  Montagem 2–10 unidades · aberta
      PR #12 (Closes #7, #8, #9) · testes: verde · homologação: Arthur homologo (versão 3f2a9c1)
```

Fontes, todas REST: `issues/{n}` (corpo e labels), `issues/{n}/sub_issues`, o pai via o campo `parent` ou percorrendo sub-issues **[detalhe do construtor]**, PRs cujo corpo cita `#n` (`pulls?state=all&per_page=100`), check runs do head e homologações (biblioteca existente).

## 10. Métricas e melhoria contínua

CLI `metricas --sprint "Sprint N"` (usado pelo `/fechar-sprint`, e pelo `pendencias` quando pedido). Tudo calculado do GitHub:

| Métrica | Cálculo |
|---|---|
| Velocidade | Histórias do milestone fechadas; também a soma dos tamanhos (P=1, M=2, G=3) **[decisão do construtor]** |
| Tempo de fluxo | Mediana, nas histórias fechadas, de "último `pronto-para-agente` válido" até o `merged_at` do PR que a fechou |
| Homologação de primeira | % dos PRs mesclados na sprint que nunca receberam `refazer` |
| Bugs escapados | Issues `bug` criadas na sprint que citam uma história já fechada |
| Build verde | % dos PRs mesclados na sprint cujo primeiro check run `testes` passou |

**Melhoria contínua no `/fechar-sprint`:**
1. Mostra as métricas da sprint e a comparação com a anterior.
2. Na retrospectiva, pergunta: "o que atrapalhou o processo?".
3. Registra cada resposta como issue `processo` (via `novo`).
4. Pede para escolher **ao menos uma** melhoria `processo` para a próxima sprint, com prioridade.
5. Registra no `docs/ROADMAP.md` (Histórico de ajustes) qual melhoria entrou.

## 11. Configuração e documentos

- `configurar` cria os labels novos (seção 4).
- `docs/TUTORIAL.md` ganha a seção "Níveis e prioridades" (âncora `#niveis-e-prioridades`) e atualiza os roteiros "tive uma ideia" e "fim da sprint". A `ajuda` passa a poder apontar para essa âncora.
- `CLAUDE.md`: comandos `refinar`, `rastrear` e `metricas` na tabela.
- `docs/ROADMAP.md`: os 7 itens da Sprint 1 passam a ser criados como 1 épico ("Preparação") + histórias e tarefas, com prioridade. **[decisão do construtor]**

## 12. Fora deste desenho

- Tipos nativos de issue do GitHub: testar depois da publicação; migração vira item `processo` se o teste passar.
- Quadro visual (GitHub Projects): continua fora do Claude (GraphQL bloqueado na nuvem); vocês podem usá-lo no app do GitHub.
- Estimativa em horas ou pontos finos.

## 13. Respostas ao revisor do desenho [decisões do construtor]

| # | Pergunta | Decisão |
|---|---|---|
| 1 | Qual issue o questionário lê num PR que fecha várias? | A que tem o label `historia` entre os `Closes/Fixes/Resolve #n` do corpo. Sem nenhuma história, usa a primeira citada (compatível com hoje). Com duas ou mais histórias, `questionario` e `homologar` recusam: "um PR, uma história". Painel e `rastrear` consideram **todas** as issues citadas |
| 2 | Quem pode aplicar os labels novos? | Arthur **e** John: são gestores. Nenhum dos novos é restrito; `label_valido` passa a aceitá-los. O PC escolhe por prioridade **só entre itens com `pronto-para-agente` válido (do Arthur)**, então a autorização continua só dele. Com `TD_AGENTE=1`, `refinar` recusa: o agente não refina nem reprioriza |
| 3 | O que é "Hipótese H-xx" e onde mora? | Issue com label `hipotese` cujo título começa por `H-xx`. `--hipotese H-xx` só é aceito se essa issue existir (aberta ou fechada); grava `Hipótese: #<n>` no corpo. `rastrear` mostra `Hipótese H-01 · #n <título>`. Nada de ler o GDD. As 15 hipóteses das Propostas P0 são criadas como issues na publicação, com o "ok" do Arthur |
| 4 | Como descobrir o pai? | De cima para baixo: para cada épico e história abertos, `GET issues/{n}/sub_issues?per_page=100`, montando o mapa filho → pai. Não depende do campo `parent`. No painel, essa varredura respeita o prazo de leitura; se o prazo acabar, os alertas estruturais são pulados com o aviso "validação incompleta (GitHub lento)" |
| 5 | Alertas sobre quais itens? | Todas as issues abertas refinadas, com ou sem milestone (`issues?state=open&per_page=100`, filtradas em memória). "Quem criou" = autor da issue (`user.login`). O Arthur vê todos os alertas; o John vê os das issues que ele criou ou que estão atribuídas a ele. "P0 sem responsável" vale para os dois |
| 6 | Métricas: de onde vem cada evento? | `pronto-para-agente` é aplicado na **história** (a autorização é por história; o PC executa as tarefas dela no mesmo PR). `refazer` é lido nos eventos do **PR** (é lá que a homologação aplica). Bug escapado = issue `bug` criada na sprint com a linha `Relacionada: #n` apontando para história já fechada; o `novo` pergunta isso para bugs (opcional); sem dados → "sem dados". Build verde = % dos PRs mesclados em que nenhum check run `testes` falhou em nenhum commit do PR. Sem sprint anterior → "primeira sprint, sem comparação" |
| 7 | Issues e roadmap existentes? | Nada foi publicado ainda: não há o que migrar. A estrutura da Sprint 1 (épico, histórias, tarefas, prioridades, tamanhos) é escrita no plano e só é criada no GitHub na publicação, com o "ok" do Arthur |
| 8 | Ordem e impasse no `/fechar-sprint` | Ordem: métricas → retrospectiva → cria o milestone da próxima sprint → registra as issues `processo` → atribui a escolhida ao novo milestone com P1 (padrão). Se o time não quiser nenhuma, registra no Histórico de ajustes "nenhuma melhoria escolhida — motivo" e segue: é um padrão forte, não um bloqueio |
| 9 | Ordenação | P0 → P1 → P2 → P3 → sem prioridade; empate pelo número. Itens de PR herdam a prioridade da história que fecham. Alertas sempre antes de tudo |
| 10 | `refinar` com pai ainda não refinado | Recusa: o pai precisa ter o nível certo. Mensagem: "Refine o #<pai> primeiro (ele ainda não tem nível)" |

## 14. Critérios de aceite

1. `refinar` aplica nível, prioridade e tamanho, liga ao pai como sub-issue e recusa as combinações inválidas sem escrever nada.
2. O menu e `pendencias` ordenam por prioridade e mostram os alertas da seção 7.
3. `rastrear` mostra a cadeia completa da seção 9 para um item de cada nível.
4. `metricas` calcula as cinco métricas de uma sprint de exemplo (dados falsos nos testes).
5. `/fechar-sprint` conduz as métricas, a retrospectiva e a escolha de ao menos uma melhoria `processo`.
6. `configurar` cria os labels novos, sem recriar os existentes.
7. Tutorial, `CLAUDE.md` e ROADMAP atualizados; teste de âncoras inclui `#niveis-e-prioridades`.
8. Tudo funciona por `gh api` REST, inclusive na nuvem.
