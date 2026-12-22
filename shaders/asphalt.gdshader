shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;

uniform sampler2D survey : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gravel : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fields : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D patina : filter_linear_mipmap,repeat_enable;
uniform sampler2D planar : source_color,filter_linear,repeat_disable;
uniform vec3 wet_sky:source_color=vec3(.569,.601,.619);
uniform float plane_gain=0.;
uniform float clock=0.;
uniform vec4 pulse[8];
uniform vec2 first_point=vec2(16.,-127.);
uniform float sampling=32.;
uniform float density=16.;
global uniform float estate_strength;
uniform sampler2D estate_road:filter_linear_mipmap,repeat_disable;
uniform sampler2D roots : filter_linear_mipmap,repeat_disable;
uniform float ground_y=7.72;
uniform float water_y=-.0175;
uniform float shimmer=1.392;
varying vec3 wp;
varying vec3 normal3;

float brightness(vec3 x){return dot(x,vec3(.279,.613,.108));}
float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.321,.457,.238));
	q+=dot(q,q.yzx+32.377);
	return fract((q.x+q.y)*q.z);
}
vec3 world_bump(vec3 n,vec3 p,float height){
	vec3 px=dFdx(p), py=dFdy(p);
	vec3 r1=cross(py,n),r2=cross(n,px);
	float det=dot(px,r1);
	vec3 grad=(dFdx(height)*r1+dFdy(height)*r2)*sign(det)/max(1e-10,abs(det));
	return normalize(n-grad*inversesqrt(1.+dot(grad,grad)*.74));
}
vec2 splash(vec2 pos,float phase,float force){
	float rad=length(pos);
	float x=rad-phase*1.361;
	float h=sin(x*74.)*smoothstep(.0,.053,phase)*(1.-smoothstep(.021,.356,abs(x)));
	return (pos/max(.002,rad))*h*force/(1.+8.36*rad);
}
vec2 rain(vec2 p,float t){
	vec2 cell=floor(p);
	float seed=hash21(cell);
	vec2 d=fract(p)-.5-(vec2(seed,hash21(cell+1.))-.5)*.371;
	float age=fract(t*.373+seed*79.316)*2.68;
	float q=length(d);
	float h=cos((q-age*.652)*113.)*(1.-smoothstep(.117,.357,q));
	h*=1.-smoothstep(.008,.113,abs(q-age*.652));
	h*=1.-smoothstep(.09,.65,age);
	return d/max(q,.002)*h;
}
vec2 project(vec3 ray,mat4 v,mat4 p){
	vec3 transformed=mat3(v)*(ray*vec3(1.,-1.,1.));
	vec4 clip=p*vec4(transformed,.0);
	return clip.xy/max(.061,clip.w)*.5;
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal3=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=wp.xz;
	vec2 address=((p-first_point)*sampling+.5)/vec2(textureSize(survey,0));
	vec4 data=texture(survey,address);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	float dist=length(VERTEX);
	vec4 fine=texture(fields,p*1.952);
	vec4 body=texture(fields,p*.453);
	vec4 coarse=texture(fields,p*.047);
	vec4 decay=texture(patina,p*.148+coarse.rb*.039);
	vec2 offset=(body.rg-.5)*.022+(coarse.bg-.5)*.091;
	vec2 area=p+offset;
	mat2 rot=mat2(vec2(.43,.903),vec2(-.903,.43));
	vec3 m1=texture(asphalt,area*.231).rgb;
	vec3 m2=texture(asphalt,rot*area*.423).rgb;
	vec3 pebbles=texture(gravel,(p+offset*.47)*.682).rgb;
	vec3 earth=texture(soil,area*.488).rgb;
	vec3 velvet=texture(moss,area*.621).rgb;
	vec3 road=mix(m1,m2,smoothstep(.22,.741,body.g*.654+coarse.a*.346));
	float y=wp.y-ground_y;
	float elevation=data.r*.26-.11;
	float cracks=data.b;
	float grain=brightness(road)*3.947+brightness(pebbles)*1.233+fine.a*.147;
	float humus=smoothstep(.337,.557,data.g+fine.r*.284+body.b*.131-.21);
	float ragged=clamp(data.a+fine.a*.214-.103+cracks*.284,.0,1.);
	float grit=smoothstep(.392,.813,ragged+(.387-grain)*.388);
	float chips=clamp(grit*.804+cracks*.415,.0,1.);
	float mark=smoothstep(.148,.511,cracks+.147*decay.g);
	float lichen=smoothstep(.407,.833,coarse.r*.247+body.a*.263+humus*.382+decay.b*.312+fine.g*.143-.051);
	vec3 street=mix(road*.927,pebbles*vec3(1.05,1.023,.94),chips*.819);
	vec3 bank=mix(earth*1.94,velvet*vec3(.483,.509,.392),lichen*.91);
	vec3 colour=mix(street,bank,humus);
	vec2 garden_uv=((p-first_point)*density+.5)/vec2(textureSize(roots,0));
	float shade=texture(roots,garden_uv).r;
	vec3 access_map=texture(estate_road,(p-first_point)/vec2(48.,98.)).rgb;
	float contact_light=mix(1.,clamp(.171+1.013*pow(access_map.r,1.53),.14,1.054),estate_strength);
	float under=mix(1.,.693+.307*smoothstep(.04,.91,access_map.g),estate_strength);
	colour*=1.-.481*shade;
	colour*=mix(vec3(.771,.818,.88),vec3(1.203,1.091,.967),body.g);
	colour*=.637+.671*coarse.b;
	colour*=1.-.529*mark;
	float emboss=(grain*.006+brightness(earth)*.024*humus+chips*.0031-mark*.0097+decay.a*.0016+fine.b*.0022);
	float lower=water_y-elevation;
	float height=lower+.0047-emboss+(fine.g-.57)*.003;
	float pool=smoothstep(-.0038,.0038,height);
	float damp=smoothstep(-.055,.006,height+body.r*.0095+fine.r*.004)*(1.-humus*.26);
	float dampfringe=smoothstep(-.024,.0,height)*(1.-pool);
	float rel=1.-smoothstep(13.,38.,dist);
	vec3 n=world_bump(normalize(normal3),wp,(emboss+.219*(elevation-y))*rel);
	vec3 still=vec3(0.,1.,0.);
	vec4 eddy=texture(fields,p*.497+vec2(.01,-.037)*clock);
	vec2 wind=(eddy.ga-.5)*.0096+(fine.ga-.5)*.0042;
	if(dist<24.&&damp>.64){
		wind+=.021*rain(p*1.351,clock);
		for(int j=0;j<8;j++){
			vec4 q=pulse[j];
			wind+=splash(p-q.xy,q.z,q.w);
		}
	}
	vec3 waterline=normalize(vec3(wind.x,1.,wind.y));
	vec3 ripple=normalize(mix(n,waterline,pool));
	vec3 reflection_direction=reflect(-eye,waterline);
	vec2 shift=project(reflection_direction,VIEW_MATRIX,PROJECTION_MATRIX)-project(reflect(-eye,still),VIEW_MATRIX,PROJECTION_MATRIX);
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 ref=clamp(uv+shift*.877+vec2(.0,clamp((water_y-y)/max(dist,.53),-.006,.015)),vec2(.002),vec2(.998));
	vec3 refl=texture(planar,ref).rgb;
	vec3 blur=texture(planar,ref+vec2(.0006,.00216)).rgb;
	float angle=clamp(dot(eye,waterline),0.,1.);
	float fresnel=.098+.824*pow(1.-angle,3.8);
	vec3 mirror=mix(wet_sky,mix(refl,blur,.26),plane_gain);
	float sediment=clamp(1.16-.37*body.b-.24*humus,.4,1.);
	float glow=pool*shimmer*fresnel*sediment;
	colour*=1.-.338*damp;
	colour=mix(colour,vec3(.031,.029,.021),pool*mix(.32,.913,smoothstep(.0,.042,height)));
	ALBEDO=colour*under;
	EMISSION=mirror*(glow+dampfringe*.087*fresnel)*mix(.611,1.,contact_light);
	NORMAL=normalize(mat3(VIEW_MATRIX)*ripple);
	ROUGHNESS=mix(clamp(.812+fine.a*.143-grain*.089-.391*damp-.263*dampfringe,.167,.942),.081+.046*eddy.r,pool);
	SPECULAR=mix(.244+.112*damp,.17,pool);
	METALLIC=.0;
	AO=clamp((1.-.366*shade)*(1.-.331*mark)*(1.-chips*.103)+.119*pool,.139,1.);
	AO=clamp(AO*contact_light,.0,1.);
	AO_LIGHT_AFFECT=.721*mix(.57,1.,contact_light);
}
