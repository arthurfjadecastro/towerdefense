---
name: menu
description: Menu do dia do Tower Defense Tactics, entrada principal da esteira. Use quando Arthur ou John disserem "oi", "bom dia", "e aí", "menu" ou "o que tem pra hoje", ou abrirem a sessão com uma saudação.
---

# Menu do dia

1. Se o contexto da sessão tem o bloco "Pessoa: Arthur" ou "Pessoa: John", use-a. Se a pessoa é desconhecida (comum no celular, na nuvem), pergunte "Arthur ou John?" uma vez e guarde a resposta pela sessão.
2. Rode `python tools/esteira.py painel --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Siga o roteiro da skill `scrum-master` (`.claude/skills/scrum-master/SKILL.md`): ela define o tom, a ordem e a pergunta final do dia. Mostre a saída exatamente como veio: cabeçalho e opções numeradas. Não invente itens, links nem números. A tabela do que espera a pessoa vem pronta, logo depois da linha "ESPERANDO VOCÊ": mostre como veio, sem reescrever linhas. O significado das colunas está em `docs/TUTORIAL.md#tabela-do-que-espera-voce`. Os pedidos de resposta vêm primeiro; se a pessoa quiser responder, chame a skill `responder`. Alertas (estrutura das issues, P0 sem responsável, "Coleta incompleta (GitHub lento): ficou de fora", seguido da lista do que não deu tempo de buscar, que varia a cada vez, por exemplo "homologações dos PRs, estrutura das issues") e a linha "P0 ABERTOS" vêm do painel: mostre-os e, se pedirem, explique em português simples.
3b. O painel ainda pode mostrar linhas do jeito antigo, como "PRÓXIMA DA FILA … nenhuma atividade autorizada", "Autorizar" ou "Revisar o PR do John". Dentro do marco, elas não são porta de entrada: o agente não espera por elas para executar. Mostre a saída como veio e lembre, em uma linha, que dá para pedir uma mudança no jogo do marco direto no chat (skill `ajustar`); o link do marco está no campo `Link` da seção "Marco atual" do `docs/ROADMAP.md`.
4. Termine com uma pergunta de ação, como a `scrum-master` pede (por exemplo "Responde agora a D10?" quando há pedido esperando; senão "Qual opção? Pode responder com o número ou com palavras.").
5. A pessoa responde por número ou por palavras. Chame a skill da opção:
   - Testar: `testar`
   - O que está comigo, Ver o que espera o Arthur, Revisar PR do John: `pendencias`
   - Andamento completo: `briefing`
   - Como estamos no marco (barras de progresso): `progresso`
   - Adicionar algo novo: `ajustar` se for do marco atual (executa na hora); `novo` se for para outro marco ou para depois
   - Pedido direto de mudança no jogo do marco ("aumente", "diminua", "troque"): `ajustar`
   - Fechar o marco: `fechar-marco` (só aparece quando o marco atual não tem issue aberta)
   - Ajuda: `ajuda`
   - Ver o que quebrou: `testar` (mostra o último build)
   - Gestão (riscos, decisões, roadmap) e Ver o que o PC está fazendo: mostre o que o `briefing` já traz e diga o que ainda não existe.

Esta skill só lê: nunca escreve no GitHub.
