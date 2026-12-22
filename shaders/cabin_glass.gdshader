shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, blend_mix, depth_draw_never;

uniform sampler2D patina:repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D beads:repeat_enable,filter_linear_mipmap_anisotropic;
uniform float smoke=.255;
uniform float heat=.137;
uniform float salt=.71;
uniform bool porthole=false;
varying vec3 local;
varying float occluded;
varying vec3 span;
void vertex(){
	local=VERTEX;
	occluded=COLOR.g;
	span=NORMAL;
}
void fragment(){
	vec2 uv=vec2(abs(span.z)>.53?local.x:local.z,-local.y);
	vec4 dust=texture(patina,uv*.657);
	vec4 field=texture(fields,uv*vec2(1.71,.192));
	vec3 rain=texture(beads,uv*1.713).rgb;
	vec3 ice=texture(fields,uv*1.149).rgb;
	float clear=.0;
	float rim=.0;
	if(porthole){
		vec2 q=vec2(uv.x-.455,uv.y+1.343);
		vec2 edge=max(abs(q)-vec2(.194,.313),vec2(.0));
		rim=smoothstep(.031,.126,length(edge)+.011*field.x);
		float mark=length((q-vec2(.026,.216))*vec2(.861,1.));
		float streak=sin(mark*614.+field.r*1.41)*.12+sin(mark*307.)*.096;
		clear=smoothstep(.057,.111,mark)*(1.-smoothstep(.451,.502,mark+.021*dust.x));
		clear*=clamp(.839+.113*dust.r+streak,.0,1.)*(1.-rim);
		rain*=1.-clear*.817;
	}
	float dirt=clamp(salt*(.237*dust.a+.294*dust.b+.45*dust.r+.314*field.a),.0,.856);
	dirt=dirt*(1.-clear*.817)+.436*rim;
	float gloss=smoothstep(.32,.844,ice.r+dust.r*.314+rain.g*.281);
	float h=rain.r*.00318+(ice.r+.332*ice.b)*.00075;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 grad=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-12,abs(det));
	vec3 wrinkled=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.342));
	vec3 refl=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,wrinkled),0.)).xyz;
	float fresnel=pow(1.-clamp(dot(VIEW,wrinkled),.0,1.),3.);
	float high=smoothstep(-.173,.58,refl.y+dust.g*.141);
	vec3 chrome=vec3(.213,.231,.282)*high*(.21+fresnel);
	vec3 glass=vec3(.065,.046,.039)*(1.+dust.g*.59);
	ALBEDO=mix(glass,vec3(.241,.198,.142),dirt*.38);
	NORMAL=wrinkled;
	ROUGHNESS=clamp(.142+.183*dirt-.091*rain.g,.087,.58);
	METALLIC=.19+.42*rain.g;
	SPECULAR=.491;
	EMISSION=chrome+.063*vec3(.417,.323,.258)*gloss+vec3(1.,.326,.051)*heat*(occluded*.61+dust.a*.23);
	ALPHA=clamp(smoke+.376*dirt+.441*fresnel+.31*rain.g-.091*clear+.166*rim,.064,.841);
}
