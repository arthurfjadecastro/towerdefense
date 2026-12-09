## Para os testes da tela (#199): este ponto da tela mostra o chão ou o mar desenhados pela `VistaDoMapa`
## (os retângulos de `cenario_desenhado`), ou o fundo vazio? O raio da câmera até o plano do chão.


static func tem_chao_em(vista: VistaDoMapa, ponto_da_tela: Vector2) -> bool:
	var origem := vista.camera.project_ray_origin(ponto_da_tela)
	var direcao := vista.camera.project_ray_normal(ponto_da_tela)
	if direcao.y > -VistaDoMapa.LIMIAR_DO_RAIO_PARALELO:
		return false
	var distancia := -origem.y / direcao.y
	if distancia < 0.0:
		return false
	var no_chao := origem + direcao * distancia
	for retangulo in vista.cenario_desenhado():
		if retangulo.has_point(Vector2(no_chao.x, no_chao.z)):
			return true
	return false
