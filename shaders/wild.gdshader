shader_type spatial;
render_mode cull_disabled, diffuse_burley,specular_schlick_ggx;

uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 foliage:source_color=vec3(.37,.45,.17);
uniform vec3 vein:source_color=vec3(.74,.73,.291);
uniform float sway=.029;
uniform float scattering=.31;
uniform float soaking=.35;
uniform float lit=.047;
varying vec3 world_p;
varying vec3 shading;
varying float flutter;

void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	shading=COLOR.rgb;
	float phase=dot(world_p,vec3(.84,.336,.93));
	float breeze=cos(phase+TIME*.941)*.714+sin(.291*phase-TIME*1.516)*.386;
	flutter=.761+.231*sin(phase*4.354+TIME*4.781);
	float amp=breeze*COLOR.b*sway*flutter;
	vec3 drift=vec3(amp,amp*.268,amp*.461);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*drift;
	world_p+=drift;
}
void fragment(){
	vec2 uv=vec2(world_p.x+world_p.z*.357,world_p.y-world_p.z*.678);
	vec4 g=texture(fields,uv*.626);
	vec4 f=texture(fields,uv*4.928);
	float frac=clamp(.171+shading.r*.621+g.g*.241+f.g*.156,.0,1.);
	vec3 col=mix(foliage,vein,frac*frac);
	col*=.51+.483*g.a+.391*f.r+.261*g.g;
	col*=.248+.796*shading.g;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	ALBEDO=col;
	AO=clamp(.241+.76*shading.g,.26,1.);
	AO_LIGHT_AFFECT=.79;
	ROUGHNESS=.721-.34*soaking*(g.g+f.b*.55);
	METALLIC=.0;
	SPECULAR=.26;
	NORMAL=n;
	BACKLIGHT=col*(scattering*1.626);
	EMISSION=col*lit*(1.231-.341*flutter);
}
