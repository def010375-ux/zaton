shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Salt, coal dust, pinholes and rust below the brim. Both streak directions
// stay on the launch when she rolls. Only the wet stripe follows the river.
uniform sampler2D streaks:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D scabs:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rust:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D stain:repeat_enable,filter_linear_mipmap;
uniform vec3 pigment:source_color;
uniform float span=2.3;
uniform float decay=.62;
uniform float metallic=.224;
uniform float rough=.444;
uniform float level=7.06;
uniform float bounce=.022;
uniform bool washboard=false;
varying vec3 local;
varying vec3 orientation;
varying vec2 ao;
varying float high;
void vertex(){
	local=VERTEX;
	orientation=NORMAL;
	ao=COLOR.rg;
	high=(MODEL_MATRIX*vec4(VERTEX,1.)).y-level;
}

void fragment(){
	vec3 weights=pow(abs(normalize(orientation)),vec3(3.128));
	weights/=max(dot(weights,vec3(1.)),.001);
	vec3 q=local/span;
	vec2 brush=vec2(.873*q.z-.627*q.x,-q.y+.084*q.z);
	if(washboard){
		float run=.817*abs(q.x)-.734*q.z;
		brush=vec2(run,-q.y+.056*run);
	}
	vec2 uv=brush*vec2(1.739,.19);
	vec4 gr=texture(fields,brush*.418);
	vec4 pores=texture(fields,brush*4.596);
	vec4 wet=texture(stain,brush*1.358);
	vec2 runoff=texture(fields,uv).ra;
	vec2 offset=vec2(.183*gr.g,.143*gr.a);
	vec3 coat=texture(streaks,vec2(q.z,-q.y)+offset).rgb*weights.x
		+texture(streaks,q.xz+offset).rgb*weights.y
		+texture(streaks,vec2(-q.x,-q.y)+offset).rgb*weights.z;
	vec3 breaks=texture(scabs,brush*1.673+vec2(.7,.221)+.132*runoff).rgb;
	vec3 pits=texture(rust,brush*3.23).rgb;
	float rusted=clamp(smoothstep(.193,.47,.51-coat.g)+.5*smoothstep(-.03,.168,breaks.r-breaks.g),.0,1.12);
	float edges=smoothstep(.54,.91,ao.x*.952+wet.r*.332+pores.a*.231);
	float drip=smoothstep(.58,.93,runoff.y+.192*wet.a+.225*wet.r);
	float bare=clamp(rusted*decay+edges*.697+drip*.178*decay+wet.r*decay*.297,.0,1.);
	float under=1.-smoothstep(.0,.482,high+.11*wet.b);
	float tide=1.-smoothstep(.01,.131,abs(high-.187+wet.r*.062));
	float film=clamp(.064+under*.827+drip*.24+runoff.x*.163+pores.g*.116,.0,1.);
	vec3 paint=pigment*(.5+.694*coat.g+.319*wet.b+.147*pores.a);
	paint*=1.-drip*vec3(.141,.227,.294);
	vec3 scale=pits*vec3(1.867,1.236,.811)*(.663+.959*wet.g);
	scale=mix(scale,vec3(.281,.253,.194),edges*gr.b);
	vec3 color=mix(paint,scale,bare);
	color*=1.-.269*under-.246*tide;
	float occlusion=clamp(.044+ao.g,.184,1.);
	float height=(.286*coat.g+.186*pores.r+.039*wet.g-.226*bare+edges*.316+.121*breaks.g)*.0046;
	vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
	vec3 u=cross(b,NORMAL),v=cross(NORMAL,a);
	float det=dot(a,u);
	vec3 grad=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(abs(det),1e-12);
	vec3 n=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.91));
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	NORMAL=n;
	ALBEDO=color*(.273+.757*occlusion);
	AO=occlusion;
	AO_LIGHT_AFFECT=.774;
	METALLIC=clamp(metallic+.31*edges-.107*bare,.0,.83);
	ROUGHNESS=clamp(rough+.196*bare+.176*(pores.a-.5)-.243*film-.116*edges,.133,.963);
	SPECULAR=.478;
	EMISSION=(vec3(.045,.044,.058)*rim*(.36+film)+color*bounce)*occlusion;
}
