shader_type canvas_item;
render_mode unshaded,blend_add;

uniform float age=.0;
varying vec3 tint;
varying float strength;
varying vec2 field;
varying float wake_angle;

// Five families of sources, with independent dispersion. The central jet
// arrests the stern on reverse. White water travels with the surface drift.
void vertex(){
	vec4 emit=INSTANCE_CUSTOM;
	float t=max(.0,age-emit.x);
	float propulsion=emit.z;
	float bank=emit.w;
	float wing=sign(bank);
	float speed=clamp(emit.y*.17,.0,1.04);
	vec2 current=vec2(-.105,.223)*t;
	vec2 q=vec2(.0);
	vec2 span=vec2(1.);
	field=UV*2.-1.;
	float fade=1.-smoothstep(8.7,14.4,t);
	tint=vec3(.0);
	strength=.0;
	wake_angle=.0;
	if(abs(bank)>1.5){
		// Diverging bow crests, followed by two successively weaker wakes.
		float front=2.063+t*(.713+1.174*speed);
		float drift=clamp(.27*t,.0,.684);
		q=vec2(wing*front,6.314+drift);
		span=vec2(1.636+.061*t,1.097+.087*t);
		float contact=.309+.691*smoothstep(.71,2.1,front);
		strength=pow(speed,1.607)*contact*fade/(1.13+.243*t);
		tint=vec3(.261,.476*exp(-.39*t),.102);
		wake_angle=wing*.277;
	}else if(abs(bank)>.5){
		// The aft corners shed two sheets of fine foam.
		q=vec2(wing*(2.58+.384*t+.237*speed*t),-5.839-.13*t);
		span=vec2(1.612+.417*t,1.548+.143*t);
		strength=pow(speed,1.712)*fade/(1.37+.336*t);
		tint=vec3(.086,.346*exp(-.27*t),.159);
		wake_angle=wing*.135;
	}else{
		// Rotation of the screw is decoupled from the ship's ground speed.
		float thrust=abs(propulsion);
		float screw=sin(emit.x*3.94+1.24);
		float drag=1.-exp(-t*.638);
		q=vec2(.134*screw-.287*drag,-7.428-propulsion*4.477*drag);
		span=vec2(1.306+.471*t+.821*thrust,1.738+.197*t);
		strength=(.021+.671*thrust+.147*speed)*fade/(1.42+.311*t);
		tint=vec3(.084,.414*exp(-.207*t),.409);
	}
	q+=current*.63;
	q.x+=(.073+.182*sqrt(t))*sin(emit.x*3.719+bank*5.119+.449*t);
	q.x+=.049*t*cos(emit.x*1.711-1.812*bank-.167*t);
	strength*=.887+.113*sin(emit.x*7.61+bank*1.825);
	vec2 pos=field*span;
	pos.x-=pos.y*wake_angle;
	VERTEX=q+pos;
	if(fade<.0001||strength<.001)VERTEX=vec2(.0);
}

void fragment(){
	vec2 d=field;
	float along=exp(-3.13*d.y*d.y)*(1.-smoothstep(.72,1.,abs(d.y)));
	float steep=exp(-8.1*d.x*d.x);
	float toe=exp(-4.1*d.x*d.x);
	float rise=steep*(.64+.36*cos(d.x*14.));
	float edge=1.-smoothstep(.68,1.,abs(d.x));
	vec3 section=vec3(rise,toe,mix(steep,toe,.64));
	COLOR=vec4(tint*section*(strength*along*edge),1.);
}
