shader_type spatial;
render_mode cull_disabled, diffuse_burley,specular_schlick_ggx;

uniform sampler2D twill:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 path[25];
uniform vec3 ribs[25];
uniform float age=.0;
uniform float fray=.0;
varying float ridge;

vec3 hem(int j,float v){
	float u=float(j)/24.;
	float fold=sin(u*18.41+fray*2.17-age*9.728+v*5.31);
	vec3 course=path[min(24,j+1)]-path[max(0,j-1)];
	vec3 billow=normalize(cross(course,ribs[j])+vec3(.0000001));
	vec3 p=path[j]+ribs[j]*v;
	float strip=cos(v*10.08+sin(u*7.031-age*4.63));
	p+=billow*length(ribs[j])*(.149*strip+.331*fold+.193*v*v);
	return p;
}
void vertex(){
	int j=clamp(int(round(UV.x*24.)),0,24);
	float v=UV.y*2.-1.;
	VERTEX=hem(j,v);
	vec3 along=hem(min(24,j+1),v)-hem(max(0,j-1),v);
	vec3 across=hem(j,v+.064)-hem(j,v-.064);
	NORMAL=normalize(cross(across,along)+vec3(.0000001));
	ridge=.767+.153*cos(v*9.633+UV.x*2.+fray)+.08*sin(UV.x*17.61+v*4.63-age*6.28);
}

void fragment(){
	vec2 p=UV*vec2(2.74,.374)+vec2(.13,.75*fray);
	vec3 grain=texture(twill,p).rgb;
	vec4 gr=texture(fields,p*vec2(1.47,2.097)).rgba;
	vec4 fibers=texture(fields,p*vec2(2.31,13.871)+vec2(.0,.53)).rgba;
	float edge=min(UV.y,1.-UV.y);
	float line=UV.y+.034*sin(19.*UV.x+fray)-UV.x*.028;
	float tip=fract(sin(floor(line*43.)*219.641+91.713*fray)*321.413);
	float tear=.924+.044*sin(line*29.)+.027*sin(line*87.)+.089*(tip-.5)+.063*(fibers.r-.5);
	float loose=smoothstep(.733,.986,UV.x);
	float hemline=.018+.023*gr.b+.041*fibers.r+.215*loose*gr.b;
	if(UV.x>tear || edge<hemline || (loose>.531 && fibers.g<.278)){discard;}
	float age_mask=clamp(.243+.437*gr.r+.527*grain.g+.284*fibers.a,.193,1.);
	float wear=smoothstep(.581,.991,UV.x)*.31+.418*(1.-smoothstep(.028,.114,edge));
	vec3 col=mix(vec3(.33,.011,.0048),vec3(.638,.093,.019),wear);
	float seam=1.-smoothstep(.005,.02,abs(edge-.097));
	col*=age_mask*(.67+grain*.631+fibers.a*.317)*ridge;
	col+=vec3(.047,.031,.017)*seam*gr.r;
	ALBEDO=col;
	ROUGHNESS=.742;
	SPECULAR=.172;
	float scatter=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	EMISSION=col*(.348+.323*ridge+.417*scatter);
}
