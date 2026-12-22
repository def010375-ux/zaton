shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

// Metres per repeat. Surface color, normals and wetness share one world-space projection.
uniform sampler2D base_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool is_mural=false;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
uniform float value = 1.;
uniform float scale_m = 2.;
uniform float rough = 0.62;
uniform float metal = 0.;
uniform float relief = 0.008;
uniform float grime = 0.4;
uniform float wear = 0.0;
uniform float damp = 0.0;
uniform float bevel = 0.004;
uniform bool local_anchor = false;
uniform int surface = 0; // 1 paint, 2 tile, 3 wet earth, 4 duct, 5 timber, 6 cut stone, 7 wood boards, 8 detailed metal
uniform vec2 tile_size = vec2(0.35);
uniform float offset = 0.;
uniform vec3 worn_color : source_color = vec3(0.6,0.42,0.26);

varying vec3 pos;
varying vec3 wpos;
varying vec3 normal3;
varying vec3 basis_scale;
varying vec3 mesh_p;
varying vec3 mesh_n;
varying flat float box_test;

float hash21(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float luma(vec3 x) {
	return dot(x,vec3(.299,.587,.114));
}
vec3 world_bump(vec3 n,vec3 p,float height){
	vec3 px=dFdx(p), py=dFdy(p);
	vec3 r1=cross(py,n),r2=cross(n,px);
	float det=dot(px,r1);
	vec3 grad=(dFdx(height)*r1+dFdy(height)*r2)*sign(det)/max(1e-10,abs(det));
	return normalize(n-grad*inversesqrt(1.+dot(grad,grad)*.53));
}

void vertex(){
	wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal3=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	basis_scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	mesh_p=VERTEX*basis_scale;
	mesh_n=NORMAL;
	pos=local_anchor?mesh_p:wpos;
	vec3 edge=abs(abs(VERTEX)-vec3(.5));
	box_test=1.-step(.0001,dot(edge,vec3(1.)));
}

void fragment(){
	vec3 n=normalize(normal3);
	vec3 axis=abs(local_anchor?mesh_n:n);
	vec3 weight=pow(axis,vec3(6.));
	weight/=max(.001,dot(weight,vec3(1.)));
	vec3 p=pos+offset;
	vec3 q=p/scale_m;
	vec2 hor=vec2(p.x,p.z);
	vec2 wall=vec2(p.x+p.z,-p.y);
	vec2 map=axis.y>0.71?hor:wall;
	vec4 gr=texture(fields,map*vec2(.124,.114)+vec2(.217,.83));
	vec4 grit=texture(fields,map*vec2(.067,.041)+vec2(.11,.18));
	vec4 micro=texture(fields,map*vec2(.72,.76));
	vec2 wiggle=(gr.ba-vec2(.5))*.023;
	vec2 uvx=vec2(q.z,-q.y)+wiggle;
	vec2 uvy=vec2(q.x,q.z)+wiggle;
	vec2 uvz=vec2(q.x,-q.y)+wiggle;
	vec3 tx=texture(base_map,uvx).rgb*weight.x
		+texture(base_map,uvy).rgb*weight.y
		+texture(base_map,uvz).rgb*weight.z;
	float lum=clamp(luma(tx),.0,1.0);
	float stain=smoothstep(.35,.8,gr.r*.54+gr.g*.25+grit.a*.48);
	float abrasion=smoothstep(.15,.83,gr.b*.42+micro.b*.5+micro.r*.21);
	float drops=smoothstep(.32,.68,texture(fields,map*vec2(.44,.037)).g);
	float zbase=pos.y<7.1?.0:7.72;
	float edge_dirt=local_anchor?0.:1.-smoothstep(-.1,1.43+gr.b,max(.0,pos.y-zbase));
	float decay=clamp(stain*.53+edge_dirt*.7+drops*.23,.0,1.);
	float pit=clamp(.19+lum+gr.b*.18,0.,1.);
	float wet=clamp(damp*(.38+gr.a*.45+grit.g*.34+edge_dirt*.38),0.,1.);
	float height=lum*relief;
	float ao=1.;
	float r=rough;
	float metallic=metal;
	vec3 col=tx*tint*value;
	float enamel=1.;
	float chip=0.;
	float scaled_bevel=bevel;
	float rim=0.;
	if (box_test>.5) {
		vec3 mask=abs(mesh_n);
		vec3 edge=abs(basis_scale*.5-abs(mesh_p))+mask*10.;
		float edge_dist=min(edge.x,min(edge.y,edge.z));
		scaled_bevel=min(bevel,min(basis_scale.x,min(basis_scale.y,basis_scale.z))*.28);
		float edge_noise=scaled_bevel*(.3+1.62*micro.b);
		rim=1.-smoothstep(.0,edge_noise*1.35,edge_dist);
		height-=.51*scaled_bevel*pow(1.-smoothstep(0.,max(.00002,scaled_bevel),edge_dist),1.2);
	}
	if(surface==1 || surface==8) {
		float oxide=smoothstep(.05,.218,tx.r-tx.b);
		enamel=smoothstep(.046,.248,lum)*(1.-oxide);
		vec3 exposed=tx*mix(vec3(.74,.67,.55),vec3(.82,.48,.26),.65*oxide);
		col=mix(exposed,col,enamel);
		metallic=mix(.22,metallic,enamel);
		r+=oxide*.19;
		if(surface==8) {
			col=mix(vec3(lum)*tint*value,col,.65);
			metallic=mix(.54,metal,1.-oxide);
		}
	}
	if(surface==2 || surface==6 || surface==7) {
		vec2 cell=map/tile_size;
		vec2 seam=(.5-abs(fract(cell)-.5))*tile_size;
		float dist=min(seam.x,seam.y);
		float line=1.-smoothstep(.0012,.0045+micro.b*.003,dist);
		float edge=1.-smoothstep(.002,.013,dist);
		float tile=hash21(floor(cell)+15.16);
		float bond=surface==2?.59:.31;
		col*=.84+.29*tile;
		if(surface==2) {
			if(is_mural) {
				vec2 art_uv=vec2((2.26-pos.z)/6.7+.5,(1.81-pos.y)/2.11+.5);
				float mask=texture(emblem,art_uv).r;
				float ink=mask*(1.-line*.74)*(1.-smoothstep(.72,.86,micro.b*.8+gr.g*.32));
				col=mix(col,vec3(1.,.758,.417)*(.42+lum*1.17),ink);
			}
			float damage=(1.-smoothstep(.18,.39,lum))*smoothstep(.37,.664,gr.g+.35*edge);
			col=mix(col,tx*vec3(.45,.32,.225),damage);
			r+=damage*.39;
		}
		col=mix(col,vec3(lum*bond),line);
		r=mix(r,.76,line);
		ao*=1.-line*.59;
		height-=edge*.0045+line*.0024;
	}
	if(surface==3) {
		float pool=grit.a*.68+gr.r*.53+grit.g*.18+gr.b*.095-lum*.55;
		float film=smoothstep(.715,.78,pool);
		col=mix(col*vec3(.73,.71,.65),vec3(.011,.016,.018),film*.89);
		r=mix(rough,.072+gr.g*.034,film);
		height=mix(height,.0011*micro.g,film);
		ao*=.79+lum;
		wet=clamp(damp*film+.075,.0,1.);
	}
	if(surface==5){
		col*=.54+.77*gr.a;
	}
	if(surface==4){
		float iron=smoothstep(.24,.75,gr.b*gr.a+gr.g*.54);
		col=mix(col,vec3(lum)*tint*value,iron*.81);
		r=mix(r,.31,iron*.62);
	}
	if(wear>.0) {
		chip=wear*(rim*(.37+micro.r*.71)+smoothstep(.71,.91,grit.b+micro.b*.27)*.62);
		chip=clamp(chip,0.,1.);
		col=mix(col,worn_color*(.4+lum),chip);
		metallic=mix(metallic,.69,chip);
		r=mix(r,.334,chip);
	}
	col*=max(vec3(.12),vec3(1.)-grime*decay*vec3(.75,.79,.86));
	col*=1.-wet*.30;
	r+=.29*(.51-micro.b)+.15*(.32-lum);
	if(surface!=3){r=mix(r,max(.092,r*.41),wet);}
	ao*=clamp(1.03-(1.-pit)*grime*.36,.56,1.);
	ao*=mix(1.,.79,edge_dirt);
	float fade=1.-smoothstep(16.,62.,-VERTEX.z);
	height+=relief*(micro.b*.09+gr.g*.14);
	ALBEDO=clamp(col,vec3(.001),vec3(.94));
	ROUGHNESS=clamp(r,.061,.984);
	METALLIC=metallic;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((clamp(ao,.23,1.))*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.52)*mix(.606,1.,min(sky_access,1.));
	NORMAL=normalize(mat3(VIEW_MATRIX)*world_bump(n,wpos,height*fade));
}
