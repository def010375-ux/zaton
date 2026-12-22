shader_type spatial;
render_mode blend_mix,depth_draw_never,diffuse_burley,specular_schlick_ggx;

uniform sampler2D rain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fields : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scratches : filter_linear_mipmap_anisotropic,repeat_enable;

void fragment(){
	vec3 dew=texture(rain,UV*.317+vec2(.153,.464)).rgb;
	float distress=texture(scratches,UV*.361+vec2(.142,.37)).r;
	vec4 dust=texture(fields,UV*2.174);
	float radial=length(UV*2.-vec2(1.));
	float edge=smoothstep(.814,1.,radial);
	float h=(.00141*dew.r+.000052*(dust.b-distress))*length(MODEL_MATRIX[0].xyz);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 s=cross(dy,NORMAL),t=cross(NORMAL,dx);
	float det=dot(dx,s);
	vec3 grad=(s*dFdx(h)+t*dFdy(h))*sign(det)/max(1e-14,abs(det));
	vec3 n=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.391));
	float fresnel=pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
	float film=clamp(dew.g*.84+.496*dew.b,.0,1.);
	float wear=clamp(.19*distress+edge*.132*dust.r+.077*dust.g,.0,1.);
	NORMAL=n;
	ALBEDO=mix(vec3(.096,.143,.173),vec3(.216,.171,.082),edge);
	SPECULAR=.521;
	METALLIC=.37;
	// Integrate a broader reflection across steep ridges in the water film.
	float rough=clamp(.142+wear*.427-film*.079,.091,.337);
	float slope=dot(grad,grad);
	float bumps=slope/(1.+slope);
	float variance=clamp(.0471*bumps+.0062*film,.0,.028);
	float a=rough*rough;
	ROUGHNESS=sqrt(sqrt(a*a+variance));
	EMISSION=vec3(.169,.234,.286)*(.641*fresnel+.318*dew.r+distress*.431);
	ALPHA=clamp(.083+fresnel*.617+wear*.494+.357*film+edge*.071,.036,.671);
}
