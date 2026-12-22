shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Running metres and distance around the bullnose on each board. UVs
// continue across the scarf joints. The aft termination has a tar bedding.
uniform sampler2D streaks:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hardwood:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D beads:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D blemish:repeat_enable,filter_linear_mipmap;
uniform int aboard=0;
uniform vec3 first_bird;
uniform vec3 first_axis;
uniform vec3 second_bird;
uniform vec3 second_axis;
varying vec3 local;
varying vec2 ao;
varying float up;
void vertex(){
	local=VERTEX;
	ao=COLOR.rg;
	up=NORMAL.y;
}

float footprint(vec3 point,vec3 axis,float scale){
	// Ambient occlusion from folded belly and reflected brown paper in
	// the varnish. Only the curved cap of the rail carries this imprint.
	vec3 p=(local-point)/scale;
	vec3 across=normalize(cross(axis,vec3(.0,1.,.0)));
	vec2 deck=vec2(dot(p,axis),dot(p,across));
	float gap=length(vec2(max(.0,abs(deck.x)-.036),deck.y));
	float pad=1.-smoothstep(.004,.023,gap);
	float skirt=1.-smoothstep(.008,.04,gap);
	vec2 silhouette=deck-vec2(-.021,-.039);
	float halo=1.-smoothstep(.074,1.,length(silhouette*vec2(8.7,14.18)));
	return clamp((pad*.573+skirt*.264+halo*.476)*smoothstep(.47,.912,up),.0,.964);
}
void fragment(){
	vec2 patch=UV+vec2(.173,-.28);
	vec4 gr=texture(fields,patch*vec2(.913,1.837));
	vec4 pores=texture(fields,patch*vec2(4.76,8.163));
	vec4 damage=texture(blemish,patch*1.637);
	vec2 grain_uv=patch*vec2(1.191,3.407)+vec2(.014*gr.g,.011*gr.r);
	vec3 wood=texture(hardwood,grain_uv).rgb;
	vec3 grain=texture(streaks,grain_uv*vec2(.633,.814)).rgb;
	float marks=clamp(wood.g*6.37+grain.g*1.72,.071,1.32);
	float heart=clamp((grain.r-grain.g)*1.46+.47*pores.a,.0,.93);
	vec3 deep=vec3(.143,.036,.014);
	vec3 cherry=mix(deep,vec3(.261,.077,.022),heart);
	vec3 coat=cherry*(.416+marks*.78+pores.a*.163+.137*damage.g);
	float polish=smoothstep(.03,.61,gr.g+.17*pores.b-.25*damage.b);
	float peel=smoothstep(.846,1.054,.351*gr.r+.357*pores.b+.183*damage.a+.43*ao.x+.384*damage.r);
	vec3 scale=mix(vec3(.073,.032,.011),vec3(.413,.247,.094),marks*.783);
	coat=mix(coat,scale,peel);
	vec3 drops=texture(beads,patch*1.746).rgb;
	float wetness=smoothstep(.26,.81,up+.27*pores.g);
	float rain=smoothstep(.24,.54,gr.a+.23*pores.b);
	float waterline=wetness*rain;
	float film=clamp(drops.g*waterline,.0,1.);
	float bump=(marks*.303+.146*damage.g+.297*pores.b-.39*peel)*.00129;
	float height=bump+.002491*drops.r*waterline;
	vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
	vec3 u=cross(b,NORMAL),v=cross(NORMAL,a);
	float det=dot(a,u);
	vec3 grad=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(abs(det),1e-12);
	float wide=clamp(.0043/(length(a)+length(b)+.0001),.061,1.);
	vec3 n=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.91)*wide);
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float volume=clamp(.047+ao.g,.183,1.);
	float ink=.0;
	if(aboard>0)ink=footprint(first_bird,first_axis,1.061);
	if(aboard>1)ink=max(ink,footprint(second_bird,second_axis,.612));
	volume*=1.-ink*.693;
	NORMAL=n;
	ALBEDO=coat*(.163+.667*volume)*(.96-film*.231);
	AO=volume;
	AO_LIGHT_AFFECT=.754;
	METALLIC=.051;
	ROUGHNESS=clamp(.348-.122*polish+.219*peel+.124*(pores.a-.5)-.082*wetness-.067*film+.078*(1.-wide),.121,.741);
	SPECULAR=(.493+film*.23)*(1.-ink*.962);
	EMISSION=(vec3(.071,.058,.063)*rim*(.474+.641*film)+coat*.063)*volume;
}
