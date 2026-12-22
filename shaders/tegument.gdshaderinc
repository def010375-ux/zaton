// Bind-space impressions remain on the same material as the limb flexes.
// A negative radius records a fracture in a plate. Positive radii wash
// across the flexible tissue and leave a short irregular stain below it.
uniform vec4 injuries[10];
uniform int injury_count=0;

vec4 surface_damage(vec3 p,vec4 grain,vec4 rough_noise,bool plate){
	float body=0.;
	float core=0.;
	float lip=0.;
	float scratch=0.;
	for(int i=0;i<injury_count;i++){
		vec4 hit=injuries[i];
		if(plate!=(hit.w<.0))continue;
		float r=max(abs(hit.w),1e-5);
		vec3 d=(p-hit.xyz)/r;
		if(dot(d,d)>5.9)continue;
		vec3 distortion=(grain.xyz-vec3(.5))*.23+(rough_noise.zwy-vec3(.5))*.47;
		vec3 q=d+distortion*.623;
		float gap=length(q);
		float grainy=rough_noise.y*.842+grain.g*.596-.654;
		float trail=0.;
		if(plate){
			float a=abs(atan(q.y+.00001,q.x+q.z*.38+.00001));
			float arc=abs(sin(a*6.1+.184*sin(8.7*a)+1.15*(rough_noise.w-.44)));
			float split=(1.-smoothstep(.021,.284,arc))*(1.-smoothstep(.328,1.687,gap));
			scratch=max(scratch,split);
		}else{
			vec2 local=q.xz+vec2(.122*q.y-.146*grainy,.113*sin(q.y*8.+hit.x));
			float height=smoothstep(-1.92,-.592,q.y)*(1.-smoothstep(-.304,.136,q.y));
			trail=height*(1.-smoothstep(.028,.361,length(local)));
			float freckle=smoothstep(.351,.509,grainy)*(1.-smoothstep(.663,1.773,gap));
			trail=max(trail,freckle);
		}
		float ring=gap+.193*grainy;
		body=max(body,max(trail,1.-smoothstep(.221,.991,ring)));
		core=max(core,1.-smoothstep(.119,.329,ring));
		lip=max(lip,1.-smoothstep(.013,.149,abs(.351-ring)));
	}
	return vec4(body,core,lip,scratch);
}
