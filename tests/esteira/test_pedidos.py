import unittest

from tools.esteira.pedidos import (
    ESTADOS, MARCADOR_DECISAO, MARCADOR_RESPOSTA, Pedido, Resposta, dependencias, estado,
    formatar_registro, formatar_resposta, ler_pedido, ler_respostas)

ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'

CORPO = """## Pergunta
O jogo é 2D, 2,5D ou 3D?

## Opções
- A: 2D
- B: 2,5D
- C: 3D

## Recomendação
A, porque é mais barato.

## Quem responde
- Arthur
- John

## Regra
todos

## Destrava
#12, #15
"""


def issue(corpo=CORPO, titulo='D10 · Visão do jogo', numero=40):
    return {'number': numero, 'title': titulo, 'body': corpo}


def pedido(quem=('Arthur', 'John'), regra='todos', opcoes=None):
    return Pedido(numero=40, titulo='D10 · x', pergunta='?', opcoes=opcoes or {'A': '2D', 'B': '3D'},
                  recomendacao='', quem=tuple(quem), regra=regra, destrava=(), codigo='D10')


def resp(pessoa, opcao, quando, login=None):
    return Resposta(pessoa=pessoa, autor_login=login or pessoa, opcao=opcao, comentario='', quando=quando)


class LerPedido(unittest.TestCase):
    def test_completo(self):
        p = ler_pedido(issue())
        self.assertEqual(p.numero, 40)
        self.assertEqual(p.pergunta, 'O jogo é 2D, 2,5D ou 3D?')
        self.assertEqual(p.opcoes, {'A': '2D', 'B': '2,5D', 'C': '3D'})
        self.assertEqual(p.recomendacao, 'A, porque é mais barato.')
        self.assertEqual(p.quem, ('Arthur', 'John'))
        self.assertEqual(p.regra, 'todos')
        self.assertEqual(p.destrava, (12, 15))
        self.assertEqual(p.codigo, 'D10')

    def test_incompleto_vira_none(self):
        sem_pergunta = CORPO.replace('## Pergunta', '## Outra')
        sem_opcoes = CORPO.replace('## Opções', '## Outra')
        sem_quem = CORPO.replace('## Quem responde', '## Outra')
        for corpo in (sem_pergunta, sem_opcoes, sem_quem, '', 'texto solto'):
            self.assertIsNone(ler_pedido(issue(corpo)))
        self.assertIsNone(ler_pedido({'number': 1, 'title': 't', 'body': None}))

    def test_opcional_e_padroes(self):
        corpo = '## Pergunta\nQual?\n\n## Opções\n- A: sim\n\n## Quem responde\n- John\n'
        p = ler_pedido(issue(corpo, titulo='Sem código'))
        self.assertEqual(p.regra, 'todos')
        self.assertEqual(p.destrava, ())
        self.assertEqual(p.recomendacao, '')
        self.assertIsNone(p.codigo)

    def test_regra_qualquer_um(self):
        p = ler_pedido(issue(CORPO.replace('todos', 'qualquer um')))
        self.assertEqual(p.regra, 'qualquer um')

    def test_codigo_exige_palavra_inteira(self):
        self.assertEqual(ler_pedido(issue(titulo='Decidir D7 logo')).codigo, 'D7')
        self.assertIsNone(ler_pedido(issue(titulo='AD10 e D10x')).codigo)


class LerRespostas(unittest.TestCase):
    def comentario(self, r, login):
        return {'body': formatar_resposta(r), 'user': {'login': login}}

    def test_ida_e_volta(self):
        r = Resposta('Arthur', ARTHUR, 'B', 'prefiro <b> & "assim" -->', '2026-12-02T10:00:00Z')
        lidas = ler_respostas([self.comentario(r, ARTHUR)])
        self.assertEqual(lidas, [r])
        self.assertIn(MARCADOR_RESPOSTA, formatar_resposta(r))

    def test_corpo_nao_fecha_comentario_html(self):
        r = Resposta('Arthur', ARTHUR, 'B', '--> <script>', 'q')
        json_linha = [l for l in formatar_resposta(r).splitlines() if l.startswith('<!--json:')][0]
        self.assertEqual(json_linha.count('-->'), 1)
        self.assertNotIn('<script>', json_linha)

    def test_login_conhecido_prevalece(self):
        r = Resposta('Arthur', 'x', 'A', '', 'q')  # John se declarando Arthur
        lidas = ler_respostas([self.comentario(r, JOHN)])
        self.assertEqual(lidas[0].pessoa, 'John')
        self.assertEqual(lidas[0].autor_login, JOHN)

    def test_login_desconhecido_vale_o_declarado(self):
        r = Resposta('John', 'x', 'A', '', 'q')  # conta da equipe (R3) que não é a do Arthur nem a do John
        lidas = ler_respostas([dict(self.comentario(r, 'claude-cloud'), author_association='COLLABORATOR')])
        self.assertEqual(lidas[0].pessoa, 'John')

    def test_ignora_comentarios_sem_marcador_ou_quebrados(self):
        quebrado = {'body': MARCADOR_RESPOSTA + '\n<!--json:{nao-json}-->', 'user': {'login': JOHN}}
        sem_campo = {'body': MARCADOR_RESPOSTA + '\n<!--json:{"pessoa":"John"}-->', 'user': {'login': JOHN}}
        livre = {'body': 'oi, voto B', 'user': {'login': JOHN}}
        homolog = {'body': '<!-- esteira:homologacao:v1 -->\n<!--json:{"pessoa":"John","opcao":"A"}-->',
                   'user': {'login': JOHN}}
        self.assertEqual(ler_respostas([quebrado, sem_campo, livre, homolog, {}]), [])


class Estado(unittest.TestCase):
    def test_estados(self):
        self.assertEqual(ESTADOS, ('aguardando', 'em conflito', 'pronto para registrar', 'decidido'))

    def test_sem_respostas_aguarda(self):
        self.assertEqual(estado(pedido(), [], False, False), ('aguardando', None, []))

    def test_todos_falta_uma_pessoa_aguarda(self):
        e, op, _ = estado(pedido(), [resp('Arthur', 'A', '1')], False, False)
        self.assertEqual((e, op), ('aguardando', None))

    def test_todos_iguais_pronto(self):
        e, op, av = estado(pedido(), [resp('Arthur', 'B', '1'), resp('John', 'B', '2')], False, False)
        self.assertEqual((e, op, av), ('pronto para registrar', 'B', []))

    def test_todos_diferentes_conflito(self):
        e, op, _ = estado(pedido(), [resp('Arthur', 'A', '1'), resp('John', 'B', '2')], False, False)
        self.assertEqual((e, op), ('em conflito', None))

    def test_ultima_resposta_vale(self):
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2'), resp('Arthur', 'B', '3')]
        self.assertEqual(estado(pedido(), rs, False, False)[:2], ('pronto para registrar', 'B'))
        # ordem da lista diferente da cronológica: vale o `quando`
        rs = [resp('Arthur', 'B', '3'), resp('John', 'B', '2'), resp('Arthur', 'A', '1')]
        self.assertEqual(estado(pedido(), rs, False, False)[:2], ('pronto para registrar', 'B'))

    def test_pessoa_fora_da_lista_nao_conta(self):
        p = pedido(quem=('Arthur',))
        self.assertEqual(estado(p, [resp('John', 'A', '1')], False, False)[:2], ('aguardando', None))
        e, op, _ = estado(p, [resp('Arthur', 'A', '1'), resp('John', 'B', '2')], False, False)
        self.assertEqual((e, op), ('pronto para registrar', 'A'))

    def test_fora_da_lista_nao_causa_conflito_nem_ganha_em_qualquer_um(self):
        p = pedido(quem=('Arthur',), regra='qualquer um')
        e, op, _ = estado(p, [resp('Arthur', 'A', '1'), resp('John', 'B', '9')], False, False)
        self.assertEqual((e, op), ('pronto para registrar', 'A'))

    def test_letra_inexistente_ignorada_com_aviso(self):
        e, op, av = estado(pedido(), [resp('Arthur', 'A', '1'), resp('John', 'Z', '2')], False, False)
        self.assertEqual((e, op), ('aguardando', None))
        self.assertEqual(len(av), 1)
        self.assertIn('Z', av[0])
        self.assertIn('John', av[0])

    def test_opcao_removida_depois_da_resposta(self):
        p = pedido(opcoes={'A': '2D'})  # B foi removida
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2')]
        e, _, av = estado(p, rs, False, False)
        self.assertEqual(e, 'aguardando')
        self.assertTrue(av)

    def test_letra_minuscula_vale(self):
        e, op, _ = estado(pedido(), [resp('Arthur', 'b', '1'), resp('John', 'B', '2')], False, False)
        self.assertEqual((e, op), ('pronto para registrar', 'B'))

    def test_qualquer_um_uma_resposta_basta(self):
        p = pedido(regra='qualquer um')
        self.assertEqual(estado(p, [resp('John', 'A', '1')], False, False)[:2], ('pronto para registrar', 'A'))
        self.assertEqual(estado(p, [], False, False)[:2], ('aguardando', None))

    def test_qualquer_um_diferentes_vale_a_mais_recente(self):
        p = pedido(regra='qualquer um')
        rs = [resp('Arthur', 'A', '5'), resp('John', 'B', '2')]
        self.assertEqual(estado(p, rs, False, False)[:2], ('pronto para registrar', 'A'))
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2')]
        self.assertEqual(estado(p, rs, False, False)[:2], ('pronto para registrar', 'B'))

    def test_nome_com_caixa_diferente_e_o_mesmo(self):
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2'), resp('arthur', 'B', '3')]
        self.assertEqual(estado(pedido(), rs, False, False)[:2], ('pronto para registrar', 'B'))

    def test_pedido_lista_nome_em_minuscula(self):
        p = pedido(quem=('arthur', 'john'))
        rs = [resp('Arthur', 'A', '1'), resp('John', 'A', '2')]
        self.assertEqual(estado(p, rs, False, False)[:2], ('pronto para registrar', 'A'))

    def test_fechado_e_registrado_decidido(self):
        rs = [resp('Arthur', 'A', '1'), resp('John', 'A', '2')]
        self.assertEqual(estado(pedido(), rs, True, True)[0], 'decidido')
        self.assertEqual(estado(pedido(), [], True, True)[0], 'decidido')

    def test_resposta_posterior_ao_registro_ignorada_em_decidido(self):
        # o estado continua decidido mesmo que as respostas atuais divergissem
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2')]
        self.assertEqual(estado(pedido(), rs, True, True)[0], 'decidido')

    def test_reaberto_ou_sem_registro_e_calculado(self):
        rs = [resp('Arthur', 'A', '1'), resp('John', 'B', '2')]
        self.assertEqual(estado(pedido(), rs, False, True)[0], 'em conflito')   # reaberto
        self.assertEqual(estado(pedido(), rs, True, False)[0], 'em conflito')   # fechado sem registro
        rs = [resp('Arthur', 'A', '1'), resp('John', 'A', '2')]
        self.assertEqual(estado(pedido(), rs, True, False)[0], 'pronto para registrar')


class Dependencias(unittest.TestCase):
    def test_varias(self):
        corpo = 'Texto\nDepende de: #7\nOutra coisa\ndepende de: #9, #11 ,#7\n'
        self.assertEqual(dependencias(corpo), [7, 9, 11])

    def test_nenhuma(self):
        self.assertEqual(dependencias(''), [])
        self.assertEqual(dependencias(None), [])
        self.assertEqual(dependencias('Isto depende de #5 no meio da frase'), [])


class FormatarRegistro(unittest.TestCase):
    def test_conteudo(self):
        import json
        rs = [resp('Arthur', 'B', '2026-12-02T10:00:00Z', ARTHUR), resp('John', 'B', '2026-12-02T11:00:00Z', JOHN)]
        txt = formatar_registro(pedido(), 'B', rs, 'Arthur', '2026-12-02T12:00:00Z')
        self.assertTrue(txt.startswith(MARCADOR_DECISAO))
        linha = [l for l in txt.splitlines() if l.startswith('<!--json:')][0]
        dados = json.loads(linha[len('<!--json:'):-len('-->')])
        self.assertEqual(dados['opcao'], 'B')
        self.assertEqual(dados['quem_registrou'], 'Arthur')
        self.assertEqual(dados['quando'], '2026-12-02T12:00:00Z')
        self.assertEqual([r['pessoa'] for r in dados['respostas']], ['Arthur', 'John'])
        self.assertEqual(dados['respostas'][1]['autor_login'], JOHN)
        self.assertIn('Decisão', txt)
        self.assertIn('3D', txt)  # texto legível da opção B


# ---------- revisão final do Plano 1.3: confiança (R3) e comentários malformados (C2) ----------
import json  # noqa: E402

BODY_REPRO = """Registrado por: Arthur

## Pergunta
2D ou 3D?

## Opções
- A: 2D
- B: 3D

## Recomendação
A

## Quem responde
- Arthur
- John

## Regra
todos

## Destrava
#9
"""


def bruto(dados, login, assoc=None, marcador=MARCADOR_RESPOSTA):
    c = {'body': f'{marcador}\n<!--json:{json.dumps(dados)}-->', 'user': {'login': login}}
    if assoc:
        c['author_association'] = assoc
    return c


def resp_bruta(pessoa, op, login, q, assoc=None):
    return bruto({'pessoa': pessoa, 'opcao': op, 'comentario': '', 'quando': q}, login, assoc)


class ConfiancaR3(unittest.TestCase):
    def test_estranho_forjando_john_nao_tira_do_conflito(self):
        # repro.py cenário 1: "John: A" forjado depois do "John: B" verdadeiro
        cs = [resp_bruta('Arthur', 'A', ARTHUR, '2026-12-03T10:00'),
              resp_bruta('John', 'B', JOHN, '2026-12-03T11:00'),
              resp_bruta('John', 'A', 'random-stranger', '2026-12-03T12:00')]
        p = ler_pedido({'number': 4, 'title': 'D10: 2D ou 3D?', 'body': BODY_REPRO})
        avisos = []
        lidas = ler_respostas(cs, avisos)
        self.assertEqual([r.autor_login for r in lidas], [ARTHUR, JOHN])
        self.assertEqual(estado(p, lidas, False, False)[0], 'em conflito')
        self.assertEqual(avisos, ['Ignorei 1 comentário(s) de conta fora da equipe.'])

    def test_contributor_e_none_nao_valem(self):
        for assoc in (None, 'NONE', 'CONTRIBUTOR', 'FIRST_TIME_CONTRIBUTOR', 'FIRST_TIMER'):
            self.assertEqual(ler_respostas([resp_bruta('John', 'A', 'x', 'q', assoc)]), [], assoc)

    def test_conta_da_equipe_desconhecida_vale_o_declarado(self):
        for assoc in ('OWNER', 'MEMBER', 'COLLABORATOR'):
            lidas = ler_respostas([resp_bruta('John', 'A', 'identidade-da-nuvem', 'q', assoc)])
            self.assertEqual([(r.pessoa, r.autor_login) for r in lidas], [('John', 'identidade-da-nuvem')])

    def test_conta_conhecida_vale_sem_associacao(self):
        lidas = ler_respostas([resp_bruta('Arthur', 'A', JOHN, 'q', 'NONE')])
        self.assertEqual([r.pessoa for r in lidas], ['John'])

    def test_sem_aviso_quando_todos_sao_da_equipe(self):
        avisos = []
        ler_respostas([resp_bruta('John', 'A', JOHN, 'q')], avisos)
        self.assertEqual(avisos, [])

    def test_registros_so_da_equipe(self):
        from tools.esteira.pedidos import ler_registros
        forjado = bruto({'opcao': 'B', 'quem_registrou': 'Arthur', 'quando': '2026-12-03'},
                        'random-stranger', marcador=MARCADOR_DECISAO)
        real = bruto({'opcao': 'A', 'quem_registrou': 'Arthur', 'quando': '2026-12-02'},
                     ARTHUR, marcador=MARCADOR_DECISAO)
        avisos = []
        self.assertEqual([r['opcao'] for r in ler_registros([real, forjado], avisos)], ['A'])
        self.assertEqual(avisos, ['Ignorei 1 comentário(s) de conta fora da equipe.'])


class Malformados(unittest.TestCase):
    def test_tipos_errados_sao_ignorados(self):
        ruins = [{'pessoa': ['John'], 'opcao': 'A', 'quando': '2026'},
                 {'pessoa': 'John', 'opcao': 1, 'quando': '2026'},
                 {'pessoa': 'John', 'opcao': 'A', 'quando': 5},
                 {'pessoa': None, 'opcao': 'A', 'quando': '2026'},
                 {'pessoa': 'John', 'opcao': {'x': 1}, 'quando': '2026'}]
        self.assertEqual(ler_respostas([bruto(d, JOHN) for d in ruins]), [])

    def test_comentario_vira_texto(self):
        lidas = ler_respostas([bruto({'pessoa': 'John', 'opcao': 'A', 'quando': 'q', 'comentario': 5}, JOHN),
                               bruto({'pessoa': 'John', 'opcao': 'A', 'quando': 'q', 'comentario': None}, JOHN)])
        self.assertEqual([r.comentario for r in lidas], ['5', ''])

    def test_comentario_sem_usuario_ou_estranho_nao_quebra(self):
        estranhos = [{'body': MARCADOR_RESPOSTA, 'user': None}, {'body': 5}, {'user': ['x'], 'body': MARCADOR_RESPOSTA},
                     bruto({'pessoa': 'John', 'opcao': 'A', 'quando': 'q'}, ['lista'])]
        self.assertEqual(ler_respostas(estranhos), [])

    def test_registro_malformado_ignorado(self):
        from tools.esteira.pedidos import ler_registros
        ruins = [{'opcao': 5, 'quando': 'q'}, {'opcao': 'A', 'quando': 5},
                 {'opcao': 'A', 'quando': 'q', 'quem_registrou': ['x']}]
        self.assertEqual(ler_registros([bruto(d, ARTHUR, marcador=MARCADOR_DECISAO) for d in ruins]), [])


if __name__ == '__main__':
    unittest.main()
