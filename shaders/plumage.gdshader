shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform float young=.0;
uniform float tint=1.;
uniform float light=.063;
uniform float tucked=.0;

void vertex(){
	// Press the secondaries and coverts close to the ribs in repose.
	// Fan primaries and arm stiffness are driven by their own joints.
	if(UV2.x>.116 && UV2.x<.34 && tucked>.0){
		float a=abs(VERTEX.x);
		float back=smoothstep(-.21,.43,VERTEX.z);
		float y=VERTEX.y-.016;
		float below=max(.0,-y);
		vec3 nest=vec3(sign(VERTEX.x)*(.071+.312*min(.189,a)-.023*back),
			.02+.419*y-.031*back, VERTEX.z+.627*below);
		VERTEX=mix(VERTEX,nest,tucked);
	}
}

void fragment(){
	vec3 col=COLOR.rgb*tint;
	float feature=UV2.x;
	float glossy=smoothstep(.845,.884,feature);
	float youth=young*smoothstep(.191,.442,feature)*(1.-smoothstep(.612,.653,feature));
	vec4 mottling=texture(fields,UV*vec2(.41,.938));
	float ash=dot(col,vec3(.269,.607,.124));
	vec3 chick=vec3(.123,.067,.039)+vec3(.511,.343,.193)*sqrt(ash);
	col=mix(col,chick,youth*.93);
	float fibre=.0;
	float gloss=.794;
	if(UV2.y>.5){
		vec2 web=vec2(2.*UV.x-1.,UV.y);
		float w=abs(web.x);
		float rachis=1.-smoothstep(.009,.051+.033*(1.-web.y),w);
		float stroke=web.y-.169*w+.024*smoothstep(.0,.37,w)+.046*mottling.b;
		float detail=1.-smoothstep(.003,.051,fwidth(stroke));
		float groove=.69*sin(stroke*312.731)+.41*sin(stroke*543.1-.27*w+.91*mottling.r);
		float barbs=1.+.105*groove*detail+.13*(mottling.a-.51);
		col*=barbs*(.818+.161*web.y+.193*w);
		col=mix(col,col*1.336+vec3(.014,.011,.008),rachis*detail);
		fibre=.247+.764*w*w;
		gloss-=.096*rachis;
		ANISOTROPY=.187;
	}
	ALBEDO=col;
	SPECULAR=.293+.243*glossy;
	ROUGHNESS=mix(gloss,.231,glossy);
	EMISSION=col*light+vec3(.63,.48,.28)*smoothstep(.903,.914,feature);
	BACKLIGHT=col*vec3(1.,.76,.582)*fibre*.712;
	RIM=.047+fibre*.196;
	RIM_TINT=.638;
}