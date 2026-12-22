shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D ink:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D cloth:source_color,repeat_enable,filter_linear_mipmap;
uniform vec4 rect;
uniform float wind_time=.0;
uniform float strain=.37;
varying float ridge;
void vertex(){
	float u=UV.x;
	float v=UV.y;
	float t=wind_time*(5.8+strain*4.6);
	float lean=sin(u*8.46-t+v*1.36);
	float crease=sin(u*16.1-t*1.764-v*.73);
	float hem=sin(29.*u-2.33*t+4.71*v);
	VERTEX.z+=.061*u*(.561*lean+.237*hem+.61);
	VERTEX.x+=u*(.21*lean+.071*crease+.031*hem);
	VERTEX.y+=u*(.103*crease-.516*(1.-strain)*sin(u*1.78)+.072*sin(t*.71));
	ridge=.681+.21*lean+.139*crease+.049*hem;
}
void fragment(){
	vec4 paint=texture(ink,rect.xy+UV*rect.zw);
	if(paint.a<.47)discard;
	vec3 grain=texture(cloth,UV*vec2(1.742,.821)).rgb;
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=dot(n,VIEW)>.0?n:-n;
	ALBEDO=paint.rgb*(.721+grain*.924)*(.727+.29*ridge);
	ROUGHNESS=.719;
	EMISSION=paint.rgb*(.17+.197*ridge);
}
