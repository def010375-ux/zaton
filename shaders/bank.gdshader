shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Dense masonry and traces of soot for objects seen from across the basin.
uniform sampler2D limestone : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 pigment : source_color;
uniform bool brick=false;
uniform bool steel=false;
uniform float chalk=.0;
uniform float glint=.0;
varying vec3 wp;
varying vec3 nw;
varying float ao;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	ao=COLOR.g;
}
float seed(vec2 p){return fract(sin(dot(p,vec2(433.571,983.433)))*3159.97);}
void fragment(){
	vec2 uv=abs(nw.y)>.725?wp.xz:vec2(wp.x+wp.z,-wp.y+.064*nw.y);
	vec3 streak=texture(limestone,uv*.084).rgb;
	vec4 gr=texture(fields,uv*vec2(.121,.026));
	float runoff=gr.g*.579+.74*gr.r;
	float dark=pow(clamp(.83*runoff+.42*streak.g,.0,1.31),1.346);
	float stain=smoothstep(.35,.823,runoff);
	float shine=glint*.76*(.58+1.153*gr.r);
	vec3 paint=pigment*(.343+1.131*dark);
	paint*=mix(vec3(1.),vec3(.439,.352,.296),stain*.522);
	if(brick){
		vec2 block=uv*vec2(2.596,5.219);
		float grain=smoothstep(.163,.671,fwidth(block.x));
		block.x+=.5*mod(floor(block.y),2.);
		float crevice=smoothstep(.381,.485,max(abs(fract(block.x)-.5),abs(fract(block.y)-.5)));
		paint*=mix(.62+seed(floor(block))*.863,1.,grain);
		paint=mix(paint,vec3(.271,.237,.202),.35*crevice*(1.-grain));
	}
	float wet=1.-smoothstep(7.167,8.068,wp.y-.316*runoff);
	paint=mix(paint,streak*vec3(1.37,1.29,1.21),chalk);
	paint*=1.-.652*wet;
	float shelter=smoothstep(8.81,31.42,wp.y);
	float sun=.47+.57*clamp(nw.x*.944+nw.y*.327,.0,1.);
	ALBEDO=paint*(.493+.512*ao);
	ROUGHNESS=mix(.798,.551,float(steel))-.173*wet;
	METALLIC=steel?.387:.0;
	AO=ao;
	AO_LIGHT_AFFECT=.774;
	EMISSION=paint*vec3(1.127,.739,.443)*sun*(.121+.766*shelter)*ao+vec3(1.,.453,.138)*shine;
}
