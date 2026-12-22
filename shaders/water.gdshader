shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;

uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D planar : source_color,filter_linear,repeat_disable;
uniform vec3 base_tint : source_color=vec3(.11,.145,.14);
uniform float river=0.;
uniform float reflectivity=1.;
uniform float clock=0.;
uniform float spray=0.;
uniform vec2 fall_center=vec2(-.815,-3.337);
uniform vec4 pulse[8];
uniform vec3 light_tint:source_color=vec3(1.,.72,.42);
uniform vec3 solar_ray=vec3(.24,.16,-.95);
varying vec3 world_p;
varying vec4 projected;

float hash12(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
vec2 impulse(vec2 pos,float phase,float speed,float decay) {
	float rad=length(pos);
	float x=rad-phase*speed;
	float h=sin(x*67.)*smoothstep(.0,.062,phase)*(1.-smoothstep(.14,.37,abs(x)));
	return (pos/max(.002,rad))*h/(1.+8.*rad*decay);
}
vec2 rings(vec2 p,float t) {
	vec2 cell=floor(p);
	float seed=hash12(cell);
	vec2 d=fract(p)-.5-(vec2(seed,hash12(cell+1.))-.5)*.49;
	float age=fract(t*.49+seed*119.)*2.;
	float q=length(d);
	float h=cos((q-age*.355)*134.)*(1.-smoothstep(.12,.38,q));
	h*=1.-smoothstep(.009,.117,abs(q-age*.355));
	h*=1.-smoothstep(.0,.89,age);
	return (d/max(q,.002))*h;
}
// Reflection direction projected back onto the flipped frustum.
vec2 film_uv(vec3 ray,mat4 v,mat4 p){
	vec3 dir=mat3(v)*(ray*vec3(1.,-1.,1.));
	vec4 clip=p*vec4(dir,.0);
	return clip.xy/max(.16,clip.w)*.5;
}
float gleam(vec3 n,vec3 eye,vec3 lamp,float tightness){
	vec3 l=normalize(lamp-world_p);
	vec3 m=normalize(l+eye);
	float cosine=max(.0,dot(m,n));
	float spec=pow(cosine,tightness);
	return spec;
}
float grit_glint(vec2 p,float t){
	vec2 grid=p*vec2(4.76,3.98);
	float base=hash12(floor(grid));
	float f=fract(t*.68+base*23.4);
	vec2 d=fract(grid)-vec2(.5)+(base-.5)*vec2(.15,.55);
	float r=length(d);
	float band=1.-smoothstep(.004,.026,abs(r-.346*f));
	float wide=1.-smoothstep(.0,.56,f);
	return band*wide;
}
void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	projected=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	vec2 p=world_p.xz;
	float distance_eye=length(VERTEX);
	vec2 flow=vec2(clock*.013,clock*-.025);
	vec3 r1=texture(fields,p*mix(vec2(.092,.13),vec2(.031,.085),river)+flow).rgb-.5;
	vec3 r2=texture(fields,p.yx*mix(vec2(.22,.15),vec2(.052,.031),river)-flow*.79).bgr-.5;
	vec3 r3=texture(fields,p*mix(vec2(.69,.733),vec2(.145,.39),river)-flow*1.72).rgb-.5;
	vec2 wave=(r1.yz+r2.xy*.73+r3.zy*.37)*mix(vec2(.033),vec2(.106,.29),river);
	wave+=vec2(r2.z,r1.x)*vec2(.08,.14)*river;
	vec2 off=p-fall_center;
	float foam=(1.-smoothstep(.18,1.42,length(off)+r1.b*.52))*spray;
	float from_fall=length(off);
	wave+=off/max(.021,from_fall)*sin(from_fall*28.-clock*10.)*.074*spray/(1.+from_fall*1.5);
	wave+=.28*foam*r3.yz;
	vec4 grain=texture(fields,p*vec2(.65,1.043)+flow*1.14);
	vec4 fine=texture(fields,p*vec2(1.71,2.284)-flow*.832);
	if (spray>.5){
		float radius=from_fall+.132*r2.x+.092*r3.b;
		float advection=sin(radius*18.49-clock*11.352)+.22*sin(radius*37.64-clock*14.14);
		float ring=.35*sin(radius*59.7-clock*21.84)*(.37+abs(r1.x)*1.61);
		float pulses=advection*(.397+grain.a*.37)+ring;
		wave+=pulses*off/max(.015,from_fall)*.071/(.64+.65*from_fall);
		wave+=(grain.gb-.5)*vec2(.021,.043)+wave*.31*r2.y;
		wave+=(fine.br-.5)*vec2(.016,.039)*(.35+foam);
	}
	// Entrained air in the shallow channels. The centre under the
	// descending pad is shadowed before the bubbles roll outwards.
	float bubbles=.0;
	float imprint=.0;
	if(river<.5 && distance_eye<25.) {
		wave+=.136*(rings(p*.81,clock)+rings(p*.63+vec2(.41,.19),clock+1.41));
		for(int i=0;i<8;i++){
			vec4 q=pulse[i];
			wave+=q.w*impulse(p-q.xy,q.z,1.18,1.2);
			if(spray<.5 && q.w>.22 && q.z<1.38){
				vec2 offset=p-q.xy;
				float d=length(offset+vec2(.0,.13*q.z));
				float transfer=smoothstep(.22,.432,q.w);
				float crest=d+.089*(grain.a-.5)+.047*(fine.r-.5);
				float bank=.177+.428*q.z;
				float inside=(1.-smoothstep(bank*.37,bank*1.41,crest))*transfer;
				float age=1.-smoothstep(.0,1.38,q.z);
				float contact=1.-smoothstep(.063,.321,q.z);
				imprint=max(imprint,inside*contact);
				float strip=1.-smoothstep(.0,.135+q.z*.147,abs(crest-bank));
				bubbles+=age*transfer*(strip*.781+inside*.669*(1.-contact));
				wave+=age*(inside+strip*transfer)*(.162*r3.xz+.073*(fine.ra-.5));
			}
		}
	}
	vec3 n=normalize(vec3(wave.x,1.,wave.y));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_p);
	float fresnel=pow(1.-clamp(dot(n,eye),0.,1.),4.);
	vec2 coord=projected.xy/projected.w*.5+.5;
	coord.y=1.-coord.y;
	vec3 nv=mat3(VIEW_MATRIX)*n;
	vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
	vec2 d=(nv-up).xy;
	vec2 distortion=vec2(d.x,-d.y+wave.y*.66);
	vec2 u=clamp(coord+distortion*(.64-.37*river),vec2(.002),vec2(.998));
	if (spray>.5){
		vec3 true_ray=reflect(-eye,n);
		vec3 flat_ray=reflect(-eye,vec3(0.,1.,0.));
		vec2 change=film_uv(true_ray,VIEW_MATRIX,PROJECTION_MATRIX)-film_uv(flat_ray,VIEW_MATRIX,PROJECTION_MATRIX);
		vec2 centre=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		u=clamp(centre+change*.84,vec2(.002),vec2(.998));
	}
	vec3 mirror=texture(planar,u).rgb;
	mirror+=texture(planar,clamp(u+vec2(.00043,.0014),vec2(.002),vec2(.998))).rgb*.38;
	mirror*=.72464;
	vec3 sheen=mirror*reflectivity*mix(.25,1.42,fresnel);
	vec3 reflect_ray=reflect(-eye,n);
	float sun=max(.0,dot(normalize(solar_ray),reflect_ray));
	sheen+=light_tint*(pow(sun,480.)*1.9+pow(sun,2530.)*4.8)*river;
	float foam_d=smoothstep(.02,.77,foam*(.65+r3.g+r2.x));
	float scatter=smoothstep(.529,.816,fine.a*.471+fine.r*.277+grain.b*.411);
	float churn=clamp(bubbles*(.091+scatter*.693),.0,.786);
	ALBEDO=mix(base_tint,vec3(.54,.65,.68),foam_d);
	ALBEDO=mix(ALBEDO,vec3(.337,.513,.53),churn)*(1.-.484*imprint);
	EMISSION=sheen*(1.-foam_d*.65)*(1.-churn*.219)*(1.-imprint*.651)+vec3(.167,.319,.347)*churn*.366;
	NORMAL=normalize(nv);
	ROUGHNESS=mix(.167,.06,river)+foam_d*.14+churn*.417;
	METALLIC=.0;
	SPECULAR=.26;
	if(spray>.5){
		vec3 wetNormal=n;
		vec3 front=vec3(-2.486,2.573,6.413);
		vec3 back=vec3(-2.486,2.573,-2.107);
		vec3 gate=vec3(5.613,2.764,-1.99);
		float lobe=gleam(wetNormal,eye,front,612.)*3.86+gleam(wetNormal,eye,front,6817.)*12.534;
		lobe+=gleam(wetNormal,eye,back,975.)*2.78+gleam(wetNormal,eye,back,5000.)*4.83;
		lobe+=gleam(wetNormal,eye,gate,1544.)*2.88;
		vec3 spill=vec3(.22,.62,.818);
		float bright=gleam(n,eye,vec3(-.337,7.36,-4.194),118.)*.86;
		bright+=gleam(n,eye,vec3(.714,7.41,-3.78),618.)*.574;
		bright+=gleam(n,eye,vec3(-.831,1.63,-3.34),1823.)*1.537;
		vec3 spectral=mix(vec3(.96,.399,.146),vec3(1.,.72,.41),fine.a);
		float debris=pow(max(.0,grain.a*.84+fine.a*.356),8.);
		float micro=grit_glint(p,clock)*(.097+debris*.16);
		float flicker=.722+.391*grain.r+.217*fine.b;
		float fade=1.-smoothstep(12.,28.,distance_eye);
		vec3 reflected_light=(spectral*lobe+spill*bright)*flicker;
		ALBEDO=mix(base_tint*.16,vec3(.464,.623,.618),foam_d);
		EMISSION=mirror*reflectivity*mix(.24,1.19,pow(fresnel,.674))*(1.-foam_d*.51);
		EMISSION+=(reflected_light+micro*vec3(.35,.52,.521))*fade;
		ROUGHNESS=.121+foam_d*.24;
		SPECULAR=.245;
	}
}
