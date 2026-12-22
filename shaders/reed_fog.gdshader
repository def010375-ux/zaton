shader_type spatial;
render_mode blend_mix,unshaded,fog_disabled,cull_front,depth_draw_never,depth_test_disabled,shadows_disabled;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler3D vapor:filter_linear,repeat_enable;
uniform vec3 sunlight=vec3(.353,.288,-.89);
uniform vec3 keel=vec3(29.,7.06,-145.);
uniform vec3 extent=vec3(356.,4.85,109.);
uniform float overwater=.0173;
uniform float wind_time=.0;
uniform vec3 pilot=vec3(30.,12.,-300.);
uniform vec4 flare=vec4(.0);
const int N=36;

float strata(vec3 p){
	float t=wind_time;
	vec3 uv=(p-keel)*vec3(.0081,.0421,.0139);
	vec3 flow=vec3(-.0038,.00047,.00146)*t;
	float roll=textureLod(vapor,uv+flow+vec3(.331,.0,.673),.0).x;
	float fine=textureLod(vapor,uv*2.638+flow*2.213+roll*.06,.0).x;
	float h=max(.0,p.y-keel.y);
	float body=textureLod(vapor,uv*vec3(.39,.17,.37)+vec3(.157,.449,.307)+flow*.627,.0).x;
	float swell=smoothstep(.172,.793,body);
	float ceiling=.113+1.963*roll+1.973*fine+3.46*swell;
	float frost=1.-smoothstep(.0,ceiling,h);
	float sheet=1.-smoothstep(.0,1.147,h);
	float bank=smoothstep(.39,.821,.686*roll+.428*fine+.344*(swell-.433));
	float offshore=smoothstep(1.7,30.,length(p.xz-keel.xz));
	float water=smoothstep(131.32,151.983,-p.z)*(1.-smoothstep(312.,346.,-p.z));
	return (1.226*frost*bank+sheet*.135+bank*.037*(1.-smoothstep(1.,8.4,h)))*water*offshore;
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,max(.000001,depth),1.);
	float opaque=length(back.xyz/back.w);
	vec3 camera=CAMERA_POSITION_WORLD;
	vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
	vec3 relative=MODEL_MATRIX[3].xyz-camera;
	// Integrate only the section between entry into the low fog bank,
	// the depth buffer and the far face. This also handles the mirror camera.
	vec3 inv=1./(dir+vec3(.00000028));
	vec3 first=relative*inv-abs(inv)*extent;
	float lo=max(.047,max(first.x,max(first.y,first.z)));
	float hi=min(opaque,length(VERTEX));
	float reach=hi-lo;
	if(reach<=.018){discard;}
	float dd=reach/float(N);
	float jitter=fract(52.982041*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	jitter=mix(.5,jitter,.684);
	float transmittance=1.;
	float red=.0;
	float yellow=.0;
	float sun=max(.0,dot(dir,sunlight));
	vec3 sky=mix(vec3(.486,.473,.489),vec3(.839,.583,.406),smoothstep(.15,.95,sun));
	vec3 golden=vec3(1.,.559,.183)*(.497*pow(sun,21.)+1.763*pow(sun,64.));
	for(int i=0;i<N;i++){
		float u=lo+(float(i)+jitter)*dd;
		vec3 p=camera+u*dir;
		float dust=strata(p);
		float a=1.-exp(-overwater*dd*dust);
		vec3 beam=p-pilot;
		yellow+=transmittance*a/(1.+dot(beam,beam)*.039);
		vec3 glow=p-flare.xyz;
		red+=transmittance*a*flare.w/(1.+dot(glow,glow)*.012);
		transmittance*=1.-a;
	}
	float alpha=clamp(1.-transmittance,.0,1.);
	vec3 lamps=yellow*vec3(1.,.417,.151)*3.11+red*vec3(1.,.083,.028)*6.7;
	ALBEDO=sky+golden+lamps/max(.001,alpha);
	ALPHA=alpha;
}
