# Dentro do marco, pedir e executar; aprovação só na release — desenho (#261)

**Decisão do Arthur (11/12/2026), a pedido do John:** "Deixa o fluxo de aprovação só pra homologação final da release do Marco. Tudo que o John for fazendo, já vamos homologando, já vamos autorizando, vamos tirar essas travas todas. Tanto eu quanto ele temos total liberdade para tomar as ações, desenvolver. A gente só vai homologar de fato a release final." O exemplo do John: durante o teste, escrever no chat "aumente o ganho de ouro em 30%" e o agente já executa e gera outra versão. O Arthur aprovou este desenho, com o caminho curto, no mesmo dia.

## Como era
- Só o Arthur autorizava (`pronto-para-agente`) e aprovava. O agente do John na nuvem recusava executar até a autorização; etiqueta posta pelo John era ignorada e virava alerta.
- Cada história tinha o seu PR e a sua homologação; trabalho do John só o Arthur homologava.
- Cada PR tinha o seu link de teste, e o site só guarda o do PR mais recente.

## Como fica
1. **Dentro do marco atual, o Arthur ou o John pedem no chat e o agente executa na hora.** Sem etiqueta de autorização, sem pedido de resposta e sem homologação por item. Vale igual na sessão do John na nuvem.
2. **Uma linha só do marco.** Todo o trabalho do marco vai para a branch `versao-em-teste/<etiqueta do marco>` (hoje `versao-em-teste/marco-1`), que tem UM PR aberto para a versão principal (hoje o #265). Cada push atualiza o mesmo link de teste. O link é fixo e genérico, `…/towerdefense/teste/`, sem o número do PR no endereço (pedido do Arthur em 11/12/2026): o fluxo de publicação manda o PR do marco para a pasta `teste/`. A seção "Marco atual" do roadmap passa a dizer a branch, o PR e o link, porque na nuvem a ferramenta nem sempre consegue buscá-los.
3. **Caminho curto para ajuste de número, dado ou texto:** mudar o teste, ver falhar, mudar o dado, suíte verde, commit, push, conferir a checagem e o link. Sem documento de desenho, sem plano, sem revisão em dois eixos.
4. **Mecânica nova** (regra que o jogo ainda não tem): desenho curto, de poucas linhas, confirmado no chat por quem pediu; testes primeiro; uma revisão antes do push.
5. **Registro num lugar só:** a lista de commits do PR do marco. Cada commit diz, em palavras de jogador, o que mudou, traz a linha `Pedido de: Arthur` ou `Pedido de: John` e cita a issue da release do marco (hoje a #264). Ajuste pedido no chat não vira issue.
6. **Testes automáticos continuam obrigatórios.** O link só é atualizado quando os testes do jogo passam (o fluxo de publicação já funciona assim). Na nuvem não há Godot: lá a prova é a checagem do GitHub, e a sessão espera por ela antes de dizer que a versão está no link.
7. **Nada vai para a versão principal antes da release.** A release é a homologação final do PR do marco pelos dois, na última versão, e o merge é só do Arthur. A história da release (#264) é a única que o PR do marco fecha; as histórias contidas fecham junto, à mão.
8. **Mudanças na própria esteira** (ferramenta, skills, documentos de processo) continuam indo para a versão principal por PR próprio, com a aprovação do Arthur. Depois de cada uma, a versão principal é trazida para a branch do marco, para o link não parar de atualizar por conflito.

## Decisões do construtor
- **O PR do marco é reconhecido pela branch** (`versao-em-teste/` no começo do nome), não por número nem etiqueta.
- **`pronto-para-agente` deixa de ser etiqueta restrita.** Quem quiser usar para marcar "isto é o próximo" pode; ela não é mais exigida, não gera alerta e conta na "próxima da fila" venha de quem vier. `aprovado-arthur` e `refazer` continuam restritas.
- **No PR do marco, a homologação do Arthur e a do John valem as duas,** mesmo com commits dos dois. **O merge do PR do marco exige a homologação positiva dos dois** na versão atual, além do que já era exigido. Nos outros PRs nada muda.
- **O painel deixa de cobrar "Autorizar" e de mostrar "Revisar o PR do John" para o PR do marco,** e ganha a linha da versão em teste: o link e o estado da última checagem da branch do marco. O `testar` mostra o link do marco primeiro.
- **A leitura dos commits de um PR passa a paginar:** o PR do marco já tem 98 commits e a leitura parava em 100.
- **Skill nova `ajustar`** para o pedido direto. Desempate com a `novo`: se o pedido é do marco atual, `ajustar`; se é para outro marco, para depois ou fora do MVP, `novo` como futuro. Na dúvida entre ajuste e mecânica nova, tratar como mecânica nova.
- **Duas sessões na mesma branch:** antes de começar e antes do push, trazer a branch (`pull --rebase`). Conflito é resolvido pela sessão que chegou depois, sem push forçado; se não souber resolver, para e avisa.
- **Se a sessão na nuvem não puder dar push direto na branch do marco** (não foi possível conferir daqui): ela envia para a branch própria e abre, pela API, um PR para a branch do marco, e faz o merge dele quando a checagem passar. Merge na branch do marco é livre; só o merge na versão principal é do Arthur.

## O que não muda
- A proteção da versão principal, o `aprovar` só do Arthur e só no PC, as travas do agente do PC 24 h (`TD_AGENTE`), os pedidos de resposta (continuam existindo para decisões que alguém queira registrar), o fluxo de publicação, o briefing.
- A voz final por área: regra e número de jogo são do John; técnica e processo são do Arthur.

## Abordagens
- **A (escolhida): linha única do marco com PR único, e a ferramenta ensinada a reconhecê-lo.** Link fixo, sem limpeza manual do site, e a release usa o questionário e o `aprovar` que já existem.
- B: só mudar os textos. O painel passaria a mostrar para sempre "Revisar o PR do John", "Autorizar" e "nenhuma atividade autorizada", o `testar` não mostraria o link do marco e a homologação do John não valeria.
- C: manter um PR por pedido, só sem autorização. O link continuaria mudando a cada pedido e a pilha de PRs cresceria.

## Critérios de aceite (da issue)
- Dentro do marco atual, o Arthur ou o John pedem uma mudança no chat e o agente executa na hora; vale também na nuvem.
- Existe um link de teste único do marco, sempre com a última versão, atualizado sozinho.
- Nada do marco vai para a versão principal antes da homologação final dos dois; o merge é só do Arthur.
- Cada mudança fica registrada num lugar só: quem pediu, o que mudou e em que versão entrou.
- Versão com teste falhando não chega ao link.
- O CLAUDE.md, o tutorial, o roadmap e as skills descrevem a regra nova, e a ferramenta deixa de tratar como inválido o que o John autoriza ou homologa dentro do marco.
- A suíte de testes da esteira fica verde.
