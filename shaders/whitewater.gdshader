shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
varying vec4 key;
varying vec2 tile;
varying vec3 optical;
varying float bead;
varying float wet;
varying float jet;

float random1(float x){
	float p=fract(x*.1031);
	p*=p+33.33;
	p*=p+p;
	return fract(p);
}
void vertex(){
	// Each parcel is launched at the contact line. The sheet decelerates
	// radially, then tears. Beads leave with a higher vertical velocity.
	float t=INSTANCE_CUSTOM.x;
	float force=INSTANCE_CUSTOM.y;
	float pad=INSTANCE_CUSTOM.z;
	float phase=INSTANCE_CUSTOM.w;
	float theta=UV.x*6.28318530718;
	float h=clamp(UV.y,0.,1.);
	float size=clamp((pad-.08)*6.,.12,1.);
	float narrow=1.-step(.072,pad);
	jet=narrow;
	float high=sin(theta*9.+phase)+.634*cos(theta*16.-phase*4.);
	float low=sin(theta*4.-phase)+.571*cos(theta*7.+phase*2.);
	float pinch=sin(theta*32.+phase*6.)*.53+sin(theta*41.+phase)*.31;
	float flight=(2.521+.272*low+.338*high+.282*pinch);
	float skew=cos(theta*3.+phase)*.045+sin(theta*12.-phase)*.039;
	vec2 dir=vec2(cos(theta+skew*h),sin(theta+skew*h));
	float lee=.746-.292*sin(theta);
	float vz=force*flight*lee;
	float speed=(1.124+.342*low+.16*pinch)*force*lee;
	float radial=(1.-exp(-3.76*t))*.266;
	float curve=.891-.287*sin(h*3.14159)+.361*h*h;
	vec2 flow=dir*(pad+speed*radial*curve)+vec2(.0,-.655*radial*force*h);
	vz*=1.+.454*narrow;
	if(narrow>.5){
		float tear=sin(theta*8.+phase*.8+3.1*h);
		flow*=.438+.097*h+.111*tear+.167*low*h;
		flow+=dir*.021*h*sin(theta*17.-h*4.+phase);
		flow.y-=.036*h*force;
	}
	float crest=t*(vz-4.905*t);
	float height=max(.0,crest)*h;
	vec3 pos=vec3(flow.x,height-.002,flow.y);
	bead=step(1.5,UV.y);
	wet=smoothstep(.0,.018,crest)*(1.-smoothstep(.691,.895,t));
	key=vec4(t,force,phase,h);
	tile=vec2(UV.x*2.7+phase,h*.224+phase*.433);
	optical=vec3(.0);
	if(bead>.5){
		float j=UV.y+UV.x*79.17+phase;
		float y=random1(j*117.431);
		float x=random1(j*72.931);
		float z=random1(j*121.91);
		float r=mix(.00097,.0081,x*x*x)*(.283+.717*size);
		r*=1.+.502*jet;
		float p=vz*(.767+.417*y)+.917*z*force;
		vec2 launch=dir*(speed*(.943+z*.947)+.346*y)+vec2(.0,-force*(.212+z*.693));
		float distance_t=t/(1.+.817*t);
		launch*=1.-.429*narrow;
		flow=dir*(pad*(.741+.379*x))+launch*distance_t;
		height=t*(p-4.905*t);
		wet=smoothstep(.0,.023,height)*(1.-smoothstep(.488,.89,t));
		pos=vec3(flow.x,height,flow.y);
		vec3 viewdir=mat3(MODELVIEW_MATRIX)*vec3(launch.x,p-9.81*t,launch.y);
		vec2 heading=normalize(viewdir.xy+vec2(.0001));
		float trail=r+min(.027,length(viewdir.xy)*(.0023+.0045*y));
		vec2 delta=heading*VERTEX.y*trail+vec2(heading.y,-heading.x)*VERTEX.x*r;
		optical=vec3(VERTEX.xy,x);
		VERTEX=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz+vec3(delta,.0);
	}else{
		VERTEX=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
	}
}
void fragment(){
	vec3 sun=vec3(.481,.798,.898);
	float t=key.x;
	float strength=key.y;
	float clock=t/max(.096,.497*strength);
	float h=key.w;
	vec3 hue=vec3(.0);
	float a=.0;
	if(bead>.5){
		vec2 p=optical.xy;
		float radial=dot(p,p);
		float spec=1.-smoothstep(.0,.73,length(p+vec2(.31,-.34)));
		float edge=smoothstep(.376,.86,radial);
		a=(1.-smoothstep(.437,1.,radial))*(.439+.456*optical.z);
		hue=vec3(.181,.397,.418)*(.417+.616*optical.z)+sun*(.433*edge+1.132*spec);
	}else{
		vec4 grain=texture(fields,tile*vec2(.923,.418)+vec2(.0,.018*t));
		vec4 thread=texture(fields,tile*vec2(.491,.126));
		float dye=grain.b*.411+grain.a*.437+thread.r*.818+thread.b*.457;
		float body=1.-smoothstep(.182,.587,h);
		float roll=smoothstep(.874,.999,h);
		float torn=dye+body*.287+.12*roll-(1.038+.442*clock);
		torn+=jet*(.172-.266*h*h-.11*clock);
		float thickness=smoothstep(-.052,.171,torn);
		float gloss=1.-smoothstep(.0,.061,abs(torn));
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		vec3 view=normalize(-VERTEX);
		float f=1.-abs(dot(n,view));
		float gleam=clamp((f*f+.141)*(.401+grain.r),.0,1.)+roll*.243+gloss*.319;
		float base=1.-smoothstep(.11,.291,h);
		hue=mix(vec3(.018,.056,.064),sun,gleam*.792);
		hue+=vec3(.089,.146,.169)*(grain.a*base+.813*roll);
		a=(thickness*.332+gloss*.437+roll*.253+base*.168)*(.46+.641*grain.g);
		a*=smoothstep(.0,.078,h);
		a*=1.-smoothstep(.269,.859,clock);
		float column=sin(tile.x*56.+5.137*grain.r-2.46*clock);
		float lines=sin(tile.x*109.+3.218*thread.a);
		a*=.487+.514*smoothstep(-.17,.73,column+.671*lines+.313*roll);
		a+=.117*gloss*roll;
		a*=1.+jet*.62;
		hue+=vec3(.293,.468,.501)*jet*(.871*roll+.731*base+.173*thickness);
		hue+=vec3(.293,.561,.612)*gloss*pow(max(.0,column),3.);
	}
	ALBEDO=hue*(1.+jet*.823);
	ALPHA=clamp(a*wet,.0,.942);
}
