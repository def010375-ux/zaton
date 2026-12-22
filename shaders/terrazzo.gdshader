shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D quartz : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cement : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
uniform sampler2D mirror_map : source_color,repeat_disable,filter_linear;
uniform vec3 sunlight=vec3(.353,.288,-.89);
uniform vec2 origin=vec2(30.725,-125.413);
uniform float clock=.0;
uniform float gain=0.;
uniform vec4 hollows[6];
uniform vec4 foot[4];
varying vec3 wp;
varying vec3 n_ws;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float noise2(vec2 cell){
	return fract(52.982*fract(dot(cell,vec2(.06711,.005837))));
}
float joint(vec2 q,float factor){
	vec2 d=abs(fract(q)-.5);
	float w=max(d.x,d.y);
	float feather=clamp(.65*fwidth(w),.0004,.127);
	return smoothstep(.5-factor-feather,.5-factor+feather,w);
}
void fragment(){
	vec2 p=wp.xz-origin;
	vec3 n=normalize(NORMAL);
	vec4 fine=texture(fields,p*2.731);
	vec4 body=texture(fields,p*.291);
	vec4 grit=texture(fields,p*.697);
	vec4 aging=texture(patina,p*.1478+body.gb*.046);
	vec3 chips=texture(quartz,p*.918+grit.ra*.033).rgb;
	vec3 fill=texture(cement,p*.497+body.gr*.036).rgb;
	float base=0.;
	for(int j=0;j<6;j++){
		vec4 shape=hollows[j];
		vec2 local=(p-shape.xy)/shape.zw;
		base=max(base,1.-dot(local,local));
	}
	float wet=smoothstep(.081,.277,base*.689+(body.b-.438)*.673+(grit.r-.587)*.694+(fine.g-.55)*.374);
	float dry=1.-wet;
	vec2 anomaly=.00271*(fine.rb-.5)+.0032*(grit.gb-.5);
	vec2 uv=(p+anomaly)*vec2(2.78,2.77);
	float cell=noise2(floor(uv));
	float ridge=joint(uv,.0121);
	float edge=abs(p.x)-1.616;
	vec2 bead=vec2(edge,p.y)/.094;
	float checkers=mod(floor(bead.x)+floor(bead.y),2.);
	float side=step(.0,edge)*step(edge,.188);
	float stripe=max(1.-smoothstep(.008,.025,abs(edge+.041)),1.-smoothstep(.006,.013,abs(edge-.233)));
	float between=joint(bead,.028);
	float grout=mix(ridge,between,side);
	float blue=clamp(side*checkers+stripe,.0,1.);
	float cracks=smoothstep(.529,.816,aging.r+.291*aging.g+.182*grit.b);
	float mix_chips=smoothstep(.043,.521,chips.b+.146*fill.r);
	vec3 pigment=mix(vec3(.853,.747,.67),vec3(.128,.636,.758),blue);
	pigment*=mix(vec3(1.),vec3(.461,.689,.684),smoothstep(.188,.244,edge));
	pigment*=1.+.569*side*(1.-blue);
	pigment*=.784+.361*cell+.085*grit.g;
	vec3 col=mix(fill*.631,chips*1.117,.321+.553*mix_chips)*pigment;
	col=mix(col,vec3(.061,.041,.028),.883*grout);
	col*=.713+body.g*.533;
	col=mix(col,vec3(.116,.055,.013),.527*cracks);
	col*=.703-.444*wet;
	float seam=smoothstep(.312,.492,max(abs(fract(uv.x)-.5),abs(fract(uv.y)-.5)));
	float height=.0038*chips.b+.006*fill.r-.00521*grout-.0021*cracks-.00088*seam;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	vec3 u=cross(dy,n);
	vec3 v=cross(n,dx);
	float det=dot(dx,u);
	vec3 gradient=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-8,abs(det));
	vec3 bump=gradient*inversesqrt(1.+dot(gradient,gradient)*1.33);
	vec2 splash=vec2(0.);
	for(int j=0;j<4;j++){
		vec4 q=foot[j];
		vec2 to=p-q.xy;
		float dist=length(to);
		float phase=dist-.856*q.z;
		float fade=1.-smoothstep(.01,.911,q.z);
		splash+=to/max(.071,dist)*q.w*fade*(.071*sin(phase*59.)*exp(-abs(phase)*17.1));
	}
	vec2 micro=texture(fields,p*.563+vec2(.014,-.023)*clock).gb-.5;
	float near=1.-smoothstep(6.,15.,length(VERTEX));
	float top=smoothstep(.827,.991,n_ws.y);
	vec3 ripple=mat3(VIEW_MATRIX)*vec3(splash.x+.017*micro.x,0.,splash.y+.017*micro.y);
	NORMAL=normalize(n+wet*ripple-bump*(.927-.885*wet)*near);
	vec3 world_n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 reflected=reflect(-eye,world_n);
	float fresnel=.053+.875*pow(1.-clamp(dot(world_n,eye),.0,1.),3.8);
	vec2 guide=world_n.xz*vec2(.395,.976);
	vec2 sample_point=clamp(vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+guide,vec2(.001),vec2(.999));
	vec3 mirror=texture(mirror_map,sample_point).rgb;
	vec3 shade=texture(mirror_map,sample_point+vec2(.0,.0046)).rgb;
	float glow=pow(max(0.,dot(reflected,sunlight)),1724.);
	float skin=clamp(.146+.796*wet+.25*body.b-.163*grout,.0,1.);
	float fade=smoothstep(-6.147,-5.431,p.y)*(1.-smoothstep(5.632,6.41,p.y));
	float contact=1.-.56*smoothstep(1.945,2.778,abs(p.x));
	vec2 seat=abs(p)-vec2(2.239,3.083);
	float legs=1.-smoothstep(.096,.211,length(abs(seat)-vec2(.222,.746)));
	float shade_bench=1.-smoothstep(.13,.564,length(max(vec2(.0),abs(seat)-vec2(.171,.84))));
	float suitcase=1.-smoothstep(.046,.239,length(max(vec2(.0),abs(p-vec2(-1.793,3.438))-vec2(.111,.32))));
	contact*=1.-.53*shade_bench-.37*legs;
	contact*=1.-.64*suitcase;
	AO=contact;
	AO_LIGHT_AFFECT=.771;
	ALBEDO=col*contact*.957;
	ROUGHNESS=clamp(.619-.47*skin+.127*grout*dry+.119*(grit.g-.5),.115,.818);
	SPECULAR=.313+.164*skin;
	EMISSION=col*.071+gain*top*fade*skin*contact*((1.018*fresnel+.119*wet)*mix(mirror,shade,.248)
		+vec3(2.77,1.389,.497)*glow);
}
