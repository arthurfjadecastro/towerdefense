// A água do cenário pintado (#255): o material do chão pintado com o rio, a cachoeira e o riacho animados.
// Fora da água, a cor é a da pintura, como no material simples (sem luz, sem filtro, descarte de alfa em 0,5).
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
uniform mat4 vista_ref;                // projeção * vista da câmera em que a pintura foi feita
uniform vec4 retangulo;                // x0, z0, x1, z1 do plano do chão (mundo)
uniform vec2 tamanho_chao;             // texels da pintura projetada
uniform vec3 pintura;                  // largura do núcleo, altura e margem da pintura (px)
// px da pintura por quadro (inteiros): rio (x, para a direita), cachoeira (y), riacho (y, para baixo).
uniform vec3 velocidade = vec3(1.0, 2.0, 1.0);
// As rampas (sRGB 0..1), 8 por região: [0..7] rio, [8..15] cachoeira, [16..23] riacho; e quantas cores
// cada uma tem.
uniform vec3 rampa[24];
uniform ivec3 cores_na_rampa;
// Degraus de cada região para claro, brilho e sombra (x, y, z): os do ladrilho, em passos da rampa.
uniform ivec3 degraus_rio = ivec3(1, 2, -1);
uniform ivec3 degraus_queda = ivec3(1, 1, -1);
uniform ivec3 degraus_riacho = ivec3(1, 2, -1);
uniform float distancia_minima = 2.0;  // px da margem em que o ladrilho começa a valer

int degrau(float v, ivec3 d) {
	int k = int(round(v * 3.0));  // 0, 1, 2, 3
	if (k == 1) return d.x;
	if (k == 2) return d.y;
	if (k == 3) return d.z;
	return 0;
}

void fragment() {
	vec4 base = texture(chao, UV);
	if (base.a < 0.5) {
		discard;
	}
	ALBEDO = base.rgb;
	// Centro do texel do chão -> mundo -> pixel da pintura (igual a `CenarioPintado.pixel_da_pintura`).
	vec2 texel = floor(UV * tamanho_chao);
	vec2 c = (texel + 0.5) / tamanho_chao;
	vec3 mundo = vec3(mix(retangulo.x, retangulo.z, c.x), 0.0, mix(retangulo.y, retangulo.w, c.y));
	vec4 clip = vista_ref * vec4(mundo, 1.0);
	vec2 ndc = clip.xy / clip.w;
	float largura = pintura.x + 2.0 * pintura.z;
	float uf = (ndc.x * 0.5 + 0.5) * pintura.x + pintura.z;
	float vf = (0.5 - ndc.y * 0.5) * pintura.y;
	uf = uf < 0.0 ? -uf : uf;
	uf = uf >= largura ? 2.0 * largura - uf : uf;
	vec2 px = clamp(floor(vec2(uf, vf)), vec2(0.0), vec2(largura - 1.0, pintura.y - 1.0));
	vec4 m = texture(mascara, (px + 0.5) / vec2(largura, pintura.y));
	int regiao = int(round(m.r * 255.0 / 60.0));
	if (regiao > 0 && m.g * 255.0 >= distancia_minima - 0.5) {
		int calma = int(round(m.b * 255.0 / 20.0));
		int d = 0;
		if (regiao == 1) {
			vec2 tamanho = vec2(textureSize(ladrilho_rio, 0));
			vec2 t = mod(px - vec2(quadro * velocidade.x, 0.0), tamanho);
			d = degrau(texture(ladrilho_rio, (t + 0.5) / tamanho).r, degraus_rio);
		} else if (regiao == 2) {
			vec2 tamanho = vec2(textureSize(ladrilho_queda, 0));
			vec2 t = mod(px - vec2(0.0, quadro * velocidade.y), tamanho);
			d = degrau(texture(ladrilho_queda, (t + 0.5) / tamanho).r, degraus_queda);
		} else {
			// O riacho: o ladrilho do rio lido em pé (os traços ao longo da descida).
			vec2 tamanho = vec2(textureSize(ladrilho_rio, 0));
			vec2 t = mod(vec2(px.y - quadro * velocidade.z, px.x), tamanho);
			d = degrau(texture(ladrilho_rio, (t + 0.5) / tamanho).r, degraus_riacho);
		}
		int r0 = (regiao - 1) * 8;
		int n = regiao == 1 ? cores_na_rampa.x : (regiao == 2 ? cores_na_rampa.y : cores_na_rampa.z);
		int i = clamp(calma + d, 0, n - 1);
		// Sem conversão para linear: no Compatibility, a cor de uma textura `source_color` chega à tela como
		// está (medido no protótipo, lote 5, e conferido na web); converter escurecia o rio.
		ALBEDO = rampa[r0 + i];
	}
}
