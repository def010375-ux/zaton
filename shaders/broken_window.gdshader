shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,specular_schlick_ggx;

uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 glass : source_color=vec3(.29,.449,.46);
uniform float damage=0.;
uniform float seed=.1;
uniform float dirtiness=.5;
uniform float frost=1.;
uniform vec2 strike=vec2(.5);
uniform bool impact=false;
uniform bool broken_geometry=false;
uniform vec2 hole_position=vec2(.5);
uniform float rupture=0.;

// A street-light survey is available for the cars and trolleybuses only.
uniform sampler2D skyline : source_color,filter_linear_mipmap,repeat_disable;
uniform vec3 vantage=vec3(0.);
uniform int vehicle=0;

vec2 octahedron(vec3 d){
	d/=max(dot(abs(d),vec3(1.)),.0001);
	vec2 p=d.xz;
	if(d.y<0.)p=(1.-abs(p.yx))*mix(vec2(-1.),vec2(1.),step(vec2(0.),p));
	return p*.5+.5;
}

// Blade paths in metres across the slanted windscreen. The short blade
// stopped midway through its travel. The displaced dust has washed down.
vec2 wipe(vec2 p,float turn,float dust){
	float r=length(p);
	float a=atan(p.y,p.x);
	float footprint=smoothstep(.047,.063,r)*(1.-smoothstep(.514,.544,r));
	float ring=footprint*smoothstep(-.046,.237,a)*(1.-smoothstep(1.711,1.836,a));
	float line=1.-smoothstep(.0012,.012,abs(r-.535));
	float halo=1.-smoothstep(.0,.026,abs(r*sqrt(max(.0,1.-cos(a-turn)*cos(a-turn)))));
	float brush=.884+.043*sin(431.*r)+.086*sin(147.*r+dust*2.);
	return vec2(brush*ring,max(line*smoothstep(.13,.21,a)*step(a,1.78),halo*footprint));
}

varying vec3 world_p;
varying float cut_edge;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	cut_edge=COLOR.r;
}
float hash11(float p){
	return fract(sin(p*73.626+seed*3.)*431.36);
}
void fragment(){
	vec2 sample_at=UV*.824+vec2(seed,.672*seed);
	vec4 g=texture(fields,sample_at);
	vec4 f=texture(fields,sample_at*4.716);
	vec2 edge=min(UV,vec2(1.)-UV);
	vec2 drip=texture(fields,sample_at*vec2(7.43,.321)+vec2(g.g*.248,0.)).ga;
	vec2 d=UV-(broken_geometry?hole_position:vec2(.34+.22*seed,.523+.119*seed));
	d.x*=1.24;
	float theta=atan(d.y,d.x);
	float r=length(d);
	float spoke=(theta+3.141593)*2.864789+g.r*.39;
	float k=hash11(floor(spoke));
	float hole_radius=damage*(.178+.425*k+.058*sin(6.*theta+seed*4.1)+fract(spoke)*.152+.059*g.b);
	if (!broken_geometry && r<hole_radius){discard;}
	float shards=step(.02,damage)*(1.-smoothstep(.0,.0045,r-hole_radius));
	float crack=step(.01,damage)*(1.-smoothstep(.002,.016,abs(fract(spoke)-.5)))*step(.614,k)*(1.-smoothstep(.01,.43,r-hole_radius));
	if(broken_geometry){
		shards=smoothstep(.979,.998,cut_edge)*step(.013,damage);
		crack=.776*step(.024,damage)*(1.-smoothstep(.0,.017,abs(fract(spoke)-.5)))*step(.547,k)*cut_edge;
	}
	if (impact){
		vec2 change=(UV-strike)*vec2(1.2,1.);
		float angle=atan(change.y,change.x);
		float piece=(angle+3.141593)*5.570423+f.b*.21;
		float limit=.114*hash11(floor(piece))+.041*g.g+.055*fract(piece);
		float remnant=min(edge.x,edge.y)-limit;
		float front=length(change)-rupture*1.637;
		if(front<.0&&remnant>.0){discard;}
		float trace=1.-smoothstep(.0,.033,abs(fract(piece)-.5));
		crack=max(crack,trace);
		shards=max(shards,1.-smoothstep(.0,.0046,abs(remnant)));
	}
	float border=1.-smoothstep(.017,.221+g.g*.052,min(edge.x,edge.y));
	float soil=clamp(smoothstep(.082,.89,.44*drip.r+.334*drip.g+.146*g.r+.18*f.b+border*.38),.0,1.);
	float stains=clamp((1.13*soil*soil+.53*border*(.55+f.a))*dirtiness,.0,.94);
	float highlight=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 grit=vec3(.21,.149,.081)*(.386+g.g*.72+.778*f.r);
	vec3 col=mix(glass,grit,stains);
	ALBEDO=mix(col,vec3(.687,.842,.953),max(shards,crack*.831));
	METALLIC=.21;
	SPECULAR=.86;
	ROUGHNESS=.097+stains*.391;
	EMISSION=vec3(.182,.36,.451)*(.145+highlight*.26+shards*1.12+crack*.73+f.g*.039)*frost;
	ALBEDO*=.33+frost*.67;
	SPECULAR*=.431+frost*.569;
	METALLIC*=frost;
	ALPHA=clamp(.092+stains*.79+crack+shards+highlight*.33,.04,1.);
	if(vehicle!=0){
		bool coach=vehicle>=4;
		float front=FRONT_FACING?1.:.0;
		float toward=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
		float facing=pow(1.-toward,3.);
		float grit_mask=clamp(stains*.717+.71*soil-.174,.0,1.);
		float dustline=.0;
		float polished=.0;
		if(vehicle==2){
			float h=1.-UV.y;
			vec2 local=vec2((.5-UV.x)*mix(1.482,1.296,h),h*.619);
			vec2 a=wipe(local-vec2(-.558,-.011),.777,g.r);
			vec2 b=wipe(local-vec2(.043,-.011),.214,g.r);
			polished=max(a.r,b.r);
			dustline=max(a.g,b.g);
			grit_mask=clamp(grit_mask*(1.-polished*.84)+dustline*.351,.0,1.);
		}
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 warp=ray+(world_p-vantage)*(coach?.036:.093);
		float waves=.009*grit_mask+.0027;
		warp.xz+=waves*(g.ra+f.gb-vec2(1.));
		vec2 chart=octahedron(warp);
		float footprint=max(length(dFdx(chart)),length(dFdy(chart)))*640.;
		float mip=clamp(log2(max(footprint,1.)),.41,4.3);
		mip=max(mip,.474+grit_mask*1.179+f.a*.241-.381*polished);
		vec3 reflection=textureLod(skyline,chart,mip).rgb;
		reflection*=vec3(.817,.988,1.059);
		float rain=clamp(.441*drip.r+.427*drip.y+g.a*.341,.0,1.);
		float coat=(.651+.69*facing)*(.641+.329*rain)*(1.-.394*grit_mask)*front;
		if(broken_geometry && damage>.01 && !impact){
			float rim=max(.00167,min(.031,fwidth(cut_edge)*.747));
			shards=smoothstep(1.-rim*1.35,1.-rim*.174,cut_edge)*(.517+.47*g.g);
			float trace=(theta+3.141593)*3.81972+.174*g.r+.139*f.g;
			float arm=max(.001,.81*fwidth(trace));
			float line=1.-smoothstep(.0,clamp(arm,.017,.127),abs(fract(trace)-.5));
			float path=length(d*vec2(.967,1.143))*16.18+floor(trace)*.375+.141*g.b+.058*f.g;
			float web=1.-smoothstep(.0,clamp(fwidth(path)*.714,.015,.083),abs(fract(path)-.5));
			float mote=smoothstep(.367,.772,f.g+.134*g.g);
			float stem=line*(.239+.63*step(.357,hash11(floor(trace))))*smoothstep(.119,.832,cut_edge);
			float dust=web*mote*smoothstep(.554,.971,cut_edge)*.618;
			crack=clamp(stem+dust+.24*crack,.0,.93);
		}
		float silver=max(shards,crack*.611);
		ALBEDO=mix(glass*.472,grit*vec3(.439,.547,.624),grit_mask);
		ALBEDO=mix(ALBEDO,vec3(.342,.447,.511),silver);
		ROUGHNESS=.351+grit_mask*.417;
		SPECULAR=.071;
		METALLIC=.021;
		vec3 seam=vec3(.244,.364,.471)*(shards*.494+crack*.365);
		EMISSION=reflection*coat*(vehicle==5?1.314:(coach?2.16:1.817))+seam+vec3(.017,.019,.021)*grit_mask;
		float cover=.178-.063*polished+.254*grit_mask+.419*facing*front;
		if(coach)cover*=vehicle==5?.461:.831;
		ALPHA=clamp(cover+silver*.812+crack*.147,.062,.987);
	}
}
