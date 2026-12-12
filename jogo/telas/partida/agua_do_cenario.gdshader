// A água do cenário pintado (#255): o material do chão pintado com o rio, a cachoeira e o riacho animados.
// Fora da água, a cor é a da pintura, como no material simples (sem luz, sem filtro, o mesmo descarte de alfa).
// Cada texel do chão é levado ao pixel da pintura que ele copia (centro do texel -> mundo -> câmera de
// referência -> pixel, a conta de `projetar.py`, com a margem espelhada). Dentro da máscara, a cor sai da
// rampa da região (cores da própria pintura): o índice da cor calma daquele pixel mais o degrau que o
// ladrilho de ondinhas dá ali. O ladrilho rola em passos de 1 pixel da pintura conforme `quadro`.
// O tempo NÃO vem do relógio próprio do shader: `quadro` é posto pela `AguaDoCenario` a partir do tempo de jogo da partida, então
// a água para na pausa e anda o dobro em 2x, como as unidades. Quem monta tudo é `AguaDoCenario`, com os
// dados do `CenarioPintado`.
shader_type spatial;
render_mode unshaded, cull_disabled;

// A pintura projetada no chão: cor.
uniform sampler2D chao : source_color, filter_nearest, repeat_disable;
// Dados, não cor (sem hint de cor): R = região x 60 (1 rio, 2 cachoeira, 3 riacho), G = distância à
// margem (px), B = índice da cor calma x 20.
uniform sampler2D mascara : filter_nearest, repeat_disable;
// Degraus no canal R: 0 nada, 85 claro, 170 brilho, 255 sombra.
uniform sampler2D ladrilho_rio : filter_nearest, repeat_enable;
uniform sampler2D ladrilho_queda : filter_nearest, repeat_enable;
uniform float quadro = 0.0;            // o quadro da animação (inteiro, no laço)
// As contas que levam o ponto do chão à grade da pintura ficam em precisão alta (no celular e na web, o
// padrão pode ser a média, de 11 bits: não chega para 2040 texels nem para a matriz da câmera).
uniform highp mat4 vista_ref;          // projeção * vista da câmera em que a pintura foi feita
uniform highp vec4 retangulo;          // x0, z0, x1, z1 do plano do chão (mundo)
uniform highp vec2 tamanho_chao;       // texels da pintura projetada
uniform highp vec3 pintura;            // largura do núcleo, altura e margem da pintura (px)
// A saída cedo: só as linhas da pintura projetada (texels do chão, de cima) de x até y podem ter água
// (`CenarioPintado.linhas_do_chao_com_agua`). Nas outras, a cor é a da pintura, sem conta nenhuma.
uniform highp vec2 linhas_com_agua;
// px da pintura por quadro (inteiros): rio (x, para a direita), cachoeira (y), riacho (y, para baixo).
uniform vec3 velocidade;
// As rampas (sRGB 0..1), 8 por região: [0..7] rio, [8..15] cachoeira, [16..23] riacho; e quantas cores
// cada uma tem.
uniform vec3 rampa[24];
uniform ivec3 cores_na_rampa;
// Degraus de cada região para claro, brilho e sombra (x, y, z), em passos da rampa; e a distância à
// margem (px) em que o ladrilho começa a valer. Do cenário.
uniform ivec3 degraus_rio;
uniform ivec3 degraus_queda;
uniform ivec3 degraus_riacho;
uniform float distancia_minima;
// O descarte de alfa do material simples (`VistaDoMapa.LIMIAR_DO_ALFA_DA_PINTURA`).
uniform float limiar_do_alfa;

int degrau(float v, ivec3 d) {
	int k = int(round(v * 3.0));  // 0, 1, 2, 3
	if (k == 1) return d.x;
	if (k == 2) return d.y;
	if (k == 3) return d.z;
	return 0;
}

void fragment() {
	highp vec2 uv = UV;
	vec4 base = texture(chao, uv);
	if (base.a < limiar_do_alfa) {
		discard;
	}
	ALBEDO = base.rgb;
	// O texel do chão; primeiro a saída cedo, só pela linha dele (a conta mais barata): fora das linhas
	// que podem ter água, fica a pintura.
	highp vec2 texel = floor(uv * tamanho_chao);
	if (texel.y >= linhas_com_agua.x && texel.y <= linhas_com_agua.y) {
		// Centro do texel do chão -> mundo -> pixel da pintura (igual a `CenarioPintado.pixel_da_pintura`).
		highp vec2 c = (texel + 0.5) / tamanho_chao;
		highp vec4 mundo = vec4(mix(retangulo.x, retangulo.z, c.x), 0.0, mix(retangulo.y, retangulo.w, c.y), 1.0);
		highp vec4 clip = vista_ref * mundo;
		highp vec2 ndc = clip.xy / clip.w;
		highp float largura = pintura.x + 2.0 * pintura.z;
		highp float uf = (ndc.x * 0.5 + 0.5) * pintura.x + pintura.z;
		highp float vf = (0.5 - ndc.y * 0.5) * pintura.y;
		// Acima ou abaixo da grade da pintura: não há máscara, fica a pintura.
		if (vf >= 0.0 && vf < pintura.y) {
			uf = uf < 0.0 ? -uf : uf;
			uf = uf >= largura ? 2.0 * largura - uf : uf;
			highp vec2 px = clamp(floor(vec2(uf, vf)), vec2(0.0), vec2(largura - 1.0, pintura.y - 1.0));
			vec4 m = texture(mascara, (px + 0.5) / vec2(largura, pintura.y));
			int regiao = int(round(m.r * 255.0 / 60.0));
			if (regiao > 0 && m.g * 255.0 >= distancia_minima - 0.5) {
				int calma = int(round(m.b * 255.0 / 20.0));
				int d = 0;
				if (regiao == 1) {
					highp vec2 tamanho = vec2(textureSize(ladrilho_rio, 0));
					highp vec2 t = mod(px - vec2(quadro * velocidade.x, 0.0), tamanho);
					d = degrau(texture(ladrilho_rio, (t + 0.5) / tamanho).r, degraus_rio);
				} else if (regiao == 2) {
					highp vec2 tamanho = vec2(textureSize(ladrilho_queda, 0));
					highp vec2 t = mod(px - vec2(0.0, quadro * velocidade.y), tamanho);
					d = degrau(texture(ladrilho_queda, (t + 0.5) / tamanho).r, degraus_queda);
				} else {
					// O riacho: o ladrilho do rio lido em pé (os traços ao longo da descida).
					highp vec2 tamanho = vec2(textureSize(ladrilho_rio, 0));
					highp vec2 t = mod(vec2(px.y - quadro * velocidade.z, px.x), tamanho);
					d = degrau(texture(ladrilho_rio, (t + 0.5) / tamanho).r, degraus_riacho);
				}
				int r0 = (regiao - 1) * 8;
				int n = regiao == 1 ? cores_na_rampa.x : (regiao == 2 ? cores_na_rampa.y : cores_na_rampa.z);
				int i = clamp(calma + d, 0, n - 1);
				// Sem conversão para linear: no Compatibility, a cor de uma textura `source_color` chega à
				// tela como está (medido no protótipo, lote 5, e conferido na web); converter escurecia o rio.
				ALBEDO = rampa[r0 + i];
			}
		}
	}
}
