shader_type spatial;
render_mode cull_disabled,diffuse_burley;
#include "res://shaders/estate.gdshaderinc"
uniform sampler2D sacking:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D decay:repeat_enable,filter_linear_mipmap;
uniform vec3 sheet[81];
uniform sampler2D perforation:repeat_disable,filter_linear;

void vertex(){
	ivec2 cell=ivec2(round(UV*8.));
	int id=cell.y*9+cell.x;
	VERTEX=sheet[id];
	vec3 along=sheet[min(id+1,cell.y*9+8)]-sheet[max(id-1,cell.y*9)];
	vec3 down=sheet[min(id+9,72+cell.x)]-sheet[max(id-9,cell.x)];
	NORMAL=normalize(cross(down,along));
}

float line(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

void fragment(){
	vec4 rot=texture(decay,UV*.672+vec2(.216,.431));
	vec4 grit=texture(decay,UV*4.881);
	vec3 flax=texture(sacking,UV*vec2(.826,.763)).rgb;
	float filter_size=clamp(fwidth(UV.x)+fwidth(UV.y),.0005,.26);
	float z=dot(flax,vec3(.243,.689,.068));
	vec2 p=abs(UV-vec2(.5,.485));
	float fray=rot.r*.053+.018*grit.b+.007*grit.a;
	float tear=pow(max(0.,2.218*(rot.g-.471)),3.)*.076;
	float hang=1.-UV.y-fray-tear;
	if(hang<0. || (UV.y>.611 && .502-p.x<fray*.253))discard;
	float threads=1.-smoothstep(0.,.019,hang);
	float cut=texture(perforation,UV).r;
	float puncture=cut-(.664-.233*grit.a-.147*z);
	if(puncture>.0)discard;
	threads=max(threads,smoothstep(-.407,.0,puncture));
	float cross_d=max(max(p.x,p.y)-.301,min(p.x,p.y)-.092);
	float aa=filter_size*.411;
	float emblem=1.-smoothstep(-aa,aa,cross_d+(rot.b-.5)*.008);
	float cord=max(line(p.x-.413,.009,aa),line(p.y-.406,.009,aa));
	float seam=max(line(p.x-.477,.0026,aa),line(p.y-.46,.0026,aa));
	float ink=clamp(max(cord,emblem)*(1.-.72*rot.r),0.,1.);
	float wear=clamp(.171+rot.b*.463+grit.r*.263-z*.347,0.,1.);
	vec3 deep=vec3(.014,.129,.117);
	vec3 faded=vec3(.161,.35,.259);
	vec3 ivory=vec3(.924,.804,.573);
	vec3 dye=mix(mix(deep,faded,wear*.629),ivory,ink);
	dye=mix(dye,vec3(.489,.331,.164),.51*seam+.67*threads);
	vec3 color=dye*mix(vec3(.41+1.489*z),.542*flax+.81,.196);
	float damp=.379*rot.g+.37*rot.r+.314*UV.y+.158*grit.a;
	color*=mix(vec3(1.),vec3(.531,.421,.346),smoothstep(.519,.913,damp));
	float grain=.0017*z+.00034*grit.b+.00121*seam+.0008*ink;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 slope=(dFdx(grain)*a+dFdy(grain)*b)*sign(det)/max(1e-10,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.02));
	ALBEDO=color;
	ROUGHNESS=.88-.31*damp;
	SPECULAR=.26;
	float access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp(access*(.672+.3*smoothstep(.0,.186,UV.y)),.08,1.);
	AO_LIGHT_AFFECT=.521;
	BACKLIGHT=color*.487;
	EMISSION=color*.072;
}
