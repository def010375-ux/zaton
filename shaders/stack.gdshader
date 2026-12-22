shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform;

uniform sampler3D vapor:filter_linear,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 sunlight;
uniform float clock;
uniform float darken=.389;
varying vec3 centre;
varying vec3 pos;
varying float radius;
varying float elapsed;
varying float pressure;
varying float coverage;

void vertex(){
	vec4 packet=INSTANCE_CUSTOM;
	float stamp=packet.x;
	float swirl=packet.y;
	float rate=packet.w;
	pressure=packet.z;
	elapsed=max(.0,clock-stamp);
	float bloom=1.-exp(-elapsed*.73);
	float life=3.196+swirl*1.393+pressure*1.482;
	coverage=(1.-smoothstep(life*.17,life,elapsed))*(.427+pressure*.85)*(1.-bloom*.536);
	// A slight leading curl of hot vapour with cooler outer billows.
	float spiral=swirl*6.283+elapsed*1.213;
	vec3 tumble=vec3(sin(spiral),.46*cos(spiral*1.836),cos(spiral));
	vec3 gust=vec3(-1.973+.446*cos(stamp*.681),.311+.032*swirl,-1.263+.347*sin(stamp*.527));
	float lift=1.-exp(-elapsed*1.066);
	vec3 thrust=MODEL_MATRIX[2].xyz*min(elapsed,.204)*rate*.719;
	centre=MODEL_MATRIX[3].xyz+gust*(elapsed-.367*lift)+thrust;
	centre+=tumble*(bloom*.472+elapsed*.194);
	centre.y+=(.973+1.93*pressure+.326*swirl)*lift+elapsed*(.491+.18*pressure);
	centre.xz+=vec2(sin(stamp*4.44+elapsed),cos(stamp*2.371-.191*elapsed))*bloom*.69;
	radius=.312+(.215+.176*pressure)*elapsed+(.51+swirl*.615)*bloom;
	coverage*=smoothstep(.172,1.867,length(centre-CAMERA_POSITION_WORLD));
	if(coverage<.003||elapsed>life){
		VERTEX=vec3(.0,.0,1.);
		pos=centre;
	}else{
		vec3 shift=VERTEX*(radius*2.331);
		VERTEX=(VIEW_MATRIX*vec4(centre,1.)).xyz+shift;
		pos=centre+mat3(INV_VIEW_MATRIX)*shift;
	}
}

void fragment(){
	vec2 uv=2.*(UV-.5);
	float rr=dot(uv,uv);
	if(rr>1.) discard;
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float dist=VERTEX.z-back.z/back.w;
	float soft=smoothstep(-radius*.147,radius*.644,dist);
	vec3 ray=normalize(CAMERA_POSITION_WORLD-pos);
	vec3 delta=(pos-centre)/radius;
	vec3 wind=vec3(-1.312,.846,-.741)*clock;
	vec3 p=(pos-wind)*.081+delta*.069+vec3(.0,-.071*elapsed,.0);
	vec3 bend=vec3(.051,-.047,.031)*sqrt(1.-rr);
	float cover=textureLod(vapor,p+bend,.0).x;
	float light=textureLod(vapor,p+sunlight*.036+bend,.0).x;
	float detail=textureLod(vapor,p*2.75-ray*.037+cover*.18,.0).x;
	float plume=textureLod(vapor,p*5.88+vec3(.0,.071,-.178*elapsed)+detail*.063,.0).x;
	float density=smoothstep(.128,.673,cover*.54+detail*.381+plume*.28-rr*.536);
	float edge=smoothstep(.002,.49,1.-rr);
	float alpha=clamp(coverage*darken*density*edge*soft,.0,.936);
	float sunlit=clamp((cover-light)*1.163+.548-.613*cover+.493*detail,.0,1.);
	float rim=smoothstep(.561,.997,dot(ray,-sunlight))+.12;
	vec3 soot=mix(vec3(.122,.091,.088),vec3(.034,.026,.026),pressure);
	vec3 amber=mix(vec3(.411,.327,.271),vec3(.21,.141,.104),pressure);
	vec3 ambient=mix(soot,amber,sunlit*sunlit);
	ambient+=vec3(.481,.247,.131)*rim*(1.-density)*sunlit;
	ALBEDO=ambient;
	ALPHA=alpha;
}
