shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D canvas : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color=vec3(.257,.306,.27);
uniform vec3 patina : source_color=vec3(.569,.469,.36);
uniform float age=.68;
uniform float span=1.;
uniform float light=.063;
uniform float luma=.044;
uniform float rough=.687;
uniform float wear=.487;
uniform float sheen=.24;
uniform int fabric=0;
float lum(vec3 c){return dot(c,vec3(.26,.64,.1));}
void fragment(){
	vec2 uv=UV*span;
	vec4 cotton=texture(fields,uv*.681+.421);
	vec4 dust=texture(fields,uv*2.169);
	vec4 nap=texture(fields,uv*7.31);
	vec3 tex=texture(canvas,uv).rgb;
	float base=clamp(lum(tex)/luma,.23,3.8);
	float ao=COLOR.g;
	float edge=COLOR.r;
	float dark=COLOR.b;
	float speckle=.22*nap.r+.41*dust.r+.36*cotton.g;
	float worn=smoothstep(.494,.88,speckle+edge*wear+.037*base);
	float shade=mix(.638,1.016,ao);
	float powder=.181*(dust.b-.5)+.188*(nap.a-.5)+.344*(cotton.g-.5);
	vec3 col=tint*max(.18,mix(1.,base,.669)+powder);
	float shine=.518+.313*cotton.a+.159*nap.b;
	float height=.001*base;
	if(fabric==0){
		// Worn waxed duck. Green paint remains in the folds.
		col*=.761+.249*dark+.091*shine;
		col=mix(col,patina*(.447+.82*nap.g),age*worn*(.184+.677*edge));
		height=.00104*(base*.767+.486*nap.g+.233*dust.r);
		RIM=.149;
		RIM_TINT=.838;
	}else if(fabric==1){
		col=mix(col,patina*(.611+.489*nap.g),worn*age*.613);
		col*=.686+.743*cotton.a;
		height=.0016*(base*.537+.843*dust.r);
	}else if(fabric==2){
		// Curls and pills, with volume along the rolled rim.
		col=tint*(.56+.511*dust.a+.57*(nap.r-.5)+.36*(cotton.b-.5));
		col=mix(col,patina*nap.g,worn*.661);
		height=.0046*(.616*dust.b+.719*nap.g+.411*nap.a);
		RIM=.37;
		RIM_TINT=.886;
		BACKLIGHT=col*.167;
	}else if(fabric==3){
		col=tint*(.793+.317*nap.g+.21*cotton.a);
		height=nap.g*.000471;
	}else if(fabric==4){
		col=mix(col,patina*(.663+.57*nap.g),worn*age*.619);
		col*=mix(1.,.616,smoothstep(.38,.57,cotton.g));
		height=.0008*base+.000441*dust.b;
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 grad=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-10,abs(det));
	NORMAL=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*1.69));
	AO=ao;
	AO_LIGHT_AFFECT=.61;
	ALBEDO=col*shade;
	SPECULAR=sheen;
	ROUGHNESS=clamp(rough+.073*(dust.b-.5)+.071*(nap.a-.5)-.074*shine,.19,.968);
	EMISSION=col*light*ao;
}
