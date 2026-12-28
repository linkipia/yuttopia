extends RefCounted
## User choices are stored as indices. Add new languages at the end.
const CODES=["ko","en","ja","zh","fr","de","pt","id","es","th","fil"]
const NATIVE=["한국어","English","日本語","简体中文","Français","Deutsch","Português","Bahasa Indonesia","Español","ไทย","Filipino"]
const REGIONS=["KR","US","JP","CN","FR","GB","DE","BR","ID","MX","TH","PH"]
const DEFAULT_COUNTRY=[0,1,2,3,4,6,7,8,9,10,11]
const NATIONS=[
	["한국","미국","일본","중국","프랑스","영국","독일","브라질","인도네시아","멕시코","태국","필리핀"],
	["Korea","USA","Japan","China","France","UK","Germany","Brazil","Indonesia","Mexico","Thailand","Philippines"],
	["韓国","アメリカ","日本","中国","フランス","イギリス","ドイツ","ブラジル","インドネシア","メキシコ","タイ","フィリピン"],
	["韩国","美国","日本","中国","法国","英国","德国","巴西","印度尼西亚","墨西哥","泰国","菲律宾"],
	["Corée","États-Unis","Japon","Chine","France","Royaume-Uni","Allemagne","Brésil","Indonésie","Mexique","Thaïlande","Philippines"],
	["Korea","USA","Japan","China","Frankreich","Großbritannien","Deutschland","Brasilien","Indonesien","Mexiko","Thailand","Philippinen"],
	["Coreia","EUA","Japão","China","França","Reino Unido","Alemanha","Brasil","Indonésia","México","Tailândia","Filipinas"],
	["Korea","Amerika","Jepang","Tiongkok","Prancis","Inggris","Jerman","Brasil","Indonesia","Meksiko","Thailand","Filipina"],
	["Corea","EE. UU.","Japón","China","Francia","Reino Unido","Alemania","Brasil","Indonesia","México","Tailandia","Filipinas"],
	["เกาหลี","สหรัฐฯ","ญี่ปุ่น","จีน","ฝรั่งเศส","สหราชอาณาจักร","เยอรมนี","บราซิล","อินโดนีเซีย","เม็กซิโก","ไทย","ฟิลิปปินส์"],
	["Korea","USA","Japan","Tsina","Pransiya","UK","Alemanya","Brazil","Indonesia","Mexico","Thailand","Pilipinas"]]
# Use local placenames in each destination's own language.
const LOCAL_NAMES={
	2:{"Kyoto":"京都","Maple Trail":"紅葉の道","Tea house":"茶屋","Torii":"鳥居","Bamboo":"竹林","Golden hall":"金色の楼閣","Pagoda":"木造塔","Osaka":"大阪","Castle Park":"桜の城郭","Stall":"屋台","Arch bridge":"太鼓橋","Dotonbori":"道頓堀","Sakura":"桜並木","Osaka Castle":"大阪城","Sapporo":"札幌","Snow Festival":"雪まつり","Snowman":"雪だるま","Café":"カフェ","Snowpeak":"雪山","TV tower":"テレビ塔","Clock tower":"時計台","Nara":"奈良","Deer Park":"鹿の公園","Deer grove":"鹿の森","Maples":"紅葉庭園","Great Hall":"大仏殿","Yokohama":"横浜","Minato Mirai":"みなとみらい","Cruise":"遊覧船","Warehouse":"赤レンガ倉庫","Bay Bridge":"ベイブリッジ","Hotel":"港のホテル","Cosmo Wheel":"大観覧車","Naha":"那覇","Ryukyu Coast":"琉球の海","Fishing boat":"漁船","Palms":"ヤシ並木","Island gate":"守礼門","Beacon":"灯台","Shuri Castle":"首里城","Mt Fuji":"富士山","Lake & Bloom":"湖と桜","Lake cruise":"湖の遊覧船","Ryokan":"旅館","Fuji":"富士山","Tokyo":"東京","City Lights":"夜景","Shibuya":"渋谷","Gate":"浅草の門","Skytree":"スカイツリー","Shinjuku":"新宿","Tokyo Tower":"東京タワー"},
	3:{"Chengdu":"成都","Panda Garden":"熊猫花园","Bamboo":"竹林","Panda":"熊猫公园","Tea house":"茶馆","Lanterns":"锦里","Golden hall":"金阁","Suzhou":"苏州","Canal Town":"水乡","River skiff":"小船","Lotus":"荷花池","Canal house":"水乡民居","Pavilion":"湖心亭","Moon Bridge":"月桥","Xi'an":"西安","Old City":"古城墙","Rampart":"城墙","Terracotta":"兵马俑","Pagoda":"大雁塔","Bell tower":"钟楼","South Gate":"永宁门","Guilin":"桂林","Li River":"漓江","Raft":"竹筏","Riverside":"江边民居","Stone arch":"象鼻山","Karst hills":"群峰","Hangzhou":"杭州","West Lake":"西湖","Boat":"游船","Stone bridge":"断桥","Leifeng":"雷峰塔","Guangzhou":"广州","Pearl River":"珠江","Cruise":"游船","Flower park":"花城广场","River bridge":"珠江大桥","New town":"珠江新城","Canton Tower":"广州塔","Shanghai":"上海","Bund Lights":"外滩夜景","Ferry":"轮渡","The Bund":"外滩","Jin Mao":"金茂大厦","Pudong":"浦东","Oriental Pearl":"东方明珠","Beijing":"北京","Imperial Route":"皇城之路","Temple":"天坛","Watchtower":"城楼","Forbidden City":"紫禁城","Great Wall":"长城"},
	4:{"Lake Canal":"Canal","Skiff":"Barque","Pastel Row":"Rue pastel","Arch Bridge":"Pont en arc","Lookout":"Belvédère","Riviera":"Côte d’Azur","Palms":"Palmiers","Riviera Hotel":"Hôtel Riviera","Water Mirror":"Miroir d’eau","Fountain":"Fontaine","Tree Lane":"Allée","Arcade":"Arcades","Palace":"Palais","Timber House":"Colombages","Basilica":"Basilique","Vieux Port":"Vieux-Port","Sailboat":"Voilier","Beacon":"Phare","Marina":"Port","Mont Saint-Michel":"Mont-Saint-Michel","Abbey":"Abbaye","Blossoms":"Fleurs","Eiffel Tower":"Tour Eiffel"},
	5:{"Old Bridge":"Alte Brücke","Sailboat":"Segelboot","Tree Lane":"Allee","Timber House":"Fachwerk","Arcade":"Arkaden","Heidelberg Castle":"Schloss","Market Square":"Marktplatz","Musicians":"Stadtmusikanten","Garden":"Garten","Cargo Ship":"Frachter","Beacon":"Leuchtturm","Crane":"Kran","Docklands":"Speicher","Cruise":"Schiff","Palace":"Palast","Cologne":"Köln","Rhine":"Rhein","Bridge":"Brücke","Munich":"München","Fountain":"Brunnen","Chalet":"Berghütte","Clock Tower":"Uhrturm","Alps":"Alpen","Pines":"Kiefern","Snow Peak":"Schneeberg","Double Decker":"Doppeldecker","Brandenburg":"Brandenburger Tor"},
	6:{"Old Town":"Centro histórico","Palms":"Palmeiras","Garden":"Jardim","Pastel Row":"Casario","Old Quarter":"Centro","Chapel":"Capela","Reef Port":"Porto","Fishing Boat":"Barco","Docklands":"Armazéns","Reef Bridge":"Ponte","Amazon":"Amazônia","Rainforest":"Floresta","Fountain":"Fonte","Amazon Theatre":"Teatro Amazonas","Cathedral":"Catedral","Museum":"Museu","Congress":"Congresso","Skiff":"Jangada","Peaks":"Montes","Iguaçu Falls":"Cataratas","City Center":"Centro","Skyline":"Arranha-céu","Sugarloaf":"Pão de Açúcar","Sailboat":"Veleiro","Parasols":"Guarda-sóis","Cable Car":"Bondinho"},
	7:{"Rice Terraces":"Sawah","Palms":"Palem","Garden":"Taman","Café":"Kafe","Sailboat":"Perahu","Parasols":"Payung","Heroes Port":"Pelabuhan","Submarine":"Kapal selam","Beacon":"Mercusuar","City Center":"Pusat kota","Monument":"Tugu","Rainbow Village":"Kampung Pelangi","Pastel Row":"Rumah pastel","Bamboo":"Bambu","Fountain":"Air mancur","Skyline":"Pencakar langit"},
	8:{"Color Hills":"Cerros","Cacti":"Cactus","Garden":"Jardín","Old Quarter":"Centro","Rainbow Village":"Casas de colores","Tile Street":"Azulejos","Fountain":"Fuente","Pastel Row":"Calle pastel","Puebla":"Catedral","Palms":"Palmeras","Arcade":"Arcada","Twin Spires":"Torres","Palace":"Palacio","Caribbean":"Caribe","Sailboat":"Velero","Parasols":"Sombrillas","Resort":"Hotel","Lagoon":"Laguna","Rainforest":"Selva","Columns":"Columnas","Mexico City":"Ciudad de México","Independence":"Independencia","City Center":"Centro"},
	9:{"Chiang Mai":"เชียงใหม่","Golden Temple":"วัดทอง","Garden":"สวน","Bamboo":"ป่าไผ่","Thai House":"เรือนไทย","Sala":"ศาลา","Chedi":"เจดีย์ทอง","Chiang Rai":"เชียงราย","White Temple":"วัดร่องขุ่น","Lotus":"สระบัว","Arch Bridge":"สะพาน","Sukhothai":"สุโขทัย","Lotus Lake":"สระบัว","Skiff":"แพ","Stupa":"เจดีย์อิฐ","Ruins":"โบราณสถาน","Krabi":"กระบี่","Andaman":"อันดามัน","Longtail":"เรือหางยาว","Parasols":"ร่มชายหาด","Palms":"ต้นปาล์ม","Cliffs":"หน้าผา","Phuket":"ภูเก็ต","Old Town":"เมืองเก่า","Café":"คาเฟ่","Old Quarter":"ย่านเก่า","Pastel Row":"ตึกสีสัน","Pattaya":"พัทยา","Resort Bay":"อ่าวพัทยา","Sailboat":"เรือใบ","City Center":"ใจกลางเมือง","Resort":"รีสอร์ต","Ayutthaya":"อยุธยา","Old Capital":"กรุงเก่า","Rampart":"กำแพง","Royal Temple":"วัดหลวง","Bangkok":"กรุงเทพฯ","Wat Arun":"วัดอรุณ"},
	10:{"Old Town":"Lumang bayan","Garden":"Hardin","Old Quarter":"Lumang bayan","Chapel":"Kapilya","Pine Hills":"Burol ng pino","Pines":"Pino","Café":"Kapihan","Pastel Row":"Makulay na daan","Rainbow Village":"Bahaghari","Palms":"Niyog","Rainforest":"Gubat","Rampart":"Pader","Belfry":"Kampanaryo","Parasols":"Payong","Lagoon":"Lawa","Mt Apo":"Bundok Apo","Orchard":"Prutasan","Mount Apo":"Bundok Apo","Manila":"Maynila","Manila Cathedral":"Katedral"}
}
const Words=preload("res://game/words.gd")
const SpiritWords=preload("res://game/spirit_words.gd")

static func defaults(locale):
	var pieces=locale.split("@")[0].split(".")[0].replace("-","_").split("_")
	var code=pieces[0].to_lower()
	if code=="in":code="id"
	if code=="tl":code="fil"
	var lang=CODES.find(code)
	var region=-1
	for i in range(1,pieces.size()):
		if pieces[i].length()==2:
			region=REGIONS.find(pieces[i].to_upper())
			break
	if region<0:region=DEFAULT_COUNTRY[lang] if lang>=0 else 0
	if lang<0:lang=1
	return [lang,region]

static func translate(pair,lang):
	if lang<2:return pair[lang]
	var key=pair[1]
	var index=NATIONS[1].find(key)
	if index!=-1:return NATIONS[lang][index]
	if Words.PACK.has(key):return Words.PACK[key][lang-2]
	if SpiritWords.PACK.has(key):return SpiritWords.PACK[key][lang-2]
	return LOCAL_NAMES.get(lang,{}).get(key,key)
