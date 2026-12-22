shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Steel, cloth, glass and turned brass use the same local coordinates as the
// moving part. Vertex red measures exposed edges. Green is contact visibility.
uniform sampler2D finish_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 exposed : source_color;
uniform float span=.17;
uniform float reference=.064;
uniform float rough=.441;
uniform float metallic=.46;
uniform float wear=.73;
uniform float salt=.19;
uniform float rainfall=.714;
uniform float burn=.0;
uniform float relief=.00024;
uniform int surface=0;
instance uniform float fuel=1.;

varying vec3 local;
varying vec3 axis;
varying vec3 history;

void vertex(){
	local=VERTEX;
	axis=NORMAL;
	history=COLOR.rgb;
}

float grey(vec3 c){
	return dot(c,vec3(.27,.64,.09));
}

vec3 planes(sampler2D source,vec3 p,vec3 weight,vec2 drift){
	return texture(source,vec2(p.z,-p.y)+drift).rgb*weight.x+
		texture(source,p.xz+drift).rgb*weight.y+
		texture(source,vec2(p.x,-p.y)+drift).rgb*weight.z;
}

void fragment(){
	vec3 w=pow(abs(normalize(axis)),vec3(7.));
	w/=max(dot(w,vec3(1.)),.0001);
	vec3 q=local/span;
	vec3 raw;
	if(surface==4){
		// Follow the grain down the stock and along the pump.
		vec3 timber=q;
		timber.y+=.49*max(.0,q.z-.281);
		vec2 knot=vec2(.431,.214);
		raw=texture(finish_map,timber.zy+knot).rgb*w.x+
			texture(finish_map,timber.zx+knot).rgb*w.y+
			texture(finish_map,timber.xy+knot).rgb*w.z;
	}else raw=planes(finish_map,q,w,vec2(.418,.323));
	vec3 stain=planes(oxide,q*2.514,w,vec2(.332,-.107));
	vec2 uv=vec2(q.x+q.z,-q.y+.363*q.z-.326*q.x);
	vec4 scuff=texture(flaking,uv*.79+vec2(.291,.189));
	vec4 grit=texture(fields,uv*2.714+vec2(.14,.772));
	vec4 fine=texture(fields,uv*10.47);
	vec4 striations=texture(fields,vec2(uv.x*5.172,uv.y*.203));
	vec3 bead=planes(rain,local/.294,w,vec2(.214,.043));
	float ao=clamp(history.g*1.058+.016,.147,1.);
	float rolled=smoothstep(.03,.91,history.r);
	float erosion=rolled*(.29+scuff.g*.784+fine.g*.619);
	float patches=.296*grit.b+.154*grit.r+.27*fine.r+.394*scuff.a+scuff.r*.547;
	float score=salt+(1.-ao)*.347+patches+erosion*.43;
	float chipped=smoothstep(.977,1.137,score);
	float abrasion=smoothstep(.594,.965,erosion*wear+patches*.513+.206*scuff.r);
	float sheen=clamp(.17+striations.g*.364+.81*bead.y+.39*bead.z,0.,1.)*rainfall;
	float brightness=clamp(grey(raw)/reference,.23,3.376);
	float scars=smoothstep(1.26,2.4,brightness);
	vec3 paint=tint*mix(1.,brightness,.744)*(.697+.563*grit.g);
	float warm=smoothstep(.09,.7,stain.r*2.917+grit.r*.338);
	vec3 rust=stain*(.81+.971*scuff.g)*mix(vec3(.871,.854,.81),vec3(1.135,.91,.716),warm);
	vec3 glint=exposed*(.219+.566*grit.r+.477*fine.g+.111*brightness);
	vec3 coat=mix(paint,rust,chipped*.944);
	coat=mix(coat,glint,clamp(abrasion*.893+scars*wear*.173,0.,1.));
	float metal=clamp(mix(metallic,.167,chipped)+abrasion*.415,.0,.852);
	float gloss=rough+(.5-grit.g)*.286+(.5-scuff.g)*.151+chipped*.114-abrasion*.134-sheen*.183;
	float relief_map=.287*brightness+.216*scuff.a+.209*fine.b-chipped*.339+grey(stain)*chipped*.784+scuff.r*.389;
	float rise=bead.r;
	float wax=.544;
	float hot=burn;
	float crystal=.147+grit.r*.17;
	if(surface==1){
		// Dark bronze holds the polish of fingers on its ridges.
		coat=mix(paint,tint*vec3(.172,.227,.268),clamp(chipped*.92+scuff.r*.538,0.,1.));
		coat=mix(coat,glint,clamp(abrasion*.762+scars*.327,.0,1.));
		metal=mix(metallic,.891,abrasion)-chipped*.281;
	}else if(surface==2 || surface==3 || surface==4){
		// The rag picks up lint. Leather and timber have a smoother worn edge.
		float lint=smoothstep(.374,.917,history.r*.591+patches*.814);
		vec3 fibre=paint*vec3(.74,.714,.663);
		fibre+=tint*(.124+grit.b*.165+.151*fine.r);
		coat=mix(fibre,exposed*(.56+.51*brightness),lint*.4);
		coat*=.83+.341*scuff.b;
		gloss=rough+(.5-grit.a)*.21+(.5-fine.g)*.173-sheen*.174-lint*.098;
		metal=metallic;
		relief_map=.276*brightness+.113*scuff.b+.231*fine.a;
		if(surface==2){
			RIM=.209;
			RIM_TINT=.631;
			// A worn woven nap with a few bright drops standing proud of it.
			float soaked=clamp(rainfall*(bead.z+bead.g*.697+grit.r*.393),.0,1.);
			coat*=1.039-soaked*.417;
			relief_map=relief_map*1.521+grit.b*.35+fine.r*.193;
			sheen=clamp(bead.g*1.307+bead.z*.474,.0,1.)*rainfall;
			gloss=clamp(gloss-.719*sheen,.181,.936);
			rise=bead.r*2.7;
			wax=.982;
			crystal=.136;
		}else if(surface==3){
			// Polished high spots, dark seams and cracks on oiled hide.
			float smooth_hide=smoothstep(.22,.91,scuff.g*.47+.231*grit.b+.73*history.r);
			float ridge=clamp(.27*history.r+smoothstep(.543,.892,raw.r*3.1+fine.g*.416)*.641,0.,1.);
			coat=mix(coat*.87,exposed*(.52+.387*grit.r),.7*ridge);
			relief_map=brightness*.402+fine.r*.311+scuff.g*.173;
			gloss=clamp(gloss+.061-.116*smooth_hide+.054*(1.-ao),.316,.904);
			wax=.183+.294*bead.g;
			crystal=.351+.126*grit.r-.32*bead.g;
			sheen=clamp(sheen*.784+bead.g*.37,.0,1.);
		}else{
			float polished=smoothstep(.683,.924,erosion*.734+patches*.513+.123*grit.b);
			float crack=smoothstep(.33,.681,.816-brightness);
			coat=tint*clamp(.214+.771*brightness,.26,2.411)*(.681+grit.r*.588);
			coat*=1.-crack*.264;
			coat=mix(coat,exposed*(.417+.727*fine.g),polished*.612);
			gloss=rough+(.556-.13*polished-.89*grit.g)*.243-.134*sheen+.09*crack;
			relief_map=.191*brightness+.131*scuff.b+.172*fine.a-.213*crack;
			crystal=.396-.221*bead.g;
			wax=.181+.281*bead.g;
		}
	}else if(surface==5){
		coat=tint;
		metal=.173;
		sheen=.337;
		gloss=.239;
		rise=.0;
	}else if(surface==7){
		// Amber glass. The column cools from orange to dark amber as the
		// magazine empties. Copper separators are actual relief in the frame.
		float rolloff=1.-.647*smoothstep(.00231,.005017,abs(local.z));
		float stripe=pow(max(.0,dot(normalize(axis),normalize(vec3(-.861,.733,.033)))),31.);
		hot=burn*fuel*rolloff*(.83+.186*grit.b);
		coat=mix(vec3(.051,.013,.002),tint*vec3(.817,.54,.371),fuel*rolloff);
		coat+=vec3(.138,.097,.063)*stripe;
		metal=.114;
		gloss=.267;
		sheen=.34;
		rise=.0;
	}else if(surface==6){
		// Russet sheet copper can be rubbed to a pale pink edge. Salts gather
		// in dents and pores, especially at joints and beside the rivets.
		float bruised=smoothstep(.561,.992,patches*.714+.776*(1.-ao)+scuff.r*.346+salt);
		float blue=smoothstep(.697,1.017,.374*chipped+.78*scuff.r+.346*grit.b+.228*scuff.a+bruised*.37);
		float worn=smoothstep(.66,.993,erosion*wear+patches*.471+.183*scuff.r+.054*fine.b);
		float etch=clamp(1.156*(brightness-.783)+.232*grit.g,.0,1.17);
		vec3 dull=tint*vec3(.651,.441,.37)*clamp(.19+.819*brightness,.213,1.53);
		coat=mix(dull,paint,.307+.582*etch);
		coat*=1.-bruised*.47;
		vec3 saltgreen=vec3(.024,.071,.061)*(.294+1.013*grit.g+fine.r*.261);
		coat=mix(coat,saltgreen,blue*.939);
		coat=mix(coat,glint,clamp(worn*.813+grit.r*scuff.r*.54,.0,.861));
		metal=mix(metallic,.217,blue)-bruised*.104+worn*.161;
		gloss=rough+.327*(.52-grit.g)+.134*(.58-fine.r)+blue*.186-.119*worn-.14*sheen;
		relief_map=brightness*.321+scuff.g*.19+fine.r*.117-.218*blue-.131*worn;
		crystal=.291-.173*bead.g;
		wax=.373+.218*bead.g;
	}
	float soil=clamp((1.-ao)*.643+(.56-grit.r)*.327+(.53-striations.b)*.311,.0,.823);
	coat*=1.-soil*vec3(.375,.519,.627);
	coat*=1.-sheen*.116;
	// Heights are authored in metres and the view rig scales them uniformly.
	float height=(relief_map*relief+rainfall*(.00106*rise+.000042*bead.z))*length(MODEL_MATRIX[0].xyz);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 gradient=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-14,abs(det));
	vec3 N=normalize(NORMAL-gradient*inversesqrt(1.+dot(gradient,gradient)*.646));
	float fresnel=pow(1.-clamp(dot(N,VIEW),0.,1.),3.);
	// Integrate a wider lobe on tight curves and where the filtered relief
	// is still steep within a single pixel. Keep the amber glass sharp.
	if(surface!=5 && surface!=7){
		vec3 nx=dFdx(NORMAL),ny=dFdy(NORMAL);
		float curve=dot(nx,nx)+dot(ny,ny);
		float slope=dot(gradient,gradient);
		float bumps=slope/(1.+slope);
		float variance=clamp(.19*curve+.031*bumps,0.,.037);
		float alpha=clamp(gloss,.162,1.);
		alpha*=alpha;
		gloss=sqrt(sqrt(alpha*alpha+variance));
		crystal=clamp(crystal+.207+bumps*.263,0.,.91);
		if(surface==2){
			crystal=.614+.081*bumps;
			wax=.516;
			gloss=max(gloss,.404);
		}
	}
	// Light passing through a bead darkens the rim of the drop.
	// Use a broad reflection so sub-pixel beads soften in motion.
	float fleck=.0;
	if(surface==2 || surface==3 || surface==4){
		float film=smoothstep(.03,.61,bead.g);
		float foot=smoothstep(.0,.44,bead.r);
		float sky=clamp(reflect(-VIEW,N).y*.674+.345,.0,1.);
		coat*=1.-rainfall*film*(.351-.231*foot);
		fleck=rainfall*film*(.087+.716*foot)*sky*sky*sky;
	}
	NORMAL=N;
	ALBEDO=clamp(coat*(.156+.889*ao),vec3(.00028),vec3(.93));
	METALLIC=clamp(metal,.0,.934);
	ROUGHNESS=clamp(gloss,.124,.976);
	AO=ao;
	AO_LIGHT_AFFECT=.638;
	SPECULAR=.378+.091*sheen;
	CLEARCOAT=sheen*wax;
	CLEARCOAT_ROUGHNESS=crystal;
	EMISSION=tint*hot+ao*(fresnel*vec3(.041,.059,.084)*(.264+.594*metal+sheen*.841)+ALBEDO*.031)+ao*vec3(.062,.076,.098)*fleck;
}
