shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D grain_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D mirror_map : source_color,filter_linear,repeat_disable;
uniform vec3 tint : source_color=vec3(.69,.47,.334);
uniform float mirror_strength=.0;
uniform float span=.1498;
uniform float gloss=.78;

varying vec3 world_p;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash21(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec2 pt=world_p.xz-vec2(7.51,.0);
	vec2 local=pt;
	vec4 gr=texture(fields,pt*.184);
	vec4 dust=texture(fields,pt*1.173);
	float id=floor(pt.x/span);
	local.y+=hash21(vec2(1.,id))*3.;
	vec2 size=vec2(span,2.857);
	vec2 cell=local/size;
	vec2 board=floor(cell);
	vec2 dist=(.5-abs(fract(cell)-.5))*size;
	float d=min(dist.x,dist.y);
	float gap=1.-smoothstep(.0007,.0024+.001*dust.g,d);
	float rim=1.-smoothstep(.0012,.0061,d);
	float offset=hash21(board+vec2(.04,-1.7));
	vec2 sample_at=local/vec2(.884,2.15)+vec2(offset,offset*.789);
	vec3 grain=textureGrad(grain_map,sample_at,dFdx(pt)/vec2(.884,2.15),dFdy(pt)/vec2(.884,2.15)).rgb;
	float lum=dot(grain,vec3(.32,.54,.14));
	float water=gr.r*.48+gr.b*.43+dust.b*.19+gr.g*.09;
	float pool=smoothstep(.609,.692,water+.097*offset+.11*cos(.91*pt.y));
	float wet=gloss*(.127+.21*gr.a+.737*pool);
	float varnish=clamp(wet,.0,1.)*(1.-gap*.82);
	float under=1.-smoothstep(.57,1.34,abs(pt.x))*.71;
	float height=(1.-varnish*.83)*(.0038*lum-.0024*gap-.0029*rim+.0006*dust.r)+.000063*gr.r;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.5));
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 reflected_uv=clamp(uv+vec2(dust.g-.5,gr.b-.5)*vec2(.026,.086)+.08*slope.xy,.002,.998);
	vec3 mirrored=texture(mirror_map,reflected_uv).rgb;
	vec3 diffuse=grain*tint*(1.245+offset*.72)*(1.-.6*gap)*(1.-.386*wet);
	vec3 scuffed=vec3(.203,.117,.054);
	diffuse=mix(diffuse,scuffed,.63*smoothstep(.672,.92,.21*dust.g+.66*gr.g+rim*.38+.16*dust.b)*(1.-gap)*(1.-wet*.71));
	float rim_light=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	NORMAL=bump;
	ALBEDO=diffuse*under;
	AO=(1.-gap*.66)*under;
	AO_LIGHT_AFFECT=.52;
	ROUGHNESS=clamp(.65-.52*varnish+.105*(gr.g-.5)+.086*gap,.095,.85);
	SPECULAR=.51;
	METALLIC=.028;
	EMISSION=mirror_strength*mirrored*(.59+.42*under)*(.068+.762*rim_light)*varnish;
}
