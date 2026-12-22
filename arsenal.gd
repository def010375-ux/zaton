extends RefCounted

const Surface=preload("res://shaders/arsenal.gdshader")
const Fields=preload("res://materials/fields.png")
const Scale=preload("res://materials/t03_rust.png")
const Wear=preload("res://materials/patina.png")
const Beads=preload("res://materials/beads.png")
const Metal=preload("res://materials/t09_blued.png")
const Navy=preload("res://materials/t29_navy.png")
const Leather=preload("res://materials/t07_leather.png")
const Canvas=preload("res://materials/t08_canvas.png")
const Timber=preload("res://materials/t04_wood.png")
const Copper=preload("res://materials/t30_copper.png")
const Walnut=preload("res://materials/t31_walnut.png")
const Teal=preload("res://materials/t32_teal.png")
var stock:Dictionary

func install(library:Dictionary):
	stock=library
	coat("navy","33414f","c5af8b",.508,.317,1.027,.276,.711,Navy,.247)
	coat("rib","3d4149","bcb8ac",.487,.612,.79,.162,.641,Metal,.213)
	coat("gunblack","14151b","434341",.611,.274,.32,-.18,.181)
	coat("marina","47392f","c49964",.518,.452,.794,.11,.58,Metal,.198,1)
	coat("darkbay","171a1f","707176",.481,.414,.64,.0,.186)
	coat("cool","414852","a3a6a0",.437,.61,.794,.141,.591)
	coat("nickel","797876","cbc6ae",.434,.713,.616,.071,.451)
	coat("ochre","967044","e0b778",.448,.672,.813,.117,.632,Metal,.197,1)
	coat("firebrass","be904e","f0c083",.409,.69,.926,.06,.653,Metal,.213,1)
	coat("cordovan","643f2b","9e7454",.537,.051,.61,.021,.467,Leather,.244,3)
	coat("strapred","923526","d86b47",.821,.0,.695,.0,.012,Canvas,.251,2)
	coat("seamred","b65632","c27d56",.781,.0,.731,.0,.0,Canvas,.314,2)
	coat("hemred","5f2018","95362a",.859,.0,.633,.0,.0,Canvas,.192,2)
	coat("capsule","e57a18","eba132",.219,.14,.0,.0,.086,Metal,.221,5,.68)
	coat("pilotbeam","ffcb65","ffedb9",.206,.14,.0,.0,.0,Metal,.22,5,2.72)
	coat("harness","594032","966448",.603,.032,.842,.07,.577,Leather,.199,3)
	coat("harness_dark","39281f","784929",.554,.027,.811,.02,.473,Leather,.211,3)
	coat("welt","855539","be8e63",.533,.017,.716,.03,.43,Leather,.319,3)
	coat("braided","765038","c8975b",.583,.0,.561,.0,.177,Canvas,.284,2)
	coat("linenwax","bd8b55","dcbe8d",.69,.0,.59,.0,.219,Canvas,.392,2)
	coat("placket","462e1c","a36936",.612,.062,.61,.087,.331,Leather,.206,3)
	coat("sail","494934","887454",.861,.0,.774,.0,.31,Canvas,.251,2)
	coat("sailrim","292a22","514638",.791,.0,.681,.0,.17,Canvas,.249,2)
	coat("sailash","716448","ab865c",.826,.0,.802,.0,.16,Canvas,.22,2)
	coat("pointer","171419","573622",.417,.714,.251,-.11,.082,Metal,.341,1)
	coat("glassrim","271d1a","694427",.386,.624,.37,.036,.159,Metal,.236,1)

	coat("brazier","9d6148","ecaf7f",.504,.646,.911,.112,.702,Copper,.282,6)
	coat("rosebay","623b30","cc8e54",.537,.611,.793,.181,.617,Copper,.224,6)
	coat("tealoxide","20514d","a78a6c",.535,.288,.811,.093,.373,Navy,.171)
	coat("tarnish","996c3c","dca258",.507,.713,.953,.111,.561,Metal,.217,1)
	coat("tipiron","293443","999391",.437,.642,.874,.103,.621,Metal,.243)
	coat("oldbrown","492619","a36b41",.519,.027,.69,.113,.561,Walnut,.312,4)
	coat("elmwood","63371f","bc7542",.558,.03,.77,.027,.557,Walnut,.351,4)
	coat("tarwood","2c1913","805537",.562,.017,.61,.112,.573,Walnut,.28,4)
	coat("paperred","ad2518","d47049",.666,.036,.711,.0,.391,Canvas,.163,2)
	coat("carmine","4c1114","912c1b",.794,.021,.53,.0,.302,Canvas,.218,2)
	coat("leafred","d95131","da8e57",.729,.028,.79,.0,.277,Canvas,.197,2)
	coat("pearl","dbbd83","dfc79c",.471,.113,.49,-.076,.251,Metal,.311,1)
	coat("wakebeam","ffd76b","fff2bd",.224,.117,.0,.0,.0,Metal,.221,5,2.38)

	coat("hull","326568","bb9e7b",.48,.354,.972,.226,.668,Teal,.244,0)
	coat("cutwater","203639","787268",.537,.463,.761,.21,.617,Teal,.264,0)
	coat("oldkeel","896037","dbab70",.527,.641,.957,.181,.613,Metal,.217,1)
	coat("ivorystripe","bda472","e7c992",.491,.184,.491,.149,.529,Metal,.288,1)
	coat("blackrope","211d1a","7d6554",.638,.027,.811,.02,.473,Leather,.192,3)
	coat("amberlens","e57d13","ffb33a",.283,.122,.0,.0,.0,Metal,.219,7,1.441)
	coat("speck","ffd26f","fff6d8",.214,.111,.0,.0,.0,Metal,.264,5,2.14)

	coat("capsafety","d75619","f5b667",.349,.221,.84,.194,.393,Metal,.212,0)
	coat("capwhite","e8d2a8","9b653b",.325,.241,.614,.214,.417,Metal,.139,0)
	coat("capblack","221f19","736150",.549,.117,.448,.112,.327,Leather,.231,3)
	coat("capclear","58301b","8f4d15",.218,.08,.134,.0,.0,Metal,.231,5,.336)
	coat("serum","ee7a1a","fb961e",.216,.1,.0,.0,.0,Metal,.232,5,1.246)

func coat(key:String,tint:String,edge:String,rough:float,metal:float,wear:float,salt:float,wet:float,tex:Texture2D=Metal,span:=.217,surface:=0,burn:=.0):
	var mat:=ShaderMaterial.new()
	mat.resource_name=key
	mat.shader=Surface
	var lum:=.066
	if tex==Navy:lum=.0168
	if tex==Leather:lum=.0381
	if tex==Canvas:lum=.059
	if tex==Timber:lum=.069
	if tex==Copper:lum=.1063
	if tex==Walnut:lum=.0347
	if tex==Teal:lum=.02043
	var args={"fields":Fields,"oxide":Scale,"flaking":Wear,"rain":Beads,
		"finish_map":tex,"span":span,"reference":lum,"surface":surface,
		"tint":Color(tint),"exposed":Color(edge),"rough":rough,"metallic":metal,
		"wear":wear,"salt":salt,"rainfall":wet,"burn":burn,
		"relief":.00029 if surface in [2,3,4] else (.000018 if surface==5 else .000234)}
	for k in args:mat.set_shader_parameter(k,args[k])
	stock[key]=mat
