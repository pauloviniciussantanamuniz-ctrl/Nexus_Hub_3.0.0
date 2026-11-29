--[[
	NEXUS HUB v3  (Painel Admin + Otimizador + Visual) - Roblox LocalScript
	Onde colocar: StarterPlayer > StarterPlayerScripts (como LocalScript)

	Interface: preto e branco neon (cores so aparecem para indicar "ligado" / perigo)
	Abas: INICIO | MOVIMENTO | JOGADORES | VISUAL | MUNDO | OTIMIZAR | CONFIG

	Teclas padrao (troque / ligue / desligue cada uma na aba CONFIG ou no proprio cartao):
	  P Velocidade  F Voo  N NoClip  E ESP  U Espectar  J Pulo inf.  H Pulo custom
	  B Fullbright  T Click TP (Ctrl + clique)  C Zoom  V Freecam  R Pirueta  X Impulso (voo)
	  RightShift = mostrar/ocultar   Insert = tela cheia   K = desligar tudo
	Voo: WASD move na direcao da camera, Espaco sobe, Ctrl/Q desce, Shift = turbo.
	Freecam: botao direito = olhar, WASD move, E sobe, Q desce, Shift = turbo.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")
local StarterGui = game:GetService("StarterGui")
local CAS = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()
local Terrain = Workspace:WaitForChild("Terrain")

local rad, deg = math.rad, math.deg
local alive = true
local conns = {}
local function bind(signal, fn)
	local c = signal:Connect(fn)
	table.insert(conns, c)
	return c
end

----------------------------------------------------------------------
-- CONFIGURACAO
----------------------------------------------------------------------
local Config = {
	Nome = "NEXUS HUB",
	Versao = "v3.0.0",
	TransparenciaFundo = 0.02, -- opacidade 2 (quase opaco). Ajustavel na aba CONFIG
	TeclaMostrarOcultar = Enum.KeyCode.RightShift,
	TeclaDesligarTudo = Enum.KeyCode.K,
	TeclaTelaCheia = Enum.KeyCode.Insert,
}

local Binds = {
	speed = Enum.KeyCode.P, fly = Enum.KeyCode.F, noclip = Enum.KeyCode.N, esp = Enum.KeyCode.E,
	spectate = Enum.KeyCode.U, infjump = Enum.KeyCode.J, jump = Enum.KeyCode.H, fullbright = Enum.KeyCode.B,
	clicktp = Enum.KeyCode.T, zoom = Enum.KeyCode.C, freecam = Enum.KeyCode.V,
	roll = Enum.KeyCode.R, impulse = Enum.KeyCode.X,
	savepos = Enum.KeyCode.G, lastpos = Enum.KeyCode.Z, nextpos = Enum.KeyCode.Y,
}
local BindOrder = { "speed", "fly", "roll", "impulse", "noclip", "jump", "infjump", "esp", "spectate", "clicktp", "fullbright", "zoom", "freecam", "savepos", "lastpos", "nextpos" }
local BindLabels = {
	speed = "Velocidade", fly = "Voo", roll = "Pirueta (voo)", impulse = "Impulso (voo)", noclip = "NoClip",
	jump = "Pulo custom", infjump = "Pulo infinito", esp = "ESP", spectate = "Espectar", clicktp = "Click TP",
	fullbright = "Fullbright", zoom = "Zoom", freecam = "Freecam",
	savepos = "Salvar posição", lastpos = "Última posição", nextpos = "Próxima posição",
}
local BindOn = {}
for k in pairs(Binds) do
	BindOn[k] = true
end

-- Tema: preto + branco neon. "ok" (verde) = ligado, "bad" (vermelho) = perigo
local T = {
	bg = Color3.fromRGB(0, 0, 0),
	panel = Color3.fromRGB(8, 8, 8),
	item = Color3.fromRGB(16, 16, 16),
	active = Color3.fromRGB(34, 34, 34),
	accent = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(240, 240, 240),
	dim = Color3.fromRGB(135, 135, 135),
	ok = Color3.fromRGB(80, 255, 150),
	bad = Color3.fromRGB(255, 80, 100),
}

local PALETTE = {
	{ "Branco", Color3.fromRGB(255, 255, 255) }, { "Verde", Color3.fromRGB(80, 255, 150) },
	{ "Ciano", Color3.fromRGB(70, 230, 255) }, { "Magenta", Color3.fromRGB(255, 70, 220) },
	{ "Vermelho", Color3.fromRGB(255, 80, 100) }, { "Amarelo", Color3.fromRGB(255, 225, 80) },
}
local EXTRA = {
	{ "Azul", Color3.fromRGB(60, 120, 255) }, { "Azul claro", Color3.fromRGB(140, 200, 255) },
	{ "Laranja", Color3.fromRGB(255, 140, 40) }, { "Âmbar", Color3.fromRGB(255, 190, 60) },
	{ "Roxo", Color3.fromRGB(170, 100, 255) }, { "Rosa", Color3.fromRGB(255, 120, 200) },
}
PAINT = {}
for _, p in ipairs(PALETTE) do
	table.insert(PAINT, p)
end
for _, p in ipairs(EXTRA) do
	table.insert(PAINT, p)
end
PAINT_R = {}
for _, p in ipairs(PAINT) do
	table.insert(PAINT_R, p)
end
table.insert(PAINT_R, { "Aleatória", Color3.fromRGB(200, 200, 200) })
local function palColor(name)
	for _, p in ipairs(PAINT) do
		if p[1] == name then
			return p[2]
		end
	end
	return T.accent
end
function nearC(a, b)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.006
end
-- motor das cores animadas: lista de (objeto, propriedade) que estao na cor de destaque
ANIM = { pal = nil, t0 = os.clock(), lastAcc = T.accent, list = {}, set = {}, scanList = {}, scanIdx = 1, tmr = 0 }
function accAdd(o, p)
	local st = ANIM.set[o]
	if not st then
		st = {}
		ANIM.set[o] = st
	end
	if st[p] then
		return
	end
	st[p] = true
	table.insert(ANIM.list, { o, p })
end

local S = {
	speedMode = "Walk", speedValue = 32, flyValue = 60, flyBoost = 2, flyMode = "Normal", jumpValue = 80,
	espMode = "Todos", espSelected = {}, espColor = "Branco",
	esp = { names = true, dist = true, health = true, tracers = false, fill = true, outline = true },
	hotkeys = true,
	neon = 0.45, -- brilho neon geral (0 a 1)
	fontText = "Jura", fontTitle = "Michroma",
	fov = 70, zoom = 3, freecamSpeed = 60, flyFovAdd = 14,
	theme = "Preto e branco", markerColor = "Verde", posIdx = 0,
	hoverMode = "Padrão", hoverColor = "Âmbar", themeAnim = true, themeSpeed = 14,
	paintOn = false, paintColor = "Âmbar", over = {},
	filter = "Nenhum", filterLevel = 100,
	fxColor = "Branco",
	cross = { style = "Cruz", size = 10, gap = 4, thick = 2, color = "Branco" },
	vig = 55, bars = 12,
	clock = 14, fogDist = 300, fogColor = "Cinza", snowRate = 150, dustRate = 25,
	saved = {}, savedN = 0,
}
do
	local c0 = Workspace.CurrentCamera
	if c0 then
		S.fov = math.clamp(math.floor(c0.FieldOfView), 1, 120)
	end
end

-- efeitos do voo (cada um liga/desliga na aba MOVIMENTO)
local FX = { ribbons = true, spirals = true, particles = true, speedlines = true, fov = true, windNormal = false }
-- efeitos do painel (aba CONFIG)
local UIFX = { border = true, scan = true, particles = true, innerGlow = true, corners = true, hero = true }

local LIMITE = 99999999
local Fonts = { text = Enum.Font.Jura, title = Enum.Font.Michroma }

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function getCam()
	return Workspace.CurrentCamera
end
local function getHum()
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function fxColor()
	return palColor(S.fxColor)
end

-- cria instancia; textos recebem a fonte configurada (Michroma = titulo, resto = texto)
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
		local isTitle = o.Font == Enum.Font.Michroma
		o:SetAttribute("fk", isTitle and "t" or "x")
		o.Font = isTitle and Fonts.title or Fonts.text
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local function corner(o, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o)
end
local function stroke(o, col, transp, thick)
	return new("UIStroke", { Color = col or T.accent, Transparency = transp or 0.6, Thickness = thick or 1 }, o)
end
local function listLayout(o, pad)
	return new("UIListLayout", { Padding = UDim.new(0, pad or 0), SortOrder = Enum.SortOrder.LayoutOrder }, o)
end
local function padding(o, t, r, b, l)
	return new("UIPadding", {
		PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l),
	}, o)
end
local function tween(o, props, t)
	TweenService:Create(o, TweenInfo.new(t or 0.15), props):Play()
end
local NSK = NumberSequenceKeypoint.new
local function NS(a, b)
	return NumberSequence.new({ NSK(0, a), NSK(1, b) })
end

-- fundos "vidro": a transparencia geral pode ser ajustada na aba CONFIG
local glassList = {}
local glassBase = Config.TransparenciaFundo
local function glass(o, extra)
	table.insert(glassList, { o = o, extra = extra or 0 })
	o.BackgroundTransparency = math.clamp(glassBase + (extra or 0), 0, 1)
	return o
end
local function setGlass(v)
	glassBase = v
	for _, g in ipairs(glassList) do
		if g.o.Parent then
			g.o.BackgroundTransparency = math.clamp(v + g.extra, 0, 1)
		end
	end
end

-- brilho neon: S.neon (0 a 1) controla a forca de todos os brilhos
local neonRefresh = {}
local function eff(t)
	return 1 - (1 - t) * S.neon
end
local function refreshNeon()
	for _, f in ipairs(neonRefresh) do
		pcall(f)
	end
end
local function makeGlow(frame, color, rad0, thick, tr)
	local glow = new("Frame", {
		Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 6, 1, 6), BackgroundTransparency = 1,
	}, frame)
	corner(glow, (rad0 or 6) + 3)
	return new("UIStroke", { Color = color, Thickness = thick or 4, Transparency = tr or 0.82 }, glow)
end
local function addGlow(frame, color, rad0, base)
	base = base or 0.82
	local s = makeGlow(frame, color, rad0, 4, eff(base))
	table.insert(neonRefresh, function()
		s.Transparency = eff(base)
	end)
	return s
end

-- borda neon + brilho SUAVE ao passar o mouse (cor do hover configuravel)
neonObjs = {}
function hoverColorFor(bc)
	local m = S.hoverMode
	if m == "Cor fixa" then
		return palColor(S.hoverColor)
	elseif m == "Aleatória" then
		return Color3.fromHSV(math.random(), 0.75, 1)
	elseif m == "Ciclo" then
		return Color3.fromHSV((os.clock() * 0.35) % 1, 0.7, 1)
	elseif m == "Complementar" then
		local h, sat = bc:ToHSV()
		return Color3.fromHSV((h + 0.5) % 1, math.max(sat, 0.6), 1)
	end
	return bc
end

local function neon(btn, color, rad0)
	local st = stroke(btn, color, 0.25, 1.5)
	local gs = makeGlow(btn, color, rad0, 4, 0.92)
	local restS, restG, hov = 0.25, 0.82, false
	local obj = { btn = btn, acc = nearC(color, T.accent), custom = nil, live = color, hovC = color }
	local function baseColor()
		if obj.acc then
			return obj.custom or T.accent
		end
		return obj.live
	end
	local function tw(o, props, instant)
		if instant then
			for k, v in pairs(props) do
				o[k] = v
			end
		else
			tween(o, props)
		end
	end
	local function apply(instant, leaving)
		local a = {
			Transparency = hov and restS * (1 - 0.8 * S.neon) or restS,
			Thickness = hov and (1.5 + 0.7 * S.neon) or 1.5,
		}
		local g = {
			Transparency = eff(hov and math.min(restG, 0.5) or restG),
			Thickness = hov and (4 + 3 * S.neon) or 4,
		}
		if hov then
			a.Color, g.Color = obj.hovC, obj.hovC
		elseif obj.acc then
			local c = baseColor()
			a.Color, g.Color = c, c
		elseif leaving then
			a.Color, g.Color = obj.live, obj.live
		end
		tw(st, a, instant)
		tw(gs, g, instant)
	end
	btn.MouseEnter:Connect(function()
		hov = true
		if not obj.acc then
			obj.live = st.Color
		end
		local bc = baseColor()
		obj.hovC = hoverColorFor(bc)
		apply()
		if btn:IsA("TextButton") and not nearC(obj.hovC, bc) and nearC(btn.TextColor3, bc) then
			obj.txtHov = true
			tween(btn, { TextColor3 = obj.hovC })
		end
	end)
	btn.MouseLeave:Connect(function()
		hov = false
		apply(false, true)
		if obj.txtHov then
			obj.txtHov = false
			if nearC(btn.TextColor3, obj.hovC) then
				tween(btn, { TextColor3 = baseColor() })
			end
		end
		if obj.acc and not obj.custom then
			accAdd(st, "Color")
			accAdd(gs, "Color")
		end
	end)
	btn.MouseButton2Click:Connect(function()
		if S.paintOn then
			local c = (S.paintColor == "Aleatória") and Color3.fromHSV(math.random(), 0.8, 1) or palColor(S.paintColor)
			obj.paint(c)
			notify("Botão pintado")
		end
	end)
	function obj.set(c, sT, gT)
		obj.acc = nearC(c, T.accent)
		obj.live = c
		restS = sT or restS
		restG = gT or restG
		if not obj.acc then
			st.Color = c
			gs.Color = c
		end
		apply(true)
	end
	function obj.col(c)
		if obj.custom and nearC(c, T.accent) then
			return obj.custom
		end
		return c
	end
	function obj.paint(c)
		if btn:IsA("TextButton") and nearC(btn.TextColor3, obj.custom or T.accent) then
			btn.TextColor3 = c
		end
		obj.custom = c
		apply(true)
	end
	function obj.unpaint()
		if obj.custom then
			if btn:IsA("TextButton") and nearC(btn.TextColor3, obj.custom) then
				btn.TextColor3 = T.accent
				accAdd(btn, "TextColor3")
			end
			obj.custom = nil
			apply(true)
			accAdd(st, "Color")
			accAdd(gs, "Color")
		end
	end
	table.insert(neonObjs, obj)
	table.insert(neonRefresh, function()
		apply(true)
	end)
	apply(true)
	return obj
end

function paintAll()
	for i = #neonObjs, 1, -1 do
		local o = neonObjs[i]
		if o.btn.Parent then
			o.paint((S.paintColor == "Aleatória") and Color3.fromHSV(math.random(), 0.8, 1) or palColor(S.paintColor))
		else
			table.remove(neonObjs, i)
		end
	end
	notify("Botões pintados")
end
function clearPaints()
	for i = #neonObjs, 1, -1 do
		local o = neonObjs[i]
		if o.btn.Parent then
			o.unpaint()
		else
			table.remove(neonObjs, i)
		end
	end
	notify("Pinturas removidas")
end

local old = playerGui:FindFirstChild("NexusHub")
if old then
	old:Destroy()
end
local gui = new("ScreenGui", {
	Name = "NexusHub", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- camadas por baixo do painel (ESP, efeitos de tela)
local function layer(name)
	return new("Frame", {
		Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
	}, gui)
end
local espLayer = layer("ESP")
local fxLayer = layer("FX")

local function setFonts()
	for _, o in ipairs(gui:GetDescendants()) do
		local k = o:GetAttribute("fk")
		if k then
			o.Font = (k == "t") and Fonts.title or Fonts.text
		end
	end
end

local function notify(text)
	if not alive then
		return
	end
	local t = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = T.bg, TextColor3 = T.accent, Font = Enum.Font.Code,
		TextSize = 14, Text = "   " .. text .. "   ", ZIndex = 60,
	}, gui)
	corner(t, 6)
	stroke(t, T.accent, 0.3, 1.5)
	task.delay(1.6, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.35)
			t:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- MOTOR DE OTIMIZACOES
----------------------------------------------------------------------
WORLD = { Workspace }
Camera = getCam() or Workspace:WaitForChild("Camera")
LIGHTING_ROOTS = { Lighting, Camera }

function isA(...)
	local names = { ... }
	return function(inst)
		for _, n in ipairs(names) do
			if inst:IsA(n) then
				return true
			end
		end
		return false
	end
end

function isPart(inst)
	return inst:IsA("BasePart") and not inst:IsA("Terrain")
end

-- varre instancias (e as novas) e muda propriedades; detach = remove e recoloca ao desligar
function instanceFeature(o)
	local f = { conns = {}, token = 0 }
	f.saved = {}

	local function apply(inst)
		if not f.active or inst.Parent == nil or f.saved[inst] or not o.filter(inst) then
			return
		end
		if o.detach then
			f.saved[inst] = inst.Parent
			inst.Parent = nil
			return
		end
		local original = {}
		for prop, value in pairs(o.props) do
			local ok, current = pcall(function()
				return inst[prop]
			end)
			if ok then
				original[prop] = current
				pcall(function()
					inst[prop] = value
				end)
			end
		end
		f.saved[inst] = original
	end

	function f.on()
		if f.active then
			f.off()
		end
		f.active = true
		f.token += 1
		local token = f.token
		for _, root in ipairs(o.roots) do
			table.insert(f.conns, root.DescendantAdded:Connect(function(inst)
				task.defer(apply, inst)
			end))
		end
		task.spawn(function()
			local n = 0
			for _, root in ipairs(o.roots) do
				for _, inst in ipairs(root:GetDescendants()) do
					if f.token ~= token then
						return
					end
					apply(inst)
					n += 1
					if n % 1000 == 0 then
						task.wait()
					end
				end
			end
		end)
	end

	function f.off()
		f.active = false
		f.token += 1
		for _, c in ipairs(f.conns) do
			c:Disconnect()
		end
		table.clear(f.conns)
		local saved = f.saved
		f.saved = {}
		for inst, original in pairs(saved) do
			if o.detach then
				pcall(function()
					inst.Parent = original
				end)
			else
				for prop, value in pairs(original) do
					pcall(function()
						inst[prop] = value
					end)
				end
			end
		end
	end

	return f
end

-- muda propriedades de UM objeto (Lighting, Terrain...); lock = reaplica se o jogo tentar voltar
function propsFeature(getObj, props, lock)
	local f = { saved = {}, conns = {} }

	function f.on()
		local obj = getObj()
		if not obj then
			return
		end
		f.obj = obj
		for prop, value in pairs(props) do
			local ok, current = pcall(function()
				return obj[prop]
			end)
			if ok then
				f.saved[prop] = current
				pcall(function()
					obj[prop] = value
				end)
				if lock then
					local ok2, signal = pcall(function()
						return obj:GetPropertyChangedSignal(prop)
					end)
					if ok2 then
						table.insert(f.conns, signal:Connect(function()
							pcall(function()
								if obj[prop] ~= value then
									obj[prop] = value
								end
							end)
						end))
					end
				end
			end
		end
	end

	function f.off()
		for _, c in ipairs(f.conns) do
			c:Disconnect()
		end
		table.clear(f.conns)
		local obj = f.obj
		if obj then
			for prop, value in pairs(f.saved) do
				pcall(function()
					obj[prop] = value
				end)
			end
		end
		table.clear(f.saved)
	end

	return f
end

function terrainColorFeature(color)
	local saved = {}
	return {
		on = function()
			for _, material in ipairs(Enum.Material:GetEnumItems()) do
				local ok, current = pcall(function()
					return Terrain:GetMaterialColor(material)
				end)
				if ok then
					saved[material] = current
					pcall(function()
						Terrain:SetMaterialColor(material, color)
					end)
				end
			end
		end,
		off = function()
			for material, color0 in pairs(saved) do
				pcall(function()
					Terrain:SetMaterialColor(material, color0)
				end)
			end
			table.clear(saved)
		end,
	}
end

function combo(...)
	local list = { ... }
	return {
		on = function()
			for _, f in ipairs(list) do
				f.on()
			end
		end,
		off = function()
			for _, f in ipairs(list) do
				f.off()
			end
		end,
	}
end

function lightingProps(props, lock)
	return propsFeature(function()
		return Lighting
	end, props, lock)
end

-- ignora os efeitos criados pelo proprio hub (aba VISUAL)
function effect(className)
	return instanceFeature({
		roots = LIGHTING_ROOTS,
		filter = function(inst)
			return inst:IsA(className) and not inst:GetAttribute("NexusOwn")
		end,
		props = { Enabled = false },
	})
end

GRAY = Color3.fromRGB(128, 128, 128)
WHITE = Color3.fromRGB(255, 255, 255)

local optSections = {
	{
		"ILUMINAÇÃO",
		{
			{ name = "Sem sombras globais", feature = lightingProps({ GlobalShadows = false }, true) },
			{ name = "Sombras suaves desligadas", feature = lightingProps({ ShadowSoftness = 0 }, true) },
			{ name = "Reduzir brilho", feature = lightingProps({ Brightness = 1 }, true) },
			{ name = "Hora fixa (meio-dia)", feature = lightingProps({ ClockTime = 14 }, false) },
			{
				name = "Sem reflexos do ambiente",
				feature = lightingProps({ EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0 }, true),
			},
			{ name = "Remover neblina", feature = lightingProps({ FogEnd = 1e9 }, true) },
			{
				name = "Remover Atmosphere",
				feature = instanceFeature({ roots = { Lighting }, filter = isA("Atmosphere"), detach = true }),
			},
			{
				name = "Remover céu (Sky)",
				feature = instanceFeature({ roots = { Lighting }, filter = isA("Sky"), detach = true }),
			},
		},
	},
	{
		"EFEITOS DE TELA",
		{
			{ name = "Desativar Bloom", feature = effect("BloomEffect") },
			{ name = "Desativar Blur", feature = effect("BlurEffect") },
			{ name = "Desativar SunRays", feature = effect("SunRaysEffect") },
			{ name = "Desativar ColorCorrection", feature = effect("ColorCorrectionEffect") },
			{ name = "Desativar Profundidade (DoF)", feature = effect("DepthOfFieldEffect") },
		},
	},
	{
		"BLOCOS E MATERIAIS",
		{
			{
				name = "Todos os blocos CINZA",
				group = "cor",
				feature = combo(
					instanceFeature({ roots = WORLD, filter = isPart, props = { Color = GRAY } }),
					terrainColorFeature(GRAY)
				),
			},
			{
				name = "Todos os blocos BRANCOS",
				group = "cor",
				feature = combo(
					instanceFeature({ roots = WORLD, filter = isPart, props = { Color = WHITE } }),
					terrainColorFeature(WHITE)
				),
			},
			{
				name = "Material liso (SmoothPlastic)",
				feature = instanceFeature({ roots = WORLD, filter = isPart, props = { Material = Enum.Material.SmoothPlastic } }),
			},
			{
				name = "Remover reflexo das peças",
				feature = instanceFeature({ roots = WORLD, filter = isPart, props = { Reflectance = 0 } }),
			},
			{
				name = "Peças sem sombra",
				feature = instanceFeature({ roots = WORLD, filter = isPart, props = { CastShadow = false } }),
			},
			{
				name = "Remover texturas e decals",
				feature = instanceFeature({ roots = WORLD, filter = isA("Decal", "Texture"), props = { Transparency = 1 } }),
			},
			{
				name = "Remover texturas de malhas",
				feature = instanceFeature({ roots = WORLD, filter = isA("MeshPart"), props = { TextureID = "" } }),
			},
			{
				name = "Malhas em qualidade baixa",
				feature = instanceFeature({
					roots = WORLD, filter = isA("MeshPart"), props = { RenderFidelity = Enum.RenderFidelity.Performance },
				}),
			},
			{
				name = "Remover SurfaceAppearance",
				feature = instanceFeature({ roots = WORLD, filter = isA("SurfaceAppearance"), detach = true }),
			},
		},
	},
	{
		"EFEITOS E PARTÍCULAS",
		{
			{
				name = "Desativar partículas",
				feature = instanceFeature({
					roots = WORLD,
					filter = function(i)
						return i:IsA("ParticleEmitter") and not i:GetAttribute("NexusOwn")
					end,
					props = { Enabled = false },
				}),
			},
			{
				name = "Desativar fogo / fumaça / faíscas",
				feature = instanceFeature({ roots = WORLD, filter = isA("Fire", "Smoke", "Sparkles"), props = { Enabled = false } }),
			},
			{
				name = "Desativar trails e beams",
				feature = instanceFeature({
					roots = WORLD,
					filter = function(i)
						return (i:IsA("Trail") or i:IsA("Beam")) and not i:GetAttribute("NexusOwn")
					end,
					props = { Enabled = false },
				}),
			},
			{
				name = "Desativar luzes (Point/Spot/Surface)",
				feature = instanceFeature({
					roots = WORLD,
					filter = function(i)
						return i:IsA("Light") and not i:GetAttribute("NexusOwn")
					end,
					props = { Enabled = false },
				}),
			},
			{
				name = "Desativar Highlights",
				feature = instanceFeature({
					roots = WORLD,
					filter = function(i)
						return i:IsA("Highlight") and not i:GetAttribute("NexusOwn")
					end,
					props = { Enabled = false },
				}),
			},
			{
				name = "Explosões invisíveis",
				feature = instanceFeature({ roots = WORLD, filter = isA("Explosion"), props = { Visible = false } }),
			},
		},
	},
	{
		"ÁGUA E TERRENO",
		{
			{
				name = "Água simples (sem ondas/reflexo)",
				feature = propsFeature(function()
					return Terrain
				end, { WaterWaveSize = 0, WaterWaveSpeed = 0, WaterReflectance = 0 }, false),
			},
			{
				name = "Sem grama / decoração do terreno",
				feature = propsFeature(function()
					return Terrain
				end, { Decoration = false }, false),
			},
		},
	},
	{
		"SISTEMA",
		{
			{
				name = "Silenciar todos os sons",
				feature = instanceFeature({ roots = { Workspace, SoundService }, filter = isA("Sound"), props = { Volume = 0 } }),
			},
			{
				name = "Qualidade gráfica mínima",
				feature = propsFeature(function()
					return settings().Rendering
				end, { QualityLevel = Enum.QualityLevel.Level01 }, false),
			},
			{
				name = "Esconder acessórios",
				feature = instanceFeature({
					roots = WORLD,
					filter = function(inst)
						return inst:IsA("BasePart") and inst.Parent ~= nil and inst.Parent:IsA("Accessory")
					end,
					props = { Transparency = 1 },
				}),
			},
		},
	},
}

----------------------------------------------------------------------
-- REGISTRO DE FUNCOES
----------------------------------------------------------------------
Features = {}
onAnyChange = function() end

function register(name, label, onSet)
	local f = { name = name, label = label, on = false, listeners = {}, bindButtons = {}, cfgButtons = {} }
	function f.set(v)
		if f.on == v then
			return
		end
		f.on = v
		local okSet, errSet = pcall(onSet, v)
		if not okSet then
			f.on = not v
			warn("[Nexus] erro em " .. label .. ": " .. tostring(errSet))
			notify(label .. " falhou")
			return
		end
		for _, l in ipairs(f.listeners) do
			l(v)
		end
		onAnyChange()
		notify(label .. (v and " ON" or " OFF"))
	end
	Features[name] = f
	return f
end

-- acao (botao/tecla que executa algo, sem ligar/desligar)
function registerAction(name, label, fn)
	Features[name] = { name = name, label = label, on = false, listeners = {}, bindButtons = {}, cfgButtons = {}, action = fn }
	return Features[name]
end

frames, lastFps = 0, 60

----------------------------------------------------------------------
-- VELOCIDADE
----------------------------------------------------------------------
defaultWalk = 16
speedF = register("speed", "Velocidade", function(v)
	local h = getHum()
	if not h then
		return
	end
	if v then
		defaultWalk = h.WalkSpeed
	else
		h.WalkSpeed = defaultWalk
	end
end)

----------------------------------------------------------------------
-- VOO + VENTO
----------------------------------------------------------------------
flyVel, flyYaw = Vector3.zero, CFrame.new()
flyPitch, flyRollS, flyYawOff = 0, 0, 0
flyIdle, flyI = 0, 0
flyRollT, flyRollDir, flyImpulse = 0, -1, 0
lastCamYaw, yawRate = 0, 0
lastJump = 0

function flatDir(cf)
	local l = cf.LookVector
	local f = Vector3.new(l.X, 0, l.Z)
	return f.Magnitude > 0.01 and f.Unit or nil
end

function findLimb(char, names)
	for _, n in ipairs(names) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p
		end
	end
end

function mkTrail(parent, a0, a1, life, width)
	return new("Trail", {
		Attachment0 = a0, Attachment1 = a1, Enabled = false, Lifetime = life, MinLength = 0.03,
		FaceCamera = true, LightEmission = 0.5, Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Transparency = NS(0.6, 1), WidthScale = NS(width, 0),
	}, parent)
end

function flyFxCreate(root, char)
	local fx = { ribbons = {}, spirals = {}, objs = {} }
	local sets = {
		{ { "LeftHand", "Left Arm" }, -0.6 }, { { "RightHand", "Right Arm" }, -0.6 },
		{ { "LeftFoot", "Left Leg" }, -0.5 }, { { "RightFoot", "Right Leg" }, -0.5 },
		{ { "HumanoidRootPart" }, 0 },
	}
	for _, s in ipairs(sets) do
		local part = findLimb(char, s[1])
		if part then
			local a0 = new("Attachment", { Name = "NexusFX", Position = Vector3.new(0.45, s[2], 0) }, part)
			local a1 = new("Attachment", { Name = "NexusFX", Position = Vector3.new(-0.45, s[2], 0) }, part)
			local tr = mkTrail(part, a0, a1, 0.5, 1)
			table.insert(fx.ribbons, tr)
			table.insert(fx.objs, a0)
			table.insert(fx.objs, a1)
			table.insert(fx.objs, tr)
		end
	end
	for i = 1, 4 do
		local a0 = new("Attachment", { Name = "NexusSp" }, root)
		local a1 = new("Attachment", { Name = "NexusSp" }, root)
		local tr = mkTrail(root, a0, a1, 0.6, 1)
		fx.spirals[i] = { a0 = a0, a1 = a1, tr = tr }
		table.insert(fx.objs, a0)
		table.insert(fx.objs, a1)
		table.insert(fx.objs, tr)
	end
	fx.wind = new("Part", {
		Name = "NexusWind", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Transparency = 1, Size = Vector3.new(18, 11, 2), Massless = true, CastShadow = false,
	}, getCam())
	fx.em = new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 0, Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(60, 90), EmissionDirection = Enum.NormalId.Back, LockedToPart = false,
		Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 0.3, Drag = 0,
		Size = NS(2.4, 0.6), Transparency = NS(0.75, 1), Color = ColorSequence.new(Color3.new(1, 1, 1)),
	}, fx.wind)
	fx.em:SetAttribute("NexusOwn", true)
	table.insert(fx.objs, fx.wind)
	return fx
end

function flyFxClear()
	if flyFX then
		for _, o in ipairs(flyFX.objs) do
			pcall(function()
				o:Destroy()
			end)
		end
		flyFX = nil
	end
end

flyTurboK = 0
function flyFxUpdate(root, I, show, t, vdir, turboK)
	local fx = flyFX
	if not fx then
		return
	end
	local on = show and I > 0.12
	local tOn = on and (turboK or 0) > 0.15
	local seq = NS(0.9 - 0.3 * I, 1)
	local seqT = NS(0.8 - 0.4 * (turboK or 0), 1)
	for _, tr in ipairs(fx.ribbons) do
		tr.Enabled = on and FX.ribbons
		if tr.Enabled then
			tr.Transparency = seq
		end
	end
	if tOn and FX.spirals and vdir then
		local up = math.abs(vdir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
		local u = vdir:Cross(up).Unit
		local v = vdir:Cross(u)
		local r = 2.2 + 0.8 * I
		for i, sp in ipairs(fx.spirals) do
			local ang = t * (5 + 7 * I) + (i - 1) * math.pi / 2
			local radial = u * math.cos(ang) + v * math.sin(ang)
			local pos = root.Position + radial * r + vdir * (math.sin(ang * 0.5 + i) * 0.6)
			sp.a0.WorldPosition = pos
			sp.a1.WorldPosition = pos + radial * 0.35
			sp.tr.Enabled = true
			sp.tr.Transparency = seqT
		end
	else
		for _, sp in ipairs(fx.spirals) do
			sp.tr.Enabled = false
		end
	end
	if tOn and FX.particles and vdir then
		local pos = root.Position + vdir * 18
		fx.wind.CFrame = CFrame.lookAt(pos, pos + vdir)
		fx.em.Rate = 30 + 130 * turboK
		local s = math.clamp(flyVel.Magnitude + 30, 40, 400)
		fx.em.Speed = NumberRange.new(s * 0.8, s * 1.2)
	else
		fx.em.Rate = 0
	end
end

-- linhas de velocidade na tela
SL = {}
do
	local holder = new("Frame", { Name = "SpeedLines", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, fxLayer)
	SL.holder = holder
	for i = 1, 22 do
		local line = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.accent, BorderSizePixel = 0, Size = UDim2.fromOffset(60, 2),
		}, holder)
		new("UIGradient", { Transparency = NS(1, 0) }, line)
		SL[i] = { f = line, ang = (i / 22) * math.pi * 2 + math.random() * 0.2, ph = math.random(), spd = 0.8 + math.random() * 0.8 }
	end
end
function updateSpeedLines(I, show, dt)
	local h = SL.holder
	if not show or I < 0.2 then
		h.Visible = false
		return
	end
	h.Visible = true
	local vp = getCam().ViewportSize
	local diag = vp.Magnitude / 2
	local strength = (I - 0.2) / 0.8
	for _, l in ipairs(SL) do
		l.ph = (l.ph + dt * l.spd * (0.8 + I * 1.4)) % 1
		local r = diag * (0.25 + 0.75 * l.ph)
		local len = diag * 0.1 * (0.5 + 2 * I) * (0.3 + l.ph)
		l.f.Position = UDim2.fromOffset(vp.X / 2 + math.cos(l.ang) * r, vp.Y / 2 + math.sin(l.ang) * r)
		l.f.Rotation = deg(l.ang)
		l.f.Size = UDim2.fromOffset(len, 2)
		l.f.BackgroundTransparency = 1 - 0.6 * strength * math.sin(l.ph * math.pi)
	end
end

flyF = register("fly", "Voo", function(v)
	local root, hum, char = getRoot(), getHum(), player.Character
	if v and root and hum then
		flyVel, flyPitch, flyRollS, flyYawOff, flyIdle, flyI = Vector3.zero, 0, 0, 0, 0, 0
		flyRollT, flyImpulse = 0, 0
		flyYaw = CFrame.lookAt(Vector3.zero, flatDir(root.CFrame) or Vector3.new(0, 0, -1))
		flyAtt = new("Attachment", { Name = "NexusFlyAtt" }, root)
		flyLV = new("LinearVelocity", {
			Attachment0 = flyAtt, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
			RelativeTo = Enum.ActuatorRelativeTo.World, MaxForce = math.huge, VectorVelocity = Vector3.zero,
		}, root)
		flyAO = new("AlignOrientation", {
			Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = flyAtt, RigidityEnabled = false,
			MaxTorque = math.huge, Responsiveness = 60, CFrame = flyYaw,
		}, root)
		flyFX = flyFxCreate(root, char)
		hum.PlatformStand = true
	else
		flyFxClear()
		if flyLV then flyLV:Destroy() flyLV = nil end
		if flyAO then flyAO:Destroy() flyAO = nil end
		if flyAtt then flyAtt:Destroy() flyAtt = nil end
		flyI = 0
		if root then root.AssemblyLinearVelocity = Vector3.zero end
		if hum then hum.PlatformStand = false end
	end
end)

function flyRoll()
	if not flyF.on then
		notify("Ative o voo primeiro")
		return
	end
	if flyRollT > 0 then
		return
	end
	flyRollT = 0.7
	flyRollDir = UIS:IsKeyDown(Enum.KeyCode.A) and 1 or -1
end
function flyImpulseGo()
	if not flyF.on then
		notify("Ative o voo primeiro")
		return
	end
	flyImpulse = 1
end
rollA = registerAction("roll", "Pirueta", flyRoll)
impulseA = registerAction("impulse", "Impulso", flyImpulseGo)

----------------------------------------------------------------------
-- NOCLIP / PULO / ESPECTAR
----------------------------------------------------------------------
ncOriginal = {}
noclipF = register("noclip", "NoClip", function(v)
	if not v then
		for part, orig in pairs(ncOriginal) do
			if part.Parent then
				part.CanCollide = orig
			end
		end
		ncOriginal = {}
	end
end)

jumpF = register("jump", "Pulo custom", function(v)
	local h = getHum()
	if not h then
		return
	end
	if v then
		jumpOrig = { h.UseJumpPower, h.JumpPower }
	elseif jumpOrig then
		h.UseJumpPower = jumpOrig[1]
		h.JumpPower = jumpOrig[2]
	end
end)
infJumpF = register("infjump", "Pulo infinito", function() end)
bind(UIS.JumpRequest, function()
	lastJump = tick()
	if infJumpF.on then
		local h = getHum()
		if h then
			h:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end)

specF = register("spectate", "Espectar", function(v)
	if v then
		if not specTarget then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					specTarget = p
					break
				end
			end
		end
	else
		specTarget = nil
		local h = getHum()
		if h then
			getCam().CameraSubject = h
		end
	end
end)

----------------------------------------------------------------------
-- ESP (o Roblox renderiza no maximo ~31 Highlights ao mesmo tempo)
----------------------------------------------------------------------
espObjs = {}
function clearESP(p)
	local o = espObjs[p]
	if o then
		pcall(function()
			o.hl:Destroy()
			o.gui:Destroy()
			o.line:Destroy()
		end)
		espObjs[p] = nil
	end
end
function updateESP()
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local pr = char and char:FindFirstChild("HumanoidRootPart")
		local want = espF.on and p ~= player and (S.espMode == "Todos" or S.espSelected[p] == true)
		if want and pr then
			local o = espObjs[p]
			if not o or o.char ~= char or not o.hl.Parent then
				clearESP(p)
				local hl = new("Highlight", { DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, char)
				hl:SetAttribute("NexusOwn", true)
				local g = new("BillboardGui", {
					Size = UDim2.fromOffset(180, 46), StudsOffset = Vector3.new(0, 3.2, 0),
					AlwaysOnTop = true, Adornee = char:FindFirstChild("Head") or pr,
				}, char)
				local name = new("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.Code,
					TextSize = 14, TextStrokeTransparency = 0.4,
				}, g)
				local hbBg = new("Frame", {
					Position = UDim2.new(0.5, -40, 0, 19), Size = UDim2.fromOffset(80, 5),
					BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, BorderSizePixel = 0,
				}, g)
				local hbFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.ok, BorderSizePixel = 0 }, hbBg)
				local dist = new("TextLabel", {
					Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
					Font = Enum.Font.Code, TextSize = 12, TextStrokeTransparency = 0.5,
				}, g)
				local line = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false, Size = UDim2.fromOffset(0, 1.5),
				}, espLayer)
				espObjs[p] = { char = char, hl = hl, gui = g, name = name, hbBg = hbBg, hbFill = hbFill, dist = dist, line = line }
			end
		else
			clearESP(p)
		end
	end
end
function renderESP()
	local col = palColor(S.espColor)
	local cam = getCam()
	local vp = cam.ViewportSize
	local myRoot = getRoot()
	local E = S.esp
	for p, o in pairs(espObjs) do
		local char = o.char
		local pr = char and char.Parent and char:FindFirstChild("HumanoidRootPart")
		if not pr then
			clearESP(p)
		else
			o.hl.FillColor = col
			o.hl.OutlineColor = col
			o.hl.FillTransparency = E.fill and 0.65 or 1
			o.hl.OutlineTransparency = E.outline and 0 or 1
			o.name.Visible = E.names
			o.name.Text = p.DisplayName
			o.name.TextColor3 = col
			local hum = char:FindFirstChildOfClass("Humanoid")
			o.hbBg.Visible = E.health and hum ~= nil
			if hum and hum.MaxHealth > 0 then
				local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
				o.hbFill.Size = UDim2.fromScale(f, 1)
				o.hbFill.BackgroundColor3 = T.bad:Lerp(T.ok, f)
			end
			local d = myRoot and (myRoot.Position - pr.Position).Magnitude or 0
			o.dist.Visible = E.dist
			o.dist.Text = string.format("[%d studs]", math.floor(d))
			o.dist.TextColor3 = col
			local drawn = false
			if E.tracers then
				local v, onScreen = cam:WorldToViewportPoint(pr.Position)
				if onScreen then
					local a = Vector2.new(vp.X / 2, vp.Y)
					local b = Vector2.new(v.X, v.Y)
					local diff = b - a
					o.line.Visible = true
					o.line.BackgroundColor3 = col
					o.line.Size = UDim2.fromOffset(diff.Magnitude, 1.5)
					o.line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
					o.line.Rotation = deg(math.atan2(diff.Y, diff.X))
					drawn = true
				end
			end
			if not drawn then
				o.line.Visible = false
			end
		end
	end
end
espF = register("esp", "ESP", function()
	updateESP()
end)
bind(Players.PlayerRemoving, function(p)
	clearESP(p)
end)
task.spawn(function()
	while alive do
		task.wait(0.5)
		if espF.on then
			updateESP()
		end
	end
end)

----------------------------------------------------------------------
-- FULLBRIGHT / CLICK TP / ANTI-AFK
----------------------------------------------------------------------
fullbrightF = register("fullbright", "Fullbright", function(v)
	if v then
		lightOrig = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
			GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
		}
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e5
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
	elseif lightOrig then
		for k, val in pairs(lightOrig) do
			Lighting[k] = val
		end
	end
end)
clickTpF = register("clicktp", "Click TP", function() end)
antiAfkF = register("antiafk", "Anti-AFK", function() end)
bind(player.Idled, function()
	if antiAfkF.on then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end
end)

----------------------------------------------------------------------
-- VISUAL: efeitos de iluminacao (criados pelo hub)
----------------------------------------------------------------------
function mkFx(class, props)
	local e = new(class, props, Lighting)
	e:SetAttribute("NexusOwn", true)
	return e
end
cc = mkFx("ColorCorrectionEffect", { Name = "NexusCC", Enabled = false })
bloom = mkFx("BloomEffect", { Name = "NexusBloom", Enabled = false, Intensity = 1, Size = 24, Threshold = 0.8 })
blur = mkFx("BlurEffect", { Name = "NexusBlur", Enabled = false, Size = 8 })
rays = mkFx("SunRaysEffect", { Name = "NexusRays", Enabled = false, Intensity = 0.25, Spread = 1 })
dof = mkFx("DepthOfFieldEffect", {
	Name = "NexusDoF", Enabled = false, FarIntensity = 0.3, FocusDistance = 40, InFocusRadius = 30, NearIntensity = 0,
})
bloomF = register("bloom", "Bloom", function(v) bloom.Enabled = v end)
blurF = register("blur", "Blur", function(v) blur.Enabled = v end)
raysF = register("rays", "Raios de sol", function(v) rays.Enabled = v end)
dofF = register("dof", "Prof. de campo", function(v) dof.Enabled = v end)

FILTERS = {
	Noir = { sat = -1, con = 0.35, bri = -0.02, tint = Color3.fromRGB(255, 255, 255) },
	Cinema = { sat = -0.15, con = 0.2, bri = 0, tint = Color3.fromRGB(255, 232, 210) },
	Neon = { sat = 0.9, con = 0.25, bri = 0.02, tint = Color3.fromRGB(235, 215, 255) },
	["Pôr do sol"] = { sat = 0.35, con = 0.12, bri = 0.02, tint = Color3.fromRGB(255, 185, 130) },
	Noturno = { sat = -0.3, con = 0.15, bri = -0.15, tint = Color3.fromRGB(150, 170, 255) },
}
function applyFilter()
	local f = FILTERS[S.filter]
	if not f then
		cc.Enabled = false
		return
	end
	local k = S.filterLevel / 100
	cc.Enabled = true
	cc.Saturation = f.sat * k
	cc.Contrast = f.con * k
	cc.Brightness = f.bri * k
	cc.TintColor = Color3.new(1, 1, 1):Lerp(f.tint, k)
end

----------------------------------------------------------------------
-- VISUAL: zoom, freecam
----------------------------------------------------------------------
zoomF = register("zoom", "Zoom", function() end)
fcPos, fcYaw, fcPitch = Vector3.zero, 0, 0
rmbHeld = false
freecamF = register("freecam", "Freecam", function(v)
	local cam = getCam()
	if v then
		local cf = cam.CFrame
		fcPos = cf.Position
		local lv = cf.LookVector
		fcYaw = math.atan2(-lv.X, -lv.Z)
		fcPitch = math.asin(math.clamp(lv.Y, -1, 1))
		cam.CameraType = Enum.CameraType.Scriptable
		CAS:BindActionAtPriority("NexusFreecamSink", function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value,
			Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space,
			Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.LeftShift, Enum.KeyCode.LeftControl)
	else
		CAS:UnbindAction("NexusFreecamSink")
		rmbHeld = false
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		cam.CameraType = Enum.CameraType.Custom
		local h = getHum()
		if h then
			cam.CameraSubject = h
		end
	end
end)

----------------------------------------------------------------------
-- VISUAL: aura, rastro, invisibilidade
----------------------------------------------------------------------
aura, trailObj = {}, {}
function auraClear()
	for _, o in pairs(aura) do
		pcall(function() o:Destroy() end)
	end
	aura = {}
end
function auraBuild()
	auraClear()
	local char, root = player.Character, getRoot()
	if not char or not root then
		return
	end
	local col = fxColor()
	aura.hl = new("Highlight", {
		Name = "NexusAura", FillColor = col, OutlineColor = col, FillTransparency = 0.7,
		OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded,
	}, char)
	aura.hl:SetAttribute("NexusOwn", true)
	aura.light = new("PointLight", { Name = "NexusAuraLight", Color = col, Range = 14, Brightness = 2, Shadows = false }, root)
	aura.light:SetAttribute("NexusOwn", true)
end
auraF = register("aura", "Aura neon", function(v)
	if v then auraBuild() else auraClear() end
end)

function trailClear()
	for _, o in pairs(trailObj) do
		pcall(function() o:Destroy() end)
	end
	trailObj = {}
end
function trailBuild()
	trailClear()
	local root = getRoot()
	if not root then
		return
	end
	local a0 = new("Attachment", { Name = "NexusTrA", Position = Vector3.new(0, 1.4, 0) }, root)
	local a1 = new("Attachment", { Name = "NexusTrB", Position = Vector3.new(0, -1.6, 0) }, root)
	local tr = new("Trail", {
		Attachment0 = a0, Attachment1 = a1, Lifetime = 1.1, MinLength = 0.05, FaceCamera = true, LightEmission = 0.8,
		Color = ColorSequence.new(fxColor()), Transparency = NS(0.2, 1), WidthScale = NS(1, 0.2),
	}, root)
	tr:SetAttribute("NexusOwn", true)
	trailObj = { a0 = a0, a1 = a1, tr = tr }
end
trailF = register("trail", "Rastro", function(v)
	if v then trailBuild() else trailClear() end
end)
function refreshFxColor()
	local col = fxColor()
	if aura.hl then
		aura.hl.FillColor = col
		aura.hl.OutlineColor = col
		aura.light.Color = col
	end
	if trailObj.tr then
		trailObj.tr.Color = ColorSequence.new(col)
	end
end

invisF = register("invis", "Invisível (local)", function(v)
	if not v and player.Character then
		for _, p in ipairs(player.Character:GetDescendants()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0
			end
		end
	end
end)

----------------------------------------------------------------------
-- VISUAL: HUD, mira, vinheta, barras de cinema
----------------------------------------------------------------------
hudLbl = new("TextLabel", {
	Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = T.bg, BackgroundTransparency = 0.35, TextColor3 = T.accent, Font = Enum.Font.Code,
	TextSize = 13, Text = "", Visible = false,
}, fxLayer)
corner(hudLbl, 6)
stroke(hudLbl, T.accent, 0.6)
padding(hudLbl, 0, 8, 0, 8)
hudF = register("hud", "HUD", function(v)
	hudLbl.Visible = v
end)

crossFrame = new("Frame", {
	Name = "Cross", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false,
}, fxLayer)
function buildCross()
	crossFrame:ClearAllChildren()
	local C = S.cross
	local col = palColor(C.color)
	local sz, gap, th = C.size, C.gap, C.thick
	local function bar(x, y, w, h, rot)
		return new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = col, BorderSizePixel = 0, Rotation = rot or 0,
		}, crossFrame)
	end
	if C.style == "Cruz" then
		bar(0, -(gap + sz / 2), th, sz)
		bar(0, gap + sz / 2, th, sz)
		bar(-(gap + sz / 2), 0, sz, th)
		bar(gap + sz / 2, 0, sz, th)
	elseif C.style == "Ponto" then
		corner(bar(0, 0, th * 2, th * 2), 99)
	elseif C.style == "Círculo" then
		local c = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz * 2, sz * 2), BackgroundTransparency = 1,
		}, crossFrame)
		corner(c, 999)
		new("UIStroke", { Color = col, Thickness = th }, c)
	else -- X
		bar(0, 0, sz * 1.5 + gap, th, 45)
		bar(0, 0, sz * 1.5 + gap, th, -45)
	end
end
buildCross()
crossF = register("cross", "Mira", function(v)
	crossFrame.Visible = v
end)

vigHolder = new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, fxLayer)
vigFrames = {}
do
	local defs = {
		{ UDim2.new(1, 0, 0.3, 0), UDim2.fromScale(0, 0), 90 },
		{ UDim2.new(1, 0, 0.3, 0), UDim2.fromScale(0, 0.7), 270 },
		{ UDim2.new(0.25, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
		{ UDim2.new(0.25, 0, 1, 0), UDim2.fromScale(0.75, 0), 180 },
	}
	for _, d in ipairs(defs) do
		local f = new("Frame", { Size = d[1], Position = d[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, vigHolder)
		new("UIGradient", { Rotation = d[3], Transparency = NS(0, 1) }, f)
		table.insert(vigFrames, f)
	end
end
function applyVignette()
	for _, f in ipairs(vigFrames) do
		f.BackgroundTransparency = 1 - math.clamp(S.vig / 100, 0, 1) * 0.95
	end
end
applyVignette()
vigF = register("vignette", "Vinheta", function(v)
	vigHolder.Visible = v
end)

barTop = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, fxLayer)
barBot = new("Frame", {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0),
	BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
}, fxLayer)
function applyBars()
	local h = barsF and barsF.on and UDim2.new(1, 0, S.bars / 100, 0) or UDim2.new(1, 0, 0, 0)
	tween(barTop, { Size = h }, 0.35)
	tween(barBot, { Size = h }, 0.35)
end
barsF = register("bars", "Barras de cinema", function()
	applyBars()
end)

----------------------------------------------------------------------
-- VISUAL: esconder interface do jogo / camera
----------------------------------------------------------------------
function coreToggle(name, label, core)
	return register(name, label, function(v)
		pcall(function()
			StarterGui:SetCoreGuiEnabled(core, not v)
		end)
	end)
end
hideChatF = coreToggle("hidechat", "Esconder chat", Enum.CoreGuiType.Chat)
hidePlayersF = coreToggle("hideplayers", "Esconder lista", Enum.CoreGuiType.PlayerList)
hideBackpackF = coreToggle("hidebackpack", "Esconder mochila", Enum.CoreGuiType.Backpack)
hideHealthF = coreToggle("hidehealth", "Esconder vida", Enum.CoreGuiType.Health)

origMaxZoom = player.CameraMaxZoomDistance
firstPersonF = register("firstperson", "1ª pessoa", function(v)
	player.CameraMode = v and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
end)

----------------------------------------------------------------------
-- MUNDO: hora, nevoa, neve, poeira
----------------------------------------------------------------------
worldOrig = {
	Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, ExposureCompensation = Lighting.ExposureCompensation,
	FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, FogColor = Lighting.FogColor, Gravity = Workspace.Gravity,
}
FOGCOLORS = {
	Cinza = Color3.fromRGB(170, 170, 170), Branco = Color3.fromRGB(235, 235, 235),
	Preto = Color3.fromRGB(10, 10, 10), Azul = Color3.fromRGB(120, 160, 255),
}
function applyFog()
	Lighting.FogStart = 0
	Lighting.FogEnd = S.fogDist
	Lighting.FogColor = FOGCOLORS[S.fogColor] or FOGCOLORS.Cinza
end
fogF = register("fog", "Névoa", function(v)
	if v then
		applyFog()
	else
		Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = worldOrig.FogStart, worldOrig.FogEnd, worldOrig.FogColor
	end
end)
clockSaved = Lighting.ClockTime
clockF = register("clocklock", "Hora fixa", function(v)
	if v then
		clockSaved = Lighting.ClockTime
		Lighting.ClockTime = S.clock
	else
		Lighting.ClockTime = clockSaved
	end
end)

function mkWeather(name, size, emProps)
	local part = new("Part", {
		Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Transparency = 1, Size = size, CastShadow = false,
	}, getCam())
	local em = new("ParticleEmitter", emProps, part)
	em:SetAttribute("NexusOwn", true)
	return part, em
end
snowPart, snowEm = mkWeather("NexusSnow", Vector3.new(90, 2, 90), {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Rate = S.snowRate,
	Lifetime = NumberRange.new(7, 9), Speed = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Bottom,
	Acceleration = Vector3.new(2, -3, 1), Size = NS(0.28, 0.28), Transparency = NS(0.15, 0.5),
	Color = ColorSequence.new(Color3.new(1, 1, 1)), RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360),
	LightEmission = 0.4, SpreadAngle = Vector2.new(15, 15),
})
dustPart, dustEm = mkWeather("NexusDust", Vector3.new(80, 40, 80), {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Rate = S.dustRate,
	Lifetime = NumberRange.new(6, 10), Speed = NumberRange.new(0.3, 1.5), EmissionDirection = Enum.NormalId.Top,
	SpreadAngle = Vector2.new(180, 180), Size = NS(0.14, 0.1), Transparency = NS(0.65, 1),
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)), LightEmission = 0.5, RotSpeed = NumberRange.new(-30, 30),
})
snowF = register("snow", "Neve", function(v) snowEm.Enabled = v end)
dustF = register("dust", "Poeira flutuante", function(v) dustEm.Enabled = v end)

function resetWorld()
	for k, v in pairs(worldOrig) do
		if k == "Gravity" then
			Workspace.Gravity = v
		else
			Lighting[k] = v
		end
	end
	if clockF.on then
		clockF.set(false)
	end
	if fogF.on then
		fogF.set(false)
	end
	notify("Mundo restaurado")
end

----------------------------------------------------------------------
-- POSICOES SALVAS + MARCADORES NO MUNDO
----------------------------------------------------------------------
markerFolder = new("Folder", { Name = "NexusMarkers" }, getCam())
posUIRefresh = nil
posNameBox = nil
mkT = 0

function groundPoint(cf)
	local pos = cf.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ign = { markerFolder }
	if player.Character then
		table.insert(ign, player.Character)
	end
	params.FilterDescendantsInstances = ign
	local hit = Workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
	return hit and (hit.Position + Vector3.new(0, 0.15, 0)) or (pos - Vector3.new(0, 2.9, 0))
end

function clearMarker(e)
	if e.model then
		pcall(function() e.model:Destroy() end)
	end
	e.model, e.mk = nil, nil
end
function clearMarkers()
	for _, e in ipairs(S.saved) do
		clearMarker(e)
	end
end

function buildMarker(e)
	clearMarker(e)
	local col = palColor(S.markerColor)
	local gp = groundPoint(e.cf)
	local model = new("Folder", { Name = "Marker" }, markerFolder)
	local function mkPart(size, cf, shape, tr)
		return new("Part", {
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = col, Transparency = tr, Size = size, CFrame = cf,
			Shape = shape or Enum.PartType.Block,
		}, model)
	end
	local flat = CFrame.new(gp) * CFrame.Angles(0, 0, math.pi / 2)
	local ring = mkPart(Vector3.new(0.25, 5, 5), flat, Enum.PartType.Cylinder, 0.35)
	mkPart(Vector3.new(0.2, 2.4, 2.4), flat, Enum.PartType.Cylinder, 0.55)
	mkPart(Vector3.new(0.45, 26, 0.45), CFrame.new(gp + Vector3.new(0, 13, 0)), nil, 0.78)
	local bb = new("BillboardGui", {
		Size = UDim2.fromOffset(160, 70), StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0), AlwaysOnTop = true, Adornee = ring,
	}, model)
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "▼", Font = Enum.Font.GothamBold,
		TextSize = 30, TextColor3 = col, TextStrokeTransparency = 0.5,
	}, bb)
	new("TextLabel", {
		Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = e.name,
		Font = Enum.Font.Code, TextSize = 14, TextColor3 = col, TextStrokeTransparency = 0.4,
	}, bb)
	local dist = new("TextLabel", {
		Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "",
		Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
	}, bb)
	e.model = model
	e.mk = { ring = ring, bb = bb, dist = dist }
end

function updateMarkers(dt, t)
	if not markersF.on then
		return
	end
	mkT += dt
	local doText = mkT > 0.2
	if doText then
		mkT = 0
	end
	local r = getRoot()
	for _, e in ipairs(S.saved) do
		local m = e.mk
		if m and m.ring.Parent then
			m.ring.Transparency = 0.3 + 0.2 * math.sin(t * 3)
			m.bb.StudsOffsetWorldSpace = Vector3.new(0, 5.5 + 0.5 * math.sin(t * 2.5), 0)
			if doText and r then
				m.dist.Text = string.format("%d studs", math.floor((r.Position - e.cf.Position).Magnitude))
			end
		end
	end
end

markersF = register("markers", "Marcadores", function(v)
	for _, e in ipairs(S.saved) do
		if v then
			buildMarker(e)
		else
			clearMarker(e)
		end
	end
end)
markersF.on = true

function savePosition()
	local r = getRoot()
	if not r then
		return
	end
	if #S.saved >= 20 then
		notify("Limite de 20 posições")
		return
	end
	S.savedN += 1
	local nm = posNameBox and posNameBox.Text:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if nm == "" then
		nm = ("Pos %d"):format(S.savedN)
	end
	if posNameBox then
		posNameBox.Text = ""
	end
	local e = { name = nm, cf = r.CFrame }
	table.insert(S.saved, e)
	if markersF.on then
		buildMarker(e)
	end
	if posUIRefresh then
		posUIRefresh()
	end
	notify("Posição salva: " .. nm)
end
function deleteSaved(i)
	local e = S.saved[i]
	if e then
		clearMarker(e)
		table.remove(S.saved, i)
	end
	if posUIRefresh then
		posUIRefresh()
	end
end
function clearSaved()
	clearMarkers()
	table.clear(S.saved)
	if posUIRefresh then
		posUIRefresh()
	end
end
function gotoSaved(e)
	local r = getRoot()
	if r and e then
		r.CFrame = e.cf
		notify("Voltou para " .. e.name)
	else
		notify("Nenhuma posição salva")
	end
end
function gotoLast()
	gotoSaved(S.saved[#S.saved])
end
function gotoNext()
	if #S.saved == 0 then
		notify("Nenhuma posição salva")
		return
	end
	S.posIdx = S.posIdx % #S.saved + 1
	gotoSaved(S.saved[S.posIdx])
end
registerAction("savepos", "Salvar posição", savePosition)
registerAction("lastpos", "Última posição", gotoLast)
registerAction("nextpos", "Próxima posição", gotoNext)

----------------------------------------------------------------------
-- DESLIGAR TUDO / RESPAWN
----------------------------------------------------------------------
function disableAdmin()
	for _, f in pairs(Features) do
		if f.on then
			f.set(false)
		end
	end
end

bind(player.CharacterAdded, function()
	if flyF.on then
		flyF.set(false)
	end
	ncOriginal = {}
	task.delay(0.8, function()
		if auraF.on then auraBuild() end
		if trailF.on then trailBuild() end
	end)
end)

----------------------------------------------------------------------
-- LOOP FISICO (Heartbeat)
----------------------------------------------------------------------
bind(RunService.Heartbeat, function(dt)
	frames += 1
	local cam = getCam()

	if clockF.on then
		Lighting.ClockTime = S.clock
	end

	if specF.on then
		if not specTarget or not specTarget.Parent then
			specF.set(false)
		else
			local th = specTarget.Character and specTarget.Character:FindFirstChildOfClass("Humanoid")
			if th and cam.CameraSubject ~= th then
				cam.CameraSubject = th
			end
		end
	end

	local hum, root = getHum(), getRoot()
	if not hum or not root then
		return
	end
	local typing = UIS:GetFocusedTextBox() ~= nil

	if flyF.on and flyLV and flyAO then
		local fun = S.flyMode == "Divertido"
		local cf = cam.CFrame
		local look, right = cf.LookVector, cf.RightVector
		local f, s, u = 0, 0, 0
		local boost = false
		if not typing and not freecamF.on then
			if UIS:IsKeyDown(Enum.KeyCode.W) then f += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.S) then f -= 1 end
			if UIS:IsKeyDown(Enum.KeyCode.D) then s += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.A) then s -= 1 end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then u += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q) then u -= 1 end
			boost = UIS:IsKeyDown(Enum.KeyCode.LeftShift)
		end
		-- celular / controle: usa o analogico quando nao ha teclas
		if f == 0 and s == 0 then
			local md = hum.MoveDirection
			if md.Magnitude > 0 then
				local fl = flatDir(cf)
				if fl then
					f = md:Dot(fl)
					s = md:Dot(fl:Cross(Vector3.yAxis))
				end
			end
		end
		if tick() - lastJump < 0.25 then
			u = math.max(u, 1)
		end

		local dir = look * f + right * s + Vector3.yAxis * u
		local moving = dir.Magnitude > 0.01
		local dirN = moving and dir.Unit or nil
		if flyImpulse > 0 then
			flyImpulse = math.max(0, flyImpulse - dt * 1.3)
			if not moving then
				dirN, moving = look, true
			end
		end
		local speed = S.flyValue * (boost and S.flyBoost or 1) * (1 + flyImpulse * 2.5)
		local target = moving and dirN * speed or Vector3.zero

		flyIdle += ((((fun and not moving) and 1 or 0)) - flyIdle) * (1 - math.exp(-dt * 4))
		local t = os.clock()
		if fun then
			target += Vector3.yAxis * math.cos(t * 2.2) * 1.3 * flyIdle
		end
		flyVel = flyVel:Lerp(target, 1 - math.exp(-dt * (fun and 10 or 16)))
		flyLV.VectorVelocity = flyVel

		-- inclinacoes (modo Divertido): frente, tras, lados, mergulho, curvas da camera
		local fl2 = flatDir(cf)
		local pT, rT, yT = 0, 0, 0
		if fl2 then
			local cy = math.atan2(-fl2.X, -fl2.Z)
			local dy = (cy - lastCamYaw + math.pi) % (2 * math.pi) - math.pi
			lastCamYaw = cy
			yawRate += ((dy / math.max(dt, 1e-3)) - yawRate) * (1 - math.exp(-dt * 10))
		end
		if fun then
			if dirN and fl2 then
				local fwdC = dirN:Dot(fl2)
				local sideC = dirN:Dot(Vector3.new(-fl2.Z, 0, fl2.X))
				local vertC = dirN.Y
				local mag = math.clamp(flyVel.Magnitude / math.max(speed, 1), 0, 1)
				pT = (rad(-55) * math.clamp(fwdC, 0, 1) + rad(32) * math.clamp(-fwdC, 0, 1)
					+ rad(-50) * math.clamp(-vertC, 0, 1) + rad(10) * math.clamp(vertC, 0, 1)) * mag
				rT = -rad(38) * sideC * mag
				yT = -rad(24) * sideC * mag
			end
			rT += math.clamp(yawRate * 0.14, -rad(40), rad(40))
		end
		local k = 1 - math.exp(-dt * 7)
		flyPitch += (pT - flyPitch) * k
		flyRollS += (rT - flyRollS) * k
		flyYawOff += (yT - flyYawOff) * k

		local pitchSway, rollSway = 0, 0
		if fun then
			pitchSway = math.sin(t * 2.2) * rad(4) * flyIdle
			rollSway = math.sin(t * 1.6) * rad(5) * flyIdle
		end
		local spin = 0
		if flyRollT > 0 then
			flyRollT = math.max(0, flyRollT - dt)
			local p = 1 - flyRollT / 0.7
			p = p * p * (3 - 2 * p)
			spin = p * 2 * math.pi * flyRollDir
		end
		if fl2 then
			flyYaw = CFrame.lookAt(Vector3.zero, fl2)
		end
		flyAO.CFrame = flyYaw * CFrame.Angles(0, flyYawOff, 0)
			* CFrame.Angles(flyPitch + pitchSway, 0, flyRollS + rollSway + spin)

		-- intensidade do vento acompanha a velocidade
		local sp = flyVel.Magnitude
		flyI = math.clamp(math.clamp(sp / 160, 0, 1) ^ 0.8 + flyImpulse * 0.4, 0, 1)
		local turbo = (boost and moving) or flyImpulse > 0.05
		flyTurboK += ((turbo and 1 or 0) - flyTurboK) * (1 - math.exp(-dt * 6))
		flyFxUpdate(root, flyI, fun or FX.windNormal, t, sp > 1 and flyVel.Unit or nil, flyTurboK)
	elseif speedF.on then
		if S.speedMode == "Walk" then
			hum.WalkSpeed = S.speedValue
		else
			if hum.WalkSpeed ~= defaultWalk then
				hum.WalkSpeed = defaultWalk
			end
			if hum.MoveDirection.Magnitude > 0 then
				root.CFrame += hum.MoveDirection * S.speedValue * dt
			end
		end
	end

	if jumpF.on then
		hum.UseJumpPower = true
		hum.JumpPower = S.jumpValue
	end
end)

bind(RunService.Stepped, function()
	if noclipF.on and player.Character then
		for _, p in ipairs(player.Character:GetDescendants()) do
			if p:IsA("BasePart") then
				if ncOriginal[p] == nil then
					ncOriginal[p] = p.CanCollide
				end
				p.CanCollide = false
			end
		end
	end
end)

----------------------------------------------------------------------
-- LOOP VISUAL (camera, FOV, ESP, efeitos de tela) - roda depois da camera do jogo
----------------------------------------------------------------------
fovAdd, zoomK, fovTouched = 0, 0, false
hudT = 0

function camStep(dt)
	local cam = getCam()
	if not cam then
		return
	end
	if freecamF.on then
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local rmb = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if rmb ~= rmbHeld then
			rmbHeld = rmb
			UIS.MouseBehavior = rmb and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default
		end
		if rmb then
			local d = UIS:GetMouseDelta()
			fcYaw -= d.X * 0.0035
			fcPitch = math.clamp(fcPitch - d.Y * 0.0035, -1.5, 1.5)
		end
		local rot = CFrame.Angles(0, fcYaw, 0) * CFrame.Angles(fcPitch, 0, 0)
		if UIS:GetFocusedTextBox() == nil then
			local mx, mz, my = 0, 0, 0
			if UIS:IsKeyDown(Enum.KeyCode.W) then mz -= 1 end
			if UIS:IsKeyDown(Enum.KeyCode.S) then mz += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.D) then mx += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.A) then mx -= 1 end
			if UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsKeyDown(Enum.KeyCode.Space) then my += 1 end
			if UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then my -= 1 end
			local sp = S.freecamSpeed * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1) * dt
			fcPos += rot:VectorToWorldSpace(Vector3.new(mx, 0, mz)) * sp + Vector3.yAxis * my * sp
		end
		cam.CFrame = CFrame.new(fcPos) * rot
	end

	-- FOV: voo (velocidade) + zoom
	local wantAdd = 0
	if flyF.on and FX.fov and (S.flyMode == "Divertido" or FX.windNormal) then
		wantAdd = flyI * flyTurboK * S.flyFovAdd
	end
	fovAdd += (wantAdd - fovAdd) * (1 - math.exp(-dt * 5))
	zoomK += ((zoomF.on and 1 or 0) - zoomK) * (1 - math.exp(-dt * 9))
	if math.abs(fovAdd) > 0.05 or zoomK > 0.01 then
		fovTouched = true
		local z = 1 + zoomK * (S.zoom - 1)
		local base = rad(math.clamp(S.fov + fovAdd, 1, 120) / 2)
		cam.FieldOfView = math.clamp(deg(2 * math.atan(math.tan(base) / z)), 1, 120)
	elseif fovTouched then
		fovTouched = false
		cam.FieldOfView = S.fov
	end
end

function visualStep(dt)
	camStep(dt)
	local cam = getCam()
	local t = os.clock()

	if espF.on then
		renderESP()
	end
	updateMarkers(dt, t)
	updateSpeedLines(flyI * flyTurboK, flyF.on and FX.speedlines and (S.flyMode == "Divertido" or FX.windNormal), dt)

	if snowF.on then
		snowPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 35, 0))
	end
	if dustF.on then
		dustPart.CFrame = CFrame.new(cam.CFrame.Position)
	end

	if invisF.on and player.Character then
		for _, p in ipairs(player.Character:GetDescendants()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	if auraF.on and aura.hl then
		aura.hl.FillTransparency = 0.65 + 0.2 * math.sin(t * 3)
		aura.light.Brightness = 1.6 + 0.8 * math.sin(t * 3)
	end

	if hudF.on then
		hudT += dt
		if hudT > 0.25 then
			hudT = 0
			local ok, ping = pcall(function()
				return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			local r = getRoot()
			local p = r and r.Position or Vector3.zero
			hudLbl.Text = string.format("FPS %d  |  PING %s  |  XYZ %d, %d, %d", lastFps,
				ok and (math.floor(ping) .. "ms") or "--", math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
		end
	end
end
RunService:BindToRenderStep("NexusVisual", Enum.RenderPriority.Camera.Value + 1, visualStep)

----------------------------------------------------------------------
-- TECLAS (rebind / ligar-desligar)
----------------------------------------------------------------------
local rebinding, rebindBtn
local BindSw = {}

local function refreshBind(name)
	local f = Features[name]
	if not f then
		return
	end
	local key = Binds[name]
	local txt = key and key.Name or "-"
	if f.tag then
		f.tag.Text = (BindOn[name] and S.hotkeys) and ("[" .. txt .. "]") or ("[" .. txt .. "] off")
	end
	for _, b in ipairs(f.bindButtons) do
		b.Text = "Tecla: [" .. txt .. "]  (clique para mudar)"
	end
	for _, b in ipairs(f.cfgButtons) do
		b.Text = "[" .. txt .. "]"
	end
end
local function refreshAllBinds()
	for name in pairs(Binds) do
		refreshBind(name)
	end
end
local function setBindOn(name, v)
	BindOn[name] = v
	for _, sw in ipairs(BindSw[name] or {}) do
		if sw.on ~= v then
			sw.set(v, true)
		end
	end
	refreshBind(name)
end

----------------------------------------------------------------------
-- COMPONENTES DE UI
----------------------------------------------------------------------
local lists = {}
local uiAnim = {}

local function hint(parent, text)
	return new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Text = text, Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
end

-- interruptor pequeno
local function miniSwitch(parent, initial, onChange, pos)
	local sw = new("TextButton", {
		Size = UDim2.fromOffset(40, 20), Position = pos or UDim2.new(1, -48, 0.5, -10), BackgroundColor3 = T.active,
		AutoButtonColor = false, Text = "",
	}, parent)
	corner(sw, 10)
	local st = stroke(sw, T.accent, 0.5, 1.5)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = T.accent, BorderSizePixel = 0,
	}, sw)
	corner(knob, 7)
	local api = { on = initial }
	function api.set(v, silent)
		api.on = v
		tween(sw, { BackgroundColor3 = v and T.ok or T.active }, 0.15)
		st.Color = v and T.ok or T.accent
		st.Transparency = v and 0.1 or 0.5
		tween(knob, {
			Position = v and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
			BackgroundColor3 = v and T.bg or T.accent,
		}, 0.15)
		if not silent then
			onChange(v)
		end
	end
	sw.MouseButton1Click:Connect(function()
		api.set(not api.on)
	end)
	api.set(initial, true)
	return api
end

-- linha "texto ........ [interruptor]"
local function switchRow(parent, label, initial, onChange)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.item }, parent)
	corner(row, 6)
	stroke(row, T.accent, 0.85)
	new("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -64, 1, 0), BackgroundTransparency = 1, Text = label,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	return miniSwitch(row, initial, onChange)
end

local function toggleRow(parent, f)
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.item, Font = Enum.Font.Code,
		TextSize = 13, AutoButtonColor = false, TextColor3 = T.accent, Text = "",
	}, parent)
	corner(b, 6)
	local n = neon(b, T.accent, 6)
	local function upd()
		local col = f.on and T.ok or T.accent
		b.Text = (f.on and "DESATIVAR " or "ATIVAR ") .. f.label:upper()
		b.TextColor3 = n.col(col)
		b.TextStrokeTransparency = 1
		n.set(col, f.on and 0.05 or 0.3, f.on and 0.6 or 0.82)
	end
	table.insert(f.listeners, upd)
	upd()
	b.MouseButton1Click:Connect(function()
		f.set(not f.on)
	end)
end

local function bindRow(parent, f)
	if not Binds[f.name] then
		return
	end
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, parent)
	local b = new("TextButton", {
		Size = UDim2.new(1, -50, 1, 0), BackgroundColor3 = T.bg, Font = Enum.Font.Code,
		TextSize = 12, AutoButtonColor = false, TextColor3 = T.dim, Text = "",
	}, row)
	corner(b, 6)
	stroke(b, T.accent, 0.8)
	table.insert(f.bindButtons, b)
	b.MouseButton1Click:Connect(function()
		rebinding, rebindBtn = f.name, b
		b.Text = "Pressione uma tecla...  (Esc cancela)"
	end)
	local sw = miniSwitch(row, BindOn[f.name], function(v)
		setBindOn(f.name, v)
	end, UDim2.new(1, -40, 0.5, -10))
	BindSw[f.name] = BindSw[f.name] or {}
	table.insert(BindSw[f.name], sw)
	refreshBind(f.name)
end

local function featureRows(parent, f)
	toggleRow(parent, f)
	bindRow(parent, f)
end

local function actionButton(parent, text, callback, color)
	local col = color or T.text
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.item, Font = Enum.Font.Code,
		TextSize = 13, AutoButtonColor = false, TextColor3 = col, Text = text,
	}, parent)
	corner(b, 6)
	neon(b, color or T.accent, 6)
	b.MouseButton1Click:Connect(callback)
	return b
end

-- opts.log = escala logaritmica; opts.hardMax = maior valor aceito ao digitar
local function sliderRow(parent, label, min, max, default, onChange, opts)
	opts = opts or {}
	local hardMax = opts.hardMax or max
	local logScale = opts.log
	local function toA(v)
		if logScale then
			return math.clamp((math.log(1 + v) - math.log(1 + min)) / (math.log(1 + max) - math.log(1 + min)), 0, 1)
		end
		return math.clamp((v - min) / (max - min), 0, 1)
	end
	local function fromA(a)
		if logScale then
			return math.floor(math.exp(math.log(1 + min) + a * (math.log(1 + max) - math.log(1 + min))) - 1 + 0.5)
		end
		return math.floor(min + a * (max - min) + 0.5)
	end

	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, parent)
	new("TextLabel", {
		Size = UDim2.new(0.55, 0, 0, 18), BackgroundTransparency = 1, Text = label, Font = Enum.Font.Code,
		TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(88, 18),
		BackgroundColor3 = T.bg, Text = tostring(default), Font = Enum.Font.Code, TextSize = 12,
		TextColor3 = T.accent, ClearTextOnFocus = false,
	}, row)
	corner(box, 4)
	stroke(box, T.accent, 0.7)
	local bar = new("Frame", { Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = T.active, BorderSizePixel = 0 }, row)
	corner(bar, 2)
	local a0 = toA(default)
	local fill = new("Frame", { Size = UDim2.fromScale(a0, 1), BackgroundColor3 = T.accent, BorderSizePixel = 0 }, bar)
	corner(fill, 2)
	new("UIStroke", { Color = T.accent, Thickness = 2, Transparency = 0.7 }, fill)
	local thumb = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(a0, 0, 0.5, 0), Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = T.accent, ZIndex = 2, BorderSizePixel = 0,
	}, bar)
	corner(thumb, 6)
	addGlow(thumb, T.accent, 6)
	local hit = new("TextButton", {
		Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "",
	}, row)

	local current = default
	local function apply(v)
		current = v
		local a = toA(v)
		fill.Size = UDim2.fromScale(a, 1)
		thumb.Position = UDim2.new(a, 0, 0.5, 0)
		box.Text = tostring(v)
		onChange(v)
	end
	local function fromX(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		apply(fromA(a))
	end
	local dragging = false
	local function isPress(i)
		return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
	end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging = true
			fromX(i.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			fromX(i.Position.X)
		end
	end)
	bind(UIS.InputEnded, function(i)
		if isPress(i) then
			dragging = false
		end
	end)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n and n == n then
			apply(math.clamp(n, min, hardMax))
		else
			box.Text = tostring(current)
		end
	end)
	return { set = apply }
end

-- linha(s) de opcoes exclusivas. perRow = quantos botoes por linha
local function optionRow(parent, options, default, onChange, perRow)
	perRow = perRow or #options
	local rowsN = math.ceil(#options / perRow)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, rowsN * 30 - 2), BackgroundTransparency = 1 }, parent)
	local btns = {}
	local function select(v)
		for value, o in pairs(btns) do
			local on = value == v
			o.b.BackgroundColor3 = on and T.active or T.item
			o.b.TextColor3 = on and T.accent or T.dim
			o.n.set(T.accent, on and 0.05 or 0.8, on and 0.6 or 1)
		end
	end
	for i, opt in ipairs(options) do
		local r, c = math.floor((i - 1) / perRow), (i - 1) % perRow
		local b = new("TextButton", {
			Size = UDim2.new(1 / perRow, -4, 0, 28), Position = UDim2.new(c / perRow, 2, 0, r * 30),
			BackgroundColor3 = T.item, Text = opt.label, Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false,
		}, row)
		corner(b, 6)
		btns[opt.value] = { b = b, n = neon(b, T.accent, 6) }
		b.MouseButton1Click:Connect(function()
			select(opt.value)
			onChange(opt.value)
		end)
	end
	select(default)
	return { select = select }
end

local function colorRow(parent, default, onChange, list)
	local opts = {}
	for _, p in ipairs(list or PALETTE) do
		table.insert(opts, { label = p[1], value = p[1] })
	end
	return optionRow(parent, opts, default, onChange, 3)
end

local function makePlayerList(parent, height, onClick, isActive)
	local scroll = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = T.bg, BackgroundTransparency = 0.3,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.accent,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, parent)
	corner(scroll, 6)
	stroke(scroll, T.accent, 0.8)
	listLayout(scroll, 4)
	padding(scroll, 4, 8, 4, 4)

	local rows = {}
	local list = {}
	function list.refresh()
		local myRoot = getRoot()
		local present = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				present[p] = true
				local r = rows[p]
				if not r then
					local btn = new("TextButton", {
						Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.item, Text = "", AutoButtonColor = false,
					}, scroll)
					corner(btn, 5)
					local st = neon(btn, T.accent, 5)
					local dot = new("Frame", {
						Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0, 10, 0.5, -3), BackgroundColor3 = T.ok,
						Rotation = 45, BorderSizePixel = 0,
					}, btn)
					new("UIStroke", { Color = T.ok, Thickness = 2, Transparency = 0.7 }, dot)
					new("TextLabel", {
						Position = UDim2.new(0, 26, 0, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1,
						Text = p.DisplayName, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = T.text,
						TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					}, btn)
					local info = new("TextLabel", {
						AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 60, 1, 0),
						BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 11, TextColor3 = T.dim,
						TextXAlignment = Enum.TextXAlignment.Right,
					}, btn)
					btn.MouseButton1Click:Connect(function()
						onClick(p)
						list.refresh()
					end)
					r = { btn = btn, stroke = st, info = info }
					rows[p] = r
				end
				local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				r.info.Text = (myRoot and pr) and (math.floor((myRoot.Position - pr.Position).Magnitude) .. " st") or "--"
				local active = isActive and isActive(p)
				r.stroke.set(active and T.ok or T.accent, active and 0.05 or 0.75, active and 0.6 or 1)
				r.btn.BackgroundColor3 = active and T.active or T.item
			end
		end
		for p, r in pairs(rows) do
			if not present[p] then
				r.btn:Destroy()
				rows[p] = nil
			end
		end
	end
	table.insert(lists, list)
	list.refresh()
	return list
end

----------------------------------------------------------------------
-- JANELA PRINCIPAL
----------------------------------------------------------------------
local vp = getCam().ViewportSize
local HEADER_H = 58
local SIDE = 112
local W = math.clamp(vp.X - 24, 420, 760)
local H = math.clamp(vp.Y - 24, 280, 480)
local TWO_COL = (W - SIDE) >= 480

local main = new("Frame", {
	Name = "Main", Size = UDim2.fromOffset(W, H),
	Position = UDim2.fromOffset(math.floor((vp.X - W) / 2), math.floor((vp.Y - H) / 2)),
	BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Visible = false,
}, gui)
glass(main, 0)
mainGrad = new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(26, 26, 26), Color3.fromRGB(0, 0, 0)), Rotation = 135 }, main)
local mainCorner = corner(main, 12)
local mainStroke = new("UIStroke", { Color = T.accent, Thickness = 2, Transparency = 0.2 }, main)
local borderGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 70, 70)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
	}),
}, mainStroke)

-- particulas flutuantes dentro do painel
local pLayer = new("Frame", { Name = "Particles", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, main)
local pDots = {}
for i = 1, 28 do
	local sz = math.random(1, 3)
	local f = new("Frame", {
		Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = T.accent, BorderSizePixel = 0,
		BackgroundTransparency = 0.55 + math.random() * 0.35,
	}, pLayer)
	corner(f, 2)
	pDots[i] = { f = f, x = math.random(), y = math.random(), sp = 0.03 + math.random() * 0.06, ph = math.random() * 6 }
end
table.insert(uiAnim, function(dt, t)
	pLayer.Visible = UIFX.particles
	if not UIFX.particles then
		return
	end
	for _, p in ipairs(pDots) do
		p.y -= p.sp * dt
		if p.y < -0.05 then
			p.y, p.x = 1.05, math.random()
		end
		p.f.Position = UDim2.fromScale(p.x + math.sin(t * 0.6 + p.ph) * 0.01, p.y)
	end
end)

-- brilho interno
local innerGlow = new("Frame", {
	Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1,
}, main)
corner(innerGlow, 11)
new("UIStroke", { Color = T.accent, Thickness = 6, Transparency = 0.9 }, innerGlow)

-- cantos estilo HUD
local cornerFrames = {}
for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
	local sx = c[1] == 0 and 6 or -6
	local sy = c[2] == 0 and 6 or -6
	table.insert(cornerFrames, new("Frame", {
		AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], sx, c[2], sy),
		Size = UDim2.fromOffset(18, 2), BackgroundColor3 = T.accent, BorderSizePixel = 0, ZIndex = 15,
	}, main))
	table.insert(cornerFrames, new("Frame", {
		AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], sx, c[2], sy),
		Size = UDim2.fromOffset(2, 18), BackgroundColor3 = T.accent, BorderSizePixel = 0, ZIndex = 15,
	}, main))
end

-- linha de varredura (scanline)
local scan = new("Frame", {
	Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = T.accent, BackgroundTransparency = 0.94,
	BorderSizePixel = 0, ZIndex = 20,
}, main)

-- cabecalho
local header = new("Frame", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1 }, main)
local logo = new("Frame", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = T.bg }, header)
corner(logo, 8)
stroke(logo, T.accent, 0, 1.5)
addGlow(logo, T.accent, 8)
new("TextLabel", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "N", Font = Enum.Font.Michroma,
	TextSize = 20, TextColor3 = T.accent,
}, logo)
new("TextLabel", {
	Position = UDim2.fromOffset(64, 8), Size = UDim2.new(1, -230, 0, 22), BackgroundTransparency = 1,
	Text = Config.Nome, Font = Enum.Font.Michroma, TextSize = 16, TextColor3 = T.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)
new("TextLabel", {
	Position = UDim2.fromOffset(64, 31), Size = UDim2.new(1, -230, 0, 16), BackgroundTransparency = 1,
	Text = Config.Versao .. " // admin + visual + otimizador", Font = Enum.Font.Code, TextSize = 11, TextColor3 = T.dim,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
}, header)
if W >= 600 then
	local statusBox = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -100, 0.5, 0), Size = UDim2.fromOffset(90, 20), BackgroundTransparency = 1,
	}, header)
	local sdot = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = T.ok, Rotation = 45, BorderSizePixel = 0,
	}, statusBox)
	new("UIStroke", { Color = T.ok, Thickness = 2, Transparency = 0.6 }, sdot)
	new("TextLabel", {
		Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -14, 1, 0), BackgroundTransparency = 1,
		Text = "ONLINE", Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.ok,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, statusBox)
end
local minBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = T.bg, Text = "▼", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = T.accent, AutoButtonColor = false,
}, header)
corner(minBtn, 8)
neon(minBtn, T.accent, 8)
local fsBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0), Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = T.bg, Text = "", AutoButtonColor = false,
}, header)
corner(fsBtn, 8)
neon(fsBtn, T.accent, 8)
local fsIcon = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(13, 13),
	BackgroundTransparency = 1,
}, fsBtn)
stroke(fsIcon, T.accent, 0, 1.5)
new("Frame", {
	Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.accent,
	BackgroundTransparency = 0.75, BorderSizePixel = 0,
}, header)

local body = new("Frame", {
	Position = UDim2.fromOffset(0, HEADER_H), Size = UDim2.new(1, 0, 1, -HEADER_H), BackgroundTransparency = 1,
}, main)

-- barra lateral (rolavel: cabem 7 abas em telas pequenas)
local sidebar = new("Frame", { Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.bg, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, body)
new("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = T.accent, BackgroundTransparency = 0.8, BorderSizePixel = 0,
}, sidebar)
local tabList = new("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, sidebar)
listLayout(tabList, 5)
padding(tabList, 8, 8, 8, 8)

local content = new("Frame", {
	Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1,
}, body)

----------------------------------------------------------------------
-- PAGINAS E CARTOES
----------------------------------------------------------------------
local pages, tabBtns = {}, {}

local function newPage(id)
	local sc = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		ScrollBarImageColor3 = T.accent, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		Visible = false,
	}, content)
	listLayout(sc, 8)
	padding(sc, 10, 10, 12, 10)
	local page = { scroll = sc, n = 0 }
	if TWO_COL then
		local cols = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 100 }, sc)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, cols)
		page.colA = new("Frame", { Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, cols)
		listLayout(page.colA, 8)
		page.colB = new("Frame", { Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, cols)
		listLayout(page.colB, 8)
	else
		page.colA = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 100 }, sc)
		listLayout(page.colA, 8)
		page.colB = page.colA
	end
	pages[id] = page
	return page
end

-- cartao neon sempre aberto. Retorna content e track(f) para o indicador de status
local function makeCard(page, title, features, tagFeature, wide)
	page.n += 1
	local parent = wide and page.scroll or ((page.n % 2 == 1) and page.colA or page.colB)
	local card = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.panel,
		LayoutOrder = wide and 50 or page.n,
	}, parent)
	glass(card, 0.1)
	corner(card, 8)
	local cst = stroke(card, T.accent, 0.6)
	listLayout(card)

	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 1 }, card)
	local dot = new("Frame", {
		Size = UDim2.fromOffset(7, 7), Position = UDim2.new(0, 13, 0.5, -3), BackgroundColor3 = T.dim,
		Rotation = 45, BorderSizePixel = 0,
	}, head)
	new("TextLabel", {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -120, 1, 0), BackgroundTransparency = 1,
		Text = title:upper(), Font = Enum.Font.Code, TextSize = 13, TextColor3 = T.accent,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, head)
	local tag = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(90, 34),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 11, TextColor3 = T.dim,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, head)

	local box = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2,
	}, card)
	listLayout(box, 8)
	padding(box, 2, 10, 10, 10)

	local tracked = {}
	local function refreshDot()
		local any = false
		for _, f in ipairs(tracked) do
			if f.on then
				any = true
			end
		end
		dot.BackgroundColor3 = any and T.ok or T.dim
		cst.Color = any and T.ok or T.accent
		cst.Transparency = any and 0.3 or 0.6
	end
	local function track(f)
		table.insert(tracked, f)
		table.insert(f.listeners, refreshDot)
	end
	for _, f in ipairs(features or {}) do
		track(f)
	end
	if tagFeature then
		tagFeature.tag = tag
		refreshBind(tagFeature.name)
	end
	return box, track
end

-- abas
local function selectTab(id)
	for tid, p in pairs(pages) do
		p.scroll.Visible = (tid == id)
	end
	for tid, t in pairs(tabBtns) do
		local on = tid == id
		t.b.BackgroundColor3 = T.active
		t.b.BackgroundTransparency = on and 0.2 or 1
		t.b.TextColor3 = on and T.accent or T.dim
		t.bar.Visible = on
		t.n.set(T.accent, on and 0.1 or 0.85, on and 0.6 or 1)
	end
	for _, l in ipairs(lists) do
		l.refresh()
	end
end

local TABS = {
	{ "home", "INÍCIO" }, { "move", "MOVIMENTO" }, { "players", "JOGADORES" }, { "visual", "VISUAL" },
	{ "world", "MUNDO" }, { "opt", "OTIMIZAR" }, { "cfg", "CONFIG" },
}
for i, tdef in ipairs(TABS) do
	newPage(tdef[1])
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.active, BackgroundTransparency = 1, Text = tdef[2],
		Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim, AutoButtonColor = false,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i,
	}, tabList)
	corner(b, 6)
	padding(b, 0, 0, 0, 14)
	local n = neon(b, T.accent, 6)
	n.set(T.accent, 0.85, 1)
	local bar = new("Frame", {
		Position = UDim2.new(0, -10, 0.5, -9), Size = UDim2.fromOffset(3, 18), BackgroundColor3 = T.accent,
		BorderSizePixel = 0, Visible = false,
	}, b)
	tabBtns[tdef[1]] = { b = b, n = n, bar = bar }
	b.MouseButton1Click:Connect(function()
		selectTab(tdef[1])
	end)
end

----------------------------------------------------------------------
-- ABA: INICIO
----------------------------------------------------------------------
local statValues = {}
local statusLabel, optSummary
local optActive, optTotal = 0, 0

local function updateStatus()
	if statusLabel then
		local names = {}
		for _, f in pairs(Features) do
			if f.on then
				table.insert(names, f.label)
			end
		end
		table.sort(names)
		statusLabel.Text = (#names > 0) and ("> " .. table.concat(names, "  |  ")) or "> nenhuma função ativa"
		statusLabel.TextColor3 = (#names > 0) and T.ok or T.dim
	end
	if optSummary then
		optSummary.Text = ("> otimizações: %d/%d ativas"):format(optActive, optTotal)
		optSummary.TextColor3 = optActive > 0 and T.ok or T.dim
	end
end
onAnyChange = updateStatus

do
	local page = pages.home
	local hero = new("Frame", {
		Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
		ClipsDescendants = true, LayoutOrder = 1,
	}, page.scroll)
	corner(hero, 10)
	stroke(hero, T.accent, 0.35, 1.5)

	-- chao em perspectiva (grade neon)
	local floor = new("Frame", {
		Position = UDim2.fromScale(0, 0.52), Size = UDim2.fromScale(1, 0.48), BackgroundTransparency = 1, ClipsDescendants = true,
	}, hero)
	for i = -9, 9 do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 1, 0, 1400),
			Rotation = i * 8, BackgroundColor3 = T.accent, BackgroundTransparency = 0.65, BorderSizePixel = 0,
		}, floor)
	end
	local hl = {}
	for i = 1, 9 do
		hl[i] = new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.accent, BorderSizePixel = 0 }, floor)
	end
	local fade = new("Frame", { Size = UDim2.fromScale(1, 0.7), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, floor)
	new("UIGradient", { Rotation = 90, Transparency = NS(0, 1) }, fade)

	local sun = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(78, 78),
		BackgroundColor3 = T.accent, BackgroundTransparency = 0.88, BorderSizePixel = 0,
	}, hero)
	corner(sun, 39)
	stroke(sun, T.accent, 0.05, 1.5)
	local sunGlow = addGlow(sun, T.accent, 39)
	for k = 1, 4 do
		new("Frame", {
			Position = UDim2.new(0, 0, 0.45 + 0.12 * k, 0), Size = UDim2.new(1, 0, 0, k + 1),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
		}, sun)
	end

	local heroTitle = new("TextLabel", {
		Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(220, 40), BackgroundTransparency = 1,
		Text = "NEXUS", Font = Enum.Font.Michroma, TextSize = 32, TextColor3 = T.accent,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, hero)
	new("TextLabel", {
		Position = UDim2.fromOffset(20, 56), Size = UDim2.fromOffset(260, 16), BackgroundTransparency = 1,
		Text = "ADMIN  //  VISUAL  //  OTIMIZADOR", Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, hero)
	new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(150, 16),
		BackgroundTransparency = 1, Text = Config.Versao, Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, hero)

	table.insert(uiAnim, function(dt, t)
		if not page.scroll.Visible or not UIFX.hero then
			return
		end
		for i, l in ipairs(hl) do
			local p = (t * 0.3 + i / #hl) % 1
			local e = p * p * p
			l.Position = UDim2.fromScale(0, e)
			l.Size = UDim2.new(1, 0, 0, math.max(1, math.floor(1 + e * 2)))
			l.BackgroundTransparency = 0.95 - 0.7 * p
		end
		sunGlow.Transparency = 0.7 + 0.15 * math.sin(t * 2)
		heroTitle.TextTransparency = (math.random() < 0.005) and 0.6 or 0
	end)

	local statsFrame = new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = 2 }, page.scroll)
	new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 1, 0), CellPadding = UDim2.fromOffset(8, 0) }, statsFrame)
	local function statCell(key, label)
		local c = new("Frame", { BackgroundColor3 = T.panel }, statsFrame)
		glass(c, 0.1)
		corner(c, 8)
		stroke(c, T.accent, 0.6)
		new("TextLabel", {
			Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -10, 0, 14), BackgroundTransparency = 1, Text = label,
			Font = Enum.Font.Code, TextSize = 11, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
		}, c)
		statValues[key] = new("TextLabel", {
			Position = UDim2.fromOffset(10, 20), Size = UDim2.new(1, -10, 0, 24), BackgroundTransparency = 1, Text = "--",
			Font = Enum.Font.Michroma, TextSize = 14, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Left,
		}, c)
	end
	statCell("players", "JOGADORES")
	statCell("ping", "PING")
	statCell("uptime", "UPTIME")
	statCell("fps", "FPS")

	local c = makeCard(page, "Status", nil, nil, true)
	statusLabel = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = "",
		Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	optSummary = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 12,
		TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
end

----------------------------------------------------------------------
-- ABA: MOVIMENTO
----------------------------------------------------------------------
do
	local page = pages.move

	local c = makeCard(page, "Velocidade", { speedF }, speedF)
	optionRow(c, { { label = "Walk Speed", value = "Walk" }, { label = "CFrame Speed", value = "CFrame" } }, S.speedMode, function(v)
		S.speedMode = v
	end)
	sliderRow(c, "Velocidade", 1, LIMITE, S.speedValue, function(v)
		S.speedValue = v
	end, { log = true, hardMax = LIMITE })
	featureRows(c, speedF)

	c = makeCard(page, "Voo (Fly)", { flyF }, flyF)
	optionRow(c, { { label = "Normal", value = "Normal" }, { label = "Divertido", value = "Divertido" } }, S.flyMode, function(v)
		S.flyMode = v
	end)
	hint(c, "Normal: voo comum, para parado no ar. Divertido: inclina para frente, trás e lados, mergulha ao descer, acompanha as curvas da câmera e solta vento no turbo.")
	sliderRow(c, "Velocidade do voo", 1, LIMITE, S.flyValue, function(v)
		S.flyValue = v
	end, { log = true, hardMax = LIMITE })
	sliderRow(c, "Turbo (segure Shift)", 1, LIMITE, S.flyBoost, function(v)
		S.flyBoost = v
	end, { log = true, hardMax = LIMITE })
	hint(c, "WASD move na direção da câmera | Espaço sobe | Ctrl/Q desce | Shift = turbo.")
	featureRows(c, flyF)
	actionButton(c, "PIRUETA (giro no ar)", flyRoll)
	bindRow(c, rollA)
	actionButton(c, "IMPULSO (arrancada)", flyImpulseGo)
	bindRow(c, impulseA)

	c = makeCard(page, "Voo: efeitos")
	hint(c, "Cada efeito liga e desliga. Os rastros aparecem ao se mover. Espirais, partículas, linhas e FOV só aparecem com o turbo (Shift) ou o Impulso.")
	sliderRow(c, "FOV extra na velocidade", 0, 60, S.flyFovAdd, function(v)
		S.flyFovAdd = v
	end, { hardMax = 90 })
	switchRow(c, "Rastros (mãos, pés e centro do corpo)", FX.ribbons, function(v) FX.ribbons = v end)
	switchRow(c, "Turbo: espirais de vento", FX.spirals, function(v) FX.spirals = v end)
	switchRow(c, "Turbo: partículas de ar", FX.particles, function(v) FX.particles = v end)
	switchRow(c, "Turbo: linhas de velocidade", FX.speedlines, function(v) FX.speedlines = v end)
	switchRow(c, "Turbo: FOV aumenta", FX.fov, function(v) FX.fov = v end)
	switchRow(c, "Vento também no modo Normal", FX.windNormal, function(v) FX.windNormal = v end)

	c = makeCard(page, "NoClip", { noclipF }, noclipF)
	featureRows(c, noclipF)

	c = makeCard(page, "Pulo", { jumpF, infJumpF }, jumpF)
	sliderRow(c, "Força do pulo", 0, LIMITE, S.jumpValue, function(v)
		S.jumpValue = v
	end, { log = true, hardMax = LIMITE })
	featureRows(c, jumpF)
	featureRows(c, infJumpF)
end

----------------------------------------------------------------------
-- ABA: JOGADORES
----------------------------------------------------------------------
do
	local page = pages.players

	local c = makeCard(page, "Teleporte", { clickTpF }, clickTpF)
	hint(c, "Clique em um jogador para ir até ele.")
	makePlayerList(c, 130, function(p)
		local r = getRoot()
		local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and tr then
			r.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
			notify("Teleportado para " .. p.DisplayName)
		else
			notify("Jogador sem personagem")
		end
	end)
	hint(c, "Click TP: segure Ctrl esquerdo e clique no chão.")
	featureRows(c, clickTpF)

	-- posicoes salvas (com marcadores no mundo)
	c = makeCard(page, "Posições salvas", { markersF })
	local savedBox = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, c)
	listLayout(savedBox, 4)
	local function rebuildSaved()
		for _, ch in ipairs(savedBox:GetChildren()) do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		for i, pos in ipairs(S.saved) do
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = i }, savedBox)
			local go = new("TextButton", {
				Size = UDim2.new(1, -34, 1, 0), BackgroundColor3 = T.item, Text = ("%d. %s"):format(i, pos.name),
				Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.text, AutoButtonColor = false,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			corner(go, 6)
			padding(go, 0, 6, 0, 10)
			neon(go, T.accent, 6)
			go.MouseButton1Click:Connect(function()
				gotoSaved(pos)
			end)
			local del = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = T.item, Text = "X", Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.bad, AutoButtonColor = false,
			}, row)
			corner(del, 6)
			neon(del, T.bad, 6)
			del.MouseButton1Click:Connect(function()
				deleteSaved(i)
			end)
		end
	end
	posUIRefresh = rebuildSaved
	hint(c, "Cada posição salva cria uma seta, um círculo e um pilar no mundo. Clique no botão da posição para se teleportar até ela.")
	posNameBox = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.bg, Text = "", PlaceholderText = "Nome da próxima posição (opcional)",
		PlaceholderColor3 = T.dim, Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.accent, ClearTextOnFocus = false,
	}, c)
	corner(posNameBox, 6)
	stroke(posNameBox, T.accent, 0.7)
	actionButton(c, "SALVAR POSIÇÃO ATUAL", savePosition)
	bindRow(c, Features.savepos)
	actionButton(c, "VOLTAR À ÚLTIMA POSIÇÃO", gotoLast)
	bindRow(c, Features.lastpos)
	actionButton(c, "PRÓXIMA POSIÇÃO (alterna)", gotoNext)
	bindRow(c, Features.nextpos)
	toggleRow(c, markersF)
	colorRow(c, S.markerColor, function(v)
		S.markerColor = v
		for _, e in ipairs(S.saved) do
			if e.mk then
				buildMarker(e)
			end
		end
	end)
	actionButton(c, "APAGAR TODAS", clearSaved, T.bad)

	c = makeCard(page, "Espectar", { specF }, specF)
	hint(c, "Clique em um jogador para espectar. Desative para voltar à sua câmera.")
	makePlayerList(c, 130, function(p)
		specTarget = p
		if not specF.on then
			specF.set(true)
		end
	end, function(p)
		return specF.on and specTarget == p
	end)
	featureRows(c, specF)

	c = makeCard(page, "ESP", { espF }, espF)
	optionRow(c, { { label = "Todos", value = "Todos" }, { label = "Selecionados", value = "Selecionados" } }, S.espMode, function(v)
		S.espMode = v
		updateESP()
	end)
	hint(c, "Em 'Selecionados', clique nos jogadores da lista para marcar/desmarcar.")
	switchRow(c, "Nomes", S.esp.names, function(v) S.esp.names = v end)
	switchRow(c, "Distância", S.esp.dist, function(v) S.esp.dist = v end)
	switchRow(c, "Barra de vida", S.esp.health, function(v) S.esp.health = v end)
	switchRow(c, "Linhas (tracers)", S.esp.tracers, function(v) S.esp.tracers = v end)
	switchRow(c, "Preenchimento", S.esp.fill, function(v) S.esp.fill = v end)
	switchRow(c, "Contorno", S.esp.outline, function(v) S.esp.outline = v end)
	colorRow(c, S.espColor, function(v) S.espColor = v end)
	makePlayerList(c, 130, function(p)
		S.espSelected[p] = not S.espSelected[p] or nil
		updateESP()
	end, function(p)
		return S.espSelected[p] == true
	end)
	featureRows(c, espF)
end

----------------------------------------------------------------------
-- ABA: VISUAL
----------------------------------------------------------------------
do
	local page = pages.visual

	local c = makeCard(page, "Filtro de cor")
	optionRow(c, {
		{ label = "Nenhum", value = "Nenhum" }, { label = "Noir", value = "Noir" }, { label = "Cinema", value = "Cinema" },
		{ label = "Neon", value = "Neon" }, { label = "Pôr do sol", value = "Pôr do sol" }, { label = "Noturno", value = "Noturno" },
	}, S.filter, function(v)
		S.filter = v
		applyFilter()
	end, 3)
	sliderRow(c, "Intensidade do filtro (%)", 0, 100, S.filterLevel, function(v)
		S.filterLevel = v
		applyFilter()
	end)

	c = makeCard(page, "Bloom", { bloomF })
	sliderRow(c, "Intensidade (÷10)", 0, 50, 10, function(v) bloom.Intensity = v / 10 end)
	sliderRow(c, "Tamanho", 1, 56, 24, function(v) bloom.Size = v end)
	toggleRow(c, bloomF)

	c = makeCard(page, "Blur (desfoque)", { blurF })
	sliderRow(c, "Força", 0, 56, 8, function(v) blur.Size = v end)
	toggleRow(c, blurF)

	c = makeCard(page, "Raios de sol", { raysF })
	sliderRow(c, "Intensidade (%)", 0, 100, 25, function(v) rays.Intensity = v / 100 end)
	sliderRow(c, "Espalhamento (%)", 0, 100, 100, function(v) rays.Spread = v / 100 end)
	toggleRow(c, raysF)

	c = makeCard(page, "Profundidade de campo", { dofF })
	sliderRow(c, "Desfoque ao fundo (%)", 0, 100, 30, function(v) dof.FarIntensity = v / 100 end)
	sliderRow(c, "Distância do foco", 1, 500, 40, function(v) dof.FocusDistance = v end)
	toggleRow(c, dofF)

	c = makeCard(page, "Zoom", { zoomF }, zoomF)
	sliderRow(c, "Aumento (x)", 2, 20, S.zoom, function(v) S.zoom = v end)
	featureRows(c, zoomF)

	c = makeCard(page, "Freecam", { freecamF }, freecamF)
	hint(c, "Botão direito = olhar | WASD move | E sobe | Q desce | Shift = turbo. Seu personagem fica parado.")
	sliderRow(c, "Velocidade da câmera", 1, 2000, S.freecamSpeed, function(v) S.freecamSpeed = v end, { log = true, hardMax = 100000 })
	featureRows(c, freecamF)

	c = makeCard(page, "Vinheta", { vigF })
	sliderRow(c, "Força (%)", 0, 100, S.vig, function(v)
		S.vig = v
		applyVignette()
	end)
	toggleRow(c, vigF)

	c = makeCard(page, "Barras de cinema", { barsF })
	sliderRow(c, "Altura (%)", 3, 25, S.bars, function(v)
		S.bars = v
		if barsF.on then
			applyBars()
		end
	end)
	toggleRow(c, barsF)

	c = makeCard(page, "HUD (FPS / ping / XYZ)", { hudF })
	toggleRow(c, hudF)

	c = makeCard(page, "Mira customizada", { crossF })
	optionRow(c, {
		{ label = "Cruz", value = "Cruz" }, { label = "Ponto", value = "Ponto" },
		{ label = "Círculo", value = "Círculo" }, { label = "X", value = "X" },
	}, S.cross.style, function(v)
		S.cross.style = v
		buildCross()
	end, 4)
	sliderRow(c, "Tamanho", 2, 40, S.cross.size, function(v) S.cross.size = v buildCross() end)
	sliderRow(c, "Espaço central", 0, 24, S.cross.gap, function(v) S.cross.gap = v buildCross() end)
	sliderRow(c, "Espessura", 1, 6, S.cross.thick, function(v) S.cross.thick = v buildCross() end)
	colorRow(c, S.cross.color, function(v) S.cross.color = v buildCross() end)
	toggleRow(c, crossF)

	c = makeCard(page, "Cor dos efeitos")
	hint(c, "Cor da aura e do rastro do personagem.")
	colorRow(c, S.fxColor, function(v)
		S.fxColor = v
		refreshFxColor()
	end)

	c = makeCard(page, "Aura neon", { auraF })
	toggleRow(c, auraF)
	c = makeCard(page, "Rastro do personagem", { trailF })
	toggleRow(c, trailF)
	c = makeCard(page, "Invisibilidade local", { invisF })
	hint(c, "Só você deixa de ver o seu personagem. Os outros jogadores continuam te vendo.")
	toggleRow(c, invisF)

	c = makeCard(page, "Esconder interface", { hideChatF, hidePlayersF, hideBackpackF, hideHealthF })
	toggleRow(c, hideChatF)
	toggleRow(c, hidePlayersF)
	toggleRow(c, hideBackpackF)
	toggleRow(c, hideHealthF)

	c = makeCard(page, "Câmera", { firstPersonF })
	sliderRow(c, "Distância máx. da câmera", 5, 1000, math.clamp(math.floor(origMaxZoom), 5, 1000), function(v)
		player.CameraMaxZoomDistance = v
	end, { hardMax = 100000 })
	toggleRow(c, firstPersonF)
end

----------------------------------------------------------------------
-- ABA: MUNDO
----------------------------------------------------------------------
do
	local page = pages.world
	local c = makeCard(page, "Visual / Mundo", { fullbrightF }, fullbrightF)
	sliderRow(c, "Campo de visão (FOV)", 1, 120, S.fov, function(v)
		S.fov = v
		if not fovTouched then
			getCam().FieldOfView = v
		end
	end, { hardMax = 120 })
	sliderRow(c, "Gravidade", 0, LIMITE, math.floor(Workspace.Gravity), function(v)
		Workspace.Gravity = v
	end, { log = true, hardMax = LIMITE })
	featureRows(c, fullbrightF)
	actionButton(c, "RESTAURAR MUNDO", resetWorld, T.bad)

	c = makeCard(page, "Hora e luz", { clockF })
	sliderRow(c, "Hora do dia", 0, 24, math.clamp(math.floor(Lighting.ClockTime), 0, 24), function(v)
		S.clock = v
		Lighting.ClockTime = v
	end)
	toggleRow(c, clockF)
	sliderRow(c, "Brilho (÷10)", 0, 100, math.clamp(math.floor(Lighting.Brightness * 10), 0, 100), function(v)
		Lighting.Brightness = v / 10
	end, { hardMax = 1000 })
	sliderRow(c, "Exposição (÷10)", -30, 30, math.clamp(math.floor(Lighting.ExposureCompensation * 10), -30, 30), function(v)
		Lighting.ExposureCompensation = v / 10
	end, { hardMax = 100 })

	c = makeCard(page, "Névoa", { fogF })
	sliderRow(c, "Distância", 20, 3000, S.fogDist, function(v)
		S.fogDist = v
		if fogF.on then
			applyFog()
		end
	end, { hardMax = 100000 })
	optionRow(c, {
		{ label = "Cinza", value = "Cinza" }, { label = "Branco", value = "Branco" },
		{ label = "Preto", value = "Preto" }, { label = "Azul", value = "Azul" },
	}, S.fogColor, function(v)
		S.fogColor = v
		if fogF.on then
			applyFog()
		end
	end, 4)
	toggleRow(c, fogF)

	c = makeCard(page, "Neve", { snowF })
	sliderRow(c, "Quantidade", 10, 500, S.snowRate, function(v)
		S.snowRate = v
		snowEm.Rate = v
	end)
	toggleRow(c, snowF)

	c = makeCard(page, "Poeira flutuante", { dustF })
	sliderRow(c, "Quantidade", 5, 200, S.dustRate, function(v)
		S.dustRate = v
		dustEm.Rate = v
	end)
	toggleRow(c, dustF)
end

----------------------------------------------------------------------
-- ABA: OTIMIZAR
----------------------------------------------------------------------
local optRows = {}
local optCounterLbl

local function refreshOptCounter()
	if optCounterLbl then
		optCounterLbl.Text = ("%d/%d ativas"):format(optActive, optTotal)
	end
	updateStatus()
end

local function createOptRow(parent, track, def)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.item }, parent)
	corner(row, 8)
	stroke(row, T.accent, 0.85)

	new("TextLabel", {
		Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1, Text = def.name,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = T.text, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local switch = new("TextButton", {
		Size = UDim2.fromOffset(44, 22), Position = UDim2.new(1, -54, 0.5, -11), BackgroundColor3 = T.active,
		AutoButtonColor = false, Text = "",
	}, row)
	corner(switch, 11)
	local sst = stroke(switch, T.accent, 0.5, 1.5)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = T.accent, BorderSizePixel = 0,
	}, switch)
	corner(knob, 8)

	local api = { on = false, listeners = {}, group = def.group }

	function api.set(value)
		if value == api.on then
			return
		end
		if value and def.group then
			for _, other in ipairs(optRows) do
				if other ~= api and other.group == def.group then
					other.set(false)
				end
			end
		end
		api.on = value
		optActive += value and 1 or -1

		tween(switch, { BackgroundColor3 = value and T.ok or T.active }, 0.2)
		tween(sst, { Transparency = value and 0.1 or 0.5 }, 0.2)
		sst.Color = value and T.ok or T.accent
		tween(knob, {
			Position = value and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
			BackgroundColor3 = value and T.bg or T.accent,
		}, 0.2)

		local ok, err = pcall(function()
			if value then
				def.feature.on()
			else
				def.feature.off()
			end
		end)
		if not ok then
			warn("[Nexus] erro em '" .. def.name .. "': " .. tostring(err))
		end
		for _, l in ipairs(api.listeners) do
			l(value)
		end
		refreshOptCounter()
	end

	switch.MouseButton1Click:Connect(function()
		api.set(not api.on)
	end)
	table.insert(optRows, api)
	track(api)
end

do
	local page = pages.opt
	local c = makeCard(page, "Otimizador de performance", nil, nil, true)
	optCounterLbl = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 12,
		TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	hint(c, "Tudo é local (afeta só o seu cliente) e cada opção restaura o valor original ao desligar.")
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, c)
	local bOn = new("TextButton", {
		Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = T.item, Text = "ATIVAR TUDO", Font = Enum.Font.Code,
		TextSize = 13, TextColor3 = T.ok, AutoButtonColor = false,
	}, bar)
	corner(bOn, 6)
	neon(bOn, T.ok, 6)
	local bOff = new("TextButton", {
		Position = UDim2.new(0.5, 4, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = T.item,
		Text = "DESATIVAR TUDO", Font = Enum.Font.Code, TextSize = 13, TextColor3 = T.bad, AutoButtonColor = false,
	}, bar)
	corner(bOff, 6)
	neon(bOff, T.bad, 6)

	bOn.MouseButton1Click:Connect(function()
		local usedGroups = {}
		for _, row in ipairs(optRows) do
			if row.group then
				if not usedGroups[row.group] then
					usedGroups[row.group] = true
					row.set(true)
				end
			else
				row.set(true)
			end
		end
	end)
	bOff.MouseButton1Click:Connect(function()
		for _, row in ipairs(optRows) do
			row.set(false)
		end
	end)

	for _, section in ipairs(optSections) do
		local box, track = makeCard(page, section[1])
		for _, def in ipairs(section[2]) do
			optTotal += 1
			createOptRow(box, track, def)
		end
	end
	refreshOptCounter()
end

----------------------------------------------------------------------
-- TELA CHEIA / MINIMIZAR / ARRASTAR
----------------------------------------------------------------------
local minimized, fullscreen = false, false
local savedPos = main.Position
local fsListeners = {}

local function setFullscreen(v)
	if v == fullscreen then
		return
	end
	if v and minimized then
		return
	end
	fullscreen = v
	if v then
		savedPos = main.Position
		tween(main, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0) }, 0.3)
		mainCorner.CornerRadius = UDim.new(0, 0)
		fsIcon.Size = UDim2.fromOffset(8, 8)
	else
		tween(main, { Position = savedPos, Size = UDim2.fromOffset(W, H) }, 0.3)
		mainCorner.CornerRadius = UDim.new(0, 12)
		fsIcon.Size = UDim2.fromOffset(13, 13)
	end
	for _, fn in ipairs(fsListeners) do
		fn(v)
	end
end
fsBtn.MouseButton1Click:Connect(function()
	setFullscreen(not fullscreen)
end)

minBtn.MouseButton1Click:Connect(function()
	if fullscreen then
		setFullscreen(false)
	end
	minimized = not minimized
	tween(minBtn, { Rotation = minimized and -90 or 0 }, 0.25)
	if minimized then
		TweenService:Create(main, TweenInfo.new(0.25), { Size = UDim2.fromOffset(W, HEADER_H) }):Play()
		task.delay(0.25, function()
			if minimized then
				body.Visible = false
			end
		end)
	else
		body.Visible = true
		TweenService:Create(main, TweenInfo.new(0.25), { Size = UDim2.fromOffset(W, H) }):Play()
	end
end)

do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(i)
		if fullscreen then
			return
		end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

----------------------------------------------------------------------
-- DESCARREGAR O HUB
----------------------------------------------------------------------
local function unload()
	alive = false
	pcall(disableAdmin)
	for _, row in ipairs(optRows) do
		pcall(row.set, false)
	end
	pcall(function() RunService:UnbindFromRenderStep("NexusVisual") end)
	pcall(function() CAS:UnbindAction("NexusFreecamSink") end)
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	pcall(flyFxClear)
	pcall(clearMarkers)
	pcall(function() markerFolder:Destroy() end)
	pcall(auraClear)
	pcall(trailClear)
	for p in pairs(espObjs) do
		clearESP(p)
	end
	for _, o in ipairs({ cc, bloom, blur, rays, dof, snowPart, dustPart }) do
		pcall(function() o:Destroy() end)
	end
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	pcall(function() getCam().FieldOfView = S.fov end)
	pcall(function()
		for k, v in pairs(worldOrig) do
			if k == "Gravity" then Workspace.Gravity = v else Lighting[k] = v end
		end
	end)
	gui:Destroy()
end

----------------------------------------------------------------------
-- ABA: CONFIG
----------------------------------------------------------------------
----------------------------------------------------------------------
-- TEMAS DO HUB (cores que se misturam + personalizacao)
----------------------------------------------------------------------
THEME_KEYS = { "bg", "panel", "item", "active", "accent", "text", "dim", "ok", "bad" }
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local THEME_DARK = {
	bg = rgb(0, 0, 0), panel = rgb(8, 8, 8), item = rgb(16, 16, 16), active = rgb(34, 34, 34), accent = rgb(255, 255, 255),
	text = rgb(240, 240, 240), dim = rgb(135, 135, 135), ok = rgb(80, 255, 150), bad = rgb(255, 80, 100),
	g1 = rgb(26, 26, 26), g2 = rgb(0, 0, 0),
}
local function mkTheme(pal)
	local t = {}
	for k, v in pairs(THEME_DARK) do
		t[k] = v
	end
	t.pal, t.accent = pal, pal[1]
	return t
end
THEMES = {
	["Preto e branco"] = THEME_DARK,
	["Branco e preto"] = {
		bg = rgb(255, 255, 255), panel = rgb(244, 244, 244), item = rgb(232, 232, 232), active = rgb(206, 206, 206),
		accent = rgb(0, 0, 0), text = rgb(20, 20, 20), dim = rgb(110, 110, 110), ok = rgb(0, 150, 80), bad = rgb(210, 30, 60),
		g1 = rgb(236, 236, 236), g2 = rgb(255, 255, 255),
	},
	["Azul oceano"] = mkTheme({ rgb(40, 110, 255), rgb(60, 220, 255), rgb(150, 200, 255) }),
	Ciano = mkTheme({ rgb(60, 230, 255), rgb(120, 255, 225), rgb(40, 160, 255) }),
	["Âmbar"] = mkTheme({ rgb(255, 195, 60), rgb(255, 140, 40), rgb(205, 90, 20) }),
	Roxo = mkTheme({ rgb(190, 110, 255), rgb(130, 90, 255), rgb(240, 120, 255) }),
	Vermelho = mkTheme({ rgb(255, 70, 90), rgb(255, 115, 60), rgb(185, 30, 60) }),
	Verde = mkTheme({ rgb(60, 255, 120), rgb(160, 255, 60), rgb(40, 200, 170) }),
	Rosa = mkTheme({ rgb(255, 90, 200), rgb(255, 150, 225), rgb(190, 80, 255) }),
	["Pôr do sol"] = mkTheme({ rgb(255, 130, 80), rgb(255, 70, 150), rgb(170, 90, 255) }),
	["Arco-íris"] = mkTheme({
		rgb(255, 80, 80), rgb(255, 170, 50), rgb(255, 235, 70), rgb(80, 255, 130),
		rgb(70, 220, 255), rgb(90, 130, 255), rgb(190, 100, 255), rgb(255, 90, 200),
	}),
}
THEME_ORDER = {
	"Preto e branco", "Branco e preto", "Azul oceano", "Ciano", "Âmbar", "Roxo",
	"Vermelho", "Verde", "Rosa", "Pôr do sol", "Arco-íris",
}

function palAt(pal, u)
	local n = #pal
	local x = (u % 1) * n
	local i = math.floor(x)
	local f = x - i
	f = f * f * (3 - 2 * f)
	return pal[i % n + 1]:Lerp(pal[(i + 1) % n + 1], f)
end

-- troca cores (lista de {antiga, nova}) em todo o painel
function remapColors(maps)
	local function map(c)
		for _, m in ipairs(maps) do
			if nearC(c, m[1]) then
				return m[2]
			end
		end
		return c
	end
	for _, root in ipairs({ main, hudLbl }) do
		local list = root:GetDescendants()
		table.insert(list, root)
		for _, o in ipairs(list) do
			if o:IsA("GuiObject") then
				o.BackgroundColor3 = map(o.BackgroundColor3)
			end
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				o.TextColor3 = map(o.TextColor3)
				o.TextStrokeColor3 = map(o.TextStrokeColor3)
			end
			if o:IsA("TextBox") then
				o.PlaceholderColor3 = map(o.PlaceholderColor3)
			end
			if o:IsA("UIStroke") then
				o.Color = map(o.Color)
			end
			if o:IsA("ScrollingFrame") then
				o.ScrollBarImageColor3 = map(o.ScrollBarImageColor3)
			end
		end
	end
end

local PROP_STROKE = { "Color" }
local PROP_TEXT = { "TextColor3", "BackgroundColor3" }
local PROP_BG = { "BackgroundColor3" }
local PROP_SCROLL = { "BackgroundColor3", "ScrollBarImageColor3" }
local function propsOf(o)
	if o:IsA("UIStroke") then
		return PROP_STROKE
	elseif o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		return PROP_TEXT
	elseif o:IsA("ScrollingFrame") then
		return PROP_SCROLL
	elseif o:IsA("GuiObject") then
		return PROP_BG
	end
end

-- procura (aos poucos) objetos que estejam na cor de destaque e passa a anima-los
function accScan(n)
	local L = ANIM.scanList
	if ANIM.scanIdx > #L then
		L = main:GetDescendants()
		table.insert(L, main)
		ANIM.scanList, ANIM.scanIdx = L, 1
	end
	local last = ANIM.lastAcc
	local stop = math.min(#L, ANIM.scanIdx + n - 1)
	for i = ANIM.scanIdx, stop do
		local o = L[i]
		if o.Parent then
			local ps = propsOf(o)
			if ps then
				for _, p in ipairs(ps) do
					if (p ~= "BackgroundColor3" or o.BackgroundTransparency < 1) and nearC(o[p], last) then
						accAdd(o, p)
					end
				end
			end
		end
	end
	ANIM.scanIdx = stop + 1
end

function accentStep(u)
	local pal = ANIM.pal
	if not pal then
		return
	end
	local new = palAt(pal, u)
	local last = ANIM.lastAcc
	local L = ANIM.list
	local i = 1
	while i <= #L do
		local e = L[i]
		local o, p = e[1], e[2]
		if o.Parent and nearC(o[p], last) then
			o[p] = new
			i += 1
		else
			local st = ANIM.set[o]
			if st then
				st[p] = nil
			end
			L[i] = L[#L]
			L[#L] = nil
		end
	end
	T.accent = new
	ANIM.lastAcc = new
	borderGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, new),
		ColorSequenceKeypoint.new(0.5, palAt(pal, u + 0.4)),
		ColorSequenceKeypoint.new(1, new),
	})
	mainGrad.Color = ColorSequence.new(THEME_DARK.g1:Lerp(new, 0.08), THEME_DARK.g2:Lerp(palAt(pal, u + 0.5), 0.05))
end

function accentTick(dt)
	if not ANIM.pal or not S.themeAnim then
		return
	end
	ANIM.tmr += dt
	if ANIM.tmr < 0.066 then
		return
	end
	ANIM.tmr = 0
	accentStep((os.clock() - ANIM.t0) / S.themeSpeed)
	accScan(150)
end

function applyTheme(name)
	local def = THEMES[name]
	if not def then
		return
	end
	local target, maps = {}, {}
	for _, k in ipairs(THEME_KEYS) do
		target[k] = S.over[k] or def[k]
		table.insert(maps, { T[k], target[k] })
	end
	remapColors(maps)
	for _, k in ipairs(THEME_KEYS) do
		T[k] = target[k]
	end
	main.BackgroundColor3 = Color3.new(1, 1, 1)
	S.theme = name
	ANIM.pal = def.pal
	ANIM.t0 = os.clock()
	ANIM.lastAcc = T.accent
	if def.pal then
		mainStroke.Color = Color3.new(1, 1, 1)
		accentStep(0)
		ANIM.scanList = main:GetDescendants()
		table.insert(ANIM.scanList, main)
		ANIM.scanIdx = 1
		accScan(#ANIM.scanList)
	else
		mainStroke.Color = def.accent
		mainGrad.Color = ColorSequence.new(def.g1, def.g2)
		borderGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, def.accent),
			ColorSequenceKeypoint.new(0.5, def.accent:Lerp(def.bg, 0.65)),
			ColorSequenceKeypoint.new(1, def.accent),
		})
	end
end

-- personaliza cores individuais (ok, bad, item, active); false = volta ao padrao do tema
function setOverride(keys)
	local def = THEMES[S.theme]
	local maps = {}
	for k, c in pairs(keys) do
		S.over[k] = c or nil
		local target = c or def[k]
		table.insert(maps, { T[k], target })
		T[k] = target
	end
	remapColors(maps)
end

-- reentrar no servidor
local TeleportService = game:GetService("TeleportService")
bind(TeleportService.TeleportInitFailed, function(_, result, msg)
	notify("Teleporte falhou: " .. tostring(result))
	warn("[Nexus] " .. tostring(msg))
end)
function rejoin(same)
	notify("Reentrando...")
	local ok, err
	if same and #Players:GetPlayers() > 1 then
		ok, err = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
		end)
	else
		if same then
			notify("Você está sozinho: indo para um servidor novo")
		end
		ok, err = pcall(function()
			TeleportService:Teleport(game.PlaceId, player)
		end)
	end
	if not ok then
		notify("Não foi possível reentrar")
		warn("[Nexus] " .. tostring(err))
	end
end

local function applyUIFX()
	innerGlow.Visible = UIFX.innerGlow
	for _, f in ipairs(cornerFrames) do
		f.Visible = UIFX.corners
	end
	scan.Visible = UIFX.scan
	pLayer.Visible = UIFX.particles
end

do
	local page = pages.cfg

	local c = makeCard(page, "Tema do hub")
	hint(c, "Muda só as cores do painel. Nos temas coloridos as cores se misturam devagar.")
	local themeOpts = {}
	for _, n in ipairs(THEME_ORDER) do
		table.insert(themeOpts, { label = n, value = n })
	end
	optionRow(c, themeOpts, S.theme, function(v)
		applyTheme(v)
	end, 2)
	switchRow(c, "Cores animadas", S.themeAnim, function(v)
		S.themeAnim = v
		if not v and ANIM.pal then
			accentStep(0)
		end
	end)
	sliderRow(c, "Duração do ciclo de cores (s)", 4, 60, S.themeSpeed, function(v)
		local u = (os.clock() - ANIM.t0) / S.themeSpeed
		S.themeSpeed = v
		ANIM.t0 = os.clock() - u * v
	end)

	c = makeCard(page, "Botões: hover e cores")
	hint(c, "Hover = cor que o botão ganha quando o mouse passa por cima.")
	optionRow(c, {
		{ label = "Padrão", value = "Padrão" }, { label = "Cor fixa", value = "Cor fixa" },
		{ label = "Aleatória", value = "Aleatória" }, { label = "Ciclo", value = "Ciclo" },
		{ label = "Complementar", value = "Complementar" },
	}, S.hoverMode, function(v)
		S.hoverMode = v
	end, 3)
	hint(c, "Cor do hover (modo Cor fixa):")
	colorRow(c, S.hoverColor, function(v)
		S.hoverColor = v
	end, PAINT)
	local function nameOpts(list)
		local o = {}
		for _, n in ipairs(list) do
			table.insert(o, { label = n, value = n })
		end
		return o
	end
	hint(c, "Cor dos botões ligados:")
	optionRow(c, nameOpts({ "Padrão", "Verde", "Ciano", "Amarelo", "Laranja", "Azul claro" }), "Padrão", function(v)
		setOverride({ ok = (v ~= "Padrão") and palColor(v) or false })
	end, 3)
	hint(c, "Cor de perigo (botões vermelhos):")
	optionRow(c, nameOpts({ "Padrão", "Vermelho", "Magenta", "Laranja", "Roxo", "Âmbar" }), "Padrão", function(v)
		setOverride({ bad = (v ~= "Padrão") and palColor(v) or false })
	end, 3)
	local FILLS = {
		["Padrão"] = false, Grafite = { rgb(28, 28, 32), rgb(52, 52, 58) }, Azulado = { rgb(10, 16, 30), rgb(24, 38, 66) },
		Avermelhado = { rgb(30, 10, 12), rgb(64, 24, 28) }, Esverdeado = { rgb(10, 26, 16), rgb(24, 56, 36) },
		Violeta = { rgb(20, 12, 32), rgb(46, 28, 72) },
	}
	hint(c, "Fundo dos botões:")
	optionRow(c, nameOpts({ "Padrão", "Grafite", "Azulado", "Avermelhado", "Esverdeado", "Violeta" }), "Padrão", function(v)
		local f = FILLS[v]
		if f then
			setOverride({ item = f[1], active = f[2] })
		else
			setOverride({ item = false, active = false })
		end
	end, 3)

	c = makeCard(page, "Pintar botões")
	hint(c, "Ligue o modo pintura e clique com o botão DIREITO do mouse em qualquer botão do hub para dar uma cor só dele (PC).")
	switchRow(c, "Modo pintura", S.paintOn, function(v)
		S.paintOn = v
	end)
	colorRow(c, S.paintColor, function(v)
		S.paintColor = v
	end, PAINT_R)
	actionButton(c, "PINTAR TODOS OS BOTÕES", paintAll)
	actionButton(c, "LIMPAR PINTURAS", clearPaints, T.bad)

	c = makeCard(page, "Interface")
	local fsB
	fsB = actionButton(c, "ATIVAR TELA CHEIA  [" .. Config.TeclaTelaCheia.Name .. "]", function()
		setFullscreen(not fullscreen)
	end)
	table.insert(fsListeners, function(v)
		fsB.Text = (v and "SAIR DA TELA CHEIA  [" or "ATIVAR TELA CHEIA  [") .. Config.TeclaTelaCheia.Name .. "]"
	end)
	sliderRow(c, "Transparência do painel (%)", 0, 90, math.floor(Config.TransparenciaFundo * 100 + 0.5), function(v)
		setGlass(v / 100)
	end, { hardMax = 90 })
	sliderRow(c, "Brilho neon (%)", 0, 100, math.floor(S.neon * 100), function(v)
		S.neon = v / 100
		refreshNeon()
	end, { hardMax = 100 })
	hint(c, "Mostrar/ocultar painel: " .. Config.TeclaMostrarOcultar.Name .. " | Tela cheia: " .. Config.TeclaTelaCheia.Name)

	c = makeCard(page, "Fonte")
	hint(c, "Fonte do texto:")
	optionRow(c, {
		{ label = "Jura", value = "Jura" }, { label = "Ubuntu", value = "Ubuntu" },
		{ label = "Sarpanch", value = "Sarpanch" }, { label = "Code", value = "Code" },
	}, S.fontText, function(v)
		S.fontText = v
		Fonts.text = Enum.Font[v]
		setFonts()
	end, 2)
	hint(c, "Fonte dos títulos:")
	optionRow(c, {
		{ label = "Michroma", value = "Michroma" }, { label = "Oswald", value = "Oswald" },
		{ label = "SciFi", value = "SciFi" }, { label = "Highway", value = "Highway" },
	}, S.fontTitle, function(v)
		S.fontTitle = v
		Fonts.title = Enum.Font[v]
		setFonts()
	end, 2)

	c = makeCard(page, "Teclas de atalho")
	switchRow(c, "Atalhos de teclado (geral)", S.hotkeys, function(v)
		S.hotkeys = v
		refreshAllBinds()
	end)
	hint(c, "Clique na tecla para trocar e use o interruptor para ligar/desligar cada atalho. Mostrar/ocultar (" .. Config.TeclaMostrarOcultar.Name .. ") e Desligar tudo (" .. Config.TeclaDesligarTudo.Name .. ") funcionam sempre, para você nunca ficar sem acesso ao painel.")
	for _, name in ipairs(BindOrder) do
		local f = Features[name]
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.item }, c)
		corner(row, 6)
		stroke(row, T.accent, 0.85)
		new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -150, 1, 0), BackgroundTransparency = 1,
			Text = BindLabels[name], Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = T.text,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		local kb = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(84, 22),
			BackgroundColor3 = T.bg, Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.accent, AutoButtonColor = false, Text = "",
		}, row)
		corner(kb, 5)
		stroke(kb, T.accent, 0.7)
		table.insert(f.cfgButtons, kb)
		kb.MouseButton1Click:Connect(function()
			rebinding, rebindBtn = name, kb
			kb.Text = "..."
		end)
		local sw = miniSwitch(row, BindOn[name], function(v)
			setBindOn(name, v)
		end, UDim2.new(1, -46, 0.5, -10))
		BindSw[name] = BindSw[name] or {}
		table.insert(BindSw[name], sw)
		refreshBind(name)
	end

	c = makeCard(page, "Efeitos do painel")
	hint(c, "Liga e desliga cada animação da interface.")
	switchRow(c, "Borda animada", UIFX.border, function(v) UIFX.border = v end)
	switchRow(c, "Linha de varredura", UIFX.scan, function(v) UIFX.scan = v applyUIFX() end)
	switchRow(c, "Partículas flutuantes", UIFX.particles, function(v) UIFX.particles = v applyUIFX() end)
	switchRow(c, "Brilho interno", UIFX.innerGlow, function(v) UIFX.innerGlow = v applyUIFX() end)
	switchRow(c, "Cantos HUD", UIFX.corners, function(v) UIFX.corners = v applyUIFX() end)
	switchRow(c, "Animação da tela inicial", UIFX.hero, function(v) UIFX.hero = v end)

	c = makeCard(page, "Utilidades", { antiAfkF })
	featureRows(c, antiAfkF)
	actionButton(c, "RESETAR PERSONAGEM", function()
		local h = getHum()
		if h then
			h.Health = 0
		end
	end, T.bad)
	actionButton(c, "DESLIGAR TUDO  [" .. Config.TeclaDesligarTudo.Name .. "]", disableAdmin, T.bad)
	local unB
	local armed = false
	unB = actionButton(c, "FECHAR E DESCARREGAR HUB", function()
		if not armed then
			armed = true
			unB.Text = "CLIQUE DE NOVO PARA CONFIRMAR"
			task.delay(3, function()
				if alive and armed then
					armed = false
					unB.Text = "FECHAR E DESCARREGAR HUB"
				end
			end)
		else
			unload()
		end
	end, T.bad)
	hint(c, "Descarregar remove o painel, desliga todas as funções e restaura o que foi alterado.")

	c = makeCard(page, "Servidor")
	hint(c, "Reentrar sai e volta para o jogo. Clique duas vezes para confirmar.")
	local function confirmBtn(text, fn)
		local b
		local armed = false
		b = actionButton(c, text, function()
			if not armed then
				armed = true
				b.Text = "CLIQUE DE NOVO PARA CONFIRMAR"
				task.delay(3, function()
					if alive and armed then
						armed = false
						b.Text = text
					end
				end)
			else
				armed = false
				b.Text = text
				fn()
			end
		end, T.bad)
	end
	confirmBtn("REENTRAR NO MESMO SERVIDOR", function() rejoin(true) end)
	confirmBtn("REENTRAR EM SERVIDOR NOVO", function() rejoin(false) end)
	hint(c, "O hub é descarregado ao trocar de servidor: execute o script de novo depois de entrar.")

	local home = pages.home
	local q = makeCard(home, "Ações rápidas", nil, nil, true)
	local fsQ
	fsQ = actionButton(q, "ATIVAR TELA CHEIA", function()
		setFullscreen(not fullscreen)
	end)
	table.insert(fsListeners, function(v)
		fsQ.Text = v and "SAIR DA TELA CHEIA" or "ATIVAR TELA CHEIA"
	end)
	actionButton(q, "DESLIGAR TODAS AS FUNÇÕES  [" .. Config.TeclaDesligarTudo.Name .. "]", disableAdmin, T.bad)
	actionButton(q, "DESATIVAR TODAS AS OTIMIZAÇÕES", function()
		for _, row in ipairs(optRows) do
			row.set(false)
		end
	end, T.bad)
end

refreshAllBinds()
applyUIFX()
updateStatus()
selectTab("home")

----------------------------------------------------------------------
-- ANIMACOES DA INTERFACE
----------------------------------------------------------------------
bind(RunService.RenderStepped, function(dt)
	if not main.Visible then
		return
	end
	accentTick(dt)
	local t = os.clock()
	if UIFX.border then
		borderGrad.Rotation = (t * 40) % 360
		mainStroke.Transparency = 0.2 + 0.15 * math.sin(t * 2)
	else
		borderGrad.Rotation = 45
		mainStroke.Transparency = 0.3
	end
	if UIFX.scan then
		scan.Position = UDim2.new(0, 0, (t * 0.12) % 1, 0)
	end
	for _, fn in ipairs(uiAnim) do
		fn(dt, t)
	end
end)

----------------------------------------------------------------------
-- LOOP DE 1 SEGUNDO (estatisticas + listas de jogadores)
----------------------------------------------------------------------
task.spawn(function()
	while alive do
		task.wait(1)
		if not alive then
			break
		end
		local ok, ping = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		statValues.ping.Text = ok and (math.floor(ping) .. "ms") or "--"
		lastFps = frames
		statValues.fps.Text = tostring(frames)
		frames = 0
		statValues.players.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		local t = math.floor(Workspace.DistributedGameTime)
		statValues.uptime.Text = string.format("%dh %02dm", t // 3600, (t % 3600) // 60)
		for _, l in ipairs(lists) do
			l.refresh()
		end
	end
end)

----------------------------------------------------------------------
-- TELA DE CARREGAMENTO
----------------------------------------------------------------------
local function loadingScreen()
	local g = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, ZIndex = 100 }, gui)
	local lg = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -110), Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = T.bg,
	}, g)
	corner(lg, 10)
	stroke(lg, T.accent, 0, 2)
	local lgGlow = makeGlow(lg, T.accent, 10, 4, 0.8)
	TweenService:Create(lgGlow, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.4 }):Play()
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "N", Font = Enum.Font.Michroma,
		TextSize = 32, TextColor3 = T.accent,
	}, lg)
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -50), Size = UDim2.fromOffset(400, 36),
		BackgroundTransparency = 1, Text = Config.Nome, Font = Enum.Font.Michroma, TextSize = 26, TextColor3 = T.accent,
	}, g)
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -18), Size = UDim2.fromOffset(400, 20),
		BackgroundTransparency = 1, Text = Config.Versao .. " // admin + visual + otimizador", Font = Enum.Font.Code,
		TextSize = 14, TextColor3 = T.dim,
	}, g)
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 25), Size = UDim2.fromOffset(280, 4),
		BackgroundColor3 = T.active, BorderSizePixel = 0,
	}, g)
	corner(bar, 2)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.accent, BorderSizePixel = 0 }, bar)
	corner(fill, 2)
	new("UIStroke", { Color = T.accent, Thickness = 3, Transparency = 0.7 }, fill)
	local status = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 52), Size = UDim2.fromOffset(400, 20),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 13, TextColor3 = T.ok,
	}, g)

	local steps = {
		"Iniciando módulos...", "Carregando interface...", "Registrando teclas de atalho...",
		"Carregando efeitos visuais...", "Carregando otimizador...", "Pronto!",
	}
	for i, txt in ipairs(steps) do
		status.Text = "> " .. txt
		TweenService:Create(fill, TweenInfo.new(0.35), { Size = UDim2.fromScale(i / #steps, 1) }):Play()
		task.wait(0.4)
	end
	TweenService:Create(g, TweenInfo.new(0.5), { GroupTransparency = 1 }):Play()
	task.wait(0.55)
	g:Destroy()
end

loadingScreen()
if alive then
	main.Visible = true
end

----------------------------------------------------------------------
-- ENTRADAS (atalhos)
----------------------------------------------------------------------
bind(UIS.InputBegan, function(input, gpe)
	if rebinding then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local name = rebinding
			rebinding, rebindBtn = nil, nil
			if input.KeyCode ~= Enum.KeyCode.Escape then
				Binds[name] = input.KeyCode
			end
			refreshBind(name)
		end
		return
	end
	if gpe then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if clickTpF.on and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
			local r = getRoot()
			if r then
				r.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
			end
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	-- estas tres funcionam sempre (mesmo com os atalhos desligados)
	if input.KeyCode == Config.TeclaMostrarOcultar then
		main.Visible = not main.Visible
		return
	end
	if input.KeyCode == Config.TeclaTelaCheia then
		setFullscreen(not fullscreen)
		return
	end
	if input.KeyCode == Config.TeclaDesligarTudo then
		disableAdmin()
		return
	end
	if not S.hotkeys then
		return
	end
	for name, key in pairs(Binds) do
		if key == input.KeyCode and BindOn[name] then
			local f = Features[name]
			if f then
				if f.action then
					f.action()
				else
					f.set(not f.on)
				end
			end
		end
	end
end)