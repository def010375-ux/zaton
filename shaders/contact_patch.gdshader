shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;

uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec2 size_m=vec2(2.84,5.78);
uniform vec2 underbody=vec2(.79,1.928);
uniform vec2 axles=vec2(-1.398,1.19);
uniform float track=.716;
uniform float foot=.181;
uniform float depth=.736;
uniform float spilled=.768;
uniform float fade=.523;
varying vec3 wp;

void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}

void fragment(){
	vec2 coord=(UV-.5)*size_m;
	vec2 delta=abs(coord)-underbody;
	float d=min(max(delta.x,delta.y),.0)+length(max(delta,vec2(.0)));
	float wheel=length(vec2((abs(coord.x)-track)*1.6,min(abs(coord.y-axles.x),abs(coord.y-axles.y))));
	float ao=1.-smoothstep(-.337,fade,d);
	float patch=1.-smoothstep(foot*.36,foot*1.98,wheel);
	vec4 scuff=texture(fields,wp.xz*.691);
	vec4 worn=texture(fields,wp.xz*1.389);
	float muck=smoothstep(.284,.81,.416*scuff.r+.271*worn.g+.167*scuff.g+.328*ao);
	float liquid=spilled*muck*(1.-smoothstep(.0,fade*1.097,d));
	float shadow=max(ao*.814,patch);
	ALBEDO=mix(vec3(.006,.007,.008),vec3(.021,.013,.007),liquid*(1.-ao));
	ALPHA=clamp(shadow*depth+liquid*.288,.0,.921);
}
