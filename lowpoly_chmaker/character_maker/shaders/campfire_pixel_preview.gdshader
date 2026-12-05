shader_type spatial;
// 禁用引擎默认的平滑环境光和高光反射，保持纯粹色块
render_mode ambient_light_disabled, specular_disabled;

// --- 基础材质属性 ---
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform float ambient_energy : hint_range(0.0, 2.0) = 0.3;

// --- 自发光（供窗户、灯笼、火焰使用） ---
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;

// --- 光影调控参数 ---
uniform float light_wrap : hint_range(-1.0, 1.0) = 0.0;
uniform float light_steepness : hint_range(0.1, 5.0) = 1.0;

// --- 【方案 B 新增：经典 4x4 拜耳矩阵抖动 (Ordered Dithering)】 ---
uniform bool enable_dither = true;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.35;

// 4x4 经典 Bayer Dither Matrix（点阵网点查表）
float get_bayer4x4(vec2 screen_coord) {
	int x = int(mod(screen_coord.x, 4.0));
	int y = int(mod(screen_coord.y, 4.0));
	int index = x + y * 4;
	
	// 标准 Bayer 矩阵常数 [0..15] / 16.0
	const float bayer[16] = float[16](
		 0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
		12.0 / 16.0,  4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
		 3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
		15.0 / 16.0,  7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0
	);
	return bayer[index] - 0.5; // 偏置到 [-0.5, 0.5]
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec3 base = albedo_color.rgb * tex.rgb;
	
	ALBEDO = base;
	EMISSION = base * ambient_energy + (emission_color.rgb * emission_energy);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float energy = max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), LIGHT_COLOR.b);
	
	// 计算受光面朝向（点积夹角 + wrap 衰减）
	float facing = clamp((dot(NORMAL, LIGHT) + light_wrap) * light_steepness, 0.0, 1.0);
	float intensity = energy / PI * ATTENUATION * facing;
	
	// 引入屏幕空间像素网点抖动（在明暗交界处产生精致的交叉像素点阵过渡）
	if (enable_dither) {
		float dither = get_bayer4x4(FRAGCOORD.xy);
		intensity += dither * dither_strength * 0.25;
		intensity = clamp(intensity, 0.0, 1.0);
	}
	
	// 离散色阶光照量化（5 档）
	float band = intensity <= 0.06 ? 0.0 :
	             intensity <= 0.18 ? 0.12 :
	             intensity <= 0.42 ? 0.35 :
	             intensity <= 0.72 ? 0.65 : 1.0;
	
	DIFFUSE_LIGHT += LIGHT_COLOR / max(energy, 0.00001) * band;
}
