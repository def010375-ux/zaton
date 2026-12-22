shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
#include "res://shaders/estate.gdshaderinc"

// The two UV sets store the original body-space position. Project the texture
// there so the fine skin grain stretches with the joints and jaw.
uniform sampler2D details:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D pores:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint:source_color;
uniform float rough=.44;
uniform float glow=.0;
uniform float scale=1.44;
uniform int tissue=0;
uniform bool striped=false;
#include "res://shaders/tegument.gdshaderinc"
#include "res://shaders/nacre.gdshaderinc"
uniform vec3 pulse=vec3(1.,1.,0.);
varying vec3 rest_p;
varying vec2 vane;
varying float pale;
varying float cavity;

void vertex(){
	rest_p=vec3((UV.x-.5)/.34,(UV.y-.061)/.342,(UV2.x-.466)/.248);
	pale=UV2.y;
	vane=COLOR.rb;
	cavity=COLOR.g;
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 normal=normalize(cross(dFdx(rest_p),dFdy(rest_p))+vec3(1e-16));
	vec3 w=pow(abs(normal),vec3(2.8));
	w/=max(dot(vec3(1.),w),.0001);
	if(tissue==0){
		w=vec3(vane.x,max(1.-vane.x-vane.y,.0),vane.y);
		w/=max(dot(vec3(1.),w),.0001);
	}
	vec3 q=rest_p*scale;
	vec3 tx=texture(details,q.zy).rgb*w.x+texture(details,q.xz).rgb*w.y+texture(details,q.xy).rgb*w.z;
	vec2 g=vec2(rest_p.x+rest_p.z*.858,rest_p.y-.274*rest_p.z);
	vec4 gr=texture(fields,g*.89);
	vec4 detail=texture(fields,g*3.79+vec2(.393,.6));
	float lum=dot(tx,vec3(.251,.67,.079));
	float hi=clamp(lum/((tissue==2||tissue==6)?.517:.051),.13,3.8);
	float ao=clamp(cavity,.16,1.0)*(.784+.29*gr.r);
	vec3 color=tint*mix(1.,hi,.47);
	float displacement=.00124;
	float shell_height=.0;
	vec3 light_color=tint;
	float fold_light=1.;
	float gloss=.493;
	float wet=gr.b*.21+detail.a*.17;
	if(tissue==0){
		float under=clamp(pale+gr.g*.32-.16,.0,1.0);
		float spots=smoothstep(.639,.77,detail.b*.628+gr.a*.441);
		color=mix(tint*hi,tx,.34);
		color=mix(color,vec3(.285,.177,.104)*(.57+.362*hi),under*(striped?.574:.592));
		color*=1.-spots*(striped?.663:.364);
		color*=.68+.639*gr.r;
		displacement=.00263;
		{
			// Grain is attached in the rest pose. Cavity, keratin and moisture
			// vary independently from the profile of the raised scales.
			vec3 sample_p=rest_p*(striped?1.716:1.107);
			vec4 bark=texture(pores,sample_p.zy).rgba*w.x+texture(pores,sample_p.xz).rgba*w.y+texture(pores,sample_p.xy).rgba*w.z;
			float mottling=smoothstep(.121,.762,bark.g+.118*(detail.r-.5));
			float dry=smoothstep(.586,.938,bark.b);
			float age=smoothstep(-.3,1.52,abs(rest_p.x)+rest_p.y*.416);
			float dark=clamp(.507+.384*mottling+.17*gr.g,.0,1.267);
			vec3 back=vec3(.69,.754,.889);
			float cap=smoothstep(.991,1.917,rest_p.y+.17*gr.a);
			color*=mix(vec3(1.),back,cap);
			color*=dark*(.463+.974*mottling);
			color=mix(color,vec3(.149,.067,.027)*(.194+1.142*bark.g),dry*age*.59);
			ao*=.733+.474*mottling;
			shell_height=(bark.r-.346)*.00712*mix(.818,1.341,age);
			wet=mix(.347,.079,bark.a)+.024*dry;
			gloss=.421+.126*bark.a;
			if(striped){
				vec3 at=rest_p;
				float muzzle=1.-smoothstep(-.83,-.53,at.z);
				float mask=1.-smoothstep(.007,.071,abs(at.y-(.728+.116*(at.z+1.00))+.024*(gr.g-.5)));
				mask*=smoothstep(.07,.17,abs(at.x));
				mask*=smoothstep(-1.267,-.914,at.z)*(1.-smoothstep(-.814,-.391,at.z));
				float edge=.624+.194*(at.z+1.326)+.033*(detail.r-.5);
				float pale_head=(1.-smoothstep(edge-.039,edge+.036,at.y))*muzzle;
				float rib=1.-smoothstep(.504,.757,at.y+.167*(gr.b-.5));
				rib*=smoothstep(-.552,-.207,at.z)*(1.-smoothstep(.248,.787,at.z));
				rib*=1.-smoothstep(.236,.347,abs(at.x));
				color=mix(color,vec3(.373,.25,.136)*(.097+.833*bark.g+.381*hi),pale_head*.693+rib*.52);
				float dots=smoothstep(.633,.81,detail.b*.714+gr.g*.213+bark.b*.233);
				color*=1.-dots*.691;
				color*=1.-mask*.71;
				shell_height*=.789;
				gloss*=1.104;
				wet*=.888;
			}
		}
	}else if(tissue==6){
		vec4 shell=pearl(vane,rest_p,gr,detail);
		shell_height=shell.w;
		color=tint*shell.xyz*(.891+.24*hi);
		displacement=.00181;
		wet*=.691;
	}else if(tissue==2){
		color=tint*mix(1.,hi,.799);
		displacement=.00241;
	}else if(tissue==3){
		color*=.728+.539*detail.g;
		displacement=.00152;
		wet=.14;
		gloss=.296;
	}else if(tissue==4){
		color*=.622+.662*gr.r;
		BACKLIGHT=color*.73;
		displacement=.00172;
	}else if(tissue==11){
		// Dark fan of fibres running into the chitin. The long ridges are
		// shaped in the mesh, the smaller parallel grooves follow its UVs.
		float x=vane.x;
		float y=vane.y;
		vec2 area=vec2(1.33*x,.79*y)+vec2(.17*rest_p.z,.31*rest_p.y);
		vec4 flesh=texture(fields,area*.913);
		vec4 lines=texture(fields,area*vec2(1.24,2.573));
		float veining=lines.a*.579+lines.g*.33+flesh.b*.227;
		float vessel=(1.-smoothstep(.0,.043,abs(veining-.532)))*smoothstep(.37,.654,flesh.r);
		float phase=5.31*y+.041*sin(5.375*x)+.071*flesh.a+.042*lines.r;
		float tendon=pow(max(0.,cos(phase*6.28318)),3.48);
		float lip=1.-smoothstep(.0,.072,min(y,1.-y));
		float streak=cos(phase*42.+detail.r*1.461+.421*sin(7.*x+.264*y));
		float gloss_line=pow(max(.0,streak),3.);
		float strand=max(.812*lip,tendon);
		float blotch=.096+.68*flesh.r+.42*lines.b+.452*lines.a;
		float edge=smoothstep(.03,.943,x);
		color=mix(tint*vec3(.69,.733,.817),vec3(.592,.283,.108),strand*(.343+.496*edge));
		color*=blotch*(.643+.392*gloss_line+.16*hi)*(1.-.67*vessel);
		color*=mix(vec3(.56,.292,.283),vec3(1.,.959,.924),.271+.819*flesh.g+.119*lines.r);
		ao=clamp(.321+.41*ao+.38*strand,.119,.967);
		shell_height=.0041*tendon+.000847*gloss_line+.00148*vessel+.00187*lines.r+.00141*flesh.g;
		displacement=.00118;
		BACKLIGHT=color*.566;
		wet=.166+.064*lines.r;
		gloss=.264;
	}else if(tissue==10){
		gloss=.069;
		color*=.621+.489*detail.g;
		displacement=.00091;
		wet=.191;
	}else if(tissue==9){
		vec3 sample_p=vec3(abs(rest_p.x),rest_p.yz);
		vec3 rel=sample_p-vec3(.1781,.7334,-1.0488);
		vec2 ellipse=vec2(dot(rel,vec3(.64,0.,.768)),rel.y)/vec2(.0257,.0268);
		float radius=length(ellipse);
		float angle=atan(ellipse.y+.00001,ellipse.x+.00001);
		float iris=.093*cos(angle*35.+detail.b*2.7+radius*3.1)+.094*cos(angle*21.+radius*6.66);
		float disk=(1.-smoothstep(.621,1.073,radius))*(.71+.473*radius+iris);
		float pupil=smoothstep(.079,.184,length(ellipse*vec2(1.,.26)));
		float pupil_shadow=1.-smoothstep(.19,.317,length(ellipse*vec2(1.,.263)));
		fold_light=(.28+.919*disk)*pupil*(1.-.434*pupil_shadow);
		color=tint*(.186+.756*disk)*pupil;
		color=mix(color,vec3(.029,.011,.002),smoothstep(.79,1.,radius));
		light_color=mix(vec3(.321,.123,.012),tint,disk);
		displacement=.00013;
		wet=.0;
		gloss=.543;
	}else if(tissue==8){
		// Thin membrane between the dorsal ribs and along the rudder.
		float x=vane.x;
		float y=vane.y;
		float thickness=.5+.5*cos(y*6.28318);
		float edge=1.-smoothstep(.0,.159,min(y,1.-y));
		float heat=smoothstep(.018,.54,x)*(1.-.569*edge);
		float phase=y*4.74+.105*sin(x*17.27)+.221*gr.g+.063*detail.a;
		float fiber=1.-smoothstep(.011,.086,abs(fract(phase)-.5));
		float scale_line=1.-smoothstep(.0,.064,abs(detail.g*.718+gr.g*.363-.482));
		float splits=max(fiber*.526,scale_line*.374);
		float translucent=heat*(.564+.676*gr.b+.382*detail.a-splits);
		float glaze=.296+.767*gr.g+.124*hi;
		vec3 spine_root=vec3(.087,.028,.014)*glaze;
		color=mix(spine_root,tint*(.653+.23*hi)*glaze,translucent);
		color*=1.-.448*splits;
		color+=vec3(.135,.059,.011)*edge*.64;
		BACKLIGHT=color*(.491+.981*heat);
		fold_light=translucent*glaze;
		shell_height=.0031*thickness+.00116*fiber-.00087*scale_line;
		displacement=.00161;
		wet*=.771;
	}else if(tissue==7){
		// Red stores the actual sculpted fold phase. The radiance falls off
		// toward the thick edges, between the pleats and along surface veins.
		float theta=vane.x*7.+.031*(detail.g-.5)+.063*(gr.g-.45);
		float u=abs(vane.y-.5)*2.;
		float thin=.5+.5*cos((theta-.145)*6.283185);
		float margin=(1.-smoothstep(.212,.879,u))*(1.-smoothstep(.637,.789,vane.x));
		margin*=smoothstep(.019,.193,vane.x);
		float tissue_light=clamp(.321+.43*gr.b+.597*detail.a+.217*detail.r,.031,1.31);
		float vein=(1.-smoothstep(.001,.074,abs(detail.g+gr.b*.24-.571)))*smoothstep(.266,.711,gr.r);
		float stripe=pow(thin,.71)*margin;
		float glow_band=pow(thin,1.78)*margin;
		fold_light=(.031*margin+.841*glow_band+.159*stripe)*pulse.y;
		fold_light*=tissue_light*(1.-vein*.694);
		light_color=mix(vec3(.61,.041,.002),vec3(.973,.213,.017),stripe*tissue_light*.772);
		color=mix(vec3(.062,.019,.011),vec3(.367,.102,.018),stripe)*tissue_light;
		color*=.399+.376*hi+.327*gr.r;
		color*=1.-vein*.527;
		BACKLIGHT=color*.65;
		displacement=.00263;
		shell_height=.0023*thin+.0009*vein;
		wet*=.781;
		gloss=.234;
	}else if(tissue==5){
		color=tint;
		displacement=0.;
		wet=.0;
	}
	float blood=0.;
	float extra_height=shell_height;
	if(injury_count>0){
		vec4 trace=surface_damage(rest_p,gr,detail,tissue==2||tissue==6);
		if(tissue==2||tissue==6){
			color=mix(color,vec3(.349,.247,.134)*(.271+1.23*gr.b),trace.x);
			color=mix(color,vec3(.834,.746,.511),trace.z*.861);
			color*=1.-.941*max(trace.w,trace.y);
			extra_height+=.0041*trace.z-.0081*trace.y-.00462*trace.w;
		}else{
			blood=trace.x;
			color=mix(color,vec3(.112,.00371,.00269)*(.123+gr.b*detail.a*3.94),blood);
			color*=1.-.877*trace.y;
			color+=vec3(.042,.0041,.0026)*trace.z;
			extra_height+=-.0062*trace.y+.00173*trace.z;
		}
	}
	float h=(hi*.21+detail.b*.116+gr.r*.135)*displacement+extra_height;
	vec3 px=dFdx(VERTEX),py=dFdy(VERTEX);
	vec3 u=cross(py,NORMAL),v=cross(NORMAL,px);
	float det=dot(px,u);
	vec3 gradient=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-gradient*inversesqrt(1.+dot(gradient,gradient)*.99));
	float rim=pow(clamp(1.-dot(bump,VIEW),0.,1.),3.);
	vec3 plane_normal=NORMAL;
	NORMAL=bump;
	ALBEDO=clamp(color*ao,vec3(.001),vec3(.862));
	ROUGHNESS=clamp(rough+wet-.169-.08*blood,.229,.814);
	METALLIC=.0;
	SPECULAR=gloss;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.62)*mix(.606,1.,min(sky_access,1.));
	float biolum=(1.-blood*.913)*glow*pulse.x*mix(1.,pulse.y,tissue==4?1.:0.);
	EMISSION=biolum*light_color*fold_light*(.61+gr.a*.61)+ALBEDO*(.046+.113*pulse.z)+ao*vec3(.037,.053,.077)*rim*.86;
	// Overcast light on the film of water above the scales. Read the
	// same overhead sky field as the street, including deep shelter.
	vec3 pw=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float yard=smoothstep(5.67,7.36,pw.y);
	if(yard>.0001){
		vec3 n=mat3(INV_VIEW_MATRIX)*normalize(mix(plane_normal,bump,.813));
		vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 reflected=reflect(-eye,n);
		float zenith=yard_ambient(pw,vec3(0.,1.,0.));
		float openness=smoothstep(.22,1.,zenith);
		float skylight=yard*mix(.161,1.,openness)*ao;
		float moisture=(1.-smoothstep(.277,.733,ROUGHNESS))*(1.-.73*blood);
		float fresnel=clamp(1.-dot(n,eye),.0,1.);
		float rimlight=pow(fresnel,3.98);
		float edge=smoothstep(-.109,.842,reflected.y);
		float peak=pow(max(.0,dot(reflected,normalize(vec3(.32,.68,-.58)))),9.);
		float sky=(.66+.77*peak)*edge*(.037+.85*rimlight);
		float raised=smoothstep(.287,1.22,n.y);
		float glaze=(.336+.71*moisture)*skylight*sky;
		vec3 frost=vec3(.388,.536,.641);
		vec3 ember=vec3(.789,.604,.423);
		vec3 reflected_light=mix(frost,ember,.193+.732*peak);
		float amount=.784+.336*smoothstep(2.83,8.,length(VERTEX));
		float dry_area=(tissue==6||tissue==2||tissue==8||tissue==4)?.227:(tissue==10?.0:1.);
		EMISSION+=reflected_light*(.691+.511*gr.r)*amount*glaze*dry_area;
		if(tissue==0||tissue==1){
			float up=smoothstep(-.471,.93,n.y);
			vec3 tinting=mix(vec3(.514,.482,.455),vec3(.874,1.063,1.177),up);
			ALBEDO*=mix(vec3(1.),tinting,yard);
			ROUGHNESS=mix(ROUGHNESS,max(.224,ROUGHNESS-.045*moisture),yard);
			EMISSION+=frost*raised*amount*skylight*.0132;
		}
		if(tissue==4||tissue==8){
			float hot=tissue==8?4.631:1.32;
			vec3 heat=light_color*vec3(1.072,.793,.589);
			float membrane=.681+.468*detail.b;
			EMISSION+=biolum*heat*membrane*hot*amount*yard*mix(.316,1.,openness)*max(fold_light,.139);
		}
		if(tissue==9)EMISSION+=biolum*light_color*fold_light*.411*amount*yard;
	}
}
