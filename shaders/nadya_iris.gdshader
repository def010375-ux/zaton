shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec2 focus=vec2(.0,.0);
uniform float pupil=2.669;
uniform float vergence=.271;
uniform float cheek=.0;
uniform vec2 glance=vec2(0.);
uniform float blink=.0;
uniform vec2 sun=vec2(-1.611,-1.691);
uniform float lamp=1.316;
void fragment(){
	// UVs are millimetres on the curved sclera. Convergence of the two axes
	// is independent of head movement.
	float s=sign(COLOR.b-.5);
	vec2 mm=(UV-.5)*41.;
	vec2 direction=mm-focus+vec2(vergence*s,.319);
	float r=length(direction);
	float a=atan(direction.y,direction.x);
	float t=r/6.149;
	vec4 vein=texture(fields,UV*5.818);
	vec4 fiber=texture(fields,vec2(a*.523,t*.132));
	float k=sin(131.36*a+fiber.x*8.567+t*.789);
	float radial=.537+.169*k+.085*sin(77.39*a+fiber.a*5.7)+.77*(fiber.b-.5);
	float inner=1.-smoothstep(.336,.816,t+.064*k);
	vec3 ring=mix(vec3(.039,.062,.053),vec3(.122,.07,.031),inner);
	ring*=clamp(.192+1.33*radial,.19,1.6);
	ring*=1.-.743*smoothstep(.816,1.,t);
	ring=mix(vec3(.003,.002,.0017),ring,smoothstep(pupil-.093,pupil+.161,r));
	float edge=smoothstep(4.9,15.3,length(mm*vec2(.99,1.31)));
	vec3 white=mix(vec3(.259,.233,.208),vec3(.247,.121,.092),edge*edge);
	white*=.83+.238*vein.r;
	// Simulated contact shadow between the sclera and free edge of the lid.
	float petal=1.-clamp(pow(abs(mm.x)*.072,2.),.0,1.);
	float shade=mix(2.617,-3.734,petal)+1.326*cheek+blink*(5.842*petal);
	float shadow=mix(.137,1.,smoothstep(shade-.696,shade+3.711,mm.y-.181*vein.x));
	vec3 col=mix(ring,white,smoothstep(.973,1.067,t))*shadow;
	// The sky, the bracket of the pier lamp and a smaller reflection
	// travel across the cornea as the player comes closer.
	vec2 ray=mm-sun-.377*focus-glance;
	float spec=1.-smoothstep(.20,.846,length(ray));
	spec+=.61*(1.-smoothstep(.0,.457,length(ray-vec2(1.33,.058))));
	vec2 pane=(ray+vec2(.311,-.328))*vec2(.41,.861);
	float skylight=1.-smoothstep(.48,1.,length(pane));
	skylight*=smoothstep(.04,.211,abs(pane.x-.119));
	spec+=skylight*.275;
	vec3 lights=vec3(.919,.796,.643)*spec*lamp;
	lights+=vec3(.161,.191,.21)*smoothstep(.5,.91,vein.g)*(1.-smoothstep(-3.1,-1.1,mm.y))*(1.-edge)*.368;
	float film=smoothstep(.57,3.126,mm.y-shade);
	EMISSION=col*.076+lights*(1.-blink)*(.476+.524*film);
	ALBEDO=col;
	SPECULAR=.036;
	ROUGHNESS=.233;
	AO=.841;
}
