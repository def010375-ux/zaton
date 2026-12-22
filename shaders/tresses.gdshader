shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 root : source_color=vec3(.113,.066,.047);
uniform vec3 chestnut : source_color=vec3(.389,.236,.163);
uniform float light=.068;
uniform bool strand=false;
void fragment(){
	float phase=UV.x+.0047*sin(UV.y*26.9+UV.x*2.35);
	vec4 wave=texture(fields,vec2(phase*.562,UV.y*.121));
	vec4 thread=texture(fields,vec2(phase*3.179,UV.y*.074));
	float tip=COLOR.r;
	float occlusion=COLOR.g;
	float dye=COLOR.b;
	float value=.22*dye+.079*tip+.117*wave.x-.025;
	float gloss=.595;
	float scatter=.533;
	if(!strand){
		value+=.546*(thread.x-.49)+.296*(wave.b-.5)+.344*(thread.b-.45);
		float layer=sin(phase*202.1+wave.x*2.51+thread.r*3.3);
		value+=.042*layer;
		NORMAL_MAP=vec3(.5+.086*layer+.151*(thread.g-.5),.5,.97);
		NORMAL_MAP_DEPTH=.75;
		gloss=.485+.13*thread.g;
		ANISOTROPY=.543;
		ANISOTROPY_FLOW=vec2(1.,.0);
	}else{
		value=.082+.487*dye+.117*tip;
		occlusion=.521+.47*occlusion;
		gloss=.751;
		scatter=.844;
		NORMAL_MAP=vec3(.5,.5,1.);
	}
	vec3 col=mix(root,chestnut,clamp(value,.0,1.))*(.622+.438*occlusion);
	ALBEDO=col;
	SPECULAR=strand?.037:(.139+.092*tip);
	ROUGHNESS=gloss;
	AO=occlusion;
	AO_LIGHT_AFFECT=.569;
	EMISSION=col*light*occlusion;
	RIM=strand?.061:.136;
	RIM_TINT=.838;
	BACKLIGHT=col*scatter;
}
