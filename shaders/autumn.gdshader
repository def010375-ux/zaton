shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D herbarium : source_color,filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 wet_brown:source_color=vec3(.39,.24,.13);
uniform float clock=0.;
uniform float vitality=.76;
uniform float wind=.0;
uniform bool roadside=false;
uniform float glow=.0;
uniform float hue=.0;
varying flat vec2 cell_offset;
varying flat vec3 params;
varying vec3 world;

void vertex(){
	vec4 k=INSTANCE_CUSTOM;
	params=k.yzw;
	float cell=floor(k.x*3.999);
	cell_offset=vec2(mod(cell,2.),floor(.5*cell))*.5;
	vec3 raw=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float phase=k.w*7.288;
	float wave=sin(clock*1.491+dot(raw.xz,vec2(.26,.39))+phase);
	float tremor=sin(clock*3.95+dot(raw.xz,vec2(1.17,1.14))+phase+wave);
	VERTEX.y+=.083*(k.y-.25)*(1.-UV.y)+.118*pow(abs(UV.x-.5)*2.,2.)*k.w;
	VERTEX.y+=wind*(.067*wave+.098*tremor)*(1.-UV.y);
	VERTEX.x+=wind*.044*wave*(1.-UV.y);
	if(roadside){
		float dist=length(raw-CAMERA_POSITION_WORLD);
		VERTEX*=1.-smoothstep(24.,36.,dist+4.*k.z);
		float skin=1.-smoothstep(.0,.011,abs(raw.y-7.706));
		VERTEX.xz+=skin*vec2(.073*wave,.053*tremor);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=cell_offset+vec2(.006,.0009)+vec2(.488,.4855)*UV;
	vec4 scan=texture(herbarium,uv);
	if(scan.a<.391)discard;
	float vig=mix(.17,.966,params.x)*vitality;
	float l=dot(scan.rgb,vec3(.267,.638,.095));
	vec3 baked=mix(scan.rgb,max(vec3(.0),l*wet_brown*1.576),.544-.474*params.z);
	vec3 gold=mix(baked,vec3(l*1.343,l*.976,l*.123),params.y*.491);
	vec3 copper=mix(baked,vec3(l*1.81,l*.568,l*.145),params.x*.568);
	vec3 colour=mix(copper,gold,clamp(.14+params.z*.667+hue,.0,1.));
	float wet=1.-params.x;
	ALBEDO=colour*(.376+.839*vig);
	ROUGHNESS=.721-.424*wet;
	SPECULAR=.294+.143*wet;
	vec3 n=normalize(NORMAL);
	float rim=1.-abs(dot(n,VIEW));
	EMISSION=colour*(.05+(.614+.211*rim)*glow)*(.47+vig*.77);
	BACKLIGHT=colour*vec3(.943,.764,.62)*(.16+.574*vig);
}
