shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D wallpaper : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wall : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D damage : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color=vec3(.633,.381,.237);
varying vec3 p;
varying float ao;
varying vec2 drift;

void vertex(){
	p=VERTEX;
	ao=COLOR.g;
	drift=fract(MODEL_MATRIX[3].xz*.1837+MODEL_MATRIX[3].y*.2583);
}

void fragment(){
	vec2 v=vec2(p.x+p.z,-p.y);
	vec2 st=v*.411+drift;
	vec3 sand=texture(wall,st*1.14).rgb;
	vec4 gr=texture(damage,st*.827);
	vec4 fine=texture(damage,st*2.83);
	vec3 old=texture(wallpaper,st+vec2(.271,.611)).rgb;
	float warp=sin(v.y*14.23+.417+8.*gr.a)*.00183;
	vec2 repeat=(v+warp)*vec2(4.21,3.546);
	float lines=abs(cos(repeat.x*3.14159));
	float leaf=.48+.45*sin(repeat.x*6.283+sin(repeat.y*6.283));
	float weave=.16+lines*.46+.29*leaf;
	vec3 base=old*mix(vec3(1.),tint,weave);
	float gap=.5-abs(fract(v.x*1.512)-.5);
	float lost=smoothstep(.528,.637,gr.g*.413+gr.b*.361+fine.a*.384+gr.r*.34+(1.-smoothstep(.0,.043,gap))*.243);
	float water=smoothstep(.593,.717,gr.b+.172*fine.g);
	float grime=smoothstep(.488,.728,gr.g*.517+fine.b*.327+gr.a*.241);
	vec3 col=mix(base,sand*vec3(.731,.624,.482),lost);
	col*=1.-.474*grime-.238*water;
	col*=1.-.639*gr.r;
	col*=.853+.246*fine.g;
	float edge=smoothstep(.0,.634,min(p.y,3.04-p.y));
	float shade=ao*(.399+.601*edge);
	ALBEDO=col*(.45+.53*shade);
	ROUGHNESS=.79-.297*water;
	SPECULAR=.283;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((shade)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.961)*mix(.606,1.,min(sky_access,1.));
}
