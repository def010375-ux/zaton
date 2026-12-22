shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform;

// Smoke travels with the local air after detaching from the light.
// Each sample carries its own birth time, radius and mass.
uniform sampler3D vapor:filter_linear,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 sunlight;
uniform vec4 flame;
uniform float run;
uniform float opacity=.532;
uniform vec3 wind=vec3(-1.197,.299,-.68);
varying vec3 centre;
varying vec3 pos;
varying float radius;
varying float age;
varying float seed;
varying float gain;
varying float burn;
void vertex(){
	float born=abs(INSTANCE_CUSTOM.x);
	float time=run-born;
	float elapsed=max(time,.0);
	seed=INSTANCE_CUSTOM.y;
	float launch=float(INSTANCE_CUSTOM.x<0.);
	age=elapsed;
	burn=smoothstep(.43,1.77,born);
	float grow=1.-exp(-elapsed*.73);
	float spread_time=smoothstep(.011,.85,born);
	float life=mix(.88,4.658,spread_time)*(.81+.332*seed)+launch*.281;
	gain=INSTANCE_CUSTOM.w*(1.-smoothstep(life*.31,life,elapsed));
	gain*=1.-grow*.79;
	gain*=.761+.192*burn;
	gain*=smoothstep(-.058,.01,time);
	float curl=6.131*seed+elapsed*.646;
	vec3 eddy=vec3(sin(curl),.75*cos(2.137*curl),cos(curl));
	float spread=INSTANCE_CUSTOM.z;
	float f=sin(born*5.73+elapsed*.49);
	centre=MODEL_MATRIX[3].xyz+wind*elapsed*(.796+.188*f);
	centre+=grow*vec3(sin(born*15.3+elapsed*.814)*.32,.232*sin(born*21.8),cos(24.34*born-.41*elapsed)*.14);
	centre+=eddy*elapsed*(.083+.137*burn+launch*.331);
	vec3 twist=vec3(sin(29.3*born+elapsed*2.174)+.21*cos(67.*born),.0,cos(29.3*born+elapsed*2.174));
	centre+=twist*min(elapsed*1.837,1.)*mix(.143,.327,burn)*(1.-launch);
	centre.y+=launch*(1.12*grow+elapsed*.32)+.37*grow;
	radius=spread*(.716+grow*1.317)+.072*elapsed;
	vec3 origin=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	float avoid=1.-smoothstep(.0,.712,length(centre-CAMERA_POSITION_WORLD)-.28);
	gain*=1.-avoid;
	if (time<-.052 || time>life || gain<.001){
		VERTEX=vec3(.0,.0,1.);
		pos=centre;
	}else{
		vec3 shift=VERTEX*radius*2.116;
		VERTEX=origin+shift;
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
	float soft=smoothstep(-radius*.47,radius*.683,dist);
	vec3 flow=wind*run;
	vec3 d=(pos-centre)/radius;
	vec3 ray=normalize(CAMERA_POSITION_WORLD-pos);
	vec3 p=(pos-flow)*.093+vec3(seed,.23,.7)*.035+vec3(.0,.0,age*.041);
	vec3 v=d*.119;
	// Sample the shell at the view-facing surface, body and core.
	vec3 bend=vec3(.061,-.053,.021)*sqrt(1.-rr);
	float body=textureLod(vapor,p+v+bend,.0).x;
	float light=textureLod(vapor,p+v+sunlight*.028+bend,.0).x;
	float detail=textureLod(vapor,(p+v*.74)*2.936-ray*.026+body*.09,.0).x;
	float fine=textureLod(vapor,(p+v*.83)*6.93+vec3(.0,.1,age*.159)+detail*.063,.0).x;
	float amount=smoothstep(.15,.691,body*.48+detail*.397+fine*.325-rr*.51);
	float foot=clamp(1.-rr,0.,1.);
	float mass=amount*(.373+.823*foot);
	float alpha=clamp(gain*opacity*mass*soft*smoothstep(.002,.387,foot),.0,.95);
	float sunlit=clamp((body-light)*1.23+.664-.373*body+.314*detail,.0,1.);
	float silver=smoothstep(.34,.93,dot(ray,-sunlight))+.232;
	vec3 ambient=mix(vec3(.068,.038,.036),vec3(.326,.182,.137),sunlit);
	ambient+=vec3(.32,.213,.174)*silver*(1.-amount)*sunlit;
	vec3 delta=pos-flame.xyz;
	float r2=dot(delta,delta);
	float glow=flame.w*(.431/(1.+r2*.132)+2.17/(1.+r2*1.138));
	float red=(.75+.465*fine)*exp(-age*.585);
	ALBEDO=ambient+vec3(.382,.028,.011)*red+vec3(1.,.023,.008)*glow;
	ALPHA=alpha;
}
