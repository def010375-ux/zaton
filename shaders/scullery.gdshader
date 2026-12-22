shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Small glazed bricks laid in a running bond. The floor only carries a film
// of water. Its reflection shares the plane of the adjacent gallery sump.
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mirror_map:source_color,repeat_disable,filter_linear;
uniform float gain=1.;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float luma(vec3 x){return dot(x,vec3(.279,.611,.11));}
void fragment(){
	vec2 m=world.xz;
	vec4 gr=texture(fields,.43*m);
	vec4 micro=texture(fields,m*3.23);
	vec4 chips=texture(grit,m*.397);
	vec3 cement=texture(stone,m*.708).rgb;
	vec2 size=vec2(.43,.285);
	vec2 grid=(m+.002*chips.ag)/size;
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 local=fract(grid);
	vec2 seam=(.5-abs(local-.5))*size;
	float d=min(seam.x,seam.y);
	float id=hash(floor(grid));
	float width=clamp(fwidth(m.x)+fwidth(m.y),.00026,.0191)*.349;
	float joint=1.-smoothstep(.0012-width,.004+width,d);
	float bevel=1.-smoothstep(.0008,.0096,d);
	float relic=smoothstep(.639,.837,chips.g*.628+micro.a*.368+bevel*.096+id*.058);
	float crack=smoothstep(.079,.405,chips.r);
	float damage=clamp(crack+relic*.756+joint,.0,1.);
	float film=smoothstep(.404,.542,gr.a*.431+gr.r*.346+chips.a*.28+.15*micro.g-id*.073);
	float depth=clamp(mix(film*.896,film*.812+.213,joint),.0,1.);
	float ao=(1.-damage*.327)*(.773+.292*gr.r);
	vec3 tile=vec3(.091,.090,.082)*(.393+.497*id+.787*luma(cement)+.126*gr.b);
	tile=mix(tile,cement*vec3(.27,.204,.176),damage);
	tile*=1.-.361*depth;
	float height=.0016*luma(cement)+.00031*micro.a-.0021*bevel-.0034*damage+.0035*id;
	height=mix(height,.000031*gr.a+.00004*micro.r,depth*.924);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.292));
	float grazing=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	vec2 blur=.021*(micro.bg-.5)+.086*vec2(slope.x,slope.y);
	vec2 reflected=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+blur;
	vec3 mirror=texture(mirror_map,reflected).rgb;
	float angle=.163+1.031*pow(grazing,2.4);
	ALBEDO=tile*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.7;
	ROUGHNESS=clamp(.416+.084*damage+.156*gr.g-.355*depth,.134,.624);
	METALLIC=.051;
	SPECULAR=.48;
	EMISSION=gain*mirror*(.109+depth*.88)*angle*1.23+tile*.016;
}
