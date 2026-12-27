class_name Recusa
extends RefCounted
## Motivo de um comando não ser aceito. `NENHUMA` quer dizer aceito.

const NENHUMA := &""
const PARTIDA_ENCERRADA := &"partida_encerrada"
const PAUSA := &"pausa"
const ONDA_JA_CHAMADA := &"onda_ja_chamada"
const SEM_PROXIMA_ONDA := &"sem_proxima_onda"
const FORA_DA_JANELA := &"fora_da_janela"
const TROPA_INVALIDA := &"tropa_invalida"
const SEM_COMIDA := &"sem_comida"
## A compra passaria do teto de tropas (GDD §6.6).
const TETO_DE_TROPAS := &"teto_de_tropas"
const SEM_TROPA_ANTERIOR := &"sem_tropa_anterior"
const PRESET_INVALIDO := &"preset_invalido"
const PRESET_VAZIO := &"preset_vazio"
const TROPA_INEXISTENTE := &"tropa_inexistente"
## Junção de tropas (#264): o destino não está parado no ponto dele, ou é a própria tropa.
const TROPA_EM_MARCHA := &"tropa_em_marcha"
const MESMA_TROPA := &"mesma_tropa"
## As duas juntas passariam do limite da junção (GDD §7.3).
const LIMITE_DA_JUNCAO := &"limite_da_juncao"
const INIMIGO_INEXISTENTE := &"inimigo_inexistente"
const PONTO_INVALIDO := &"ponto_invalido"
const PONTO_OCUPADO := &"ponto_ocupado"
const SEM_OURO := &"sem_ouro"
const SEM_TORRE := &"sem_torre"
const NIVEL_MAXIMO := &"nivel_maximo"
const ERA_INSUFICIENTE := &"era_insuficiente"
## Eras do castelo (#272): a obra da era seguinte ainda não acabou.
const OBRA_EM_ANDAMENTO := &"obra_em_andamento"
## Faltam inimigos abatidos para a era seguinte (`FichaEra.abates_para_evoluir`).
const SEM_ABATES := &"sem_abates"
## Herói (#277): a fase não tem herói; ele não se junta com outra tropa; reviver com ele em campo, antes
## do fim da espera, ou sem o Favor.
const SEM_HEROI := &"sem_heroi"
const HEROI_NAO_JUNTA := &"heroi_nao_junta"
const HEROI_EM_CAMPO := &"heroi_em_campo"
const HEROI_EM_ESPERA := &"heroi_em_espera"
const SEM_FAVOR := &"sem_favor"
