shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/wind.gdshaderinc"
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 sunlight=vec3(.3,.34,-.88);
uniform vec3 dark:source_color=vec3(.321,.214,.123);
uniform vec3 pale:source_color=vec3(.833,.527,.14);
uniform vec4 air=vec4(.0);
uniform bool cotton=false;
uniform bool vertical=false;
uniform bool club=false;
uniform float water_level=7.06;
varying vec3 wp;
varying vec3 pigment;
varying float shade;
varying float axis;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	wp=VERTEX;
	vec3 trait=COLOR.rgb;
	float hue=fract(dot(p.xz,vec2(.831,.461)));
	trait.b=fract(trait.b+hue);
	vec3 lean=flexion(wp,trait,UV2.x*.946);
	// A backwash spreads against the stalks once a wave front reaches the bank.
	vec2 delta=wp.xz-air.xz;
	float dist=length(delta);
	float gust=(1.-smoothstep(.0,1.31,abs(dist-air.w)))*air.y;
	lean.xz+=delta/max(.1,dist)*gust*.517*trait.r;
	lean.y-=gust*.164*trait.r;
	VERTEX+=lean;
	// Leaves touching the quay or rubbing against the side of the gangway
	// are folded back so they can never enter the walker's eye.
	float side=sign(p.x-30.);
	float reach=(VERTEX.x-30.)*side;
	float fold=max(.0,2.77-reach);
	VERTEX.x+=side*fold*.92;
	VERTEX.y-=fold*.671;
	VERTEX.z-=max(.0,VERTEX.z+133.521)*.94;
	float autumn=clamp(.19+.293*hue+.551*UV2.y,.0,1.);
	pigment=mix(dark,pale,autumn);
	axis=UV.x;
	shade=COLOR.g*mix(.287,1.,smoothstep(.024,1.667,wp.y-p.y));
}
void fragment(){
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec2 uv=vec2(wp.x+wp.z,wp.y);
	vec4 g=texture(fields,uv*vec2(2.813,.686));
	vec4 grit=texture(fields,uv*vec2(6.23,1.42));
	float vein=1.-smoothstep(.0,.147,abs(axis-.5));
	float fleck=smoothstep(.472,.914,.687*g.b+.43*grit.b);
	float wet=1.-smoothstep(.0,.314,wp.y-water_level-.071*g.r);
	float tune=.547+g.r*.471+grit.a*.198+.193*vein;
	vec3 colour=pigment*tune*(1.-.514*wet)*(1.-.341*fleck);
	if(!club && !vertical)colour+=vec3(.053,.028,.011)*grit.b;
	float transmission=max(.0,dot(normalize(wp-CAMERA_POSITION_WORLD),sunlight));
	float halo=.106+.336*pow(transmission,3.)+.874*pow(transmission,9.);
	if(cotton)halo*=1.149;
	if(club)halo*=.379;
	NORMAL=normalize(n+vec3(.0,.418,.0));
	AO=shade;
	ALBEDO=colour*shade;
	ROUGHNESS=.713-.314*wet;
	AO_LIGHT_AFFECT=.454;
	BACKLIGHT=colour*.384;
	EMISSION=colour*halo*shade;
	SPECULAR=.163+.316*wet;
}
