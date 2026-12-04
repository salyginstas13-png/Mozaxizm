repeat task.wait() until game:IsLoaded()

local Svc={
	Players=game:GetService("Players"),
	RunService=game:GetService("RunService"),
	Lighting=game:GetService("Lighting"),
	MarketplaceService=game:GetService("MarketplaceService"),
	HttpService=game:GetService("HttpService"),
	UserInputService=game:GetService("UserInputService"),
	ReplicatedStorage=game:GetService("ReplicatedStorage"),
	ProximityPromptService=game:GetService("ProximityPromptService"),
	ContentProvider=game:GetService("ContentProvider"),
	SoundService=game:GetService("SoundService"),
	Stats=game:GetService("Stats"),
	CoreGui=game:GetService("CoreGui")
}

repeat task.wait() until Svc.Players.LocalPlayer
local LocalPlayer=Svc.Players.LocalPlayer

pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_ThirdPersonCam") end)
pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_NoclipCamSync") end)
pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_AntiSpectateRestore") end)
pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_AspectRatio") end)

local Fn={}
local Gui={}
local Cache={
	Connections={},
	Threads={},
	DefusalWeapons={},
	OrigRecoilAttrs=setmetatable({},{__mode="k"}),
	OrigRecoilVals=setmetatable({},{__mode="k"}),
	OrigPromptHold=setmetatable({},{__mode="k"}),
	OrigBombAttrs=setmetatable({},{__mode="k"}),
	OrigBombVals=setmetatable({},{__mode="k"}),
	HiddenSmokeParticles=setmetatable({},{__mode="k"}),
	HiddenSmokeParts=setmetatable({},{__mode="k"}),
	OrigSelfPartProps=setmetatable({},{__mode="k"}),
	OrigSpecialMeshTex=setmetatable({},{__mode="k"}),
	OrigDecalTrans=setmetatable({},{__mode="k"}),
	StashedClothingAndApps={},
	OrigCharTrans=setmetatable({},{__mode="k"}),
	EspBoxPool={},
	HiddenRivalsCrosshairs=setmetatable({},{__mode="k"}),
	PlayerLines={},
	NoclipOrigCollide=setmetatable({},{__mode="k"}),
	lastDamagedByMe={},
	EnemyLastHp={},
	EnemyDeathSoundPlayed={},
	LocalToolConns={},
	ViewmodelConns={},
	PreloadedSoundTemplates={},
	hookedHitRemotes=setmetatable({},{__mode="k"}),
	PlayerConns={},
	DisabledPostEffects={},
	MemoryConfigs={}
}

function Fn.safeHttpGet(url,timeoutSec)
	local limit=timeoutSec or 3.5
	local done,result=false,nil

	task.spawn(function()
		local ok,res=pcall(function() return game:HttpGet(url) end)
		if ok and type(res)=="string" and #res>50 then
			result=res
			done=true
			return
		end
		local req=(type(request)=="function" and request) or (type(http_request)=="function" and http_request) or (syn and syn.request)
		if req then
			local ok2,r=pcall(req,{Url=url,Method="GET"})
			if ok2 and type(r)=="table" and type(r.Body)=="string" and #r.Body>50 then
				result=r.Body
			end
		end
		done=true
	end)

	local startT=os.clock()
	while not done and (os.clock()-startT)<limit do
		task.wait(0.05)
	end
	return result
end

local WindUI=nil
for _,u in ipairs({
	"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
	"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
	"https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua"
}) do
	local body=Fn.safeHttpGet(u,3.5)
	if body and #body>5000 and not body:find("404: Not Found") then
		local fn=loadstring(body)
		if fn then
			local okRun,lib=pcall(fn)
			if okRun and type(lib)=="table" then
				WindUI=lib
				break
			end
		end
	end
end
if not WindUI then return end

local DEFAULT_WHITE=Color3.fromRGB(255,255,255)
local InitialClockTime=Svc.Lighting.ClockTime

local State={
	SilentAim=false,SilentTeamCheck=true,SilentMode="Head",HitChance=100,ShowCircle=false,CircleColor=DEFAULT_WHITE,CircleFill=14,CircleRadius=100,NoRecoil=false,
	EspBox=false,EspTeamCheck=true,EspBoxColor=DEFAULT_WHITE,ShowNicknameEsp=true,ShowHpEsp=true,ShowGunEsp=true,ShowDistanceEsp=true,TextEspColor=DEFAULT_WHITE,
	SelfChams=false,SelfChamsStyle="Neon",SelfChamsColor=DEFAULT_WHITE,
	ChinaHat=false,ChinaHatColor=DEFAULT_WHITE,ChinaHatTransparency=35,
	LandingCircle=false,LandingCircleColor=DEFAULT_WHITE,
	TrailEnabled=false,TrailColor=DEFAULT_WHITE,
	Lines=false,LinesColor=DEFAULT_WHITE,LinesDistance=100,
	TimeOfDay=math.clamp(math.floor(InitialClockTime+0.5),0,24),
	FpsBoost=false,PingOpt=false,Spinbot=false,SpinSpeed=50,ThirdPerson=false,NoFreeze=false,AntiSpectate=false,
	InvisSmoke=false,AspectRatio=false,AspectRatioValue=0.75,InstantPlanting=false,InstantDefuse=false,
	AutoWin=false,AutoWinType="Rage",
	CustomCrosshair=false,SpinCustomCrosshair=false,CustomChColor=DEFAULT_WHITE,CustomChSize=13,CustomChSpeed=8,CustomChThick=3,
	WalkSpeed=16,JumpPower=50,FlySpeed=50,FlyEnabled=false,InfiniteJump=false,NoclipEnabled=false,
	SoundsType="Hitsound",Hitsounds=false,HitsoundType="Neverlose",SoundVolume=3,
	ThemeColor=DEFAULT_WHITE,Language="Русский"
}

local UI={}
local Runtime={
	Unloaded=false,isLoadingConfig=false,timeChangedByUser=false,infiniteYieldInjected=false,
	ScriptStartTick=tick(),isApplyingTheme=false,
	PlaceNameText=game.Name,PlaceOnlineText="...",
	currentFps=60,frameCounter=0,lastFpsClock=tick(),
	AntiSpecSavedCF=nil,
	ChinaHatPart=nil,ChinaHatMesh=nil,ChinaHatWeld=nil,
	TrailInst=nil,TrailAtt0=nil,TrailAtt1=nil,
	OrigCamMode=LocalPlayer.CameraMode,OrigCamMin=LocalPlayer.CameraMinZoomDistance,OrigCamMax=LocalPlayer.CameraMaxZoomDistance,
	wasNoclipActive=false,wasFlyingActive=false,LastJumpBoostClock=0,
	CurrentTarget=nil,CurrentTargetPart=nil,CurrentTargetDist=0,
	aimbotThread=nil,autoWinThread=nil,hitRollSuccess=true,lastHitRollClock=0,lastRolledTarget=nil,lastWeaponFireClock=0,lastHitsoundClock=0,
	isFiringInput=false,LastLocalKills=0,LastLocalDamage=0,
	FpsDescConn=nil,PingLoopThread=nil,
	ConfigFolder="Litvin_Configs",SelectedConfigName="default",InputConfigName="default"
}

local function trackConn(c) if c then table.insert(Cache.Connections,c) end return c end
local function trackThread(fn) local t=task.spawn(fn) table.insert(Cache.Threads,t) return t end

local Languages={
	["Русский"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Player="Player",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="Ник",Age="Возраст аккаунта",Days="дн.",Injector="Инжектор",
		PlaceName="Плейс",PlaceOnline="Онлайн плейса",ServerOnline="Онлайн сервера",
		FpsLabel="FPS",PingLabel="Пинг",Ms="мс",
		Release="Релиз: 1 декабря",Stealer="Нет стиллера",Status="Статус: Defusal Safe",
		SilentAim="Aimbot",SilentTeamCheck="Aimbot Team Check",SilentMode="Aimbot Mode",HitChance="Hit Chance",
		ShowCircle="Show Aimbot Circle",CircleColor="Aimbot Circle Color",CircleFill="Сила заливки круга",CircleSize="Размер круга",NoRecoil="No Recoil",
		EspBox="Esp Box",EspTeamCheck="Esp Team Check",EspBoxColor="Esp Box Color",ShowNicknameEsp="Show Nickname Esp",ShowHpEsp="Show Hp Esp",ShowGunEsp="Show Gun Esp",ShowDistanceEsp="Show Distance Esp",TextEspColor="Text Esp Color",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		ChinaHat="China Hat",ChinaHatColor="China Hat Color",ChinaHatTransparency="China Hat Transparency",
		LandingCircle="Landing Circle",LandingCircleColor="Landing Circle Color",
		Trail="Trail",TrailColor="Trail Color",
		Lines="Lines",LinesColor="Lines Color",LinesDistance="Дистанция линий",
		TimeOfDay="Время суток",FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",ThirdPerson="Third Person",NoFreeze="No Freeze",AntiSpectate="Anti Spectate",
		InvisSmoke="Invis Smoke",AspectRatio="Aspect Ratio",AspectRatioValue="Значение Aspect Ratio",
		InstantPlanting="Instant Planting",InstantDefuse="Instant Defuse",AutoWin="Auto Win",AutoWinType="Auto Win Type",InfiniteYield="Infinite Yield",
		CustomCrosshair="Custom Crosshair",SpinCustomCrosshair="Spin Custom Crosshair",CustomChColor="Цвет кастомного прицела",CustomChSize="Размер кастомного прицела",CustomChSpeed="Скорость вращения прицела",CustomChThick="Жирность кастомного прицела",
		WalkSpeed="Walk Speed",JumpPower="Jump Power",FlySpeed="Fly Speed",Fly="Fly",InfiniteJump="Infinite Jump",Noclip="Noclip",
		SoundsType="Sounds Type",HitsoundType="Выбор звука",SoundVolume="Громкость звуков",
		LangTitle="Язык / Language",ConfigName="Название конфига",
		SelectConfig="Выбор конфига",SaveCfg="Сохранить конфиг",LoadCfg="Загрузить конфиг",
		DeleteCfg="Удалить конфиг",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield уже заинжекчен",IYDone="Infinite Yield успешно заинжекчен"
	},
	["English"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Player="Player",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="Nickname",Age="Account Age",Days="days",Injector="Executor",
		PlaceName="Place",PlaceOnline="Place Online",ServerOnline="Server Online",
		FpsLabel="FPS",PingLabel="Ping",Ms="ms",
		Release="Release: December 1",Stealer="No Stealer",Status="Status: Defusal Safe",
		SilentAim="Aimbot",SilentTeamCheck="Aimbot Team Check",SilentMode="Aimbot Mode",HitChance="Hit Chance",
		ShowCircle="Show Aimbot Circle",CircleColor="Aimbot Circle Color",CircleFill="Circle Fill Opacity",CircleSize="Circle Size",NoRecoil="No Recoil",
		EspBox="Esp Box",EspTeamCheck="Esp Team Check",EspBoxColor="Esp Box Color",ShowNicknameEsp="Show Nickname Esp",ShowHpEsp="Show Hp Esp",ShowGunEsp="Show Gun Esp",ShowDistanceEsp="Show Distance Esp",TextEspColor="Text Esp Color",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		ChinaHat="China Hat",ChinaHatColor="China Hat Color",ChinaHatTransparency="China Hat Transparency",
		LandingCircle="Landing Circle",LandingCircleColor="Landing Circle Color",
		Trail="Trail",TrailColor="Trail Color",
		Lines="Lines",LinesColor="Lines Color",LinesDistance="Lines Distance",
		TimeOfDay="Time of Day",FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",ThirdPerson="Third Person",NoFreeze="No Freeze",AntiSpectate="Anti Spectate",
		InvisSmoke="Invis Smoke",AspectRatio="Aspect Ratio",AspectRatioValue="Aspect Ratio Value",
		InstantPlanting="Instant Planting",InstantDefuse="Instant Defuse",AutoWin="Auto Win",AutoWinType="Auto Win Type",InfiniteYield="Infinite Yield",
		CustomCrosshair="Custom Crosshair",SpinCustomCrosshair="Spin Custom Crosshair",CustomChColor="Custom Crosshair Color",CustomChSize="Custom Crosshair Size",CustomChSpeed="Custom Crosshair Speed",CustomChThick="Custom Crosshair Thickness",
		WalkSpeed="Walk Speed",JumpPower="Jump Power",FlySpeed="Fly Speed",Fly="Fly",InfiniteJump="Infinite Jump",Noclip="Noclip",
		SoundsType="Sounds Type",HitsoundType="Sound Type",SoundVolume="Sound Volume",
		LangTitle="Language",ConfigName="Config Name",
		SelectConfig="Select Config",SaveCfg="Save Config",LoadCfg="Load Config",
		DeleteCfg="Delete Config",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield is already injected",IYDone="Infinite Yield injected"
	},
	["العربية"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Player="Player",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="الاسم",Age="عمر الحساب",Days="يوم",Injector="الحاقن",
		PlaceName="الماب",PlaceOnline="المتصلون بالماب",ServerOnline="متصلو السيرفر",
		FpsLabel="FPS",PingLabel="البنق",Ms="ms",
		Release="الإصدار: 1 ديسمبر",Stealer="بدون ستيلر",Status="الحالة: Defusal Safe",
		SilentAim="Aimbot",SilentTeamCheck="Aimbot Team Check",SilentMode="Aimbot Mode",HitChance="Hit Chance",
		ShowCircle="Show Aimbot Circle",CircleColor="Aimbot Circle Color",CircleFill="قوة لون الدائرة",CircleSize="حجم الدائرة",NoRecoil="No Recoil",
		EspBox="Esp Box",EspTeamCheck="Esp Team Check",EspBoxColor="Esp Box Color",ShowNicknameEsp="Show Nickname Esp",ShowHpEsp="Show Hp Esp",ShowGunEsp="Show Gun Esp",ShowDistanceEsp="Show Distance Esp",TextEspColor="Text Esp Color",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		ChinaHat="China Hat",ChinaHatColor="China Hat Color",ChinaHatTransparency="China Hat Transparency",
		LandingCircle="Landing Circle",LandingCircleColor="Landing Circle Color",
		Trail="Trail",TrailColor="Trail Color",
		Lines="Lines",LinesColor="Lines Color",LinesDistance="مسافة الخطوط",
		TimeOfDay="وقت اليوم",FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",ThirdPerson="Third Person",NoFreeze="No Freeze",AntiSpectate="Anti Spectate",
		InvisSmoke="Invis Smoke",AspectRatio="Aspect Ratio",AspectRatioValue="Aspect Ratio Value",
		InstantPlanting="Instant Planting",InstantDefuse="Instant Defuse",AutoWin="Auto Win",AutoWinType="Auto Win Type",InfiniteYield="Infinite Yield",
		CustomCrosshair="Custom Crosshair",SpinCustomCrosshair="Spin Custom Crosshair",CustomChColor="لون المؤشر المخصص",CustomChSize="حجم المؤشر المخصص",CustomChSpeed="سرعة دوران المؤشر",CustomChThick="سمك المؤشر المخصص",
		WalkSpeed="Walk Speed",JumpPower="Jump Power",FlySpeed="Fly Speed",Fly="Fly",InfiniteJump="Infinite Jump",Noclip="Noclip",
		SoundsType="Sounds Type",HitsoundType="نوع الصوت",SoundVolume="مستوى الصوت",
		LangTitle="اللغة / Language",ConfigName="اسم الكونفق",
		SelectConfig="اختر الكونفق",SaveCfg="حفظ الكونفق",LoadCfg="تحميل الكونفق",
		DeleteCfg="حذف الكونفق",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="تم حقن Infinite Yield مسبقاً",IYDone="تم حقن Infinite Yield"
	},
	["中文"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Player="Player",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="昵称",Age="账号天数",Days="天",Injector="注入器",
		PlaceName="游戏名称",PlaceOnline="游戏在线",ServerOnline="服务器在线",
		FpsLabel="FPS",PingLabel="延迟",Ms="ms",
		Release="发布日期: 12月1日",Stealer="无盗号木马",Status="状态: Defusal Safe",
		SilentAim="Aimbot",SilentTeamCheck="Aimbot Team Check",SilentMode="Aimbot Mode",HitChance="Hit Chance",
		ShowCircle="Show Aimbot Circle",CircleColor="Aimbot Circle Color",CircleFill="圆圈填充强度",CircleSize="圆圈大小",NoRecoil="No Recoil",
		EspBox="Esp Box",EspTeamCheck="Esp Team Check",EspBoxColor="Esp Box Color",ShowNicknameEsp="Show Nickname Esp",ShowHpEsp="Show Hp Esp",ShowGunEsp="Show Gun Esp",ShowDistanceEsp="Show Distance Esp",TextEspColor="Text Esp Color",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		ChinaHat="China Hat",ChinaHatColor="China Hat Color",ChinaHatTransparency="China Hat Transparency",
		LandingCircle="Landing Circle",LandingCircleColor="Landing Circle Color",
		Trail="Trail",TrailColor="Trail Color",
		Lines="Lines",LinesColor="Lines Color",LinesDistance="射线显示距离",
		TimeOfDay="时间调节",FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",ThirdPerson="Third Person",NoFreeze="No Freeze",AntiSpectate="Anti Spectate",
		InvisSmoke="Invis Smoke",AspectRatio="Aspect Ratio",AspectRatioValue="Aspect Ratio Value",
		InstantPlanting="Instant Planting",InstantDefuse="Instant Defuse",AutoWin="Auto Win",AutoWinType="Auto Win Type",InfiniteYield="Infinite Yield",
		CustomCrosshair="Custom Crosshair",SpinCustomCrosshair="Spin Custom Crosshair",CustomChColor="自定义准星颜色",CustomChSize="自定义准星大小",CustomChSpeed="自定义准星转速",CustomChThick="自定义准星粗细",
		WalkSpeed="Walk Speed",JumpPower="Jump Power",FlySpeed="Fly Speed",Fly="Fly",InfiniteJump="Infinite Jump",Noclip="Noclip",
		SoundsType="Sounds Type",HitsoundType="音效选择",SoundVolume="音效音量",
		LangTitle="语言 / Language",ConfigName="配置名称",
		SelectConfig="选择配置",SaveCfg="保存配置",LoadCfg="加载配置",
		DeleteCfg="删除配置",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield 已经注入过了",IYDone="Infinite Yield 注入成功"
	},
	["한국어"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Player="Player",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="닉네임",Age="계정 일수",Days="일",Injector="인젝터",
		PlaceName="플레이스",PlaceOnline="전체 동접",ServerOnline="서버 인원",
		FpsLabel="FPS",PingLabel="핑",Ms="ms",
		Release="출시: 12월 1일",Stealer="스틸러 없음",Status="상태: Defusal Safe",
		SilentAim="Aimbot",SilentTeamCheck="Aimbot Team Check",SilentMode="Aimbot Mode",HitChance="Hit Chance",
		ShowCircle="Show Aimbot Circle",CircleColor="Aimbot Circle Color",CircleFill="원 내부 색상 강도",CircleSize="원 크기",NoRecoil="No Recoil",
		EspBox="Esp Box",EspTeamCheck="Esp Team Check",EspBoxColor="Esp Box Color",ShowNicknameEsp="Show Nickname Esp",ShowHpEsp="Show Hp Esp",ShowGunEsp="Show Gun Esp",ShowDistanceEsp="Show Distance Esp",TextEspColor="Text Esp Color",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		ChinaHat="China Hat",ChinaHatColor="China Hat Color",ChinaHatTransparency="China Hat Transparency",
		LandingCircle="Landing Circle",LandingCircleColor="Landing Circle Color",
		Trail="Trail",TrailColor="Trail Color",
		Lines="Lines",LinesColor="Lines Color",LinesDistance="라인 표시 거리",
		TimeOfDay="시간 조절",FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",ThirdPerson="Third Person",NoFreeze="No Freeze",AntiSpectate="Anti Spectate",
		InvisSmoke="Invis Smoke",AspectRatio="Aspect Ratio",AspectRatioValue="Aspect Ratio Value",
		InstantPlanting="Instant Planting",InstantDefuse="Instant Defuse",AutoWin="Auto Win",AutoWinType="Auto Win Type",InfiniteYield="Infinite Yield",
		CustomCrosshair="Custom Crosshair",SpinCustomCrosshair="Spin Custom Crosshair",CustomChColor="커스텀 조준선 색상",CustomChSize="커스텀 조준선 크기",CustomChSpeed="커스텀 조준선 회전 속도",CustomChThick="커스텀 조준선 굵기",
		WalkSpeed="Walk Speed",JumpPower="Jump Power",FlySpeed="Fly Speed",Fly="Fly",InfiniteJump="Infinite Jump",Noclip="Noclip",
		SoundsType="Sounds Type",HitsoundType="사운드 선택",SoundVolume="사운드 볼륨",
		LangTitle="언어 / Language",ConfigName="컨피그 이름",
		SelectConfig="컨피그 선택",SaveCfg="컨피그 저장",LoadCfg="컨피그 불러오기",
		DeleteCfg="컨피그 삭제",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield가 이미 인젝션되었습니다",IYDone="Infinite Yield 인젝션 완료"
	}
}

local function L(key)
	local pack=Languages[State.Language] or Languages["Русский"]
	return pack[key] or Languages["English"][key] or key
end

function Fn.isDefaultWhite(col) return col.R>0.94 and col.G>0.94 and col.B>0.94 end
function Fn.colorsEqual(a,b) return a and b and math.abs(a.R-b.R)<0.01 and math.abs(a.G-b.G)<0.01 and math.abs(a.B-b.B)<0.01 end

local guiParent=Svc.CoreGui
if type(gethui)=="function" then
	local okH,resH=pcall(gethui)
	if okH and typeof(resH)=="Instance" then guiParent=resH end
end

function Fn.styleOpenPillButton()
	pcall(function()
		for _,gui in ipairs(guiParent:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Name:lower():find("windui") then
				for _,obj in ipairs(gui:GetDescendants()) do
					if obj:IsA("TextLabel") and obj.Text=="Litvin" then
						local pill=obj.Parent
						while pill and pill~=gui do
							if (pill:IsA("Frame") or pill:IsA("TextButton") or pill:IsA("ImageButton") or pill:IsA("CanvasGroup"))
								and pill.AbsoluteSize.Y>18 and pill.AbsoluteSize.Y<=56
								and pill.AbsoluteSize.X>60 and pill.AbsoluteSize.X<=260 then
								if pill.BackgroundTransparency<0.95 then
									pill.BackgroundColor3=Color3.fromRGB(14,14,17)
									pill.BackgroundTransparency=0.06
								end
								local corner=pill:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",pill)
								corner.CornerRadius=UDim.new(1,0)
								local st=pill:FindFirstChildOfClass("UIStroke")
								if st then
									st.Color=Fn.isDefaultWhite(State.ThemeColor) and Color3.fromRGB(58,58,68) or State.ThemeColor
									st.Thickness=1.3
								end
								for _,sub in ipairs(pill:GetDescendants()) do
									if sub:IsA("UICorner") then sub.CornerRadius=UDim.new(1,0)
									elseif (sub:IsA("Frame") or sub:IsA("TextButton") or sub:IsA("ImageButton") or sub:IsA("CanvasGroup"))
										and sub.BackgroundTransparency<0.95 and sub.Name~="Divider" and sub.AbsoluteSize.X>10 then
										sub.BackgroundColor3=Color3.fromRGB(14,14,17)
									elseif sub:IsA("ImageLabel") then sub.ImageColor3=State.ThemeColor end
								end
							end
							pill=pill.Parent
						end
					end
				end
			end
		end
	end)
end

function Fn.applyWindTheme(accentCol)
	if Runtime.isApplyingTheme or typeof(accentCol)~="Color3" then return end
	Runtime.isApplyingTheme=true
	State.ThemeColor=accentCol
	local outlineCol=Fn.isDefaultWhite(accentCol) and Color3.fromRGB(58,58,68) or accentCol
	pcall(function()
		WindUI:AddTheme({
			Name="LitvinDark",Accent=accentCol,Dialog=Color3.fromRGB(20,20,24),Outline=outlineCol,
			Text=Color3.fromRGB(245,245,248),Placeholder=Color3.fromRGB(145,145,155),
			Background=Color3.fromRGB(14,14,17),Button=Color3.fromRGB(32,32,38),Icon=accentCol
		})
		WindUI:SetTheme("LitvinDark")
	end)
	Fn.styleOpenPillButton()
	Runtime.isApplyingTheme=false
end

Fn.applyWindTheme(State.ThemeColor)

local Window=WindUI:CreateWindow({
	Title="Litvin",
	SubTitle="Universal",
	Author="Universal",
	Icon="zap",
	Folder="Litvin",
	Size=UDim2.fromOffset(600,420),
	Transparent=true,
	Theme="LitvinDark",
	SideBarWidth=165,
	HideSearchBar=true,
	ScrollBarEnabled=true
})

pcall(function()
	Window:EditOpenButton({
		Title="Litvin",Icon="zap",CornerRadius=UDim.new(1,0),StrokeThickness=1.3,
		Color=ColorSequence.new(Color3.fromRGB(14,14,17),Color3.fromRGB(14,14,17)),
		OnlyMobile=false,Enabled=true,Draggable=true
	})
end)

trackThread(function()
	for _=1,6 do Fn.styleOpenPillButton() task.wait(0.25) end
end)

local ExecutorName="Unknown"
pcall(function()
	if type(identifyexecutor)=="function" then ExecutorName=tostring(identifyexecutor())
	elseif type(getexecutorname)=="function" then ExecutorName=tostring(getexecutorname()) end
end)

trackThread(function()
	task.wait(0.3)
	pcall(function()
		local info=Svc.MarketplaceService:GetProductInfo(game.PlaceId)
		if type(info)=="table" and info.Name then Runtime.PlaceNameText=tostring(info.Name) end
	end)
	local body=Fn.safeHttpGet("https://games.roblox.com/v1/games?universeIds="..tostring(game.GameId),2.5)
	if body then
		local okJ,dec=pcall(function() return Svc.HttpService:JSONDecode(body) end)
		if okJ and type(dec)=="table" and type(dec.data)=="table" and dec.data[1] and dec.data[1].playing then
			Runtime.PlaceOnlineText=tostring(dec.data[1].playing)
			return
		end
	end
	Runtime.PlaceOnlineText=tostring(#Svc.Players:GetPlayers())
end)

UI.TabMain=Window:Tab({Title=L("Main"),Icon="house"})
UI.TabCombat=Window:Tab({Title=L("Combat"),Icon="crosshair"})
UI.TabVisuals=Window:Tab({Title=L("Visuals"),Icon="eye"})
UI.TabMisc=Window:Tab({Title=L("Misc"),Icon="wrench"})
UI.TabPlayer=Window:Tab({Title=L("Player"),Icon="user"})
UI.TabSettings=Window:Tab({Title=L("Settings"),Icon="settings"})

UI.PlayerInfoPara=UI.TabMain:Paragraph({Title=L("PlayerInfo"),Desc=""})
UI.PlaceInfoPara=UI.TabMain:Paragraph({Title=L("PlaceInfo"),Desc=""})
UI.FpsPingPara=UI.TabMain:Paragraph({Title=L("FpsPingInfo"),Desc=""})
UI.ScriptInfoPara=UI.TabMain:Paragraph({Title=L("ScriptInfo"),Desc=""})

function Fn.getPingMs()
	local ok,val=pcall(function() return math.floor(Svc.Stats.Network.ServerStatsItem["Data Ping"]:GetValue()+0.5) end)
	if ok and type(val)=="number" and val>0 then return val end
	local ok2,val2=pcall(function() return math.floor(LocalPlayer:GetNetworkPing()*1000+0.5) end)
	if ok2 and type(val2)=="number" and val2>=0 then return val2 end
	return 0
end

function Fn.updateMainParagraphs()
	local srvOnline=tostring(#Svc.Players:GetPlayers()).." / "..tostring(Svc.Players.MaxPlayers)
	local pingVal=Fn.getPingMs()
	pcall(function()
		UI.PlayerInfoPara:SetTitle(L("PlayerInfo"))
		UI.PlayerInfoPara:SetDesc(L("Nick")..": "..LocalPlayer.Name.."\n"..L("Age")..": "..tostring(LocalPlayer.AccountAge).." "..L("Days").."\n"..L("Injector")..": "..ExecutorName)
		UI.PlaceInfoPara:SetTitle(L("PlaceInfo"))
		UI.PlaceInfoPara:SetDesc(L("PlaceName")..": "..Runtime.PlaceNameText.."\n"..L("PlaceOnline")..": "..Runtime.PlaceOnlineText.."\n"..L("ServerOnline")..": "..srvOnline)
		UI.FpsPingPara:SetTitle(L("FpsPingInfo"))
		UI.FpsPingPara:SetDesc(L("FpsLabel")..": "..tostring(Runtime.currentFps).."\n"..L("PingLabel")..": "..tostring(pingVal).." "..L("Ms"))
		UI.ScriptInfoPara:SetTitle(L("ScriptInfo"))
		UI.ScriptInfoPara:SetDesc(L("Release").."\n"..L("Stealer").."\n"..L("Status"))
	end)
end

Fn.updateMainParagraphs()
trackThread(function()
	while not Runtime.Unloaded do Fn.updateMainParagraphs() task.wait(0.6) end
end)

-- Defusal FPS Real Health Reader
function Fn.getRealPlayerHealth(plr,char,hum)
	local maxHp=(hum and hum.MaxHealth>0) and hum.MaxHealth or 100
	local hp=hum and hum.Health or nil

	if char then
		for _,attr in ipairs({"Health","HP","CurrentHealth","CurrentHP"}) do
			local v=char:GetAttribute(attr)
			if type(v)=="number" then hp=v break end
		end
		local mAttr=char:GetAttribute("MaxHealth") or char:GetAttribute("MaxHP")
		if type(mAttr)=="number" and mAttr>0 then maxHp=mAttr end
	end

	if plr then
		for _,attr in ipairs({"Health","HP","CurrentHealth","CurrentHP"}) do
			local v=plr:GetAttribute(attr)
			if type(v)=="number" then hp=v break end
		end
		local mAttr=plr:GetAttribute("MaxHealth") or plr:GetAttribute("MaxHP")
		if type(mAttr)=="number" and mAttr>0 then maxHp=mAttr end

		for _,container in ipairs({char,plr,plr:FindFirstChild("Status"),plr:FindFirstChild("Data")}) do
			if container then
				for _,vn in ipairs({"Health","HP","CurrentHealth","CurrentHP"}) do
					local o=container:FindFirstChild(vn)
					if o and (o:IsA("NumberValue") or o:IsA("IntValue")) then
						hp=o.Value
						break
					end
				end
				for _,mvn in ipairs({"MaxHealth","MaxHP"}) do
					local mo=container:FindFirstChild(mvn)
					if mo and (mo:IsA("NumberValue") or mo:IsA("IntValue")) and mo.Value>0 then
						maxHp=mo.Value
						break
					end
				end
			end
		end
	end

	if hp==nil then hp=100 end
	if maxHp<=0 then maxHp=100 end
	return hp,maxHp
end

-- Defusal FPS Weapon Registry & No Recoil
pcall(function()
	for _,folderName in ipairs({"Weapons","Guns","Items","WeaponData","GunData"}) do
		local f=Svc.ReplicatedStorage:FindFirstChild(folderName)
		if f then
			for _,w in ipairs(f:GetChildren()) do
				Cache.DefusalWeapons[w.Name:lower()]=w.Name
			end
		end
	end
end)

local RecoilSpreadAttrList={
	"Recoil","RecoilX","RecoilY","Spread","JumpSpread","LadderSpread","LandSpread",
	"MoveSpread","CrouchSpread","CrouchRecoveryTime","FireSpread","Kickback","Bloom","Sway"
}

function Fn.saveAndSetRecoilAttr(obj,attrName,newVal)
	local cur=obj:GetAttribute(attrName)
	if cur~=nil then
		Cache.OrigRecoilAttrs[obj]=Cache.OrigRecoilAttrs[obj] or {}
		if Cache.OrigRecoilAttrs[obj][attrName]==nil then
			Cache.OrigRecoilAttrs[obj][attrName]=cur
		end
		obj:SetAttribute(attrName,newVal)
	end
end

function Fn.patchRecoilContainer(container)
	if not container then return end
	for _,obj in ipairs(container:GetDescendants()) do
		for _,attr in ipairs(RecoilSpreadAttrList) do
			Fn.saveAndSetRecoilAttr(obj,attr,0)
		end
		if obj:IsA("NumberValue") or obj:IsA("IntValue") then
			local nl=obj.Name:lower()
			if nl:find("recoil") or nl:find("spread") or nl:find("kick") or nl:find("bloom") or nl:find("sway") or nl=="anglex" or nl=="angley" then
				if Cache.OrigRecoilVals[obj]==nil then Cache.OrigRecoilVals[obj]=obj.Value end
				obj.Value=0
			end
		end
	end
	for _,child in ipairs(container:GetChildren()) do
		for _,attr in ipairs(RecoilSpreadAttrList) do
			Fn.saveAndSetRecoilAttr(child,attr,0)
		end
	end
end

function Fn.applyDefusalNoRecoil(enabled)
	State.NoRecoil=enabled
	pcall(function()
		if enabled then
			for _,folderName in ipairs({"Weapons","Guns","Items","WeaponData","GunData"}) do
				local f=Svc.ReplicatedStorage:FindFirstChild(folderName)
				if f then Fn.patchRecoilContainer(f) end
			end
			local ch=LocalPlayer.Character
			if ch then
				local tl=ch:FindFirstChildOfClass("Tool")
				if tl then Fn.patchRecoilContainer(tl) end
			end
			local bp=LocalPlayer:FindFirstChildOfClass("Backpack")
			if bp then Fn.patchRecoilContainer(bp) end
		else
			for obj,saved in pairs(Cache.OrigRecoilAttrs) do
				if obj and obj.Parent then
					for k,v in pairs(saved) do
						pcall(function() obj:SetAttribute(k,v) end)
					end
				end
			end
			table.clear(Cache.OrigRecoilAttrs)
			for obj,orig in pairs(Cache.OrigRecoilVals) do
				if obj and obj.Parent then obj.Value=orig end
			end
			table.clear(Cache.OrigRecoilVals)
		end
	end)
end

-- Instant Planting & Instant Defuse
function Fn.isPlantPrompt(prompt)
	if not prompt or not prompt:IsA("ProximityPrompt") then return false end
	local act=(prompt.ActionText or ""):lower()
	local obj=(prompt.ObjectText or ""):lower()
	local nm=prompt.Name:lower()
	local pn=prompt.Parent and prompt.Parent.Name:lower() or ""
	return act:find("plant")~=nil or obj:find("plant")~=nil or nm:find("plant")~=nil or pn:find("bombsite") or pn:find("site")
end

function Fn.isDefusePrompt(prompt)
	if not prompt or not prompt:IsA("ProximityPrompt") then return false end
	local act=(prompt.ActionText or ""):lower()
	local obj=(prompt.ObjectText or ""):lower()
	local nm=prompt.Name:lower()
	local pn=prompt.Parent and prompt.Parent.Name:lower() or ""
	return act:find("defuse")~=nil or act:find("disarm")~=nil or obj:find("defuse")~=nil or nm:find("defuse")~=nil or pn:find("planted") or pn=="c4" or pn=="bomb"
end

function Fn.processPromptForBomb(prompt)
	if not prompt or not prompt:IsA("ProximityPrompt") then return end
	if State.InstantPlanting and Fn.isPlantPrompt(prompt) then
		if Cache.OrigPromptHold[prompt]==nil then Cache.OrigPromptHold[prompt]=prompt.HoldDuration end
		prompt.HoldDuration=0
	elseif State.InstantDefuse and Fn.isDefusePrompt(prompt) then
		if Cache.OrigPromptHold[prompt]==nil then Cache.OrigPromptHold[prompt]=prompt.HoldDuration end
		prompt.HoldDuration=0
	elseif Cache.OrigPromptHold[prompt]~=nil then
		prompt.HoldDuration=Cache.OrigPromptHold[prompt]
		Cache.OrigPromptHold[prompt]=nil
	end
end

function Fn.patchBombTimers()
	pcall(function()
		local containers={Svc.ReplicatedStorage}
		if LocalPlayer.Character then table.insert(containers,LocalPlayer.Character) end
		local bp=LocalPlayer:FindFirstChildOfClass("Backpack")
		if bp then table.insert(containers,bp) end

		for _,root in ipairs(containers) do
			for _,d in ipairs(root:GetDescendants()) do
				if State.InstantPlanting then
					for _,attr in ipairs({"PlantTime","PlantDuration","PlantSpeed","C4PlantTime"}) do
						local cur=d:GetAttribute(attr)
						if cur~=nil then
							Cache.OrigBombAttrs[d]=Cache.OrigBombAttrs[d] or {}
							if Cache.OrigBombAttrs[d][attr]==nil then Cache.OrigBombAttrs[d][attr]=cur end
							d:SetAttribute(attr,0)
						end
					end
					if (d:IsA("NumberValue") or d:IsA("IntValue")) and d.Name:lower():find("planttime") then
						if Cache.OrigBombVals[d]==nil then Cache.OrigBombVals[d]=d.Value end
						d.Value=0
					end
				end
				if State.InstantDefuse then
					for _,attr in ipairs({"DefuseTime","DefuseDuration","KitDefuseTime","DefuseSpeed","C4DefuseTime"}) do
						local cur=d:GetAttribute(attr)
						if cur~=nil then
							Cache.OrigBombAttrs[d]=Cache.OrigBombAttrs[d] or {}
							if Cache.OrigBombAttrs[d][attr]==nil then Cache.OrigBombAttrs[d][attr]=cur end
							d:SetAttribute(attr,0)
						end
					end
					if (d:IsA("NumberValue") or d:IsA("IntValue")) and d.Name:lower():find("defusetime") then
						if Cache.OrigBombVals[d]==nil then Cache.OrigBombVals[d]=d.Value end
						d.Value=0
					end
				end
			end
		end

		for _,d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				Fn.processPromptForBomb(d)
			end
		end
	end)
end

function Fn.applyInstantPlanting(enabled)
	State.InstantPlanting=enabled
	if enabled then
		Fn.patchBombTimers()
	else
		for pr,orig in pairs(Cache.OrigPromptHold) do
			if pr and pr.Parent and Fn.isPlantPrompt(pr) then
				pcall(function() pr.HoldDuration=orig end)
				Cache.OrigPromptHold[pr]=nil
			end
		end
		for obj,saved in pairs(Cache.OrigBombAttrs) do
			if obj and obj.Parent then
				for k,v in pairs(saved) do
					if k:lower():find("plant") then
						pcall(function() obj:SetAttribute(k,v) end)
						saved[k]=nil
					end
				end
			end
		end
		for obj,orig in pairs(Cache.OrigBombVals) do
			if obj and obj.Parent and obj.Name:lower():find("plant") then
				pcall(function() obj.Value=orig end)
				Cache.OrigBombVals[obj]=nil
			end
		end
	end
end

function Fn.applyInstantDefuse(enabled)
	State.InstantDefuse=enabled
	if enabled then
		Fn.patchBombTimers()
	else
		for pr,orig in pairs(Cache.OrigPromptHold) do
			if pr and pr.Parent and Fn.isDefusePrompt(pr) then
				pcall(function() pr.HoldDuration=orig end)
				Cache.OrigPromptHold[pr]=nil
			end
		end
		for obj,saved in pairs(Cache.OrigBombAttrs) do
			if obj and obj.Parent then
				for k,v in pairs(saved) do
					if k:lower():find("defuse") then
						pcall(function() obj:SetAttribute(k,v) end)
						saved[k]=nil
					end
				end
			end
		end
		for obj,orig in pairs(Cache.OrigBombVals) do
			if obj and obj.Parent and obj.Name:lower():find("defuse") then
				pcall(function() obj.Value=orig end)
				Cache.OrigBombVals[obj]=nil
			end
		end
	end
end

trackConn(Svc.ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt,plr)
	if Runtime.Unloaded or plr~=LocalPlayer then return end
	if (State.InstantPlanting and Fn.isPlantPrompt(prompt)) or (State.InstantDefuse and Fn.isDefusePrompt(prompt)) then
		Fn.processPromptForBomb(prompt)
		if type(fireproximityprompt)=="function" then
			pcall(fireproximityprompt,prompt)
		end
	end
end))

trackConn(workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") and (State.InstantPlanting or State.InstantDefuse) then
		Fn.processPromptForBomb(d)
	end
end))

-- Defusal FPS Team Detection
function Fn.getPlayerSideId(plr)
	if not plr then return nil end
	local attr=plr:GetAttribute("Team") or plr:GetAttribute("Side") or plr:GetAttribute("TeamSide") or plr:GetAttribute("Faction")
	if type(attr)=="string" and #attr>0 then
		return attr:lower()
	end
	local ch=plr.Character
	if ch then
		local cAttr=ch:GetAttribute("Team") or ch:GetAttribute("Side") or ch:GetAttribute("TeamSide")
		if type(cAttr)=="string" and #cAttr>0 then
			return cAttr:lower()
		end
	end
	for _,container in ipairs({plr,plr:FindFirstChild("Status"),plr:FindFirstChild("Data")}) do
		if container then
			for _,vn in ipairs({"Team","Side","TeamSide","Faction"}) do
				local o=container:FindFirstChild(vn)
				if o and o:IsA("StringValue") and #o.Value>0 then
					return o.Value:lower()
				end
			end
		end
	end
	if plr.Team~=nil then
		return plr.Team.Name:lower()
	end
	return nil
end

function Fn.isInLobbyOrSpec(plr)
	local s=Fn.getPlayerSideId(plr)
	if not s or s=="" then return true end
	return s:find("lobby")~=nil or s:find("menu")~=nil or s:find("spectat")~=nil or s:find("neutral")~=nil
end

function Fn.isSameTeam(plrA,plrB)
	if not plrA or not plrB then return false end
	if plrA==plrB then return true end
	local sA=Fn.getPlayerSideId(plrA)
	local sB=Fn.getPlayerSideId(plrB)
	if sA and sB and #sA>0 and #sB>0 then
		return sA==sB
	end
	if plrA.Team~=nil and plrB.Team~=nil then
		return plrA.Team==plrB.Team
	end
	if not plrA.Neutral and not plrB.Neutral and plrA.TeamColor==plrB.TeamColor then
		return true
	end
	return false
end

-- Invis Smoke
function Fn.isSmokeDescendant(obj)
	if not obj or not obj.Parent then return false end
	if workspace.CurrentCamera and obj:IsDescendantOf(workspace.CurrentCamera) then return false end
	local cur=obj
	while cur and cur~=workspace and cur~=game do
		if cur:IsA("Model") and (Svc.Players:GetPlayerFromCharacter(cur) or cur:FindFirstChildOfClass("Humanoid")) then
			return false
		end
		local n=cur.Name:lower()
		if n:find("smoke") or n:find("smokegrenade") or n:find("smokecloud") then
			return true
		end
		cur=cur.Parent
	end
	return false
end

function Fn.processSmokeObject(obj)
	if not State.InvisSmoke or Runtime.Unloaded or not obj or not obj.Parent then return end
	if not Fn.isSmokeDescendant(obj) then return end
	if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") then
		if Cache.HiddenSmokeParticles[obj]==nil then
			Cache.HiddenSmokeParticles[obj]=obj.Enabled
		end
		obj.Enabled=false
		pcall(function() obj:Clear() end)
	elseif obj:IsA("BasePart") then
		if Cache.HiddenSmokeParts[obj]==nil then
			Cache.HiddenSmokeParts[obj]=obj.Transparency
		end
		obj.Transparency=1
		obj.LocalTransparencyModifier=1
	end
end

function Fn.applyInvisSmoke(enabled)
	State.InvisSmoke=enabled
	pcall(function()
		if enabled then
			for _,d in ipairs(workspace:GetDescendants()) do
				Fn.processSmokeObject(d)
			end
		else
			for obj,en in pairs(Cache.HiddenSmokeParticles) do
				if obj and obj.Parent then obj.Enabled=en end
			end
			table.clear(Cache.HiddenSmokeParticles)
			for pt,tr in pairs(Cache.HiddenSmokeParts) do
				if pt and pt.Parent then
					pt.Transparency=tr
					pt.LocalTransparencyModifier=0
				end
			end
			table.clear(Cache.HiddenSmokeParts)
		end
	end)
end

trackConn(workspace.DescendantAdded:Connect(function(d)
	if State.InvisSmoke then Fn.processSmokeObject(d) end
end))

-- Aspect Ratio
function Fn.applyAspectRatio(enabled)
	State.AspectRatio=enabled
	pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_AspectRatio") end)
	if enabled then
		Svc.RunService:BindToRenderStep("Litvin_AspectRatio",Enum.RenderPriority.Camera.Value+5,function()
			if Runtime.Unloaded or not State.AspectRatio then return end
			local cam=workspace.CurrentCamera
			if cam then
				local sy=math.clamp(tonumber(State.AspectRatioValue) or 0.75,0.45,1.0)
				cam.CFrame=cam.CFrame*CFrame.new(0,0,0,1,0,0,0,sy,0,0,0,1)
			end
		end)
	end
end

-- No Freeze
function Fn.applyNoFreeze(char)
	if not State.NoFreeze or Runtime.Unloaded then return end
	local ch=char or LocalPlayer.Character
	if not ch then return end
	local hum=ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch:FindFirstChild("HumanoidRootPart")

	pcall(function()
		for _,part in ipairs(ch:GetChildren()) do
			if part:IsA("BasePart") and part.Anchored then
				part.Anchored=false
			end
		end
		if hum then
			if not State.FlyEnabled and not State.AutoWin then
				hum.PlatformStand=false
			end
			hum.AutoRotate=true
			local targetWs=(State.WalkSpeed>16) and State.WalkSpeed or 16
			if hum.WalkSpeed<targetWs then
				hum.WalkSpeed=targetWs
			end
			hum.UseJumpPower=true
			local targetJp=(State.JumpPower>50) and State.JumpPower or 50
			if hum.JumpPower<targetJp then
				hum.JumpPower=targetJp
			end
		end
		for _,obj in ipairs({ch,LocalPlayer,LocalPlayer:FindFirstChild("Status"),LocalPlayer:FindFirstChild("Data")}) do
			if obj then
				for _,attr in ipairs({"Frozen","Freeze","IsFrozen","FreezeTime"}) do
					if obj:GetAttribute(attr)==true then obj:SetAttribute(attr,false)
					elseif type(obj:GetAttribute(attr))=="number" and obj:GetAttribute(attr)>0 then obj:SetAttribute(attr,0) end
				end
				if obj:GetAttribute("CanMove")==false then obj:SetAttribute("CanMove",true) end
				for _,vn in ipairs({"Frozen","Freeze","IsFrozen","FreezeTime"}) do
					local v=obj:FindFirstChild(vn)
					if v then
						if v:IsA("BoolValue") and v.Value then v.Value=false
						elseif (v:IsA("NumberValue") or v:IsA("IntValue")) and v.Value>0 then v.Value=0 end
					end
				end
				local cm=obj:FindFirstChild("CanMove")
				if cm and cm:IsA("BoolValue") and not cm.Value then cm.Value=true end
			end
		end
		if hrp and hrp.Anchored then
			hrp.Anchored=false
		end
	end)
end

-- Anti Spectate
function Fn.applyAntiSpectate(enabled)
	State.AntiSpectate=enabled
	pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_AntiSpectateRestore") end)
	if enabled then
		Svc.RunService:BindToRenderStep("Litvin_AntiSpectateRestore",Enum.RenderPriority.First.Value,function()
			if Runtime.AntiSpecSavedCF then
				local ch=LocalPlayer.Character
				local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
				if hrp then
					hrp.CFrame=Runtime.AntiSpecSavedCF
				end
				Runtime.AntiSpecSavedCF=nil
			end
		end)
	else
		if Runtime.AntiSpecSavedCF then
			local ch=LocalPlayer.Character
			local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
			if hrp then hrp.CFrame=Runtime.AntiSpecSavedCF end
			Runtime.AntiSpecSavedCF=nil
		end
	end
end

-- China Hat
function Fn.destroyChinaHat()
	if Runtime.ChinaHatWeld then pcall(function() Runtime.ChinaHatWeld:Destroy() end) Runtime.ChinaHatWeld=nil end
	if Runtime.ChinaHatMesh then pcall(function() Runtime.ChinaHatMesh:Destroy() end) Runtime.ChinaHatMesh=nil end
	if Runtime.ChinaHatPart then pcall(function() Runtime.ChinaHatPart:Destroy() end) Runtime.ChinaHatPart=nil end
end

function Fn.updateChinaHat()
	if not State.ChinaHat or Runtime.Unloaded then
		Fn.destroyChinaHat()
		return
	end
	local ch=LocalPlayer.Character
	local head=ch and ch:FindFirstChild("Head")
	if not head then
		Fn.destroyChinaHat()
		return
	end

	if not Runtime.ChinaHatPart or not Runtime.ChinaHatPart.Parent or Runtime.ChinaHatPart.Parent~=ch then
		Fn.destroyChinaHat()
		local hat=Instance.new("Part")
		hat.Name="Litvin_ChinaHat"
		hat.Anchored=false
		hat.CanCollide=false
		hat.CanQuery=false
		hat.CanTouch=false
		hat.CastShadow=false
		hat.Massless=true
		hat.Material=Enum.Material.Neon
		hat.Size=Vector3.new(1,1,1)
		hat.Parent=ch

		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.FileMesh
		mesh.MeshId="rbxassetid://1033714"
		mesh.Scale=Vector3.new(2.2,0.92,2.2)
		mesh.Parent=hat

		local weld=Instance.new("Weld")
		weld.Part0=head
		weld.Part1=hat
		weld.C0=CFrame.new(0,0.78,0)
		weld.Parent=hat

		Runtime.ChinaHatPart=hat
		Runtime.ChinaHatMesh=mesh
		Runtime.ChinaHatWeld=weld
	end

	Runtime.ChinaHatPart.Color=State.ChinaHatColor
	Runtime.ChinaHatPart.Transparency=math.clamp(State.ChinaHatTransparency/100,0,0.95)
	Runtime.ChinaHatPart.LocalTransparencyModifier=(State.ThirdPerson or (State.AutoWin and State.AutoWinType=="Legit")) and 0 or 1
end

-- Trail
function Fn.destroyPlayerTrail()
	if Runtime.TrailInst then pcall(function() Runtime.TrailInst:Destroy() end) Runtime.TrailInst=nil end
	if Runtime.TrailAtt0 then pcall(function() Runtime.TrailAtt0:Destroy() end) Runtime.TrailAtt0=nil end
	if Runtime.TrailAtt1 then pcall(function() Runtime.TrailAtt1:Destroy() end) Runtime.TrailAtt1=nil end
end

function Fn.updatePlayerTrail()
	if not State.TrailEnabled or Runtime.Unloaded then
		Fn.destroyPlayerTrail()
		return
	end
	local ch=LocalPlayer.Character
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then
		Fn.destroyPlayerTrail()
		return
	end

	if not Runtime.TrailInst or not Runtime.TrailInst.Parent or Runtime.TrailInst.Parent~=hrp then
		Fn.destroyPlayerTrail()
		local a0=Instance.new("Attachment")
		a0.Name="Litvin_TrailA0"
		a0.Position=Vector3.new(0,1.2,0)
		a0.Parent=hrp

		local a1=Instance.new("Attachment")
		a1.Name="Litvin_TrailA1"
		a1.Position=Vector3.new(0,-1.2,0)
		a1.Parent=hrp

		local tr=Instance.new("Trail")
		tr.Name="Litvin_Trail"
		tr.Attachment0=a0
		tr.Attachment1=a1
		tr.FaceCamera=true
		tr.LightEmission=0.85
		tr.Lifetime=0.8
		tr.MinLength=0.05
		tr.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,0.1),
			NumberSequenceKeypoint.new(0.7,0.55),
			NumberSequenceKeypoint.new(1,1)
		})
		tr.WidthScale=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),
			NumberSequenceKeypoint.new(1,0.15)
		})
		tr.Parent=hrp

		Runtime.TrailAtt0=a0
		Runtime.TrailAtt1=a1
		Runtime.TrailInst=tr
	end

	Runtime.TrailInst.Color=ColorSequence.new(State.TrailColor)
	Runtime.TrailInst.Enabled=true
end

-- Landing Circle (Shitaro style)
local LandingRP=RaycastParams.new()
LandingRP.FilterType=Enum.RaycastFilterType.Exclude
LandingRP.IgnoreWater=true

function Fn.spawnLandingCircle(footPos)
	if not State.LandingCircle or Runtime.Unloaded then return end
	local ch=LocalPlayer.Character
	local filter={}
	if ch then table.insert(filter,ch) end
	if workspace.CurrentCamera then table.insert(filter,workspace.CurrentCamera) end
	LandingRP.FilterDescendantsInstances=filter

	local res=workspace:Raycast(footPos+Vector3.new(0,1.5,0),Vector3.new(0,-8,0),LandingRP)
	local groundPos=res and (res.Position+Vector3.new(0,0.03,0)) or (footPos-Vector3.new(0,2.95,0))

	local holder=Instance.new("Folder")
	holder.Name="Litvin_ShitaroRing"
	holder.Parent=workspace.CurrentCamera or workspace

	local segments={}
	local segCount=32
	local col=State.LandingCircleColor
	for i=1,segCount do
		local seg=Instance.new("Part")
		seg.Anchored=true
		seg.CanCollide=false
		seg.CanQuery=false
		seg.CanTouch=false
		seg.CastShadow=false
		seg.Material=Enum.Material.Neon
		seg.Color=col
		seg.Transparency=0.05
		seg.Size=Vector3.new(0.08,0.025,0.06)
		seg.Parent=holder
		segments[i]=seg
	end

	task.spawn(function()
		local startT=tick()
		local duration=0.58
		local rStart,rEnd=0.35,3.2
		while not Runtime.Unloaded and holder and holder.Parent do
			local alpha=math.clamp((tick()-startT)/duration,0,1)
			local ease=1-((1-alpha)*(1-alpha))
			local radius=rStart+(rEnd-rStart)*ease
			local segLen=(2*math.pi*radius/segCount)*1.08
			local trans=0.05+(0.95*alpha)

			for i=1,segCount do
				local ang=(i/segCount)*(math.pi*2)
				local p=groundPos+Vector3.new(math.cos(ang)*radius,0,math.sin(ang)*radius)
				local seg=segments[i]
				seg.Size=Vector3.new(segLen,0.025,0.055)
				seg.CFrame=CFrame.new(p)*CFrame.Angles(0,-ang+(math.pi*0.5),0)
				seg.Transparency=trans
			end

			if alpha>=1 then break end
			Svc.RunService.RenderStepped:Wait()
		end
		if holder and holder.Parent then pcall(holder.Destroy,holder) end
	end)
end

-- Full-Body Self Chams System
local SelfChamsStyles={
	Neon=true,ForceField=true,Glass=true,Flat=true,Metallic=true,Ice=true,Ghost=true
}

function Fn.clearSelfChams()
	for inst,origParent in pairs(Cache.StashedClothingAndApps) do
		pcall(function()
			if inst and origParent and origParent.Parent then
				inst.Parent=origParent
			end
		end)
	end
	table.clear(Cache.StashedClothingAndApps)

	for dec,origT in pairs(Cache.OrigDecalTrans) do
		pcall(function()
			if dec and dec.Parent then
				dec.Transparency=origT
			end
		end)
	end
	table.clear(Cache.OrigDecalTrans)

	for sm,origTex in pairs(Cache.OrigSpecialMeshTex) do
		pcall(function()
			if sm and sm.Parent then
				sm.TextureId=origTex
			end
		end)
	end
	table.clear(Cache.OrigSpecialMeshTex)

	for part,props in pairs(Cache.OrigSelfPartProps) do
		if part and part.Parent and part:IsA("BasePart") then
			pcall(function()
				part.Material=props.Material
				part.Color=props.Color
				part.Transparency=props.Transparency
				part.Reflectance=props.Reflectance
			end)
			if props.MaterialVariant~=nil then
				pcall(function() part.MaterialVariant=props.MaterialVariant end)
			end
			if props.UsePartColor~=nil then
				pcall(function() part.UsePartColor=props.UsePartColor end)
			end
		end
	end
	table.clear(Cache.OrigSelfPartProps)
end

function Fn.applySelfChamsToRoot(root,style,col)
	if not root then return end
	local targetMat=Enum.Material.Neon
	if style=="ForceField" or style=="Ghost" then
		targetMat=Enum.Material.ForceField
	elseif style=="Glass" then
		targetMat=Enum.Material.Glass
	elseif style=="Flat" then
		targetMat=Enum.Material.SmoothPlastic
	elseif style=="Metallic" then
		targetMat=Enum.Material.Foil
	elseif style=="Ice" then
		targetMat=Enum.Material.Ice
	end

	for _,d in ipairs(root:GetDescendants()) do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("SurfaceAppearance") then
			if d.Parent and Cache.StashedClothingAndApps[d]==nil then
				Cache.StashedClothingAndApps[d]=d.Parent
				pcall(function() d.Parent=nil end)
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if Cache.OrigDecalTrans[d]==nil then
				Cache.OrigDecalTrans[d]=d.Transparency
			end
			pcall(function() d.Transparency=1 end)
		elseif d:IsA("SpecialMesh") then
			if Cache.OrigSpecialMeshTex[d]==nil then
				Cache.OrigSpecialMeshTex[d]=d.TextureId
			end
			if d.TextureId~="" then
				pcall(function() d.TextureId="" end)
			end
		elseif d:IsA("BasePart") and d.Name~="HumanoidRootPart" and d.Name~="Litvin_ChinaHat" then
			if Cache.OrigSelfPartProps[d]==nil then
				local mv=nil
				local upc=nil
				pcall(function() mv=d.MaterialVariant end)
				if d:IsA("UnionOperation") then
					pcall(function() upc=d.UsePartColor end)
				end
				Cache.OrigSelfPartProps[d]={
					Material=d.Material,
					Color=d.Color,
					Transparency=d.Transparency,
					Reflectance=d.Reflectance,
					MaterialVariant=mv,
					UsePartColor=upc
				}
			end
			local origT=Cache.OrigSelfPartProps[d].Transparency
			if origT<0.85 then
				pcall(function()
					if d:IsA("UnionOperation") then
						d.UsePartColor=true
					end
					if d.MaterialVariant~="" then
						d.MaterialVariant=""
					end
					d.Material=targetMat
					d.Color=col
					if style=="Neon" then
						d.Reflectance=0
						d.Transparency=math.max(origT,0.02)
					elseif style=="ForceField" then
						d.Reflectance=0
						d.Transparency=math.max(origT,0.16)
					elseif style=="Glass" then
						d.Reflectance=0.55
						d.Transparency=math.max(origT,0.34)
					elseif style=="Flat" then
						d.Reflectance=0
						d.Transparency=math.max(origT,0.02)
					elseif style=="Metallic" then
						d.Reflectance=0.45
						d.Transparency=math.max(origT,0.02)
					elseif style=="Ice" then
						d.Reflectance=0.3
						d.Transparency=math.max(origT,0.12)
					elseif style=="Ghost" then
						d.Reflectance=0.15
						d.Transparency=math.max(origT,0.58)
					end
				end)
			end
		end
	end
end

function Fn.updateSelfChams()
	if not State.SelfChams or Runtime.Unloaded then
		Fn.clearSelfChams()
		return
	end
	local style=SelfChamsStyles[State.SelfChamsStyle] and State.SelfChamsStyle or "Neon"
	local col=State.SelfChamsColor

	local ch=LocalPlayer.Character
	if ch then
		Fn.applySelfChamsToRoot(ch,style,col)
	end
	local cam=workspace.CurrentCamera
	if cam then
		for _,child in ipairs(cam:GetChildren()) do
			if child:IsA("Model") or child:IsA("Folder") then
				Fn.applySelfChamsToRoot(child,style,col)
			end
		end
	end
end

-- Third Person Camera System
function Fn.setLocalCharacterVisible(show)
	local ch=LocalPlayer.Character
	if not ch then return end
	for _,d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") and d.Name~="HumanoidRootPart" and d.Name~="Litvin_ChinaHat" then
			if show then
				if Cache.OrigCharTrans[d]==nil then Cache.OrigCharTrans[d]=d.LocalTransparencyModifier end
				d.LocalTransparencyModifier=0
			elseif Cache.OrigCharTrans[d]~=nil then
				d.LocalTransparencyModifier=Cache.OrigCharTrans[d]
			end
		end
	end
	if not show then table.clear(Cache.OrigCharTrans) end
end

function Fn.applyThirdPerson(enabled)
	State.ThirdPerson=enabled
	pcall(function() Svc.RunService:UnbindFromRenderStep("Litvin_ThirdPersonCam") end)
	local ch=LocalPlayer.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	local cam=workspace.CurrentCamera
	if enabled then
		Runtime.OrigCamMode=LocalPlayer.CameraMode
		Runtime.OrigCamMin=LocalPlayer.CameraMinZoomDistance
		Runtime.OrigCamMax=LocalPlayer.CameraMaxZoomDistance
		pcall(function()
			LocalPlayer.CameraMode=Enum.CameraMode.Classic
			LocalPlayer.CameraMinZoomDistance=10
			LocalPlayer.CameraMaxZoomDistance=14
		end)
		Fn.setLocalCharacterVisible(true)
		Svc.RunService:BindToRenderStep("Litvin_ThirdPersonCam",Enum.RenderPriority.Camera.Value+2,function()
			if Runtime.Unloaded or not State.ThirdPerson then return end
			pcall(function()
				if LocalPlayer.CameraMode~=Enum.CameraMode.Classic then
					LocalPlayer.CameraMode=Enum.CameraMode.Classic
				end
				if LocalPlayer.CameraMinZoomDistance<9 then
					LocalPlayer.CameraMinZoomDistance=10
					LocalPlayer.CameraMaxZoomDistance=14
				end
			end)
			Fn.setLocalCharacterVisible(true)
		end)
	else
		Fn.setLocalCharacterVisible(false)
		pcall(function()
			LocalPlayer.CameraMode=Runtime.OrigCamMode
			LocalPlayer.CameraMinZoomDistance=Runtime.OrigCamMin
			LocalPlayer.CameraMaxZoomDistance=Runtime.OrigCamMax
			if cam then
				cam.CameraType=Enum.CameraType.Custom
				if hum then cam.CameraSubject=hum end
			end
			if hum then
				if not State.FlyEnabled and not State.AutoWin then
					hum.PlatformStand=false
				end
				hum.AutoRotate=true
			end
		end)
	end
end

-- Esp Box GUI
if guiParent:FindFirstChild("Litvin_EspBoxGui") then guiParent.Litvin_EspBoxGui:Destroy() end
Gui.EspBoxGui=Instance.new("ScreenGui")
Gui.EspBoxGui.Name="Litvin_EspBoxGui"
Gui.EspBoxGui.IgnoreGuiInset=true
Gui.EspBoxGui.ResetOnSpawn=false
Gui.EspBoxGui.DisplayOrder=999996
Gui.EspBoxGui.Enabled=false
Gui.EspBoxGui.Parent=guiParent

function Fn.removeEspBoxForPlayer(plr)
	local item=Cache.EspBoxPool[plr]
	if item then
		pcall(function() if item.Root then item.Root:Destroy() end end)
		Cache.EspBoxPool[plr]=nil
	end
end

function Fn.ensureEspBoxForPlayer(plr)
	local item=Cache.EspBoxPool[plr]
	if item and item.Root and item.Root.Parent then return item end

	local root=Instance.new("Frame")
	root.Name="LV_Esp_"..plr.Name
	root.BackgroundTransparency=1
	root.Size=UDim2.fromScale(1,1)
	root.Visible=false
	root.Parent=Gui.EspBoxGui

	local box=Instance.new("Frame")
	box.BackgroundColor3=State.EspBoxColor
	box.BackgroundTransparency=0.84
	box.BorderSizePixel=0
	box.Parent=root
	local boxStroke=Instance.new("UIStroke",box)
	boxStroke.Color=State.EspBoxColor
	boxStroke.Thickness=1.5
	boxStroke.Transparency=0.05

	local hpBg=Instance.new("Frame")
	hpBg.BackgroundColor3=Color3.fromRGB(14,14,17)
	hpBg.BackgroundTransparency=0.15
	hpBg.BorderSizePixel=0
	hpBg.Parent=root
	local hpStroke=Instance.new("UIStroke",hpBg)
	hpStroke.Color=Color3.new(0,0,0)
	hpStroke.Thickness=1

	local hpFill=Instance.new("Frame")
	hpFill.AnchorPoint=Vector2.new(0,1)
	hpFill.Position=UDim2.fromScale(0,1)
	hpFill.Size=UDim2.fromScale(1,1)
	hpFill.BackgroundColor3=Color3.fromRGB(55,235,95)
	hpFill.BorderSizePixel=0
	hpFill.Parent=hpBg

	local nameLbl=Instance.new("TextLabel")
	nameLbl.BackgroundTransparency=1
	nameLbl.AnchorPoint=Vector2.new(0.5,1)
	nameLbl.Size=UDim2.fromOffset(220,15)
	nameLbl.Font=Enum.Font.GothamBold
	nameLbl.Text=plr.Name
	nameLbl.TextColor3=State.TextEspColor
	nameLbl.TextStrokeColor3=Color3.new(0,0,0)
	nameLbl.TextStrokeTransparency=0.12
	nameLbl.TextSize=12
	nameLbl.Parent=root

	local infoLbl=Instance.new("TextLabel")
	infoLbl.BackgroundTransparency=1
	infoLbl.AnchorPoint=Vector2.new(0.5,0)
	infoLbl.Size=UDim2.fromOffset(250,14)
	infoLbl.Font=Enum.Font.GothamMedium
	infoLbl.Text="100 HP | 0m"
	infoLbl.TextColor3=State.TextEspColor
	infoLbl.TextStrokeColor3=Color3.new(0,0,0)
	infoLbl.TextStrokeTransparency=0.12
	infoLbl.TextSize=11
	infoLbl.Parent=root

	item={Root=root,Box=box,BoxStroke=boxStroke,HpBg=hpBg,HpFill=hpFill,NameLbl=nameLbl,InfoLbl=infoLbl}
	Cache.EspBoxPool[plr]=item
	return item
end

function Fn.cleanWeaponTitle(raw)
	if type(raw)~="string" then return nil end
	local s=raw:gsub("^Weapon_",""):gsub("^Tool_",""):gsub("^Gun_",""):gsub("^%s+",""):gsub("%s+$","")
	if #s==0 or #s>28 then return nil end
	return Cache.DefusalWeapons[s:lower()] or s
end

function Fn.getEquippedWeaponName(plr,char)
	for _,container in ipairs({char,plr,plr:FindFirstChild("Status"),plr:FindFirstChild("Data")}) do
		if container then
			for _,valName in ipairs({"EquippedTool","Equipped","Weapon","CurrentWeapon","CurrentGun","ActiveWeapon","Primary","Secondary"}) do
				local obj=container:FindFirstChild(valName)
				if obj then
					if obj:IsA("StringValue") and #obj.Value>0 then
						local t=Fn.cleanWeaponTitle(obj.Value)
						if t then return t end
					elseif obj:IsA("ObjectValue") and obj.Value then
						local t=Fn.cleanWeaponTitle(obj.Value.Name)
						if t then return t end
					end
				end
			end
		end
	end
	for _,attrName in ipairs({"Weapon","EquippedWeapon","CurrentWeapon","CurrentGun","Equipped","ActiveWeapon"}) do
		local attr=char:GetAttribute(attrName) or plr:GetAttribute(attrName)
		if type(attr)=="string" and #attr>0 then
			local t=Fn.cleanWeaponTitle(attr)
			if t then return t end
		end
	end
	local tool=char:FindFirstChildOfClass("Tool")
	if tool and #tool.Name>0 then
		local t=Fn.cleanWeaponTitle(tool.Name)
		if t then return t end
	end
	for _,desc in ipairs(char:GetDescendants()) do
		if (desc:IsA("Model") or desc:IsA("Tool")) and desc~=char and not desc:FindFirstChildOfClass("Humanoid") then
			local nl=desc.Name:lower()
			if nl~="fakehead" and nl~="headhitbox" and nl~="hitbox" and not nl:find("accessory") and not nl:find("hat") then
				if Cache.DefusalWeapons[nl] then return Cache.DefusalWeapons[nl] end
				if desc:FindFirstChild("Handle") or desc:FindFirstChild("Muzzle") or desc:FindFirstChild("Barrel") or desc:FindFirstChild("Tip") or desc:FindFirstChild("Gun") or desc:FindFirstChild("Receiver") or desc:FindFirstChild("Slide") or desc:FindFirstChild("Magazine") then
					local t=Fn.cleanWeaponTitle(desc.Name)
					if t then return t end
				end
			end
		end
	end
	return nil
end

function Fn.updateEspBoxes()
	if not State.EspBox or Runtime.Unloaded then
		Gui.EspBoxGui.Enabled=false
		for _,item in pairs(Cache.EspBoxPool) do
			if item.Root then item.Root.Visible=false end
		end
		return
	end
	Gui.EspBoxGui.Enabled=true
	local cam=workspace.CurrentCamera
	if not cam then return end
	local myCh=LocalPlayer.Character
	local myRoot=myCh and (myCh:FindFirstChild("HumanoidRootPart") or myCh:FindFirstChild("Head"))
	local refPos=myRoot and myRoot.Position or cam.CFrame.Position

	for _,plr in ipairs(Svc.Players:GetPlayers()) do
		if plr~=LocalPlayer then
			local ch=plr.Character
			local hrp=ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso"))
			local head=ch and ch:FindFirstChild("Head")
			local hum=ch and ch:FindFirstChildOfClass("Humanoid")
			local rawHp,maxHp=Fn.getRealPlayerHealth(plr,ch,hum)
			local skipTeam=State.EspTeamCheck and Fn.isSameTeam(plr,LocalPlayer)
			local item=Cache.EspBoxPool[plr]

			if not ch or not hrp or not hum or rawHp<=0 or skipTeam then
				if item and item.Root then item.Root.Visible=false end
			else
				local topWorld=head and (head.Position+Vector3.new(0,0.75,0)) or (hrp.Position+Vector3.new(0,2.65,0))
				local botWorld=hrp.Position-Vector3.new(0,3.05,0)
				local topPos,onTop=cam:WorldToViewportPoint(topWorld)
				local botPos,onBot=cam:WorldToViewportPoint(botWorld)

				if (onTop or onBot) and topPos.Z>0.1 and botPos.Z>0.1 then
					item=Fn.ensureEspBoxForPlayer(plr)
					local boxH=math.max(14,math.abs(botPos.Y-topPos.Y))
					local boxW=math.max(9,boxH*0.56)
					local centerX=(topPos.X+botPos.X)*0.5
					local boxX=centerX-(boxW*0.5)
					local boxY=math.min(topPos.Y,botPos.Y)

					item.Box.Position=UDim2.fromOffset(boxX,boxY)
					item.Box.Size=UDim2.fromOffset(boxW,boxH)
					item.Box.BackgroundColor3=State.EspBoxColor
					item.BoxStroke.Color=State.EspBoxColor

					local hp=math.max(0,math.floor(rawHp+0.5))
					local hpPct=math.clamp(rawHp/math.max(1,maxHp),0,1)
					if State.ShowHpEsp then
						item.HpBg.Visible=true
						item.HpBg.Position=UDim2.fromOffset(boxX-6,boxY)
						item.HpBg.Size=UDim2.fromOffset(3,boxH)
						item.HpFill.Size=UDim2.fromScale(1,hpPct)
						item.HpFill.BackgroundColor3=Color3.fromHSV(hpPct*0.33,0.88,0.95)
					else
						item.HpBg.Visible=false
					end

					if State.ShowNicknameEsp then
						item.NameLbl.Visible=true
						item.NameLbl.Position=UDim2.fromOffset(centerX,boxY-3)
						item.NameLbl.Text=plr.Name
						item.NameLbl.TextColor3=State.TextEspColor
					else
						item.NameLbl.Visible=false
					end

					local infoParts={}
					if State.ShowHpEsp then
						table.insert(infoParts,string.format("%d HP",hp))
					end
					if State.ShowGunEsp then
						local wep=Fn.getEquippedWeaponName(plr,ch)
						if wep then table.insert(infoParts,wep) end
					end
					if State.ShowDistanceEsp then
						local dist=math.floor((hrp.Position-refPos).Magnitude+0.5)
						table.insert(infoParts,string.format("%dm",dist))
					end

					if #infoParts>0 then
						item.InfoLbl.Position=UDim2.fromOffset(centerX,boxY+boxH+3)
						item.InfoLbl.Text=table.concat(infoParts," | ")
						item.InfoLbl.TextColor3=State.TextEspColor
						item.InfoLbl.Visible=true
					else
						item.InfoLbl.Visible=false
					end

					item.Root.Visible=true
				else
					if item and item.Root then item.Root.Visible=false end
				end
			end
		end
	end
end

-- Custom Crosshair
if guiParent:FindFirstChild("Litvin_CustomCrosshairGui") then guiParent.Litvin_CustomCrosshairGui:Destroy() end
Gui.CustomCrosshairGui=Instance.new("ScreenGui")
Gui.CustomCrosshairGui.Name="Litvin_CustomCrosshairGui"
Gui.CustomCrosshairGui.IgnoreGuiInset=true
Gui.CustomCrosshairGui.ResetOnSpawn=false
Gui.CustomCrosshairGui.DisplayOrder=999999
Gui.CustomCrosshairGui.Enabled=false
Gui.CustomCrosshairGui.Parent=guiParent

Gui.CustomChHolder=Instance.new("Frame")
Gui.CustomChHolder.AnchorPoint=Vector2.new(0.5,0.5)
Gui.CustomChHolder.Position=UDim2.fromScale(0.5,0.5)
Gui.CustomChHolder.Size=UDim2.fromOffset(44,44)
Gui.CustomChHolder.BackgroundTransparency=1
Gui.CustomChHolder.Parent=Gui.CustomCrosshairGui

Gui.CustomChLines={}
function Fn.makeCustomChLine(anchor,pos)
	local line=Instance.new("Frame")
	line.AnchorPoint=anchor
	line.Position=pos
	line.BackgroundColor3=State.CustomChColor
	line.BorderSizePixel=0
	line.Parent=Gui.CustomChHolder
	Instance.new("UICorner",line).CornerRadius=UDim.new(1,0)
	local st=Instance.new("UIStroke",line)
	st.Color=Color3.fromRGB(12,12,14)
	st.Thickness=1.1
	table.insert(Gui.CustomChLines,line)
	return line
end

Gui.CLineTop=Fn.makeCustomChLine(Vector2.new(0.5,1),UDim2.new(0.5,0,0.5,-5))
Gui.CLineBottom=Fn.makeCustomChLine(Vector2.new(0.5,0),UDim2.new(0.5,0,0.5,5))
Gui.CLineLeft=Fn.makeCustomChLine(Vector2.new(1,0.5),UDim2.new(0.5,-5,0.5,0))
Gui.CLineRight=Fn.makeCustomChLine(Vector2.new(0,0.5),UDim2.new(0.5,5,0.5,0))

function Fn.updateCustomCrosshairStyle()
	local th=State.CustomChThick
	local len=State.CustomChSize
	local gap=math.max(3,math.floor(len*0.38))
	local holderSize=(len+gap)*2+10
	Gui.CustomChHolder.Size=UDim2.fromOffset(holderSize,holderSize)
	Gui.CLineTop.Position=UDim2.new(0.5,0,0.5,-gap)
	Gui.CLineBottom.Position=UDim2.new(0.5,0,0.5,gap)
	Gui.CLineLeft.Position=UDim2.new(0.5,-gap,0.5,0)
	Gui.CLineRight.Position=UDim2.new(0.5,gap,0.5,0)
	Gui.CLineTop.Size=UDim2.fromOffset(th,len)
	Gui.CLineBottom.Size=UDim2.fromOffset(th,len)
	Gui.CLineLeft.Size=UDim2.fromOffset(len,th)
	Gui.CLineRight.Size=UDim2.fromOffset(len,th)
	for _,line in ipairs(Gui.CustomChLines) do line.BackgroundColor3=State.CustomChColor end
end
Fn.updateCustomCrosshairStyle()

function Fn.isRivalsCrosshairGui(obj)
	if not obj:IsA("GuiObject") then return false end
	if obj:IsDescendantOf(guiParent) then return false end
	local cur=obj
	while cur and cur~=game do
		local n=cur.Name:lower()
		if n:find("crosshair") or n:find("reticle") or n:find("hitmarker") then
			return true
		end
		cur=cur.Parent
	end
	return false
end

function Fn.setRivalsCrosshairHidden(hide)
	pcall(function()
		local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		if hide then
			for _,d in ipairs(pg:GetDescendants()) do
				if d:IsA("GuiObject") and Fn.isRivalsCrosshairGui(d) then
					if Cache.HiddenRivalsCrosshairs[d]==nil then
						Cache.HiddenRivalsCrosshairs[d]=d.Visible
					end
					d.Visible=false
				end
			end
		else
			for obj,wasVis in pairs(Cache.HiddenRivalsCrosshairs) do
				if obj and obj.Parent then
					obj.Visible=wasVis
				end
			end
			table.clear(Cache.HiddenRivalsCrosshairs)
		end
	end)
end

function Fn.applyCustomCrosshair(enabled)
	State.CustomCrosshair=enabled
	Gui.CustomCrosshairGui.Enabled=enabled
	Fn.setRivalsCrosshairHidden(enabled)
	if not enabled then
		Gui.CustomChHolder.Rotation=0
	end
end

-- Aimbot Circle GUI
if guiParent:FindFirstChild("Litvin_SilentCircleGui") then guiParent.Litvin_SilentCircleGui:Destroy() end
Gui.CircleGui=Instance.new("ScreenGui")
Gui.CircleGui.Name="Litvin_SilentCircleGui"
Gui.CircleGui.IgnoreGuiInset=true
Gui.CircleGui.ResetOnSpawn=false
Gui.CircleGui.DisplayOrder=999999
Gui.CircleGui.Enabled=false
Gui.CircleGui.Parent=guiParent

Gui.OuterCircle=Instance.new("Frame")
Gui.OuterCircle.AnchorPoint=Vector2.new(0.5,0.5)
Gui.OuterCircle.Position=UDim2.fromScale(0.5,0.5)
Gui.OuterCircle.Size=UDim2.fromOffset(State.CircleRadius*2,State.CircleRadius*2)
Gui.OuterCircle.BackgroundColor3=State.CircleColor
Gui.OuterCircle.BackgroundTransparency=1-(State.CircleFill/100)
Gui.OuterCircle.BorderSizePixel=0
Gui.OuterCircle.Parent=Gui.CircleGui
Instance.new("UICorner",Gui.OuterCircle).CornerRadius=UDim.new(1,0)

Gui.OuterStroke=Instance.new("UIStroke",Gui.OuterCircle)
Gui.OuterStroke.Color=State.CircleColor
Gui.OuterStroke.Thickness=1.7
Gui.OuterStroke.Transparency=0.18

function Fn.updateCircleVisual()
	local r=State.CircleRadius
	Gui.OuterCircle.Size=UDim2.fromOffset(r*2,r*2)
	Gui.OuterCircle.BackgroundColor3=State.CircleColor
	Gui.OuterCircle.BackgroundTransparency=1-(math.clamp(State.CircleFill,0,100)/100)
	Gui.OuterStroke.Color=State.CircleColor
end
Fn.updateCircleVisual()

-- Lines
if guiParent:FindFirstChild("Litvin_LinesGui") then guiParent.Litvin_LinesGui:Destroy() end
Gui.LinesGui=Instance.new("ScreenGui")
Gui.LinesGui.Name="Litvin_LinesGui"
Gui.LinesGui.IgnoreGuiInset=true
Gui.LinesGui.ResetOnSpawn=false
Gui.LinesGui.DisplayOrder=999997
Gui.LinesGui.Enabled=false
Gui.LinesGui.Parent=guiParent

function Fn.removeLineForPlayer(plr)
	local fr=Cache.PlayerLines[plr]
	if fr then
		pcall(function() fr:Destroy() end)
		Cache.PlayerLines[plr]=nil
	end
end

function Fn.ensureLineForPlayer(plr)
	local fr=Cache.PlayerLines[plr]
	if fr and fr.Parent then return fr end
	fr=Instance.new("Frame")
	fr.Name="LV_Line_"..plr.Name
	fr.AnchorPoint=Vector2.new(0.5,0.5)
	fr.BorderSizePixel=0
	fr.BackgroundColor3=State.LinesColor
	fr.BackgroundTransparency=0.15
	fr.Visible=false
	fr.Parent=Gui.LinesGui
	Cache.PlayerLines[plr]=fr
	return fr
end

function Fn.updatePlayerLines()
	if not State.Lines or Runtime.Unloaded then
		Gui.LinesGui.Enabled=false
		for plr,_ in pairs(Cache.PlayerLines) do Fn.removeLineForPlayer(plr) end
		return
	end
	Gui.LinesGui.Enabled=true
	local cam=workspace.CurrentCamera
	if not cam then return end
	local vp=cam.ViewportSize
	if vp.X<=0 or vp.Y<=0 then return end
	local origin=Vector2.new(vp.X*0.5,vp.Y)

	local myCh=LocalPlayer.Character
	local myRoot=myCh and (myCh:FindFirstChild("HumanoidRootPart") or myCh:FindFirstChild("Head"))
	local refPos=myRoot and myRoot.Position or cam.CFrame.Position
	local maxDist=State.LinesDistance

	for _,plr in ipairs(Svc.Players:GetPlayers()) do
		if plr~=LocalPlayer then
			local ch=plr.Character
			local hrp=ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Head"))
			local hum=ch and ch:FindFirstChildOfClass("Humanoid")
			local rawHp=Fn.getRealPlayerHealth(plr,ch,hum)
			local skipTeam=State.EspTeamCheck and Fn.isSameTeam(plr,LocalPlayer)
			local dist=hrp and (hrp.Position-refPos).Magnitude or math.huge
			if not ch or not hrp or rawHp<=0 or skipTeam or dist>maxDist then
				Fn.removeLineForPlayer(plr)
			else
				local sp=cam:WorldToViewportPoint(hrp.Position)
				local target2D
				if sp.Z>0 then
					target2D=Vector2.new(sp.X,sp.Y)
				else
					local invX=vp.X-sp.X
					local invY=vp.Y-sp.Y
					local dir=Vector2.new(invX,invY)-origin
					if dir.Magnitude<0.01 then dir=Vector2.new(0,-1) end
					target2D=origin+dir.Unit*math.max(vp.X,vp.Y)
				end
				local fr=Fn.ensureLineForPlayer(plr)
				local diff=target2D-origin
				local len=diff.Magnitude
				local mid=(origin+target2D)*0.5
				fr.Position=UDim2.fromOffset(mid.X,mid.Y)
				fr.Size=UDim2.fromOffset(len,1.8)
				fr.Rotation=math.deg(math.atan2(diff.Y,diff.X))
				fr.BackgroundColor3=State.LinesColor
				fr.Visible=(len>1)
			end
		end
	end
end

-- Player Movement
local NoclipTargetNames={
	Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
	LeftArm=true,RightArm=true,LeftLeg=true,RightLeg=true,
	LeftUpperArm=true,LeftLowerArm=true,LeftHand=true,
	RightUpperArm=true,RightLowerArm=true,RightHand=true,
	LeftUpperLeg=true,LeftLowerLeg=true,LeftFoot=true,
	RightUpperLeg=true,RightLowerLeg=true,RightFoot=true
}

function Fn.restoreNoclipParts()
	for pt,orig in pairs(Cache.NoclipOrigCollide) do
		if pt and pt.Parent and pt:IsA("BasePart") then
			pcall(function() pt.CanCollide=orig end)
		end
	end
	table.clear(Cache.NoclipOrigCollide)
end

function Fn.applyFlyState(enabled)
	State.FlyEnabled=enabled
	local ch=LocalPlayer.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	if enabled then
		Runtime.wasFlyingActive=true
		if hrp then
			pcall(function()
				hrp.AssemblyLinearVelocity=Vector3.zero
				hrp.AssemblyAngularVelocity=Vector3.zero
			end)
		end
		if hum and hum.Health>0 and not (hrp and hrp.Anchored) then
			pcall(function() hum.PlatformStand=true end)
		end
	else
		if Runtime.wasFlyingActive then
			Runtime.wasFlyingActive=false
			if hrp then
				pcall(function()
					hrp.AssemblyLinearVelocity=Vector3.zero
					hrp.AssemblyAngularVelocity=Vector3.zero
				end)
			end
			if hum then
				pcall(function()
					hum.PlatformStand=false
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end)
			end
		end
	end
end

function Fn.applyNoclipState(enabled)
	State.NoclipEnabled=enabled
	if enabled then
		Runtime.wasNoclipActive=true
	elseif Runtime.wasNoclipActive and not (State.AutoWin and State.AutoWinType=="Legit") then
		Runtime.wasNoclipActive=false
		Fn.restoreNoclipParts()
	end
end

function Fn.applyWalkAndJumpStats(char)
	local ch=char or LocalPlayer.Character
	if not ch then return end
	local hum=ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health<=0 then return end
	if hrp and hrp.Anchored and not State.NoFreeze then return end
	pcall(function()
		if hum.WalkSpeed>0.1 or State.WalkSpeed~=16 or State.NoFreeze then
			if not (hum.WalkSpeed<=0.1 and State.WalkSpeed==16 and not State.NoFreeze) then
				hum.WalkSpeed=State.WalkSpeed
			end
		end
		hum.UseJumpPower=true
		hum.JumpPower=State.JumpPower
		hum.JumpHeight=math.max(1,State.JumpPower*0.144)
	end)
end

function Fn.applyJumpVelocityBoost(ch)
	if Runtime.Unloaded or State.JumpPower<=50 then return end
	local now=tick()
	if (now-Runtime.LastJumpBoostClock)<0.12 then return end
	Runtime.LastJumpBoostClock=now
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	if hrp and not hrp.Anchored then
		task.defer(function()
			if hrp and hrp.Parent then
				local v=hrp.AssemblyLinearVelocity
				if v.Y<State.JumpPower then
					hrp.AssemblyLinearVelocity=Vector3.new(v.X,State.JumpPower,v.Z)
				end
			end
		end)
	end
end

trackConn(Svc.UserInputService.JumpRequest:Connect(function()
	if Runtime.Unloaded then return end
	local ch=LocalPlayer.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health<=0 then return end
	if State.InfiniteJump then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			if hrp then
				local jumpVel=math.max(State.JumpPower,50)
				hrp.AssemblyLinearVelocity=Vector3.new(hrp.AssemblyLinearVelocity.X,math.max(hrp.AssemblyLinearVelocity.Y,jumpVel),hrp.AssemblyLinearVelocity.Z)
			end
		end)
	elseif State.JumpPower>50 and hum.FloorMaterial~=Enum.Material.Air then
		Fn.applyJumpVelocityBoost(ch)
	end
end))

trackConn(Svc.RunService.Stepped:Connect(function()
	if Runtime.Unloaded then return end
	local ch=LocalPlayer.Character
	local activeNoclip=State.NoclipEnabled or (State.AutoWin and State.AutoWinType=="Legit")
	if activeNoclip and ch then
		Runtime.wasNoclipActive=true
		for _,d in ipairs(ch:GetChildren()) do
			if d:IsA("BasePart") and (NoclipTargetNames[d.Name] or d.Name=="HumanoidRootPart") then
				if Cache.NoclipOrigCollide[d]==nil then
					Cache.NoclipOrigCollide[d]=d.CanCollide
				end
				if d.CanCollide then
					d.CanCollide=false
				end
			end
		end
	elseif Runtime.wasNoclipActive then
		Runtime.wasNoclipActive=false
		Fn.restoreNoclipParts()
	end
end))

-- Combat & Hitsounds
local WallCheckRP=RaycastParams.new()
WallCheckRP.FilterType=Enum.RaycastFilterType.Exclude
WallCheckRP.IgnoreWater=true

function Fn.isTargetVisible(origin,targetPart,localChar,targetChar,cam)
	local filter={}
	if localChar then table.insert(filter,localChar) end
	if cam then table.insert(filter,cam) end
	for _,ignName in ipairs({"Ray_Ignore","RayIgnore","Ignore","Debris","Bullets","Effects"}) do
		local f=workspace:FindFirstChild(ignName)
		if f then table.insert(filter,f) end
	end
	WallCheckRP.FilterDescendantsInstances=filter
	local curOrigin=origin
	for _=1,4 do
		local dir=targetPart.Position-curOrigin
		if dir.Magnitude<0.05 then return true end
		local res=workspace:Raycast(curOrigin,dir,WallCheckRP)
		if not res then return true end
		local hit=res.Instance
		if not hit then return true end
		if targetChar and hit:IsDescendantOf(targetChar) then return true end
		if (hit.Transparency>=0.9 and not hit.CanCollide) or hit.Name=="Clip" or hit.Name=="Glass" then
			table.insert(filter,hit)
			WallCheckRP.FilterDescendantsInstances=filter
			curOrigin=res.Position+(dir.Unit*0.05)
		else
			return false
		end
	end
	return false
end

function Fn.evaluateHitChance(forceRoll)
	if State.HitChance>=100 then Runtime.hitRollSuccess=true return true end
	if State.HitChance<=0 then Runtime.hitRollSuccess=false return false end
	local now=tick()
	if forceRoll or (now-Runtime.lastHitRollClock)>=0.28 then
		Runtime.lastHitRollClock=now
		Runtime.hitRollSuccess=(math.random(1,100)<=State.HitChance)
	end
	return Runtime.hitRollSuccess
end

function Fn.getClosestPlayer(ignoreCircle,ignoreWalls)
	local cam=workspace.CurrentCamera
	local c=LocalPlayer.Character
	local h=c and c:FindFirstChild("HumanoidRootPart")
	if not h or not cam then return nil,nil,nil,0 end
	local camOrigin=cam.CFrame.Position
	local vpCenter=Vector2.new(cam.ViewportSize.X*0.5,cam.ViewportSize.Y*0.5)
	local cl,cd,cp,cpart=nil,math.huge,nil,nil
	for _,p in ipairs(Svc.Players:GetPlayers()) do
		if p==LocalPlayer then continue end
		if State.SilentTeamCheck and Fn.isSameTeam(p,LocalPlayer) then continue end
		local oc=p.Character
		if not oc then continue end
		local hu=oc:FindFirstChildOfClass("Humanoid")
		local rawHp=Fn.getRealPlayerHealth(p,oc,hu)
		if not hu or rawHp<=0 then continue end
		local oh=oc:FindFirstChild("HumanoidRootPart")
		local targetPart=(State.SilentMode=="Torso") and (oc:FindFirstChild("UpperTorso") or oc:FindFirstChild("Torso") or oh) or oc:FindFirstChild("Head")
		if not oh or not targetPart then continue end
		if not ignoreCircle then
			local hp,on=cam:WorldToViewportPoint(targetPart.Position)
			if not on or hp.Z<0.1 then continue end
			if (Vector2.new(hp.X,hp.Y)-vpCenter).Magnitude>State.CircleRadius then continue end
		end
		local d=(oh.Position-h.Position).Magnitude
		if d<cd and d<1200 then
			if not ignoreWalls and not Fn.isTargetVisible(camOrigin,targetPart,c,oc,cam) then continue end
			cd,cl,cp,cpart=d,p,targetPart.Position,targetPart
		end
	end
	return cl,cp,cpart,cd
end

function Fn.isHoldingWeapon()
	local ch=LocalPlayer.Character
	if not ch then return false end
	if ch:FindFirstChildOfClass("Tool") or ch:FindFirstChild("EquippedTool") then return true end
	for _,obj in ipairs(ch:GetChildren()) do
		if obj:IsA("Model") and (Cache.DefusalWeapons[obj.Name:lower()] or obj:FindFirstChild("Handle") or obj:FindFirstChild("Muzzle") or obj:FindFirstChild("Barrel") or obj:FindFirstChild("Tip") or obj:FindFirstChild("Gun")) then
			return true
		end
	end
	local cam=workspace.CurrentCamera
	if cam then
		for _,c in ipairs(cam:GetChildren()) do
			if c:IsA("Model") then return true end
		end
	end
	return false
end

trackConn(Svc.UserInputService.InputBegan:Connect(function(inp,gp)
	if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
		Fn.evaluateHitChance(true)
		if not gp then
			Runtime.isFiringInput=true
			if Fn.isHoldingWeapon() then Runtime.lastWeaponFireClock=tick() end
		end
	end
end))

trackConn(Svc.UserInputService.InputEnded:Connect(function(inp)
	if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
		Runtime.isFiringInput=false
	end
end))

function Fn.bindLocalToolAttack(char)
	for _,cn in ipairs(Cache.LocalToolConns) do pcall(function() cn:Disconnect() end) end
	table.clear(Cache.LocalToolConns)
	if not char then return end
	local hum=char:FindFirstChildOfClass("Humanoid")
	if hum then
		table.insert(Cache.LocalToolConns,hum.Jumping:Connect(function(active)
			if active then Fn.applyJumpVelocityBoost(char) end
		end))
	end
	local function hookTool(t)
		if t:IsA("Tool") then
			if State.NoRecoil then Fn.patchRecoilContainer(t) end
			if State.InstantPlanting or State.InstantDefuse then Fn.patchBombTimers() end
			table.insert(Cache.LocalToolConns,t.Activated:Connect(function()
				Runtime.lastWeaponFireClock=tick()
				Fn.evaluateHitChance(true)
			end))
		end
	end
	for _,ch in ipairs(char:GetChildren()) do hookTool(ch) end
	table.insert(Cache.LocalToolConns,char.ChildAdded:Connect(hookTool))
	table.insert(Cache.LocalToolConns,char.DescendantAdded:Connect(function()
		if State.SelfChams then task.defer(Fn.updateSelfChams) end
	end))
	if State.NoFreeze then task.defer(Fn.applyNoFreeze,char) end
	if State.FlyEnabled then task.defer(Fn.applyFlyState,true) end
	if State.ThirdPerson then task.defer(Fn.applyThirdPerson,true) end
	if State.SelfChams then task.defer(Fn.updateSelfChams) end
	if State.ChinaHat then task.defer(Fn.updateChinaHat) end
	if State.TrailEnabled then task.defer(Fn.updatePlayerTrail) end
	task.defer(Fn.applyWalkAndJumpStats,char)
end
if LocalPlayer.Character then Fn.bindLocalToolAttack(LocalPlayer.Character) end
trackConn(LocalPlayer.CharacterAdded:Connect(Fn.bindLocalToolAttack))

function Fn.bindViewmodelShoot(cam)
	for _,cn in ipairs(Cache.ViewmodelConns) do pcall(function() cn:Disconnect() end) end
	table.clear(Cache.ViewmodelConns)
	if not cam then return end
	local function hookModel(m)
		if not m or not (m:IsA("Model") or m:IsA("Folder")) then return end
		if State.SelfChams then task.defer(Fn.updateSelfChams) end
		table.insert(Cache.ViewmodelConns,m.DescendantAdded:Connect(function(d)
			if Runtime.Unloaded then return end
			if State.SelfChams then task.defer(Fn.updateSelfChams) end
			if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				Runtime.lastWeaponFireClock=tick()
			elseif d:IsA("Sound") then
				local sn=d.Name:lower()
				if sn:find("fire") or sn:find("shoot") or sn:find("shot") then
					Runtime.lastWeaponFireClock=tick()
				end
			end
		end))
		for _,d in ipairs(m:GetDescendants()) do
			if d:IsA("Sound") then
				local sn=d.Name:lower()
				if sn:find("fire") or sn:find("shoot") or sn:find("shot") then
					table.insert(Cache.ViewmodelConns,d.Played:Connect(function() Runtime.lastWeaponFireClock=tick() end))
				end
			elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				table.insert(Cache.ViewmodelConns,d:GetPropertyChangedSignal("Enabled"):Connect(function()
					if d.Enabled then Runtime.lastWeaponFireClock=tick() end
				end))
			end
		end
	end
	for _,c in ipairs(cam:GetChildren()) do hookModel(c) end
	table.insert(Cache.ViewmodelConns,cam.ChildAdded:Connect(hookModel))
end
if workspace.CurrentCamera then Fn.bindViewmodelShoot(workspace.CurrentCamera) end
trackConn(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if workspace.CurrentCamera then Fn.bindViewmodelShoot(workspace.CurrentCamera) end
end))

local HitsoundIds={
	Neverlose="rbxassetid://8726881116",
	Skeet="rbxassetid://4817809188",
	Rust="rbxassetid://4764109000"
}
task.spawn(function()
	local toPreload={}
	for name,id in pairs(HitsoundIds) do
		local tmpl=Instance.new("Sound")
		tmpl.Name="LV_Preload_"..name
		tmpl.SoundId=id
		tmpl.Parent=Svc.SoundService
		Cache.PreloadedSoundTemplates[name]=tmpl
		table.insert(toPreload,tmpl)
	end
	pcall(function() Svc.ContentProvider:PreloadAsync(toPreload) end)
end)

function Fn.playRealHitsound()
	if not State.Hitsounds or Runtime.Unloaded then return end
	local now=tick()
	if (now-Runtime.lastHitsoundClock)<0.055 then return end
	Runtime.lastHitsoundClock=now
	local id=HitsoundIds[State.HitsoundType] or HitsoundIds.Neverlose
	local vol=math.clamp(tonumber(State.SoundVolume) or 3,1,10)
	pcall(function()
		local tmpl=Cache.PreloadedSoundTemplates[State.HitsoundType]
		local snd=tmpl and tmpl:Clone() or Instance.new("Sound")
		snd.SoundId=id
		snd.Volume=vol
		snd.Parent=Svc.SoundService
		snd:Play()
		pcall(function() Svc.SoundService:PlayLocalSound(snd) end)
		task.delay(2.5,function() if snd and snd.Parent then pcall(snd.Destroy,snd) end end)
	end)
end

task.spawn(function()
	local pg=LocalPlayer:WaitForChild("PlayerGui",10)
	if pg and not Runtime.Unloaded then
		trackConn(pg.DescendantAdded:Connect(function(d)
			if Runtime.Unloaded then return end
			if State.CustomCrosshair and d:IsA("GuiObject") and Fn.isRivalsCrosshairGui(d) then
				if Cache.HiddenRivalsCrosshairs[d]==nil then Cache.HiddenRivalsCrosshairs[d]=d.Visible end
				d.Visible=false
			end
			if d:IsA("GuiObject") and d.Name:lower():find("hitmarker") then
				trackConn(d:GetPropertyChangedSignal("Visible"):Connect(function()
					if d.Visible and State.Hitsounds and State.SoundsType=="Hitsound" and not Runtime.Unloaded then
						Fn.playRealHitsound()
					end
				end))
			end
		end))
		for _,d in ipairs(pg:GetDescendants()) do
			if d:IsA("GuiObject") and d.Name:lower():find("hitmarker") then
				trackConn(d:GetPropertyChangedSignal("Visible"):Connect(function()
					if d.Visible and State.Hitsounds and State.SoundsType=="Hitsound" and not Runtime.Unloaded then
						Fn.playRealHitsound()
					end
				end))
			end
		end
	end
end)

function Fn.bindLocalStatsMonitor()
	local function hookStatObj(obj)
		if not obj or not (obj:IsA("IntValue") or obj:IsA("NumberValue")) then return end
		local nl=obj.Name:lower()
		if nl:find("kill") then
			Runtime.LastLocalKills=obj.Value
			trackConn(obj.Changed:Connect(function(newVal)
				if Runtime.Unloaded then return end
				if newVal>Runtime.LastLocalKills and State.Hitsounds and State.SoundsType=="Deadsound" then
					Fn.playRealHitsound()
				end
				Runtime.LastLocalKills=newVal
			end))
		elseif nl:find("damage") or nl=="dmg" or nl=="adr" then
			Runtime.LastLocalDamage=obj.Value
			trackConn(obj.Changed:Connect(function(newVal)
				if Runtime.Unloaded then return end
				if newVal>Runtime.LastLocalDamage and State.Hitsounds and State.SoundsType=="Hitsound" then
					Fn.playRealHitsound()
				end
				Runtime.LastLocalDamage=newVal
			end))
		end
	end
	for _,folderName in ipairs({"leaderstats","Status","Data"}) do
		local f=LocalPlayer:FindFirstChild(folderName)
		if f then
			for _,c in ipairs(f:GetChildren()) do hookStatObj(c) end
			trackConn(f.ChildAdded:Connect(hookStatObj))
		end
	end
	trackConn(LocalPlayer.ChildAdded:Connect(function(c)
		if c.Name=="leaderstats" or c.Name=="Status" or c.Name=="Data" then
			for _,sub in ipairs(c:GetChildren()) do hookStatObj(sub) end
			trackConn(c.ChildAdded:Connect(hookStatObj))
		end
	end))
end
Fn.bindLocalStatsMonitor()

function Fn.hookServerHitConfirmRemote(rem)
	if not rem or not rem:IsA("RemoteEvent") or Cache.hookedHitRemotes[rem] then return end
	local n=rem.Name:lower()
	if n:find("hitmarker") or n:find("hitconfirm") or n:find("damageindicator") or n:find("showdamage") or n=="hit" or n=="damaged" or n=="kill" then
		Cache.hookedHitRemotes[rem]=true
		trackConn(rem.OnClientEvent:Connect(function(...)
			if not State.Hitsounds or Runtime.Unloaded then return end
			local isKillEvent=n:find("kill")~=nil
			local args={...}
			for i=1,#args do
				local a=args[i]
				if a==LocalPlayer or a==LocalPlayer.Name or a==LocalPlayer.UserId then
					if isKillEvent and State.SoundsType=="Deadsound" then
						Fn.playRealHitsound()
					elseif not isKillEvent and State.SoundsType=="Hitsound" then
						Fn.playRealHitsound()
					end
					return
				end
			end
		end))
	end
end

for _,obj in ipairs(Svc.ReplicatedStorage:GetDescendants()) do
	if obj:IsA("RemoteEvent") then Fn.hookServerHitConfirmRemote(obj) end
end
trackConn(Svc.ReplicatedStorage.DescendantAdded:Connect(function(obj)
	if obj:IsA("RemoteEvent") then Fn.hookServerHitConfirmRemote(obj) end
end))

function Fn.didLocalPlayerDamageEnemy(plr,char,hum)
	if not plr or plr==LocalPlayer or not char or not hum then return false end
	if Fn.isSameTeam(plr,LocalPlayer) then return false end
	if char:FindFirstChildOfClass("ForceField") then return false end
	local myChar=LocalPlayer.Character
	local myHum=myChar and myChar:FindFirstChildOfClass("Humanoid")
	local myHp=Fn.getRealPlayerHealth(LocalPlayer,myChar,myHum)
	if not myHum or myHp<=0 then return false end

	local creator=hum:FindFirstChild("creator") or char:FindFirstChild("creator")
	if creator and creator:IsA("ObjectValue") then
		return creator.Value==LocalPlayer
	end
	local attr=hum:GetAttribute("LastDamager") or char:GetAttribute("LastDamager") or hum:GetAttribute("Attacker") or char:GetAttribute("Attacker")
	if attr~=nil then
		return (attr==LocalPlayer.Name or attr==LocalPlayer.UserId)
	end

	local now=tick()
	if (now-(Cache.lastDamagedByMe[plr] or 0))<=0.85 then return true end
	if (Runtime.isFiringInput or (now-Runtime.lastWeaponFireClock)<=0.95 or State.SilentAim) and Fn.isHoldingWeapon() then
		if Runtime.CurrentTarget==plr then return true end
		local cam=workspace.CurrentCamera
		local targetHrp=char:FindFirstChild("HumanoidRootPart")
		if cam and targetHrp then
			local toEnemy=targetHrp.Position-cam.CFrame.Position
			if toEnemy.Magnitude>0.1 and toEnemy.Magnitude<500 and cam.CFrame.LookVector:Dot(toEnemy.Unit)>=0.86 then
				return true
			end
		end
	end
	return false
end

function Fn.processEnemyHealthDelta(plr,char,hum,newHp)
	if Runtime.Unloaded or not plr or plr==LocalPlayer then return end
	local prevHp=Cache.EnemyLastHp[plr]
	if prevHp==nil then
		Cache.EnemyLastHp[plr]=newHp
		Cache.EnemyDeathSoundPlayed[plr]=(newHp<=0)
		return
	end
	if newHp<prevHp and prevHp>0 then
		local dmgUs=Fn.didLocalPlayerDamageEnemy(plr,char,hum)
		if dmgUs then Cache.lastDamagedByMe[plr]=tick() end
		if State.Hitsounds then
			if State.SoundsType=="Hitsound" and dmgUs then
				Fn.playRealHitsound()
			elseif State.SoundsType=="Deadsound" and newHp<=0 and not Cache.EnemyDeathSoundPlayed[plr] then
				if dmgUs or ((tick()-(Cache.lastDamagedByMe[plr] or 0))<=1.6) then
					Cache.EnemyDeathSoundPlayed[plr]=true
					Fn.playRealHitsound()
				end
			end
		end
	end
	if newHp>0 then
		Cache.EnemyDeathSoundPlayed[plr]=false
	end
	Cache.EnemyLastHp[plr]=newHp
end

function Fn.clearPlayerConns(plr)
	if Cache.PlayerConns[plr] then
		for _,cn in ipairs(Cache.PlayerConns[plr]) do pcall(function() cn:Disconnect() end) end
		Cache.PlayerConns[plr]=nil
	end
end

function Fn.monitorEnemyHitsound(plr,char)
	if not plr or plr==LocalPlayer or not char or Runtime.Unloaded then return end
	local hum=char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid",5)
	if not hum or Runtime.Unloaded then return end
	Cache.PlayerConns[plr]=Cache.PlayerConns[plr] or {}

	local initHp=Fn.getRealPlayerHealth(plr,char,hum)
	Cache.EnemyLastHp[plr]=initHp
	Cache.EnemyDeathSoundPlayed[plr]=(initHp<=0)

	local function checkNow()
		Fn.processEnemyHealthDelta(plr,char,hum,Fn.getRealPlayerHealth(plr,char,hum))
	end

	table.insert(Cache.PlayerConns[plr],hum.HealthChanged:Connect(checkNow))
	table.insert(Cache.PlayerConns[plr],hum.Died:Connect(function()
		Fn.processEnemyHealthDelta(plr,char,hum,0)
	end))
	for _,attrName in ipairs({"Health","HP","CurrentHealth","CurrentHP"}) do
		table.insert(Cache.PlayerConns[plr],char:GetAttributeChangedSignal(attrName):Connect(checkNow))
		table.insert(Cache.PlayerConns[plr],plr:GetAttributeChangedSignal(attrName):Connect(checkNow))
	end
	local function bindHealthValues(root)
		if not root then return end
		for _,d in ipairs(root:GetDescendants()) do
			if (d:IsA("NumberValue") or d:IsA("IntValue")) then
				local nl=d.Name:lower()
				if nl=="health" or nl=="hp" or nl=="currenthealth" or nl=="currenthp" then
					table.insert(Cache.PlayerConns[plr],d.Changed:Connect(checkNow))
				end
			end
		end
		table.insert(Cache.PlayerConns[plr],root.DescendantAdded:Connect(function(d)
			if (d:IsA("NumberValue") or d:IsA("IntValue")) then
				local nl=d.Name:lower()
				if nl=="health" or nl=="hp" or nl=="currenthealth" or nl=="currenthp" then
					table.insert(Cache.PlayerConns[plr],d.Changed:Connect(checkNow))
					checkNow()
				end
			end
		end))
	end
	bindHealthValues(char)
	bindHealthValues(plr)
end

function Fn.setupPlayerMonitor(plr)
	if plr==LocalPlayer then return end
	Fn.clearPlayerConns(plr)
	Cache.PlayerConns[plr]={}
	if plr.Character then task.spawn(Fn.monitorEnemyHitsound,plr,plr.Character) end
	table.insert(Cache.PlayerConns[plr],plr.CharacterAdded:Connect(function(c) Fn.monitorEnemyHitsound(plr,c) end))
end

for _,plr in ipairs(Svc.Players:GetPlayers()) do Fn.setupPlayerMonitor(plr) end
trackConn(Svc.Players.PlayerAdded:Connect(Fn.setupPlayerMonitor))

function Fn.aimbotLoop()
	while State.SilentAim and not Runtime.Unloaded do
		local plr,tp,tpart,dist=Fn.getClosestPlayer(false,false)
		Runtime.CurrentTarget,Runtime.CurrentTargetPart,Runtime.CurrentTargetDist=plr,tpart,dist or 0
		if plr then
			if plr~=Runtime.lastRolledTarget then Runtime.lastRolledTarget=plr Fn.evaluateHitChance(true) end
			local cam=workspace.CurrentCamera
			if tp and cam and Fn.evaluateHitChance(false) then
				cam.CFrame=CFrame.new(cam.CFrame.Position,tp)
			end
		else
			Runtime.lastRolledTarget=nil
		end
		task.wait(0.005)
	end
end

function Fn.toggleAimbot(v)
	State.SilentAim=v
	if Runtime.aimbotThread then pcall(task.cancel,Runtime.aimbotThread) Runtime.aimbotThread=nil end
	if v then
		Fn.evaluateHitChance(true)
		Runtime.aimbotThread=trackThread(Fn.aimbotLoop)
	else
		Runtime.CurrentTarget,Runtime.CurrentTargetPart,Runtime.CurrentTargetDist,Runtime.lastRolledTarget=nil,nil,0,nil
	end
end

-- Auto Win (Supports "Rage" and "Legit")
function Fn.ensureWeaponEquippedForAutoWin(char,hum)
	if not char or not hum then return end
	local curTool=char:FindFirstChildOfClass("Tool")
	if curTool and not curTool.Name:lower():find("knife") and not curTool.Name:lower():find("c4") and not curTool.Name:lower():find("bomb") then
		return
	end
	local bp=LocalPlayer:FindFirstChildOfClass("Backpack")
	if bp then
		for _,t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and not t.Name:lower():find("knife") and not t.Name:lower():find("c4") and not t.Name:lower():find("bomb") then
				pcall(function() hum:EquipTool(t) end)
				return
			end
		end
	end
end

function Fn.triggerBuiltInFire()
	Runtime.lastWeaponFireClock=tick()
	Runtime.isFiringInput=true
	local ch=LocalPlayer.Character
	local tl=ch and ch:FindFirstChildOfClass("Tool")
	if tl then
		pcall(function() tl:Activate() end)
	end
	pcall(function()
		if type(mouse1press)=="function" then
			mouse1press()
			task.delay(0.025,function() pcall(mouse1release) end)
		end
	end)
	for _,folderName in ipairs({"Remotes","Events","Network","WeaponRemotes"}) do
		local f=Svc.ReplicatedStorage:FindFirstChild(folderName)
		if f then
			for _,rem in ipairs(f:GetDescendants()) do
				if rem:IsA("RemoteEvent") then
					local rn=rem.Name:lower()
					if rn=="shoot" or rn=="fire" or rn=="fireweapon" or rn=="shootweapon" then
						pcall(function() rem:FireServer() end)
					end
				end
			end
		end
	end
end

function Fn.getEnemySpawnSkyAnchor()
	local sumPos=Vector3.zero
	local count=0
	for _,plr in ipairs(Svc.Players:GetPlayers()) do
		if plr~=LocalPlayer and not Fn.isSameTeam(plr,LocalPlayer) and not Fn.isInLobbyOrSpec(plr) then
			local ch=plr.Character
			local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
			local hum=ch and ch:FindFirstChildOfClass("Humanoid")
			local hp=Fn.getRealPlayerHealth(plr,ch,hum)
			if hrp and hp>0 then
				sumPos=sumPos+hrp.Position
				count=count+1
			end
		end
	end
	if count>0 then
		return (sumPos/count)+Vector3.new(0,125,0)
	end
	for _,obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") or obj.Name:lower():find("spawn") then
			if obj:IsA("BasePart") then
				return obj.Position+Vector3.new(0,125,0)
			end
		end
	end
	return nil
end

local LegitFloorRP=RaycastParams.new()
LegitFloorRP.FilterType=Enum.RaycastFilterType.Exclude
LegitFloorRP.IgnoreWater=true

function Fn.autoWinLoop()
	local lastShotTick=0
	local lastStepTick=tick()
	local orbitAngle=0
	while State.AutoWin and not Runtime.Unloaded do
		local now=tick()
		local dt=math.clamp(now-lastStepTick,0.005,0.05)
		lastStepTick=now

		local ch=LocalPlayer.Character
		local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
		local hum=ch and ch:FindFirstChildOfClass("Humanoid")
		local myHp=Fn.getRealPlayerHealth(LocalPlayer,ch,hum)

		if hrp and hum and myHp>0 and not Fn.isInLobbyOrSpec(LocalPlayer) then
			if State.AutoWinType=="Legit" then
				local isFrozen=hrp.Anchored or (hum.WalkSpeed<=0.1 and not State.NoFreeze)
				if isFrozen then
					Runtime.isFiringInput=false
				else
					Fn.ensureWeaponEquippedForAutoWin(ch,hum)
					hum.PlatformStand=false
					hum.AutoRotate=false

					local visPlr,visPos,visPart,visDist=Fn.getClosestPlayer(true,false)
					local navPlr,navPos=Fn.getClosestPlayer(true,true)
					local cam=workspace.CurrentCamera

					if visPlr and visPos and cam then
						Runtime.CurrentTarget=visPlr
						Runtime.CurrentTargetPart=visPart
						Cache.lastDamagedByMe[visPlr]=now

						local flatLook=Vector3.new(visPos.X,hrp.Position.Y,visPos.Z)
						if (flatLook-hrp.Position).Magnitude>0.05 then
							hrp.CFrame=CFrame.new(hrp.Position,flatLook)
						end
						cam.CFrame=CFrame.new(cam.CFrame.Position,visPos)

						if visDist and visDist>55 then
							local moveDir=(flatLook-hrp.Position).Unit
							hum:Move(moveDir,false)
							hrp.CFrame=hrp.CFrame+(moveDir*(28*dt))
						else
							hum:Move(Vector3.zero,false)
						end

						if (now-lastShotTick)>=0.095 then
							lastShotTick=now
							Fn.triggerBuiltInFire()
						end
					elseif navPlr and navPos then
						Runtime.isFiringInput=false
						local toEnemy=Vector3.new(navPos.X-hrp.Position.X,0,navPos.Z-hrp.Position.Z)
						if toEnemy.Magnitude>1.5 then
							local moveDir=toEnemy.Unit
							local rushSpeed=42
							local nextPos=hrp.Position+(moveDir*(rushSpeed*dt))

							local filter={ch}
							if cam then table.insert(filter,cam) end
							LegitFloorRP.FilterDescendantsInstances=filter
							local floorRes=workspace:Raycast(nextPos+Vector3.new(0,4,0),Vector3.new(0,-14,0),LegitFloorRP)
							if floorRes then
								local targetY=floorRes.Position.Y+3.0
								nextPos=Vector3.new(nextPos.X,hrp.Position.Y+((targetY-hrp.Position.Y)*math.min(1,dt*14)),nextPos.Z)
							else
								nextPos=Vector3.new(nextPos.X,hrp.Position.Y+((navPos.Y-hrp.Position.Y)*math.min(1,dt*6)),nextPos.Z)
							end

							local lookPoint=Vector3.new(navPos.X,nextPos.Y,navPos.Z)
							hrp.AssemblyLinearVelocity=Vector3.new(0,hrp.AssemblyLinearVelocity.Y,0)
							hrp.CFrame=CFrame.new(nextPos,lookPoint)
							hum:Move(moveDir,false)

							if cam then
								local desiredLook=CFrame.new(cam.CFrame.Position,navPos)
								cam.CFrame=cam.CFrame:Lerp(desiredLook,math.min(1,dt*14))
							end
						end
					else
						Runtime.isFiringInput=false
						hum:Move(Vector3.zero,false)
					end
				end
			else
				Fn.ensureWeaponEquippedForAutoWin(ch,hum)
				local skyAnchor=Fn.getEnemySpawnSkyAnchor()
				local targetPlr,targetPos,targetPart=Fn.getClosestPlayer(true,true)

				if skyAnchor then
					orbitAngle=(orbitAngle+0.55)%(math.pi*2)
					local radius=math.random(35,68)
					local jx=math.cos(orbitAngle)*radius+math.random(-22,22)
					local jy=math.sin(orbitAngle*1.7)*18+math.random(-12,18)
					local jz=math.sin(orbitAngle)*radius+math.random(-22,22)
					local evasivePos=skyAnchor+Vector3.new(jx,jy,jz)

					hum.PlatformStand=true
					hrp.AssemblyLinearVelocity=Vector3.zero
					hrp.AssemblyAngularVelocity=Vector3.zero
					local aaSpin=CFrame.Angles(math.rad(math.random(-85,85)),math.rad(math.random(-180,180)),math.rad(math.random(-85,85)))
					hrp.CFrame=CFrame.new(evasivePos)*aaSpin
				end

				local cam=workspace.CurrentCamera
				if targetPlr and targetPos and cam then
					Runtime.CurrentTarget=targetPlr
					Runtime.CurrentTargetPart=targetPart
					cam.CFrame=CFrame.new(cam.CFrame.Position,targetPos)
					Cache.lastDamagedByMe[targetPlr]=now
					if (now-lastShotTick)>=0.075 then
						lastShotTick=now
						Fn.triggerBuiltInFire()
					end
				else
					Runtime.isFiringInput=false
				end
			end
		else
			Runtime.isFiringInput=false
		end
		task.wait(0.01)
	end
	Runtime.isFiringInput=false
	local ch=LocalPlayer.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and not State.FlyEnabled then
		pcall(function()
			hum.PlatformStand=false
			hum.AutoRotate=true
			hum:Move(Vector3.zero,false)
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end
end

function Fn.toggleAutoWin(v)
	State.AutoWin=v
	if Runtime.autoWinThread then pcall(task.cancel,Runtime.autoWinThread) Runtime.autoWinThread=nil end
	if v then
		Runtime.autoWinThread=trackThread(Fn.autoWinLoop)
	else
		Runtime.isFiringInput=false
		if not State.NoclipEnabled and Runtime.wasNoclipActive then
			Runtime.wasNoclipActive=false
			Fn.restoreNoclipParts()
		end
		local ch=LocalPlayer.Character
		local hum=ch and ch:FindFirstChildOfClass("Humanoid")
		if hum and not State.FlyEnabled then
			pcall(function()
				hum.PlatformStand=false
				hum.AutoRotate=true
				hum:Move(Vector3.zero,false)
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end
	end
end

UI.ToggleSilentAim=UI.TabCombat:Toggle({Title=L("SilentAim"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.toggleAimbot(v)
end})
UI.ToggleSilentTeamCheck=UI.TabCombat:Toggle({Title=L("SilentTeamCheck"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SilentTeamCheck=v
end})
UI.DropSilentMode=UI.TabCombat:Dropdown({Title=L("SilentMode"),Values={"Head","Torso"},Value="Head",Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SilentMode=v
end})
UI.SliderHitChance=UI.TabCombat:Slider({Title=L("HitChance"),Step=1,Value={Min=1,Max=100,Default=100},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.HitChance=math.clamp(tonumber(v) or 100,1,100)
	Fn.evaluateHitChance(true)
end})
UI.ToggleShowCircle=UI.TabCombat:Toggle({Title=L("ShowCircle"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ShowCircle=v
	Gui.CircleGui.Enabled=v
end})
UI.PickerCircleColor=UI.TabCombat:Colorpicker({Title=L("CircleColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.CircleColor=c
	Fn.updateCircleVisual()
end})
UI.SliderCircleFill=UI.TabCombat:Slider({Title=L("CircleFill"),Step=1,Value={Min=0,Max=100,Default=14},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.CircleFill=math.clamp(tonumber(v) or 14,0,100)
	Fn.updateCircleVisual()
end})
UI.SliderCircleSize=UI.TabCombat:Slider({Title=L("CircleSize"),Step=1,Value={Min=20,Max=400,Default=100},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.CircleRadius=math.clamp(tonumber(v) or 100,20,400)
	Fn.updateCircleVisual()
end})
UI.ToggleNoRecoil=UI.TabCombat:Toggle({Title=L("NoRecoil"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyDefusalNoRecoil(v)
end})

-- Optimization & Visual Controls
local OrigLighting={
	GlobalShadows=Svc.Lighting.GlobalShadows,
	FogEnd=Svc.Lighting.FogEnd,
	EnvironmentDiffuseScale=Svc.Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale=Svc.Lighting.EnvironmentSpecularScale,
	Technology=Svc.Lighting.Technology
}

function Fn.optimizePart(obj)
	if obj:IsA("BasePart") then obj.CastShadow=false
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then obj.Enabled=false end
end

function Fn.applyFpsBoost(enabled)
	State.FpsBoost=enabled
	task.spawn(function()
		pcall(function()
			if enabled then
				OrigLighting.GlobalShadows,OrigLighting.FogEnd,OrigLighting.EnvironmentDiffuseScale,OrigLighting.EnvironmentSpecularScale,OrigLighting.Technology=Svc.Lighting.GlobalShadows,Svc.Lighting.FogEnd,Svc.Lighting.EnvironmentDiffuseScale,Svc.Lighting.EnvironmentSpecularScale,Svc.Lighting.Technology
				Svc.Lighting.GlobalShadows,Svc.Lighting.FogEnd,Svc.Lighting.EnvironmentDiffuseScale,Svc.Lighting.EnvironmentSpecularScale,Svc.Lighting.Technology=false,9e9,0,0,Enum.Technology.Compatibility
				for _,v in ipairs(Svc.Lighting:GetChildren()) do
					if v:IsA("PostEffect") and v.Enabled then Cache.DisabledPostEffects[v]=true v.Enabled=false end
				end
				local terrain=workspace:FindFirstChildOfClass("Terrain")
				if terrain then terrain.WaterWaveSize,terrain.WaterWaveSpeed,terrain.WaterReflectance,terrain.WaterTransparency=0,0,0,0 end
				if not Runtime.FpsDescConn then
					Runtime.FpsDescConn=trackConn(workspace.DescendantAdded:Connect(function(d) if State.FpsBoost then Fn.optimizePart(d) end end))
				end
				settings().Rendering.QualityLevel=1
				local desc=workspace:GetDescendants()
				for i=1,#desc do
					if not State.FpsBoost or Runtime.Unloaded then break end
					Fn.optimizePart(desc[i])
					if i%250==0 then task.wait() end
				end
			else
				Svc.Lighting.GlobalShadows,Svc.Lighting.FogEnd,Svc.Lighting.EnvironmentDiffuseScale,Svc.Lighting.EnvironmentSpecularScale,Svc.Lighting.Technology=OrigLighting.GlobalShadows,OrigLighting.FogEnd,OrigLighting.EnvironmentDiffuseScale,OrigLighting.EnvironmentSpecularScale,OrigLighting.Technology
				for v in pairs(Cache.DisabledPostEffects) do if v and v.Parent then v.Enabled=true end end
				table.clear(Cache.DisabledPostEffects)
			end
		end)
	end)
end

function Fn.applyPingOptimization(enabled)
	State.PingOpt=enabled
	if Runtime.PingLoopThread then pcall(task.cancel,Runtime.PingLoopThread) Runtime.PingLoopThread=nil end
	pcall(function() local s=settings() if s and s:FindFirstChild("Network") then s.Network.IncomingReplicationLag=0 end end)
	if enabled then
		Runtime.PingLoopThread=trackThread(function()
			while State.PingOpt and not Runtime.Unloaded do
				pcall(function()
					local ch=LocalPlayer.Character
					local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
					if hrp then LocalPlayer.ReplicationFocus=hrp end
					local s=settings()
					if s and s:FindFirstChild("Network") then s.Network.IncomingReplicationLag=0 end
				end)
				task.wait(1.5)
			end
		end)
	else
		pcall(function() LocalPlayer.ReplicationFocus=nil end)
	end
end

UI.ToggleEspBox=UI.TabVisuals:Toggle({Title=L("EspBox"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.EspBox=v
	Fn.updateEspBoxes()
end})
UI.ToggleEspTeamCheck=UI.TabVisuals:Toggle({Title=L("EspTeamCheck"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.EspTeamCheck=v
	Fn.updateEspBoxes()
	Fn.updatePlayerLines()
end})
UI.PickerEspBoxColor=UI.TabVisuals:Colorpicker({Title=L("EspBoxColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.EspBoxColor=c
	Fn.updateEspBoxes()
end})
UI.ToggleShowNicknameEsp=UI.TabVisuals:Toggle({Title=L("ShowNicknameEsp"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ShowNicknameEsp=v
	Fn.updateEspBoxes()
end})
UI.ToggleShowHpEsp=UI.TabVisuals:Toggle({Title=L("ShowHpEsp"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ShowHpEsp=v
	Fn.updateEspBoxes()
end})
UI.ToggleShowGunEsp=UI.TabVisuals:Toggle({Title=L("ShowGunEsp"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ShowGunEsp=v
	Fn.updateEspBoxes()
end})
UI.ToggleShowDistanceEsp=UI.TabVisuals:Toggle({Title=L("ShowDistanceEsp"),Value=true,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ShowDistanceEsp=v
	Fn.updateEspBoxes()
end})
UI.PickerTextEspColor=UI.TabVisuals:Colorpicker({Title=L("TextEspColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.TextEspColor=c
	Fn.updateEspBoxes()
end})
UI.ToggleSelfChams=UI.TabVisuals:Toggle({Title=L("SelfChams"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SelfChams=v
	Fn.updateSelfChams()
end})
UI.DropSelfChamsStyle=UI.TabVisuals:Dropdown({Title=L("SelfChamsStyle"),Values={"Neon","ForceField","Glass","Flat","Metallic","Ice","Ghost"},Value="Neon",Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SelfChamsStyle=v
	Fn.updateSelfChams()
end})
UI.PickerSelfChamsColor=UI.TabVisuals:Colorpicker({Title=L("SelfChamsColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.SelfChamsColor=c
	Fn.updateSelfChams()
end})
UI.ToggleChinaHat=UI.TabVisuals:Toggle({Title=L("ChinaHat"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ChinaHat=v
	Fn.updateChinaHat()
end})
UI.PickerChinaHatColor=UI.TabVisuals:Colorpicker({Title=L("ChinaHatColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.ChinaHatColor=c
	Fn.updateChinaHat()
end})
UI.SliderChinaHatTransparency=UI.TabVisuals:Slider({Title=L("ChinaHatTransparency"),Step=1,Value={Min=0,Max=90,Default=35},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.ChinaHatTransparency=math.clamp(tonumber(v) or 35,0,90)
	Fn.updateChinaHat()
end})
UI.ToggleLandingCircle=UI.TabVisuals:Toggle({Title=L("LandingCircle"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.LandingCircle=v
end})
UI.PickerLandingCircleColor=UI.TabVisuals:Colorpicker({Title=L("LandingCircleColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.LandingCircleColor=c
end})
UI.ToggleTrail=UI.TabVisuals:Toggle({Title=L("Trail"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.TrailEnabled=v
	Fn.updatePlayerTrail()
end})
UI.PickerTrailColor=UI.TabVisuals:Colorpicker({Title=L("TrailColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.TrailColor=c
	Fn.updatePlayerTrail()
end})
UI.ToggleLines=UI.TabVisuals:Toggle({Title=L("Lines"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.Lines=v
	Fn.updatePlayerLines()
end})
UI.PickerLinesColor=UI.TabVisuals:Colorpicker({Title=L("LinesColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.LinesColor=c
	Fn.updatePlayerLines()
end})
UI.SliderLinesDistance=UI.TabVisuals:Slider({Title=L("LinesDistance"),Step=1,Value={Min=50,Max=200,Default=100},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.LinesDistance=math.clamp(math.floor((tonumber(v) or 100)+0.5),50,200)
	Fn.updatePlayerLines()
end})
UI.SliderTimeOfDay=UI.TabVisuals:Slider({Title=L("TimeOfDay"),Step=1,Value={Min=0,Max=24,Default=State.TimeOfDay},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	local val=math.clamp(math.floor((tonumber(v) or 14)+0.5),0,24)
	State.TimeOfDay=val
	Runtime.timeChangedByUser=true
	Svc.Lighting.ClockTime=val
end})
UI.ToggleFpsBoost=UI.TabVisuals:Toggle({Title=L("FpsBoost"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyFpsBoost(v)
end})
UI.TogglePingOpt=UI.TabVisuals:Toggle({Title=L("PingOpt"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyPingOptimization(v)
end})

-- Misc Tab
UI.ToggleSpinbot=UI.TabMisc:Toggle({Title=L("Spinbot"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.Spinbot=v
end})
UI.SliderSpinSpeed=UI.TabMisc:Slider({Title=L("SpinSpeed"),Step=1,Value={Min=1,Max=200,Default=50},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SpinSpeed=tonumber(v) or 50
end})
UI.ToggleThirdPerson=UI.TabMisc:Toggle({Title=L("ThirdPerson"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyThirdPerson(v)
end})
UI.ToggleNoFreeze=UI.TabMisc:Toggle({Title=L("NoFreeze"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.NoFreeze=v
	if v then Fn.applyNoFreeze() end
end})
UI.ToggleAntiSpectate=UI.TabMisc:Toggle({Title=L("AntiSpectate"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyAntiSpectate(v)
end})
UI.ToggleInvisSmoke=UI.TabMisc:Toggle({Title=L("InvisSmoke"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyInvisSmoke(v)
end})
UI.ToggleAspectRatio=UI.TabMisc:Toggle({Title=L("AspectRatio"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyAspectRatio(v)
end})
UI.SliderAspectRatioValue=UI.TabMisc:Slider({Title=L("AspectRatioValue"),Step=0.05,Value={Min=0.5,Max=1.0,Default=0.75},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.AspectRatioValue=math.clamp(tonumber(v) or 0.75,0.5,1.0)
end})
UI.ToggleInstantPlanting=UI.TabMisc:Toggle({Title=L("InstantPlanting"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyInstantPlanting(v)
end})
UI.ToggleInstantDefuse=UI.TabMisc:Toggle({Title=L("InstantDefuse"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyInstantDefuse(v)
end})
UI.ToggleAutoWin=UI.TabMisc:Toggle({Title=L("AutoWin"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.toggleAutoWin(v)
end})
UI.DropAutoWinType=UI.TabMisc:Dropdown({Title=L("AutoWinType"),Values={"Rage","Legit"},Value="Rage",Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.AutoWinType=(v=="Legit") and "Legit" or "Rage"
	if State.AutoWinType=="Rage" and not State.NoclipEnabled and Runtime.wasNoclipActive then
		Runtime.wasNoclipActive=false
		Fn.restoreNoclipParts()
	end
end})
UI.BtnInfiniteYield=UI.TabMisc:Button({
	Title=L("InfiniteYield"),
	Callback=function()
		if Runtime.infiniteYieldInjected then
			pcall(function()
				WindUI:Notify({Title="Litvin",Content=L("IYOnce"),Duration=2.5})
			end)
			return
		end
		Runtime.infiniteYieldInjected=true
		pcall(function()
			WindUI:Notify({Title="Litvin",Content=L("IYDone"),Duration=2.5})
		end)
		task.spawn(function()
			local src=Fn.safeHttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",4)
			if src then
				pcall(function() loadstring(src)() end)
			end
		end)
	end
})

UI.ToggleCustomCrosshair=UI.TabMisc:Toggle({Title=L("CustomCrosshair"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyCustomCrosshair(v)
end})
UI.ToggleSpinCustomCh=UI.TabMisc:Toggle({Title=L("SpinCustomCrosshair"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SpinCustomCrosshair=v
	if not v then Gui.CustomChHolder.Rotation=0 end
end})
UI.PickerCustomChColor=UI.TabMisc:Colorpicker({Title=L("CustomChColor"),Default=DEFAULT_WHITE,Callback=function(c)
	if Runtime.isLoadingConfig then return end
	State.CustomChColor=c
	Fn.updateCustomCrosshairStyle()
end})
UI.SliderCustomChSize=UI.TabMisc:Slider({Title=L("CustomChSize"),Step=1,Value={Min=4,Max=40,Default=13},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.CustomChSize=math.clamp(tonumber(v) or 13,4,40)
	Fn.updateCustomCrosshairStyle()
end})
UI.SliderCustomChSpeed=UI.TabMisc:Slider({Title=L("CustomChSpeed"),Step=1,Value={Min=0,Max=30,Default=8},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.CustomChSpeed=math.clamp(tonumber(v) or 8,0,30)
end})
UI.SliderCustomChThick=UI.TabMisc:Slider({Title=L("CustomChThick"),Step=1,Value={Min=1,Max=10,Default=3},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.CustomChThick=math.clamp(tonumber(v) or 3,1,10)
	Fn.updateCustomCrosshairStyle()
end})

UI.ToggleHitsounds=nil
UI.DropSoundsType=UI.TabMisc:Dropdown({Title=L("SoundsType"),Values={"Hitsound","Deadsound"},Value="Hitsound",Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SoundsType=v
	if UI.ToggleHitsounds then pcall(function() UI.ToggleHitsounds:SetTitle(v=="Deadsound" and "Deadsounds" or "Hitsounds") end) end
end})
UI.ToggleHitsounds=UI.TabMisc:Toggle({Title="Hitsounds",Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.Hitsounds=v
end})
UI.DropHitsoundType=UI.TabMisc:Dropdown({Title=L("HitsoundType"),Values={"Neverlose","Skeet","Rust"},Value="Neverlose",Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.HitsoundType=v
end})
UI.SliderSoundVolume=UI.TabMisc:Slider({Title=L("SoundVolume"),Step=1,Value={Min=1,Max=10,Default=3},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.SoundVolume=math.clamp(math.floor((tonumber(v) or 3)+0.5),1,10)
end})

-- Player Tab
UI.SliderWalkSpeed=UI.TabPlayer:Slider({Title=L("WalkSpeed"),Step=1,Value={Min=16,Max=120,Default=16},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.WalkSpeed=math.clamp(math.floor((tonumber(v) or 16)+0.5),16,120)
	Fn.applyWalkAndJumpStats()
end})
UI.SliderJumpPower=UI.TabPlayer:Slider({Title=L("JumpPower"),Step=1,Value={Min=50,Max=200,Default=50},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.JumpPower=math.clamp(math.floor((tonumber(v) or 50)+0.5),50,200)
	Fn.applyWalkAndJumpStats()
end})
UI.SliderFlySpeed=UI.TabPlayer:Slider({Title=L("FlySpeed"),Step=1,Value={Min=10,Max=150,Default=50},Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.FlySpeed=math.clamp(math.floor((tonumber(v) or 50)+0.5),10,150)
end})
UI.ToggleFly=UI.TabPlayer:Toggle({Title=L("Fly"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyFlyState(v)
end})
UI.ToggleInfiniteJump=UI.TabPlayer:Toggle({Title=L("InfiniteJump"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	State.InfiniteJump=v
end})
UI.ToggleNoclip=UI.TabPlayer:Toggle({Title=L("Noclip"),Value=false,Callback=function(v)
	if Runtime.isLoadingConfig then return end
	Fn.applyNoclipState(v)
end})

-- Configs & Settings
function Fn.ensureConfigFolder()
	pcall(function()
		if type(isfolder)=="function" and type(makefolder)=="function" and not isfolder(Runtime.ConfigFolder) then
			makefolder(Runtime.ConfigFolder)
		end
	end)
end

function Fn.serializeColor(c) return {math.floor(c.R*255+0.5),math.floor(c.G*255+0.5),math.floor(c.B*255+0.5)} end
function Fn.deserializeColor(t,fb)
	if type(t)=="table" and #t>=3 then
		local r=tonumber(t[1]) or 255
		local g=tonumber(t[2]) or 255
		local b=tonumber(t[3]) or 255
		if r<=1 and g<=1 and b<=1 and (r>0 or g>0 or b>0) then
			return Color3.new(math.clamp(r,0,1),math.clamp(g,0,1),math.clamp(b,0,1))
		end
		return Color3.fromRGB(math.clamp(math.floor(r+0.5),0,255),math.clamp(math.floor(g+0.5),0,255),math.clamp(math.floor(b+0.5),0,255))
	end
	return fb
end

function Fn.getSavedConfigList()
	local names,seen={},{}
	pcall(function()
		if type(listfiles)=="function" and type(isfolder)=="function" and isfolder(Runtime.ConfigFolder) then
			local files=listfiles(Runtime.ConfigFolder)
			if type(files)=="table" then
				for _,f in ipairs(files) do
					local b=tostring(f):match("([^/\\]+)%.json$")
					if b and not seen[b] then seen[b]=true table.insert(names,b) end
				end
			end
		end
	end)
	for k in pairs(Cache.MemoryConfigs) do if not seen[k] then seen[k]=true table.insert(names,k) end end
	if #names==0 then table.insert(names,"default") end
	return names
end

function Fn.setUiElementValue(elem,val)
	if not elem then return end
	pcall(function()
		if typeof(val)=="Color3" then
			if type(elem.SetColor)=="function" then
				elem:SetColor(val)
			elseif type(elem.SetValue)=="function" then
				elem:SetValue(val)
			elseif type(elem.Set)=="function" then
				elem:Set(val)
			elseif type(elem.Update)=="function" then
				elem:Update(val)
			end
		else
			if type(elem.Set)=="function" then
				elem:Set(val)
			elseif type(elem.SetValue)=="function" then
				elem:SetValue(val)
			elseif type(elem.Select)=="function" then
				elem:Select(val)
			elseif type(elem.Update)=="function" then
				elem:Update(val)
			end
		end
	end)
end

function Fn.refreshConfigDropdown()
	if UI.DropConfigs and type(UI.DropConfigs.Refresh)=="function" then
		local prevLoading=Runtime.isLoadingConfig
		Runtime.isLoadingConfig=true
		pcall(function()
			local list=Fn.getSavedConfigList()
			UI.DropConfigs:Refresh(list)
			local found=false
			for _,n in ipairs(list) do if n==Runtime.SelectedConfigName then found=true break end end
			if not found and list[1] then Runtime.SelectedConfigName=list[1] end
		end)
		Runtime.isLoadingConfig=prevLoading
	end
end

function Fn.saveConfigByName(name)
	if not name or name=="" then name="default" end
	local payload={}
	for k,v in pairs(State) do payload[k]=(typeof(v)=="Color3") and Fn.serializeColor(v) or v end
	local okEnc,encoded=pcall(function() return Svc.HttpService:JSONEncode(payload) end)
	if not okEnc then return end
	Cache.MemoryConfigs[name]=encoded
	Runtime.SelectedConfigName=name
	task.spawn(function()
		Fn.ensureConfigFolder()
		pcall(function()
			if type(writefile)=="function" then writefile(Runtime.ConfigFolder.."/"..name..".json",encoded) end
		end)
		Fn.refreshConfigDropdown()
	end)
end

function Fn.applyLanguageToUi()
	Fn.updateMainParagraphs()
	pcall(function() UI.TabMain:SetTitle(L("Main")) end)
	pcall(function() UI.TabCombat:SetTitle(L("Combat")) end)
	pcall(function() UI.TabVisuals:SetTitle(L("Visuals")) end)
	pcall(function() UI.TabMisc:SetTitle(L("Misc")) end)
	pcall(function() UI.TabPlayer:SetTitle(L("Player")) end)
	pcall(function() UI.TabSettings:SetTitle(L("Settings")) end)
	pcall(function() UI.ToggleSilentAim:SetTitle(L("SilentAim")) end)
	pcall(function() UI.ToggleSilentTeamCheck:SetTitle(L("SilentTeamCheck")) end)
	pcall(function() UI.DropSilentMode:SetTitle(L("SilentMode")) end)
	pcall(function() UI.SliderHitChance:SetTitle(L("HitChance")) end)
	pcall(function() UI.ToggleShowCircle:SetTitle(L("ShowCircle")) end)
	pcall(function() UI.PickerCircleColor:SetTitle(L("CircleColor")) end)
	pcall(function() UI.SliderCircleFill:SetTitle(L("CircleFill")) end)
	pcall(function() UI.SliderCircleSize:SetTitle(L("CircleSize")) end)
	pcall(function() UI.ToggleNoRecoil:SetTitle(L("NoRecoil")) end)
	pcall(function() UI.ToggleEspBox:SetTitle(L("EspBox")) end)
	pcall(function() UI.ToggleEspTeamCheck:SetTitle(L("EspTeamCheck")) end)
	pcall(function() UI.PickerEspBoxColor:SetTitle(L("EspBoxColor")) end)
	pcall(function() UI.ToggleShowNicknameEsp:SetTitle(L("ShowNicknameEsp")) end)
	pcall(function() UI.ToggleShowHpEsp:SetTitle(L("ShowHpEsp")) end)
	pcall(function() UI.ToggleShowGunEsp:SetTitle(L("ShowGunEsp")) end)
	pcall(function() UI.ToggleShowDistanceEsp:SetTitle(L("ShowDistanceEsp")) end)
	pcall(function() UI.PickerTextEspColor:SetTitle(L("TextEspColor")) end)
	pcall(function() UI.ToggleSelfChams:SetTitle(L("SelfChams")) end)
	pcall(function() UI.DropSelfChamsStyle:SetTitle(L("SelfChamsStyle")) end)
	pcall(function() UI.PickerSelfChamsColor:SetTitle(L("SelfChamsColor")) end)
	pcall(function() UI.ToggleChinaHat:SetTitle(L("ChinaHat")) end)
	pcall(function() UI.PickerChinaHatColor:SetTitle(L("ChinaHatColor")) end)
	pcall(function() UI.SliderChinaHatTransparency:SetTitle(L("ChinaHatTransparency")) end)
	pcall(function() UI.ToggleLandingCircle:SetTitle(L("LandingCircle")) end)
	pcall(function() UI.PickerLandingCircleColor:SetTitle(L("LandingCircleColor")) end)
	pcall(function() UI.ToggleTrail:SetTitle(L("Trail")) end)
	pcall(function() UI.PickerTrailColor:SetTitle(L("TrailColor")) end)
	pcall(function() UI.ToggleLines:SetTitle(L("Lines")) end)
	pcall(function() UI.PickerLinesColor:SetTitle(L("LinesColor")) end)
	pcall(function() UI.SliderLinesDistance:SetTitle(L("LinesDistance")) end)
	pcall(function() UI.SliderTimeOfDay:SetTitle(L("TimeOfDay")) end)
	pcall(function() UI.ToggleFpsBoost:SetTitle(L("FpsBoost")) end)
	pcall(function() UI.TogglePingOpt:SetTitle(L("PingOpt")) end)
	pcall(function() UI.ToggleSpinbot:SetTitle(L("Spinbot")) end)
	pcall(function() UI.SliderSpinSpeed:SetTitle(L("SpinSpeed")) end)
	pcall(function() UI.ToggleThirdPerson:SetTitle(L("ThirdPerson")) end)
	pcall(function() UI.ToggleNoFreeze:SetTitle(L("NoFreeze")) end)
	pcall(function() UI.ToggleAntiSpectate:SetTitle(L("AntiSpectate")) end)
	pcall(function() UI.ToggleInvisSmoke:SetTitle(L("InvisSmoke")) end)
	pcall(function() UI.ToggleAspectRatio:SetTitle(L("AspectRatio")) end)
	pcall(function() UI.SliderAspectRatioValue:SetTitle(L("AspectRatioValue")) end)
	pcall(function() UI.ToggleInstantPlanting:SetTitle(L("InstantPlanting")) end)
	pcall(function() UI.ToggleInstantDefuse:SetTitle(L("InstantDefuse")) end)
	pcall(function() UI.ToggleAutoWin:SetTitle(L("AutoWin")) end)
	pcall(function() UI.DropAutoWinType:SetTitle(L("AutoWinType")) end)
	pcall(function() UI.BtnInfiniteYield:SetTitle(L("InfiniteYield")) end)
	pcall(function() UI.ToggleCustomCrosshair:SetTitle(L("CustomCrosshair")) end)
	pcall(function() UI.ToggleSpinCustomCh:SetTitle(L("SpinCustomCrosshair")) end)
	pcall(function() UI.PickerCustomChColor:SetTitle(L("CustomChColor")) end)
	pcall(function() UI.SliderCustomChSize:SetTitle(L("CustomChSize")) end)
	pcall(function() UI.SliderCustomChSpeed:SetTitle(L("CustomChSpeed")) end)
	pcall(function() UI.SliderCustomChThick:SetTitle(L("CustomChThick")) end)
	pcall(function() UI.SliderWalkSpeed:SetTitle(L("WalkSpeed")) end)
	pcall(function() UI.SliderJumpPower:SetTitle(L("JumpPower")) end)
	pcall(function() UI.SliderFlySpeed:SetTitle(L("FlySpeed")) end)
	pcall(function() UI.ToggleFly:SetTitle(L("Fly")) end)
	pcall(function() UI.ToggleInfiniteJump:SetTitle(L("InfiniteJump")) end)
	pcall(function() UI.ToggleNoclip:SetTitle(L("Noclip")) end)
	pcall(function() UI.DropSoundsType:SetTitle(L("SoundsType")) end)
	pcall(function() UI.ToggleHitsounds:SetTitle(State.SoundsType=="Deadsound" and "Deadsounds" or "Hitsounds") end)
	pcall(function() UI.DropHitsoundType:SetTitle(L("HitsoundType")) end)
	pcall(function() UI.SliderSoundVolume:SetTitle(L("SoundVolume")) end)
	pcall(function() UI.DropLanguage:SetTitle(L("LangTitle")) end)
	pcall(function() UI.PickerThemeColor:SetTitle(L("ThemeColor")) end)
	pcall(function() UI.InputCfg:SetTitle(L("ConfigName")) end)
	pcall(function() UI.DropConfigs:SetTitle(L("SelectConfig")) end)
	pcall(function() UI.BtnSaveCfg:SetTitle(L("SaveCfg")) end)
	pcall(function() UI.BtnLoadCfg:SetTitle(L("LoadCfg")) end)
	pcall(function() UI.BtnDeleteCfg:SetTitle(L("DeleteCfg")) end)
	pcall(function() UI.BtnUnload:SetTitle(L("Unload")) end)
end

function Fn.loadConfigByName(name)
	if Runtime.isLoadingConfig or Runtime.Unloaded then return end
	name=(name and name~="") and name or Runtime.SelectedConfigName
	if not name or name=="" then return end
	Runtime.SelectedConfigName=name
	Runtime.isLoadingConfig=true
	task.spawn(function()
		if (tick()-Runtime.ScriptStartTick)<0.2 then
			task.wait(0.2)
		end
		local okAll,errAll=pcall(function()
			local raw=Cache.MemoryConfigs[name]
			if not raw then
				pcall(function()
					if type(readfile)=="function" and type(isfile)=="function" then
						local p=Runtime.ConfigFolder.."/"..name..".json"
						if isfile(p) then raw=readfile(p) end
					end
				end)
			end
			if type(raw)~="string" or raw=="" then return end
			local ok,data=pcall(function() return Svc.HttpService:JSONDecode(raw) end)
			if not ok or type(data)~="table" then return end

			local circCol=Fn.deserializeColor(data.CircleColor,DEFAULT_WHITE)
			local espCol=Fn.deserializeColor(data.EspBoxColor,DEFAULT_WHITE)
			local txtEspCol=Fn.deserializeColor(data.TextEspColor,DEFAULT_WHITE)
			local scCol=Fn.deserializeColor(data.SelfChamsColor,DEFAULT_WHITE)
			local chCol=Fn.deserializeColor(data.ChinaHatColor,DEFAULT_WHITE)
			local lcCol=Fn.deserializeColor(data.LandingCircleColor,DEFAULT_WHITE)
			local trCol=Fn.deserializeColor(data.TrailColor,DEFAULT_WHITE)
			local lnCol=Fn.deserializeColor(data.LinesColor,DEFAULT_WHITE)
			local custChCol=Fn.deserializeColor(data.CustomChColor,DEFAULT_WHITE)
			local thmCol=Fn.deserializeColor(data.ThemeColor,DEFAULT_WHITE)

			State.SilentTeamCheck=(data.SilentTeamCheck==nil) and true or (data.SilentTeamCheck==true)
			State.SilentMode=(data.SilentMode=="Torso") and "Torso" or "Head"
			State.HitChance=math.clamp(tonumber(data.HitChance) or 100,1,100)
			State.ShowCircle=(data.ShowCircle==true)
			Gui.CircleGui.Enabled=State.ShowCircle
			State.CircleColor=circCol
			State.CircleFill=math.clamp(tonumber(data.CircleFill) or 14,0,100)
			State.CircleRadius=math.clamp(tonumber(data.CircleRadius) or 100,20,400)
			Fn.updateCircleVisual()
			Fn.applyDefusalNoRecoil(data.NoRecoil==true)

			State.EspBoxColor=espCol
			State.TextEspColor=txtEspCol
			State.EspTeamCheck=(data.EspTeamCheck==nil) and true or (data.EspTeamCheck==true)
			State.ShowNicknameEsp=(data.ShowNicknameEsp==nil) and true or (data.ShowNicknameEsp==true)
			State.ShowHpEsp=(data.ShowHpEsp==nil) and true or (data.ShowHpEsp==true)
			State.ShowGunEsp=(data.ShowGunEsp==nil) and true or (data.ShowGunEsp==true)
			State.ShowDistanceEsp=(data.ShowDistanceEsp==nil) and true or (data.ShowDistanceEsp==true)
			State.EspBox=(data.EspBox==true)
			Fn.updateEspBoxes()

			State.SelfChamsColor=scCol
			State.SelfChamsStyle=SelfChamsStyles[data.SelfChamsStyle] and data.SelfChamsStyle or "Neon"
			State.SelfChams=(data.SelfChams==true)
			Fn.updateSelfChams()

			State.ChinaHatColor=chCol
			State.ChinaHatTransparency=math.clamp(tonumber(data.ChinaHatTransparency) or 35,0,90)
			State.ChinaHat=(data.ChinaHat==true)
			Fn.updateChinaHat()

			State.LandingCircleColor=lcCol
			State.LandingCircle=(data.LandingCircle==true)

			State.TrailColor=trCol
			State.TrailEnabled=(data.TrailEnabled==true)
			Fn.updatePlayerTrail()

			State.LinesColor=lnCol
			State.LinesDistance=math.clamp(math.floor((tonumber(data.LinesDistance) or 100)+0.5),50,200)
			State.Lines=(data.Lines==true)
			Fn.updatePlayerLines()

			if data.TimeOfDay~=nil then
				State.TimeOfDay=math.clamp(math.floor((tonumber(data.TimeOfDay) or State.TimeOfDay)+0.5),0,24)
				Runtime.timeChangedByUser=true
				Svc.Lighting.ClockTime=State.TimeOfDay
			end

			State.SpinSpeed=math.clamp(tonumber(data.SpinSpeed) or 50,1,200)
			State.Spinbot=(data.Spinbot==true)
			Fn.applyThirdPerson(data.ThirdPerson==true)
			State.NoFreeze=(data.NoFreeze==true)
			if State.NoFreeze then Fn.applyNoFreeze() end
			Fn.applyAntiSpectate(data.AntiSpectate==true)
			Fn.applyInvisSmoke(data.InvisSmoke==true)
			State.AspectRatioValue=math.clamp(tonumber(data.AspectRatioValue) or 0.75,0.5,1.0)
			Fn.applyAspectRatio(data.AspectRatio==true)
			Fn.applyInstantPlanting(data.InstantPlanting==true)
			Fn.applyInstantDefuse(data.InstantDefuse==true)
			State.AutoWinType=(data.AutoWinType=="Legit") and "Legit" or "Rage"
			local newAW=(data.AutoWin==true)
			if State.AutoWin~=newAW then Fn.toggleAutoWin(newAW) end

			State.CustomChColor=custChCol
			State.CustomChSize=math.clamp(tonumber(data.CustomChSize) or 13,4,40)
			State.CustomChSpeed=math.clamp(tonumber(data.CustomChSpeed) or 8,0,30)
			State.CustomChThick=math.clamp(tonumber(data.CustomChThick) or 3,1,10)
			State.SpinCustomCrosshair=(data.SpinCustomCrosshair==true)
			Fn.updateCustomCrosshairStyle()
			Fn.applyCustomCrosshair(data.CustomCrosshair==true)

			State.WalkSpeed=math.clamp(math.floor((tonumber(data.WalkSpeed) or 16)+0.5),16,120)
			State.JumpPower=math.clamp(math.floor((tonumber(data.JumpPower) or 50)+0.5),50,200)
			Fn.applyWalkAndJumpStats()
			State.FlySpeed=math.clamp(math.floor((tonumber(data.FlySpeed) or 50)+0.5),10,150)
			State.InfiniteJump=(data.InfiniteJump==true)
			Fn.applyNoclipState(data.NoclipEnabled==true)
			Fn.applyFlyState(data.FlyEnabled==true)

			State.SoundsType=(data.SoundsType=="Deadsound") and "Deadsound" or "Hitsound"
			State.Hitsounds=(data.Hitsounds==true)
			State.HitsoundType=(HitsoundIds[data.HitsoundType] and data.HitsoundType) or "Neverlose"
			State.SoundVolume=math.clamp(math.floor((tonumber(data.SoundVolume) or 3)+0.5),1,10)

			local newSA=(data.SilentAim==true)
			if State.SilentAim~=newSA then Fn.toggleAimbot(newSA) end
			local newFB=(data.FpsBoost==true)
			if State.FpsBoost~=newFB then Fn.applyFpsBoost(newFB) end
			local newPO=(data.PingOpt==true)
			if State.PingOpt~=newPO then Fn.applyPingOptimization(newPO) end

			if type(data.Language)=="string" and Languages[data.Language] and State.Language~=data.Language then
				State.Language=data.Language
				Fn.applyLanguageToUi()
			end

			Fn.setUiElementValue(UI.ToggleSilentAim,State.SilentAim)
			Fn.setUiElementValue(UI.ToggleSilentTeamCheck,State.SilentTeamCheck)
			Fn.setUiElementValue(UI.DropSilentMode,State.SilentMode)
			Fn.setUiElementValue(UI.SliderHitChance,State.HitChance)
			Fn.setUiElementValue(UI.ToggleShowCircle,State.ShowCircle)
			Fn.setUiElementValue(UI.PickerCircleColor,State.CircleColor)
			Fn.setUiElementValue(UI.SliderCircleFill,State.CircleFill)
			Fn.setUiElementValue(UI.SliderCircleSize,State.CircleRadius)
			Fn.setUiElementValue(UI.ToggleNoRecoil,State.NoRecoil)
			task.wait()

			Fn.setUiElementValue(UI.ToggleEspBox,State.EspBox)
			Fn.setUiElementValue(UI.ToggleEspTeamCheck,State.EspTeamCheck)
			Fn.setUiElementValue(UI.PickerEspBoxColor,State.EspBoxColor)
			Fn.setUiElementValue(UI.ToggleShowNicknameEsp,State.ShowNicknameEsp)
			Fn.setUiElementValue(UI.ToggleShowHpEsp,State.ShowHpEsp)
			Fn.setUiElementValue(UI.ToggleShowGunEsp,State.ShowGunEsp)
			Fn.setUiElementValue(UI.ToggleShowDistanceEsp,State.ShowDistanceEsp)
			Fn.setUiElementValue(UI.PickerTextEspColor,State.TextEspColor)
			Fn.setUiElementValue(UI.ToggleSelfChams,State.SelfChams)
			Fn.setUiElementValue(UI.DropSelfChamsStyle,State.SelfChamsStyle)
			Fn.setUiElementValue(UI.PickerSelfChamsColor,State.SelfChamsColor)
			Fn.setUiElementValue(UI.ToggleChinaHat,State.ChinaHat)
			Fn.setUiElementValue(UI.PickerChinaHatColor,State.ChinaHatColor)
			Fn.setUiElementValue(UI.SliderChinaHatTransparency,State.ChinaHatTransparency)
			Fn.setUiElementValue(UI.ToggleLandingCircle,State.LandingCircle)
			Fn.setUiElementValue(UI.PickerLandingCircleColor,State.LandingCircleColor)
			Fn.setUiElementValue(UI.ToggleTrail,State.TrailEnabled)
			Fn.setUiElementValue(UI.PickerTrailColor,State.TrailColor)
			Fn.setUiElementValue(UI.ToggleLines,State.Lines)
			Fn.setUiElementValue(UI.PickerLinesColor,State.LinesColor)
			Fn.setUiElementValue(UI.SliderLinesDistance,State.LinesDistance)
			Fn.setUiElementValue(UI.SliderTimeOfDay,State.TimeOfDay)
			Fn.setUiElementValue(UI.ToggleFpsBoost,State.FpsBoost)
			Fn.setUiElementValue(UI.TogglePingOpt,State.PingOpt)
			task.wait()

			Fn.setUiElementValue(UI.SliderSpinSpeed,State.SpinSpeed)
			Fn.setUiElementValue(UI.ToggleSpinbot,State.Spinbot)
			Fn.setUiElementValue(UI.ToggleThirdPerson,State.ThirdPerson)
			Fn.setUiElementValue(UI.ToggleNoFreeze,State.NoFreeze)
			Fn.setUiElementValue(UI.ToggleAntiSpectate,State.AntiSpectate)
			Fn.setUiElementValue(UI.ToggleInvisSmoke,State.InvisSmoke)
			Fn.setUiElementValue(UI.ToggleAspectRatio,State.AspectRatio)
			Fn.setUiElementValue(UI.SliderAspectRatioValue,State.AspectRatioValue)
			Fn.setUiElementValue(UI.ToggleInstantPlanting,State.InstantPlanting)
			Fn.setUiElementValue(UI.ToggleInstantDefuse,State.InstantDefuse)
			Fn.setUiElementValue(UI.DropAutoWinType,State.AutoWinType)
			Fn.setUiElementValue(UI.ToggleAutoWin,State.AutoWin)
			Fn.setUiElementValue(UI.ToggleCustomCrosshair,State.CustomCrosshair)
			Fn.setUiElementValue(UI.ToggleSpinCustomCh,State.SpinCustomCrosshair)
			Fn.setUiElementValue(UI.PickerCustomChColor,State.CustomChColor)
			Fn.setUiElementValue(UI.SliderCustomChSize,State.CustomChSize)
			Fn.setUiElementValue(UI.SliderCustomChSpeed,State.CustomChSpeed)
			Fn.setUiElementValue(UI.SliderCustomChThick,State.CustomChThick)
			Fn.setUiElementValue(UI.DropSoundsType,State.SoundsType)
			pcall(function() UI.ToggleHitsounds:SetTitle(State.SoundsType=="Deadsound" and "Deadsounds" or "Hitsounds") end)
			Fn.setUiElementValue(UI.DropHitsoundType,State.HitsoundType)
			Fn.setUiElementValue(UI.SliderSoundVolume,State.SoundVolume)
			Fn.setUiElementValue(UI.ToggleHitsounds,State.Hitsounds)
			task.wait()

			Fn.setUiElementValue(UI.SliderWalkSpeed,State.WalkSpeed)
			Fn.setUiElementValue(UI.SliderJumpPower,State.JumpPower)
			Fn.setUiElementValue(UI.SliderFlySpeed,State.FlySpeed)
			Fn.setUiElementValue(UI.ToggleFly,State.FlyEnabled)
			Fn.setUiElementValue(UI.ToggleInfiniteJump,State.InfiniteJump)
			Fn.setUiElementValue(UI.ToggleNoclip,State.NoclipEnabled)
			task.wait()

			if not Fn.colorsEqual(State.ThemeColor,thmCol) then
				Fn.applyWindTheme(thmCol)
			end
			Fn.setUiElementValue(UI.PickerThemeColor,thmCol)
		end)
		Runtime.isLoadingConfig=false
		if not okAll and errAll then
			warn("[Litvin] Config load error:",errAll)
		end
	end)
end

function Fn.deleteConfigByName(name)
	if not name or name=="" then return end
	Cache.MemoryConfigs[name]=nil
	pcall(function()
		if type(delfile)=="function" and type(isfile)=="function" then
			local p=Runtime.ConfigFolder.."/"..name..".json"
			if isfile(p) then delfile(p) end
		end
	end)
	Fn.refreshConfigDropdown()
end

UI.DropLanguage=UI.TabSettings:Dropdown({Title=L("LangTitle"),Values={"Русский","English","العربية","中文","한국어"},Value="Русский",Callback=function(v)
	if not Runtime.isLoadingConfig and Languages[v] then State.Language=v Fn.applyLanguageToUi() end
end})
UI.PickerThemeColor=UI.TabSettings:Colorpicker({Title=L("ThemeColor"),Default=DEFAULT_WHITE,Callback=function(c) if not Runtime.isLoadingConfig then Fn.applyWindTheme(c) end end})
UI.InputCfg=UI.TabSettings:Input({Title=L("ConfigName"),Placeholder="default",Callback=function(txt) if txt and txt~="" then Runtime.InputConfigName=txt end end})
UI.DropConfigs=UI.TabSettings:Dropdown({Title=L("SelectConfig"),Values=Fn.getSavedConfigList(),Value=Fn.getSavedConfigList()[1] or "default",Callback=function(v) Runtime.SelectedConfigName=v end})
UI.BtnSaveCfg=UI.TabSettings:Button({Title=L("SaveCfg"),Callback=function() Fn.saveConfigByName(Runtime.InputConfigName) end})
UI.BtnLoadCfg=UI.TabSettings:Button({Title=L("LoadCfg"),Callback=function() Fn.loadConfigByName(Runtime.SelectedConfigName) end})
UI.BtnDeleteCfg=UI.TabSettings:Button({Title=L("DeleteCfg"),Callback=function() Fn.deleteConfigByName(Runtime.SelectedConfigName) end})

function Fn.unloadScript()
	if Runtime.Unloaded then return end
	Runtime.Unloaded=true
	State.SilentAim,State.ShowCircle,State.EspBox,State.SelfChams,State.ChinaHat,State.LandingCircle,State.TrailEnabled,State.Lines,State.Spinbot,State.ThirdPerson,State.NoFreeze,State.AntiSpectate,State.InvisSmoke,State.AspectRatio,State.InstantPlanting,State.InstantDefuse,State.AutoWin,State.NoRecoil,State.Hitsounds,State.CustomCrosshair,State.SpinCustomCrosshair,State.FlyEnabled,State.InfiniteJump,State.NoclipEnabled=false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false
	if Runtime.aimbotThread then pcall(task.cancel,Runtime.aimbotThread) Runtime.aimbotThread=nil end
	if Runtime.autoWinThread then pcall(task.cancel,Runtime.autoWinThread) Runtime.autoWinThread=nil end
	for _,c in ipairs(Cache.Connections) do pcall(function() c:Disconnect() end) end
	table.clear(Cache.Connections)
	for _,cn in ipairs(Cache.LocalToolConns) do pcall(function() cn:Disconnect() end) end
	table.clear(Cache.LocalToolConns)
	for _,cn in ipairs(Cache.ViewmodelConns) do pcall(function() cn:Disconnect() end) end
	table.clear(Cache.ViewmodelConns)
	for plr in pairs(Cache.PlayerConns) do Fn.clearPlayerConns(plr) end
	for _,t in ipairs(Cache.Threads) do pcall(task.cancel,t) end
	table.clear(Cache.Threads)
	for _,plr in ipairs(Svc.Players:GetPlayers()) do
		Fn.removeEspBoxForPlayer(plr)
		Fn.removeLineForPlayer(plr)
	end
	for _,tmpl in pairs(Cache.PreloadedSoundTemplates) do pcall(function() tmpl:Destroy() end) end
	table.clear(Cache.PreloadedSoundTemplates)
	Fn.destroyChinaHat()
	Fn.destroyPlayerTrail()
	Fn.clearSelfChams()
	Fn.applyInvisSmoke(false)
	Fn.applyAspectRatio(false)
	Fn.applyAntiSpectate(false)
	Fn.applyInstantPlanting(false)
	Fn.applyInstantDefuse(false)
	Fn.applyNoclipState(false)
	Fn.applyThirdPerson(false)
	Fn.applyDefusalNoRecoil(false)
	pcall(function()
		local hum=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.PlatformStand=false
			hum.AutoRotate=true
			hum.WalkSpeed=16
			if hum.UseJumpPower then hum.JumpPower=50 end
		end
	end)
	if State.FpsBoost then Fn.applyFpsBoost(false) end
	if State.PingOpt then Fn.applyPingOptimization(false) end
	Fn.setRivalsCrosshairHidden(false)
	if Runtime.timeChangedByUser then pcall(function() Svc.Lighting.ClockTime=InitialClockTime end) end
	for _,g in ipairs({Gui.CircleGui,Gui.EspBoxGui,Gui.LinesGui,Gui.CustomCrosshairGui}) do pcall(function() if g and g.Parent then g:Destroy() end end) end
	pcall(function() Window:Destroy() end)
end

UI.BtnUnload=UI.TabSettings:Button({Title=L("Unload"),Callback=Fn.unloadScript})

trackConn(Svc.Players.PlayerRemoving:Connect(function(plr)
	Fn.clearPlayerConns(plr)
	Fn.removeEspBoxForPlayer(plr)
	Fn.removeLineForPlayer(plr)
	Cache.lastDamagedByMe[plr]=nil
	Cache.EnemyLastHp[plr]=nil
	Cache.EnemyDeathSoundPlayed[plr]=nil
	if Runtime.CurrentTarget==plr then Runtime.CurrentTarget,Runtime.CurrentTargetPart,Runtime.CurrentTargetDist=nil,nil,0 end
end))

local RenderState={lastCamLook=nil,customChAngle=0,lastSpecScanClock=0,wasAirborne=false}
trackConn(Svc.RunService.RenderStepped:Connect(function(rawDt)
	if Runtime.Unloaded then return end
	local dt=math.min(rawDt,0.05)

	Runtime.frameCounter=Runtime.frameCounter+1
	local now=tick()
	if (now-Runtime.lastFpsClock)>=0.5 then
		Runtime.currentFps=math.floor(Runtime.frameCounter/(now-Runtime.lastFpsClock)+0.5)
		Runtime.frameCounter=0
		Runtime.lastFpsClock=now
	end

	local cam=workspace.CurrentCamera
	if State.NoRecoil and cam then
		local curLook=cam.CFrame.LookVector
		if RenderState.lastCamLook and not State.SilentAim and not State.AutoWin then
			local dy=curLook.Y-RenderState.lastCamLook.Y
			if dy>0.004 and dy<0.22 and math.abs(curLook.X-RenderState.lastCamLook.X)<0.04 then
				cam.CFrame=CFrame.new(cam.CFrame.Position,cam.CFrame.Position+Vector3.new(curLook.X,RenderState.lastCamLook.Y,curLook.Z).Unit)
			end
		end
		RenderState.lastCamLook=cam.CFrame.LookVector
	else
		RenderState.lastCamLook=nil
	end

	if State.CustomCrosshair then
		if State.SpinCustomCrosshair and State.CustomChSpeed>0 then
			RenderState.customChAngle=(RenderState.customChAngle+(dt*State.CustomChSpeed*45))%360
			Gui.CustomChHolder.Rotation=RenderState.customChAngle
		else
			RenderState.customChAngle=0
			Gui.CustomChHolder.Rotation=0
		end
	else
		RenderState.customChAngle=0
		Gui.CustomChHolder.Rotation=0
	end

	Fn.updateEspBoxes()
	Fn.updatePlayerLines()

	if (now-RenderState.lastSpecScanClock)>=0.25 then
		RenderState.lastSpecScanClock=now
		if State.SelfChams then Fn.updateSelfChams() end
		if State.ChinaHat then Fn.updateChinaHat() end
		if State.TrailEnabled then Fn.updatePlayerTrail() end
		if State.Hitsounds then
			for _,plr in ipairs(Svc.Players:GetPlayers()) do
				if plr~=LocalPlayer and plr.Character then
					local hum=plr.Character:FindFirstChildOfClass("Humanoid")
					if hum then
						Fn.processEnemyHealthDelta(plr,plr.Character,hum,Fn.getRealPlayerHealth(plr,plr.Character,hum))
					end
				end
			end
		end
	end
end))

trackConn(Svc.RunService.Heartbeat:Connect(function(rawDt)
	if Runtime.Unloaded then return end
	local dt=math.min(rawDt,0.05)

	if Runtime.timeChangedByUser and Svc.Lighting.ClockTime~=State.TimeOfDay then
		Svc.Lighting.ClockTime=State.TimeOfDay
	end

	local ch=LocalPlayer.Character
	if not ch then RenderState.wasAirborne=false return end
	local hrp=ch:FindFirstChild("HumanoidRootPart")
	local hum=ch:FindFirstChildOfClass("Humanoid")

	if State.NoFreeze then
		Fn.applyNoFreeze(ch)
	end
	Fn.applyWalkAndJumpStats(ch)

	if hum and hrp and hum.Health>0 then
		local inAir=(hum.FloorMaterial==Enum.Material.Air)
		if inAir then
			RenderState.wasAirborne=true
		elseif RenderState.wasAirborne then
			RenderState.wasAirborne=false
			if State.LandingCircle then
				Fn.spawnLandingCircle(hrp.Position)
			end
		end
	else
		RenderState.wasAirborne=false
	end

	if State.FlyEnabled and not State.AutoWin and hrp and hum and hum.Health>0 then
		local isFrozen=hrp.Anchored or (hum.WalkSpeed<=0.1 and not Runtime.wasFlyingActive and not State.NoFreeze)
		if isFrozen then
			hrp.AssemblyLinearVelocity=Vector3.zero
			hrp.AssemblyAngularVelocity=Vector3.zero
		else
			Runtime.wasFlyingActive=true
			local cam=workspace.CurrentCamera
			local moveDir=hum.MoveDirection
			local vel=Vector3.zero
			if cam and moveDir.Magnitude>0.05 then
				local camLook=cam.CFrame.LookVector
				local camRight=cam.CFrame.RightVector
				local flatLook=Vector3.new(camLook.X,0,camLook.Z)
				if flatLook.Magnitude>0.001 then flatLook=flatLook.Unit else flatLook=Vector3.zero end
				local flatRight=Vector3.new(camRight.X,0,camRight.Z)
				if flatRight.Magnitude>0.001 then flatRight=flatRight.Unit else flatRight=Vector3.zero end
				local forwardAmt=moveDir:Dot(flatLook)
				local rightAmt=moveDir:Dot(flatRight)
				local desired=(camLook*forwardAmt+flatRight*rightAmt)
				if desired.Magnitude>0.001 then
					vel=vel+desired.Unit*math.min(desired.Magnitude,1)*State.FlySpeed
				end
			end
			if Svc.UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then
				vel=vel+Vector3.new(0,State.FlySpeed,0)
			end
			if Svc.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or Svc.UserInputService:IsKeyDown(Enum.KeyCode.C) then
				vel=vel-Vector3.new(0,State.FlySpeed,0)
			end
			pcall(function()
				hum.PlatformStand=true
				hrp.AssemblyLinearVelocity=Vector3.zero
				hrp.AssemblyAngularVelocity=Vector3.zero
				if vel.Magnitude>0.01 then
					hrp.CFrame=hrp.CFrame+(vel*dt)
				end
			end)
		end
	elseif Runtime.wasFlyingActive and not State.AutoWin then
		Runtime.wasFlyingActive=false
		pcall(function()
			if hrp then
				hrp.AssemblyLinearVelocity=Vector3.zero
				hrp.AssemblyAngularVelocity=Vector3.zero
			end
			if hum then
				hum.PlatformStand=false
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end

	if State.Spinbot and not State.AutoWin and hrp and hum and hum.Health>0 and not hrp.Anchored then
		hrp.CFrame=hrp.CFrame*CFrame.Angles(0,math.rad(State.SpinSpeed),0)
	end

	if State.AntiSpectate and not State.AutoWin and hrp and hum and hum.Health>0 and not hrp.Anchored then
		Runtime.AntiSpecSavedCF=hrp.CFrame
		local rx=math.rad(math.random(-175,175))
		local ry=math.rad(math.random(-180,180))
		local rz=math.rad(math.random(-175,175))
		hrp.CFrame=(Runtime.AntiSpecSavedCF+Vector3.new(0,-2500,0))*CFrame.Angles(rx,ry,rz)
	end
end))
