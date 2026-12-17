local Vector3, Vector2, CFrame, Color3, NumberRange, NumberSequence, ColorSequence, UDim2, Enum, Instance, workspace, Random, task
-- Minimal-Attrappe der Roblox-API, um GebietBau.bauen ohne Studio laufen zu lassen
local zaehler = { teile = 0, lichter = 0, terrain = 0, schatten = 0 }


local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
	if k == "Unit" then local m = math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z); assert(m > 0, "Unit von Nullvektor"); return Vector3.new(v.X/m, v.Y/m, v.Z/m) end
	if k == "Dot" then return function(a, b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
	if k == "Cross" then return function(a, b) return Vector3.new(a.Y*b.Z-a.Z*b.Y, a.Z*b.X-a.X*b.Z, a.X*b.Y-a.Y*b.X) end end
	if k == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	error("Vector3." .. tostring(k) .. " fehlt")
end
local function num(x) assert(type(x) == "number" and x == x, "keine gültige Zahl: " .. tostring(x)); return x end
V3.__add = function(a, b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
V3.__sub = function(a, b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return Vector3.new(a.X*b, a.Y*b, a.Z*b) end
	return Vector3.new(a.X*b.X, a.Y*b.Y, a.Z*b.Z)
end
V3.__div = function(a, b) if type(b) == "number" then return Vector3.new(a.X/b, a.Y/b, a.Z/b) end return Vector3.new(a.X/b.X, a.Y/b.Y, a.Z/b.Z) end
V3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__type = "Vector3"
Vector3 = { new = function(x, y, z) return setmetatable({ X = num(x or 0), Y = num(y or 0), Z = num(z or 0) }, V3) end }
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector2 = { new = function(x, y) return { X = x, Y = y } end }

-- CFrame: R = Zeilen-Matrix 3x3, P = Position
local CF = {}
local function mk(R, P) return setmetatable({ R = R, P = P }, CF) end
local function mulR(A, B)
	local C = {}
	for i = 1, 3 do C[i] = {} for j = 1, 3 do C[i][j] = A[i][1]*B[1][j] + A[i][2]*B[2][j] + A[i][3]*B[3][j] end end
	return C
end
local function rotV(R, v) return Vector3.new(R[1][1]*v.X+R[1][2]*v.Y+R[1][3]*v.Z, R[2][1]*v.X+R[2][2]*v.Y+R[2][3]*v.Z, R[3][1]*v.X+R[3][2]*v.Y+R[3][3]*v.Z) end
local I = { {1,0,0},{0,1,0},{0,0,1} }
CF.__index = function(c, k)
	if k == "Position" or k == "p" then return c.P end
	if k == "LookVector" then return -Vector3.new(c.R[1][3], c.R[2][3], c.R[3][3]) end
	if k == "Inverse" then return function(s) local T = {} for i=1,3 do T[i]={} for j=1,3 do T[i][j]=s.R[j][i] end end return mk(T, -rotV(T, s.P)) end end
	if k == "ToObjectSpace" then return function(s, o) return s:Inverse() * o end end
	if k == "ToWorldSpace" then return function(s, o) return s * o end end
	if k == "PointToWorldSpace" then return function(s, v) return s * v end end
	if k == "PointToObjectSpace" then return function(s, v) return s:Inverse() * v end end
	if k == "Rotation" then return mk(c.R, Vector3.zero) end
	if k == "Lerp" then return function(a, b, t) return mk(a.R, a.P + (b.P - a.P) * t) end end
	error("CFrame." .. tostring(k) .. " fehlt")
end
CF.__mul = function(a, b)
	if getmetatable(b) == V3 then return a.P + rotV(a.R, b) end
	return mk(mulR(a.R, b.R), a.P + rotV(a.R, b.P))
end
CF.__add = function(a, v) return mk(a.R, a.P + v) end
CF.__sub = function(a, v) return mk(a.R, a.P - v) end
CF.__type = "CFrame"
local function rx(t) local c, s = math.cos(t), math.sin(t) return { {1,0,0},{0,c,-s},{0,s,c} } end
local function ry(t) local c, s = math.cos(t), math.sin(t) return { {c,0,s},{0,1,0},{-s,0,c} } end
local function rz(t) local c, s = math.cos(t), math.sin(t) return { {c,-s,0},{s,c,0},{0,0,1} } end
CFrame = {
	new = function(x, y, z)
		if x == nil then return mk(I, Vector3.zero) end
		if type(x) == "number" then return mk(I, Vector3.new(x, y, z)) end
		return mk(I, x)
	end,
	Angles = function(a, b, c) return mk(mulR(mulR(rx(num(a)), ry(num(b))), rz(num(c))), Vector3.zero) end,
	lookAt = function(p, ziel)
		local f = ziel - p
		if f.Magnitude < 1e-6 then return mk(I, p) end
		f = f.Unit
		local r = f:Cross(Vector3.new(0, 1, 0))
		if r.Magnitude < 1e-6 then r = Vector3.new(1, 0, 0) else r = r.Unit end
		local u = r:Cross(f)
		return mk({ {r.X, u.X, -f.X}, {r.Y, u.Y, -f.Y}, {r.Z, u.Z, -f.Z} }, p)
	end,
}
CFrame.fromEulerAnglesXYZ = CFrame.Angles
CFrame.fromMatrix = function(p, x, y, z)
	z = z or x:Cross(y).Unit
	return mk({ {x.X, y.X, z.X}, {x.Y, y.Y, z.Y}, {x.Z, y.Z, z.Z} }, p)
end

local C3 = {}
C3.__index = { Lerp = function(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end }
C3.__type = "Color3"
Color3 = {
	new = function(r, g, b) return setmetatable({ R = num(r), G = num(g), B = num(b) }, C3) end,
	fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end,
}
NumberRange = { new = function(a, b) return { a, b } end }
NumberSequence = { new = function(a) return a end }
NumberSequenceKeypoint = { new = function(t, w) return { t, w } end }
ColorSequence = { new = function(a) return a end }
UDim2 = { new = function() return {} end, fromOffset = function() return {} end, fromScale = function() return {} end }

local altTypeof = typeof
local typeof
typeof = function(v)
	local mt = getmetatable(v)
	if type(mt) == "table" and mt.__type then return mt.__type end
	return altTypeof(v)
end

Enum = setmetatable({}, { __index = function(_, gruppe)
	return setmetatable({}, { __index = function(_, name) return gruppe .. "." .. name end })
end })

-- Instanzen
local Inst = {}
local function neueInstanz(klasse)
	local obj = { ClassName = klasse, _kinder = {}, _attr = {} }
	return setmetatable(obj, Inst)
end
local methoden = {
	AddTag = function() end,
	SetAttribute = function(s, k, v) s._attr[k] = v end,
	GetAttribute = function(s, k) return s._attr[k] end,
	Destroy = function(s) s._weg = true end,
	FindFirstChild = function(s, n) for _, k in s._kinder do if k.Name == n then return k end end return nil end,
	WaitForChild = function(s, n) for _, k in s._kinder do if k.Name == n then return k end end return nil end,
	FindFirstChildOfClass = function(s, c) for _, k in s._kinder do if k.ClassName == c then return k end end return nil end,
	GetChildren = function(s) return s._kinder end,
	GetDescendants = function(s) return s._kinder end,
	IsA = function(s, c) return s.ClassName == c or (c == "BasePart" and s.ClassName == "Part") end,
	Clone = function(s) return neueInstanz(s.ClassName) end,
	PivotTo = function(s, cf) local w = s.PrimaryPart or s:FindFirstChild("HumanoidRootPart"); if w then rawset(w, "CFrame", cf) end end,
	GetPivot = function(s) local w = s.PrimaryPart or s:FindFirstChild("HumanoidRootPart"); return w and w.CFrame or CFrame.new() end,
	GetAttributeChangedSignal = function() return { Connect = function() end } end,
	GetServerTimeNow = function() return os.clock() end,
	HasTag = function() return false end,
}
Inst.__index = function(s, k)
	if methoden[k] then return methoden[k] end
	if k == "Parent" then return rawget(s, "_parent") end
	if k == "Name" then return s.ClassName end
	if k == "Died" or k == "HealthChanged" or k == "Changed" or k == "Touched" then return { Connect = function() end } end
	if k == "Position" then local cf = rawget(s, "CFrame"); return cf and cf.P or Vector3.zero end
	if k == "CFrame" then return CFrame.new(rawget(s, "_pos") or Vector3.zero) end
	if k == "Size" then return Vector3.new(1, 1, 1) end
	return nil
end
Inst.__newindex = function(s, k, v)
	if k == "Parent" then
		rawset(s, "_parent", v)
		if v and v._kinder then table.insert(v._kinder, s) end
		return
	end
	if k == "Position" then rawset(s, "CFrame", CFrame.new(v)) return end
	rawset(s, k, v)
end
Instance = { new = function(klasse, eltern)
	if klasse == "Part" or klasse == "WedgePart" then zaehler.teile += 1 end
	if klasse == "PointLight" or klasse == "SpotLight" then zaehler.lichter += 1 end
	local i = neueInstanz(klasse)
	if eltern then i.Parent = eltern end
	return i
end }

-- Lichter mit Schatten zählen (bei Parent-Zuweisung schon gesetzt? Shadows wird vorher gesetzt)
local Terrain = neueInstanz("Terrain")
local function tz() zaehler.terrain += 1 end
methoden.FillBlock = function(_, cf, groesse, mat) assert(getmetatable(cf) == CF, "FillBlock braucht CFrame"); assert(getmetatable(groesse) == V3); tz() end
methoden.FillCylinder = function(_, cf, h, r, mat) assert(getmetatable(cf) == CF, "FillCylinder braucht CFrame"); num(h); num(r); tz() end
methoden.FillBall = function(_, p, r, mat) assert(getmetatable(p) == V3, "FillBall braucht Vector3"); num(r); tz() end
methoden.FillWedge = function() tz() end
methoden.SetMaterialColor = function() end
workspace = neueInstanz("Workspace")
workspace.Terrain = Terrain
rawset(workspace, "Terrain", Terrain)

Random = { new = function(seed)
	local zustand = (seed or 1) % 2147483647
	if zustand <= 0 then zustand += 2147483646 end
	local function weiter() zustand = (zustand * 16807) % 2147483647 return zustand / 2147483647 end
	return {
		NextNumber = function(_, a, b) a = a or 0; b = b or 1; return a + (b - a) * weiter() end,
		NextInteger = function(_, a, b) assert(a <= b, "NextInteger: min > max"); return a + math.floor(weiter() * (b - a + 1)) end,
	}
end }

task = { wait = function() end, spawn = function(f, ...) f(...) end, delay = function() end }

