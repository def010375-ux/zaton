shader_type canvas_item;
render_mode unshaded, blend_mix;

// Liquid stays fixed to the eye after landing. The shorter hot line is a
// bearing in the ground plane, so it follows the source during a turn.
uniform sampler2D splash : repeat_disable, filter_linear_mipmap;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform vec2 print_side = vec2(0.,-1.);
uniform vec2 compass = vec2(0.,-1.);
uniform vec4 event = vec4(0.0); // seconds, weighted damage, flip, tooth
uniform vec2 spin = vec2(0.0);
uniform float pulse = 0.0;

float square_radius(vec2 p) {
	vec2 x = p*p;
	x *= x;
	return sqrt(sqrt(sqrt(dot(x,x))));
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float t = event.x;
	float weight = event.y;
	float bit = event.w;
	vec2 aspect = vec2(1.7777778,1.);
	float edge = square_radius(p);
	vec2 d = p / max(.002,length(p));
	float arrival = dot(d,compass);
	float hit = dot(d,print_side);
	float jolt = exp(-t*9.91);
	float body = (1.-smoothstep(.042,.624,t));
	float cold = (1.-smoothstep(.212,1.083,t));
	// Three scales: pressure in the periphery, a narrow changing bearing,
	// then a small number of individual drops, released more slowly.
	vec3 tex = texture(mist,p*vec2(.701,.404)+spin).rgb;
	vec3 bitumen = texture(mist,p*vec2(2.37,1.28)-spin).rgb;
	float rough = dot(tex-.5,vec3(.049,.096,.033))+dot(bitumen-.5,vec3(.023,.037,.018));
	float radius = clamp(mix(edge,length(p)*.967,.377)+rough*.884,0.,1.2);
	float stain = smoothstep(.439,1.253,radius);
	float swell = smoothstep(.059,.982,hit);
	float haze = stain*(.239+.81*swell)*(.327*jolt+.409*body+.038*cold);
	float blackout = smoothstep(.731,1.32,radius)*(.114*body+.11*cold)*(.639+.544*swell);
	float target = smoothstep(.925,.999,arrival);
	float baseline = .789+.036*(1.-body)-jolt*.047+(1.-arrival)*1.41;
	float ds = abs(edge-baseline-rough*.178);
	float bow = target*(1.-smoothstep(.001,.065,ds));
	float core = target*(1.-smoothstep(.001,.016,ds));
	float reveal = (1.-smoothstep(.276,.716,t));
	float signal = reveal*(.427*bow+.569*core);
	float bloom = target*reveal*smoothstep(.57,1.07,radius);
	// A contact mark is tangent to the normal at the instant of impact.
	// Use wall-clock-independent seconds for the short throw and drainage.
	vec2 anchor = print_side / max(abs(print_side.x),abs(print_side.y));
	vec2 inward = -normalize(print_side*print_side*print_side);
	vec2 across = vec2(-inward.y,inward.x);
	vec2 motion = (p-anchor)*aspect;
	float along = dot(motion,across)*event.z;
	float flow = dot(motion,inward);
	float wet = smoothstep(.0,.109,t);
	float drain = (t*t*.067+t*.018);
	float fall = drain*(1.+rough*2.821);
	float x = along + dot(across,vec2(.0,-fall))*event.z;
	float y = flow + dot(inward,vec2(.0,-fall));
	vec2 landing = vec2(.5+(.419+spin.x*.047)*x-spin.y*.064+.086*(1.-wet),(.008+y)/(mix(.741,.652,bit)*(.652+.348*wet)));
	float field = (1.-smoothstep(.932,.985,landing.y)) * smoothstep(-.061,.012,landing.y);
	landing.y = (clamp(landing.y,.008,.991)+bit)*.5;
	vec3 pattern = texture(splash,landing).rgb;
	float spray = field*smoothstep(.0,.673,hit)*cold;
	float fleck = smoothstep(.033,.582,pattern.r)*spray;
	float skin = pattern.b*spray;
	float glint = min(.573,pattern.g*spray*.834);
	float flare = smoothstep(.367,.917,radius)*(.033+.097*body)*(swell+.088);
	float obscured = clamp(blackout+haze+flare*cold+.591*skin,.0,.646);
	float thickness = (obscured+(1.-obscured)*(.776*fleck+.361*glint))*weight;
	float arc = clamp(signal*weight,.0,.91);
	thickness += (1.-thickness)*arc;
	vec3 ash = mix(vec3(.107,.025,.023),vec3(.482,.049,.023),clamp(jolt*.58+body*.343+.137*swell,0.,1.));
	vec3 hue = mix(ash,vec3(.604,.084,.026),.683*bloom);
	hue = mix(hue,vec3(.279,.014,.006)+vec3(.142,.016,.029)*(1.-pattern.r),fleck);
	hue += vec3(.87,.421,.273)*glint;
	hue = mix(hue,vec3(.893,.131,.044)+vec3(.117,.158,.057)*core,arc);
	float heartbeat = pulse * smoothstep(.53,1.144,radius) * .151;
	hue = mix(hue,vec3(.206,.022,.021),heartbeat/(heartbeat+.004+thickness));
	float alpha = clamp(thickness+heartbeat*(1.-thickness),0.,.869);
	COLOR=vec4(hue,alpha*smoothstep(.271,.612,edge));
}
