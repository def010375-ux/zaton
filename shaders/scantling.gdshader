shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx,diffuse_burley;
uniform sampler2D skin:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color=vec3(.641,.597,.571);
uniform float age=.773;
uniform float water_level=7.06;
uniform bool bark=false;
uniform bool torn=false;
uniform bool rope=false;
uniform bool algae=false;
uniform bool crossing=false;
varying vec3 wp;
varying vec3 lp;
varying vec3 ln;
varying vec2 ao;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	lp=VERTEX;
	ln=NORMAL;
	ao=COLOR.rg;
}
void fragment(){
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec2 uv=vec2(-lp.y,lp.x-lp.z);
	if(abs(ln.z)>.64)uv.y=lp.x;
	if(abs(ln.x)>.64)uv.y=lp.z;
	if(crossing && abs(ln.x)<.61)uv=vec2(lp.x,lp.y-.37*lp.z);
	if(torn && abs(ln.y)>.571)uv=lp.xz;
	if(rope)uv=vec2(lp.x+lp.z,lp.y)*3.76;
	if(bark)uv=uv.yx;
	vec3 grain=texture(skin,uv*vec2(.693,1.121)).rgb;
	vec2 loc=vec2(wp.x+wp.z,-wp.y);
	vec4 gr=texture(fields,loc*.429);
	vec4 grit=texture(fields,loc*1.917);
	vec3 moss=texture(moss_map,loc*.971).rgb;
	float depth=wp.y-water_level-.18*gr.g-.089*grit.b;
	float wet=1.-smoothstep(.0,.336,depth);
	float line=1.-smoothstep(.0,.047,abs(depth+.071));
	float green=smoothstep(.329,.83,.733*gr.a+.438*grit.g);
	float lichen=clamp(smoothstep(.0,.793,gr.b+.367*green-.391)+.261*wet,.0,1.)*age;
	float shade=mix(.1,1.,ao.g);
	vec3 root=grain*tint*(1.71+1.436*gr.r);
	vec3 col=mix(root,moss*vec3(.674,.811,.461),lichen);
	if(algae){
		col=moss*vec3(1.379,1.67,.837)+vec3(.013,.029,.0);
		col*=.271+.928*gr.g;
	}
	if(torn)col+=vec3(.111,.062,.025)*ao.x;
	col*=1.-.56*wet-.163*line;
	float h=.0261*grain.g+.00436*lichen*moss.g;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 x=cross(dy,n),y=cross(n,dx);
	float det=dot(dx,x);
	vec3 g=(x*dFdx(h)+y*dFdy(h))*sign(det)/max(1e-8,abs(det));
	NORMAL=normalize(n-g*inversesqrt(1.+dot(g,g)));
	ALBEDO=col*shade;
	AO=shade;
	AO_LIGHT_AFFECT=.774;
	ROUGHNESS=.756-.46*wet+grit.r*.113;
	SPECULAR=.336+.192*wet;
	EMISSION=col*(algae?.117:.034);
}
