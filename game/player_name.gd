extends Node
## The name and first gift are saved together on the same local profile.
const BLUE="12365c"
const CREAM="fff7cd"
const HEIGHT=674
var ui
var game
var d
var field
var note
var card
var first=false
var nick_font=FontVariation.new()

func setup(parent):
	ui=parent
	game=ui.game
	d=ui.d
	nick_font.base_font=ui.LATIN
	nick_font.fallbacks=[ui.KO,ui.JP,ui.SC,ui.TH]
	# Generated names seldom repeat. Keep only the most recent measurements.
	nick_font.set_cache_capacity(4,1)

func _ready():
	set_process(false)

func t(ko,en):
	return game.text([ko,en])

func plate(parent,y,beside=false):
	var title=d.nickname if d.nickname!="" else t("닉네임 설정","Set nickname")
	var font=nick_font if d.nickname!="" else ui.typeface(title)
	var fs=34 if beside else 28
	var wide=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var leading=53 if beside else 13
	var w=clampf(wide+leading+73,256 if beside else 185,488 if beside else 327)
	var h=65 if beside else 46
	var p=ui.group(parent,74 if beside else (720-w)/2,y,w,h)
	p.name="PlayerName"
	ui.panel(p,0,0,w,h,"10365bed",h/2,"ffde84",3,3)
	var text=ui.label(p,title,leading,0,w-leading-51,h,fs,CREAM)
	text.add_theme_font_override("font",font)
	text.add_theme_font_size_override("font_size",clampi(floori(fs*(w-leading-59)/maxf(wide,1)),10,fs))
	# Pencil beside the name is part of the same touch target.
	var pencil=ui.group(p,w-31,h/2,11,28)
	pencil.rotation=0.68
	ui.panel(pencil,-5,-14,10,23,"ffca43",3)
	ui.panel(pencil,-5,-14,10,6,"ff8972",2)
	ui.panel(pencil,-5,-9,10,3,"fff6dc",1)
	var tip=Polygon2D.new()
	tip.polygon=PackedVector2Array([Vector2(-5,8),Vector2(5,8),Vector2(0,15)])
	tip.color=Color(CREAM)
	pencil.add_child(tip)
	ui.hit(p,0,-4,w,h+8,edit,p)

func is_editing():
	return is_instance_valid(field) and field.is_inside_tree()

func edit(onboarding=false,draft=""):
	if is_editing() or ui.busy or ui.pilot.active:return
	if onboarding:
		if d.intro!=game.Intro.REWARD:return
	elif ui.modal!="" or d.intro!=game.Intro.DONE:return
	first=onboarding
	var paid=d.nickname!=""
	var title=t("닉네임 변경","Change nickname") if paid else t("닉네임 설정","Set nickname")
	card=ui.dialog("intro" if first else "nickname",title,HEIGHT,not first)
	ui.panel(card,33,146,558,166,"a4e7e3",28,"42bdc4",3)
	ui.icon(card,ui.portrait(d.companion),43,140,169)
	ui.label(card,t("어떻게 불러 드릴까요?","What should we call you?"),213,158,356,70,32,BLUE)
	var price=ui.market.won(ui.market.shop.price("rename",0))
	var sub=t("테스트 결제","Test purchase")+"  ·  "+price if paid else t("무료","Free")
	if first:sub+="  ·  "+t("윷","Throws")+"  +"+str(game.INTRO_GIFT)
	ui.label(card,sub,213,227,356,60,31,"006668")
	ui.panel(card,38,335,548,107,"ffffff",27,"067f9c",4,3)
	field=ui.place(card,LineEdit.new(),52,342,520,93)
	field.mouse_filter=Control.MOUSE_FILTER_STOP
	field.max_length=game.NAME_LIMIT
	field.alignment=HORIZONTAL_ALIGNMENT_CENTER
	field.select_all_on_focus=true
	field.virtual_keyboard_enabled=true
	field.text=draft if draft!="" else (d.nickname if paid else game.suggested_name())
	field.placeholder_text=t("닉네임 입력","Enter a nickname")
	field.accessibility_name=field.placeholder_text
	field.add_theme_font_override("font",nick_font)
	field.add_theme_font_size_override("font_size",38)
	for style in ["normal","focus"]:field.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	for k in ["font_color","caret_color"]:field.add_theme_color_override(k,Color(BLUE))
	field.add_theme_color_override("font_placeholder_color",Color("63849b"))
	field.add_theme_color_override("selection_color",Color("91e4eb"))
	field.add_theme_color_override("font_selected_color",Color(BLUE))
	note=ui.label(card,t("영문·숫자만  ·  1~20자","1–20 characters · A–Z, a–z, 0–9"),26,450,572,55,27,BLUE)
	field.text_changed.connect(fit_text)
	fit_text(field.text)
	field.text_submitted.connect(func(_value):submit())
	var caption=t("선물 받기","Claim gift") if first else t("저장","Save")
	if paid:caption=price
	ui.action(card,t("추천","Suggest"),36,528,195,102,suggest,"blue",32)
	ui.action(card,caption,241,528,347,102,submit,"orange" if paid else "green",36,6 if first else -1)
	if OS.has_feature("mobile") and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		card.tree_exiting.connect(stop_keyboard,CONNECT_ONE_SHOT)
		set_process(true)

func fit_text(value):
	note.add_theme_color_override("font_color",Color(BLUE))
	var wide=nick_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,38).x
	field.add_theme_font_size_override("font_size",clampi(floori(38*494.0/maxf(1,wide)),19,38))

func suggest():
	field.text=game.suggested_name(field.text)
	fit_text(field.text)
	field.caret_column=field.text.length()

func _process(_delta):
	if not is_editing():return
	var pixels=DisplayServer.virtual_keyboard_get_height()
	if pixels<=0 and not field.has_focus():return
	var screen=DisplayServer.window_get_size()
	var bottom=ui.H*(1.0-float(maxi(0,pixels))/maxi(1,screen.y))
	var factor=clampf((bottom-ui.top-48)/HEIGHT,0.5,1.0)
	card.pivot_offset=Vector2(312,0)
	card.scale=Vector2.ONE*factor
	card.position.y=ui.top+29

func stop_keyboard():
	set_process(false)
	DisplayServer.virtual_keyboard_hide()

func submit():
	if not is_editing():return
	var value=field.text
	if not game.valid_name(value):
		note.add_theme_color_override("font_color",Color("b52932"))
		field.grab_focus()
		return
	if first:
		if game.claim_intro(value):ui.welcome.finish()
	elif value==d.nickname:
		ui.dismiss()
	elif d.nickname!="":
		ui.market.checkout("rename",value)
	elif game.set_first_name(value):
		ui.show_page(ui.section)
		ui.sfx("spark")
