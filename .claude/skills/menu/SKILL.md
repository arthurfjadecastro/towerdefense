---
name: menu
description: Menu do dia do Tower Defense Tactics, entrada principal da esteira. Use quando Arthur ou John disserem "oi", "bom dia", "e aí", "menu" ou "o que tem pra hoje", ou abrirem a sessão com uma saudação.
---

# Menu do dia

1. Se o contexto da sessão tem o bloco "Pessoa: Arthur" ou "Pessoa: John", use-a. Se a pessoa é desconhecida (comum no celular, na nuvem), pergunte "Arthur ou John?" uma vez e guarde a resposta pela sessão.
2. Rode `python tools/esteira.py painel --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Siga o roteiro da skill `scrum-master` (`.claude/skills/scrum-master/SKILL.md`): ela define o tom, a ordem e a pergunta final do dia. Mostre a saída exatamente como veio: cabeçalho e opções numeradas. Não invente itens, links nem números. A linha "ESPERANDO VOCÊ" traz só a contagem; o que espera a pessoa vem logo depois, numa tabela pronta (Issue, Atividade, Onde fica), com no máximo 8 linhas e, se sobrar, "… e mais N". Mostre a tabela como veio, sem reescrever linhas. **Issue** é o número com o link; **Atividade** começa pelo verbo (Responder, Registrar, Resolver o conflito, Homologar, Revisar o PR do John, Decidir, Autorizar, Fazer, Ajustar o seu PR); **Onde fica** diz quando (Agora, Sem sprint, Futuro), o marco, o que é e "bloqueada por #n" quando a issue depende de algo ainda aberto. Os pedidos de resposta vêm primeiro; se a pessoa quiser responder, chame a skill `responder`. Alertas (estrutura das issues, P0 sem responsável, "Validação incompleta (GitHub lento)") e a linha "P0 ABERTOS" vêm do painel: mostre-os e, se pedirem, explique em português simples.
4. Termine com uma pergunta de ação, como a `scrum-master` pede (por exemplo "Responde agora a D10?" quando há pedido esperando; senão "Qual opção? Pode responder com o número ou com palavras.").
5. A pessoa responde por número ou por palavras. Chame a skill da opção:
   - Testar: `testar`
   - O que está comigo, Ver o que espera o Arthur, Revisar PR do John: `pendencias`
   - Andamento completo: `briefing`
   - Como estamos na sprint (barras de progresso): `progresso`
   - Adicionar algo novo: `novo`
   - Fechar a sprint: `fechar-sprint`
   - Ajuda: `ajuda`
   - Ver o que quebrou: `testar` (mostra o último build)
   - Gestão e Ver o que o PC está fazendo: mostre o que o `briefing` já traz e diga o que ainda não existe.

Esta skill só lê: nunca escreve no GitHub.
