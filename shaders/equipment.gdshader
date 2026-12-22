shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D details:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color;
uniform float metal=0.;
uniform float rough=.5;
uniform float emissive=0.;
uniform float grain=.31;
uniform float detail_scale=4.;
uniform float base_luma=.08;
uniform float relief=.001;
uniform bool fabric=false;
uniform bool steel=false;
uniform float life=1.;
varying vec3 p;
varying vec3 n;
varying vec3 edge;

void vertex(){
	p=VERTEX;
	n=NORMAL;
	edge=COLOR.rgb;
}
void fragment(){
	vec3 w=pow(abs(normalize(n)),vec3(5.));
	w/=dot(vec3(1.),w);
	vec3 q=p*detail_scale;
	vec3 tx=texture(details,q.zy).rgb*w.x+texture(details,q.xz).rgb*w.y+texture(details,q.xy).rgb*w.z;
	vec2 g=vec2(p.x+p.z,p.y+.3*p.z)*1.8;
	vec4 gr=texture(fields,g+vec2(.411,.138));
	vec4 grit=texture(fields,g*4.178);
	float lum=dot(tx,vec3(.243,.682,.075));
	float hi=clamp(lum/base_luma,.07,4.);
	float edge_wear=clamp(edge.r*1.21*(.38+gr.a+grit.g*.4),0.,1.);
	float wear=clamp(edge_wear+max(hi-1.,0.)*.29+smoothstep(.59,.87,gr.g*grit.b+gr.r*.24),0.,1.);
	float dark=clamp(.243+.71*edge.g,.0,1.0)*(.77+.47*gr.a);
	vec3 color=mix(tint,tint*hi,grain);
	if(steel){
		color=mix(color,mix(vec3(.32,.33,.32),vec3(.66,.53,.29),gr.g)*(.67+hi*.33),wear*.535);
	}else if(fabric){
		color=mix(color,color*vec3(1.33,1.24,1.11),wear);
	}else{
		color=mix(color,vec3(.29,.215,.126),wear*.46);
	}
	float h=(hi*.21+grit.b*.073+gr.r*.12)*relief;
	vec3 px=dFdx(VERTEX),py=dFdy(VERTEX);
	vec3 u=cross(py,NORMAL),v=cross(NORMAL,px);
	float det=dot(px,u);
	vec3 gradient=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-gradient*inversesqrt(1.+dot(gradient,gradient)*.84));
	float f=pow(clamp(1.-dot(bump,VIEW),0.,1.),3.);
	NORMAL=bump;
	ALBEDO=clamp(color*dark,vec3(.001),vec3(.83));
	ROUGHNESS=clamp(rough+(.5-grit.g)*.19+(.5-gr.r)*.21-.076*wear,.286,.96);
	METALLIC=metal;
	SPECULAR=.34;
	AO=dark;
	AO_LIGHT_AFFECT=.52;
	EMISSION=emissive*tint*life+(vec3(.034,.046,.069)*(.21+metal)*f+ALBEDO*.081)*dark;
	if (fabric){RIM=.19;RIM_TINT=.6;}
}
