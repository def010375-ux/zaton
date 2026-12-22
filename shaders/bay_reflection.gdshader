shader_type spatial;
render_mode cull_back,unshaded;

uniform sampler2D casting:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 sun_position=vec3(-.2,.33,-.762);
uniform vec3 sun_tint:source_color=vec3(1.,.839,.77);
varying vec3 world_p;
varying vec3 n;
varying vec4 style;
varying float seed;

void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	style=INSTANCE_CUSTOM;
	seed=fract(dot(MODEL_MATRIX[3].xyz,vec3(.317,.116,.937)));
}
void fragment(){
	vec2 uv=UV;
	vec2 corner=min(uv,1.-uv);
	vec2 p=(uv-.5)*vec2(3.21,-3.04)+vec2(0.,1.52);
	vec4 dust=texture(fields,world_p.xy*.321+world_p.zy*.146);
	vec3 pebble=texture(casting,(p+seed*3.)*vec2(.327,-.327)).rgb;
	float grime=.24+.146*seed+.24*dust.a;
	vec3 render=pebble*(1.47-.43*style.y-grime);
	render*=mix(vec3(1.),vec3(.461,.931,1.51),style.y);
	float seam=1.-smoothstep(.0,.014,min(corner.x,corner.y));
	render*=1.-seam*.431;
	float kind=style.x;
	if(kind<.85){
		vec4 aperture=vec4(-.922,.894,.888,2.489);
		if(kind>.125)aperture=vec4(-.617,.611,.881,2.487);
		if(kind>.375)aperture=vec4(-.839,.851,.908,1.779);
		if(kind>.625)aperture=vec4(-1.022,1.068,.137,2.489);
		vec2 d=min(p-vec2(aperture.x,aperture.z),vec2(aperture.y,aperture.w)-p);
		float edge=min(d.x,d.y);
		float cover=smoothstep(-.018,.021,edge);
		float frame=1.-smoothstep(.039,.071,min(edge,abs(p.x)));
		vec3 glass=mix(vec3(.015,.016,.019),vec3(.133,.159,.178),smoothstep(.277,.84,seed))*(.641+dust.a*.43);
		vec3 rim=mix(vec3(.077,.059,.044),vec3(.271,.239,.181),seed);
		render=mix(render,mix(glass,rim,frame),cover);
	}
	float sky=smoothstep(7.5,23.,world_p.y);
	vec3 light=mix(vec3(.172,.171,.189),vec3(.338,.394,.477),sky);
	light+=max(.0,dot(normalize(n),sun_position))*sun_tint*mix(.092,.226,sky);
	ALBEDO=render*light;
}
