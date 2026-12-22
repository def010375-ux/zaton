shader_type spatial;
render_mode unshaded,cull_front,fog_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
varying vec3 ray;
void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 d=normalize(ray);
	vec2 uv=d.xz/max(.176,d.y)*.119;
	vec4 gr=texture(fields,uv+vec2(TIME*.00131,.18));
	vec4 g=texture(fields,uv*1.89+vec2(TIME*.00148,.182));
	vec4 f=texture(fields,uv*6.842);
	float cloud=smoothstep(.384,.863,gr.g*.47+gr.r*.38+.197*g.b+.152*f.g);
	float glare=pow(max(.0,dot(d,normalize(vec3(.318,.78,-.644)))),8.);
	vec3 horizon=vec3(.749,.956,1.193);
	vec3 sky=mix(horizon,vec3(.24,.681,1.14),smoothstep(.0,.68,d.y));
	sky=mix(sky,vec3(1.411,1.472,1.533),cloud);
	ALBEDO=sky*(.725+glare*.576)+vec3(1.,.945,.84)*glare*1.41;
}
