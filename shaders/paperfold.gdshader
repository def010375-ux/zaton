shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D ink:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform bool stub=false;
varying vec3 letter;
varying vec3 q;
void vertex(){
	letter=COLOR.rgb;
	q=VERTEX;
}
void fragment(){
	vec2 page=stub?UV2:UV;
	vec3 printed=texture(ink,page).rgb;
	vec2 p=vec2(q.x+.817*q.z,q.y-.434*q.z)*18.74;
	vec4 gr=texture(fields,p*vec2(.947,1.81));
	vec4 pore=texture(fields,p*vec2(4.991,8.243));
	vec3 base=stub?vec3(.817,.637,.367):vec3(.932,.817,.611);
	float hem=smoothstep(.571,.947,letter.x);
	float blend=clamp(letter.b-hem*.916,.0,1.);
	float fog=clamp(.243*gr.a+.441*pore.g+.261*gr.r,.06,.94);
	float spot=smoothstep(.78,.97,fog+.189*gr.b);
	float thread=.881+.141*(pore.r-.49)+.317*(gr.g-.34);
	vec3 pulp=mix(base,printed,blend);
	pulp=mix(pulp,vec3(.281,.134,.066),spot*.421);
	float ao=clamp(letter.y*.917+.09,.21,1.);
	vec3 col=mix(pulp,vec3(.99,.88,.754),hem*.676)*thread;
	float spread=max(.0004,fwidth(q.x)+fwidth(q.y));
	float eye=1.-smoothstep(.0022,.0027+spread*.41,length(q.xy-vec2(.05981,.0519)));
	col=mix(col,vec3(.024,.012,.007),eye);
	float rim=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float scatter=smoothstep(.066,.57,max(col.r,col.g))*ao;
	float soft=.231+.158*rim+.071*hem;
	ALBEDO=col*(.236+.653*ao)*(1.-.614*hem);
	ROUGHNESS=.873;
	SPECULAR=.145;
	AO=ao;
	AO_LIGHT_AFFECT=.84;
	BACKLIGHT=col*scatter*vec3(.359,.197,.082);
	EMISSION=col*(soft+vec3(.286,.162,.083)*scatter)*ao;
}
