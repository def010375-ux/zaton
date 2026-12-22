shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/wind.gdshaderinc"
uniform sampler2D leaves:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec3 yellow:source_color=vec3(.963,.683,.224);
uniform vec3 olive:source_color=vec3(.479,.473,.159);
uniform vec3 orange:source_color=vec3(.952,.322,.028);
uniform vec3 sun_vector=vec3(.884,.413,.18);
uniform float winter=.741;
uniform float exposure=1.;
varying vec3 wp;
varying vec2 hue;
varying float ao;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*flexion(wp,COLOR.rgb,UV2.x);
	hue=vec2(UV2.y,COLOR.b);
	ao=COLOR.g;
}
void fragment(){
	vec4 blade=texture(leaves,UV);
	if(blade.a<.371)discard;
	float l=dot(blade.rgb,vec3(.333,.581,.086));
	float maturity=clamp(hue.x*.72+hue.y*.34,.0,1.);
	vec3 age=mix(olive,orange,smoothstep(.011,.741,maturity*winter));
	age=mix(age,yellow,smoothstep(.441,.862,maturity));
	vec3 col=mix(age*(.39+1.733*l),blade.rgb,.313);
	vec3 dir=normalize(wp-CAMERA_POSITION_WORLD);
	float transmission=pow(max(.0,dot(dir,sun_vector)),3.)*.92;
	float fringe=.33+.52*abs(dot(NORMAL,VIEW));
	float lit=(.078+transmission*.741)*ao*ao;
	ALBEDO=col*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.57;
	ROUGHNESS=.563+.24*l;
	SPECULAR=.29;
	BACKLIGHT=col*.77*ao;
	EMISSION=col*exposure*lit*(.69+.67*fringe);
}
