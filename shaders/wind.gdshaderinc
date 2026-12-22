uniform float clock=0.;
uniform float wind_force=1.;
uniform vec2 bearing=vec2(-.874,.332);
uniform float sway_distance=.263;

// Coherent motion of the whole leader, the individual branchlet and its tip.
// Two adjacent vertices on different surfaces see the same broad gust.
vec3 flexion(vec3 world_pos,vec3 traits,float flutter){
	float t=clock;
	float stem=traits.r;
	float phase=traits.b*6.283;
	float dip=dot(world_pos.xz,vec2(.31,.53));
	float travel=sin(t*1.173+dip)+.72*sin(t*1.72+world_pos.y*.21);
	float pulse=.53+.43*sin(t*.762-.58*dip)+.751*smoothstep(-.19,1.52,travel);
	float blade=sin(4.451*t+phase+dip+.91*travel);
	float flurry=cos(7.857*t+phase+world_pos.y+blade*.49);
	float coherence=.46*travel+.287*sin(t*2.351+phase+.91*travel)+.12*blade;
	vec2 sweep=(bearing*(.47+coherence)*pulse+.229*vec2(bearing.y,-bearing.x)*blade)*sway_distance*stem;
	sweep+=flutter*(.009*blade*vec2(1.,-.51)+.0065*flurry*vec2(1.,.84));
	return wind_force*vec3(sweep.x,.052*stem*coherence+flutter*.017*flurry,sweep.y);
}
