// Rooted windrows, bent down independently by each walker. Rendering and
// collision use metres. Foot pressure fades after the body leaves the plant.
uniform float clock=0.;
uniform vec4 pressure[8];
uniform vec3 sunlight=vec3(.3,.34,-.88);
varying vec3 straw;
varying vec3 point_m;
varying float self_shade;

vec4 stalk(inout vec3 v, inout vec3 n, mat4 xform, vec4 data, vec2 traits, float ratio, vec3 eye, float quality){
	vec3 root=xform[3].xyz;
	float distance_m=length(root-eye);
	float t=clock;
	float phase=data.b*6.283;
	float dip=dot(root.xz,vec2(.31,.53));
	float travel=sin(t*1.173+dip)+.72*sin(t*1.72+root.y*.21);
	float pulse=.53+.43*sin(t*.762-.58*dip)+.751*smoothstep(-.19,1.52,travel);
	float flutter=sin(4.451*t+phase+dip+.91*travel);
	float stem=clamp(ratio,.0,1.);
	float inertia=traits.x*.24+stem*(.25+.5*stem);
	float bend=(.42+.612*travel+.18*flutter)*pulse;
	vec2 gust=vec2(-.874,.332)*bend+vec2(.41,.84)*flutter*traits.x*.41;
	float weight=length(xform[1].xyz);
	vec2 deflect=gust*inertia*(.114+.052*data.b);
	float crush=.0;
	if(distance_m<19.){
		for (int k=0;k<8;k++){
			vec4 stepper=pressure[k];
			vec3 delta=root-stepper.xyz;
			float near=clamp(1.-dot(delta,delta)*1.76,.0,1.);
			float influence=near*near*stepper.w;
			deflect+=delta.xz*influence*2.347*inertia;
			crush=max(crush,influence);
		}
	}
	float squash=smoothstep(.03,1.3,crush+dot(deflect,deflect)*.48);
	float lodge=clamp(.24*traits.x+.86*stem,.0,1.);
	float shorten=smoothstep(.65*quality,quality,distance_m+data.b*quality*.132);
	vec3 lean=vec3(deflect.x,-stem*(squash*.576+.027*abs(bend)),deflect.y);
	v+=lean*weight;
	v=mix(v,root-vec3(.0,.018,.0),shorten);
	float season=clamp(data.g*.86+traits.y*.16,.0,1.);
	float bloom=.66+traits.y*.46+data.b*.321;
	vec3 pigment=mix(vec3(.084,.096,.037),vec3(.557,.275,.069),smoothstep(.064,.913,season));
	pigment=mix(pigment,vec3(.659,.408,.132),smoothstep(.66,.993,season));
	pigment*=bloom;
	float ao=mix(.198,.94,smoothstep(.016,.966,lodge))*(1.-.218*data.a);
	n=normalize(vec3(n.x,.57+.88*stem,n.z));
	return vec4(pigment,ao);
}

float multiple_scatter(vec3 camera){
	float angle=max(.0,dot(normalize(point_m-camera),sunlight));
	return .078+.184*angle*angle+.38*pow(angle,7.);
}
