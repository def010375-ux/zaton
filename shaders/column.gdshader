shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D patina:repeat_enable,filter_linear_mipmap;
uniform sampler2D cement:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 stone:source_color=vec3(.77,.681,.584);
uniform vec3 rust:source_color=vec3(.37,.274,.18);
uniform float deck=.72;
uniform float absorb=.791;
uniform float gloss=.21;

varying vec3 world_p;
varying vec3 axis;
varying vec3 color;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	color=COLOR.rgb;
}
void fragment(){
	vec3 n=normalize(axis);
	vec2 m=abs(n.y)>.71?world_p.xz:vec2(world_p.x+world_p.z,-world_p.y);
	vec4 g=texture(patina,m*vec2(.384,.241));
	vec4 f=texture(patina,m*vec2(.813,.733)+vec2(.03,.241));
	vec3 grain=texture(cement,m*.576).rgb;
	vec3 growth=texture(moss,m*1.193).rgb;
	float base=world_p.y-deck;
	float ground=1.-smoothstep(.0,.73+.81*g.b,base);
	float top=smoothstep(3.,4.19,base);
	float age=clamp(ground*.65+top*.46+.17*g.b+g.g*.41+.14*f.b,.0,1.);
	float cracks=smoothstep(.094,.49,g.r+.26*f.r);
	float pits=smoothstep(.623,.792,g.g*.612+f.a*.324+color.r*.14+age*.124);
	float discolored=smoothstep(.43,.88,.524*g.b+.286*g.a+.364*pits+.19*age);
	float colony=smoothstep(.638,.771,ground*absorb*.44+g.b*.29+.141*g.g+.214*f.a+cracks*.106);
	float shine=gloss*ground*(.376+.621*f.b);
	vec3 col=stone*(grain*2.634)*(.768+.269*f.a+.117*g.b);
	col=mix(col,rust*(.39+grain*1.56),discolored*.692+pits*.284);
	col*=1.-cracks*.63;
	col=mix(col,growth*vec3(.641,.937,.582)*(.928+f.b),colony);
	col*=.951-.231*age;
	float h=.009*grain.g+.001*g.a+.0026*g.b-.0044*cracks-.0062*pits+.024*growth.g*colony;
	h*=1.-smoothstep(8.,34.,-VERTEX.z);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.28));
	float ao=clamp(.19+color.g*.916-.182*ground-.184*cracks-.26*pits,.18,1.);
	ALBEDO=col*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.831;
	ROUGHNESS=clamp(.541-.381*shine+.246*pits-.14*discolored+.19*colony+.128*(f.g-.5),.126,.816);
	SPECULAR=.381;
	METALLIC=.014;
}
