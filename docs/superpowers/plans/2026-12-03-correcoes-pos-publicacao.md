# Correções pós-publicação (#41: tarefas #35, #36, #37; e #38) · Plano

> Achados do teste do Scrum Master no repositório real (2026-12-03). Autorizados pelo Arthur ("faça as correções e vamos avançar").

**Goal:** menu do John sem pedidos repetidos, recomendação fiel ao pedido, regra de atraso igual à documentada e a voz final por área registrada no processo.

**Spec:** `docs/superpowers/specs/2026-12-02-pedidos-e-scrum-master-design.md` (§8 Scrum Master) e `docs/ROADMAP.md` ("Como o roadmap se adapta"), que é a regra aprovada de atraso.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `python -W error::SyntaxWarning -m unittest discover -s tests -t .`
- Biblioteca padrão; português simples nas mensagens.
- Um PR para a história #41 (tarefas #35, #36, #37, mesmo arquivo) e um PR para o processo (#38, só documentação). Uma história = um PR.

## Task 1 · #35 Pedido atribuído ao John aparece uma vez

`tools/esteira/painel.py`, `_esperando`, ramo do John: pular `numeros_de_pedidos(p)` também em "Atribuída a você", como o ramo do Arthur já faz.

Teste: pedido na sprint, atribuído ao John, sem resposta dele → uma linha só ("… · responda: …"), nenhuma "Atribuída a você: #n". Pedido já respondido e atribuído → nenhuma linha.

## Task 2 · #36 Recomendação com mais de uma opção

`_recomendacao`: aceita no começo do texto uma ou mais letras de opção existentes, ligadas por "ou", "e", "," ou "/", seguidas de ":", ".", "-", "—" ou fim. Devolve esse trecho ("A ou B"). Letra só com maiúscula (evita "a arte" virar "A"). Caso contrário, o texto curto como hoje.

Testes: "A ou B: motivo" → "A ou B"; "A: motivo" → "A"; "a arte é pintada" → texto curto, nunca "A".

## Task 3 · #37 Regra de atraso igual ao ROADMAP

Regra aprovada: **passou da metade da sprint** (dia > total/2) **e menos de um terço dos itens fechou** → "atrasado". Pedidos de resposta continuam contando no total: são trabalho da sprint e fecham quando decididos [decisão do construtor].

Testes: dia 3 de 7, 0 de 17 → "no ritmo"; dia 4 de 7, 5 de 17 → "atrasado"; dia 4 de 7, 6 de 17 → "no ritmo".

## Task 4 · #38 Voz final por área

Só documentação e roteiro do Scrum Master: `CLAUDE.md` (regra de ouro), `docs/TUTORIAL.md` (regra de ouro e pedidos de resposta), `.claude/skills/scrum-master/SKILL.md` (conflito). Em conflito, o Scrum Master diz qual é a área do assunto e de quem é a voz final pelo combinado; se a área não for clara, pergunta aos dois. Ele nunca escolhe a opção. Campo "área" no pedido fica para depois, se fizer falta [decisão do construtor].
