shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D oxide:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mill:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float span=.98;
uniform bool polished=false;
varying vec3 world_p;
varying vec3 axis;
varying vec3 wear;

void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wear=COLOR.rgb;
}
void fragment(){
	vec3 n=normalize(axis);
	vec2 uv=vec2(world_p.x-world_p.y,world_p.z)/span;
	vec4 gr=texture(fields,uv*1.471);
	vec4 fine=texture(fields,uv*4.238);
	vec4 line=texture(fields,uv*vec2(4.128,.261));
	vec3 ore=texture(oxide,uv*vec2(1.429,1.)).rgb;
	vec3 steel=texture(mill,uv*vec2(3.233,.568)).rgb;
	float surface=abs(world_p.x)-.775;
	float ripple=sin(surface*1381.+line.b*3.1+.19*world_p.z+fine.r)*.5+.5;
	float shaved=1.-smoothstep(.015,.041,abs(surface)+(.51-line.g)*.019+.013*(fine.r-.5));
	float pit=smoothstep(.55,.831,fine.b*.627+gr.r*.363+fine.g*.173);
	float metal=polished?clamp(.072+shaved*.776-pit*.556+.112*wear.r,.0,1.):wear.r*.284;
	vec3 top=vec3(.832,.743,.688)*(.173+1.28*steel)*(.562+.611*line.b+.161*ripple);
	vec3 rust=ore*vec3(1.287,1.088,.991)*(.851+.329*gr.r);
	float h=dot(rust,vec3(.3,.59,.11))*.009;
	h=mix(h,.000071*ripple+.000046*fine.r,metal);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*.908));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_p);
	vec3 ray=reflect(-eye,normalize(mat3(INV_VIEW_MATRIX)*bump));
	float sky=pow(max(.0,dot(ray,normalize(vec3(.83,7.5,-3.62)-world_p))),12.);
	float lamp=pow(max(.0,dot(ray,normalize(vec3(-2.486,2.573,6.41)-world_p))),83.);
	float dark=smoothstep(.085,.186,world_p.y);
	NORMAL=bump;
	ALBEDO=mix(rust,top,metal)*(.716+.337*dark);
	AO=clamp(wear.g,.442,1.);
	AO_LIGHT_AFFECT=.77;
	ROUGHNESS=mix(.395+.374*pit,.104+.132*(1.-line.g),metal);
	METALLIC=.39+metal*.441;
	SPECULAR=.489;
	EMISSION=(vec3(.168,.301,.348)*sky*.796+vec3(1.761,.673,.247)*lamp)*(.042+.966*metal)*(.713+.57*ripple);
}
