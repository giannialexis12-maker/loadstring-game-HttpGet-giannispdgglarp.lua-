if getgenv().SkeletonESP then pcall(getgenv().SkeletonESP.Unload) end
local G = game
local Players, RS, UIS, TS, L = G:GetService("Players"), G:GetService("RunService"), G:GetService("UserInputService"), G:GetService("TweenService"), G:GetService("Lighting")
local LP, Camera = Players.LocalPlayer, workspace.CurrentCamera
local Mouse = LP:GetMouse()
local C = {
Enabled = true, Skeleton = true, Names = true, Health = true, Distance = true, TeamCheck = false,
Color = Color3.new(1, 1, 1), WallCheck = true, WallColor = Color3.fromRGB(255, 60, 60), Thickness = 1.5, MaxDist = 3000,
AI = true, AIName = true, AIHealth = true, AIDistance = true, AIColor = Color3.fromRGB(255, 170, 40), AIFill = 0.6, AIDist = 2000,
KeyESP = true, CrateESP = true, ItemESP = false, LootDist = 1500,
KeyColor = Color3.fromRGB(255, 215, 60), CrateColor = Color3.fromRGB(255, 140, 60), ItemColor = Color3.fromRGB(110, 225, 150), WatchColor = Color3.fromRGB(60, 200, 255),
KeyWords = { "key", "keys", "keycard", "keycards" },
CrateWords = { "crate", "crates", "chest", "cache", "satchel", "safe", "locker", "stash", "lootbox", "container", "toolbox", "footlocker" },
GearESP = true, ShowHeld = true, GearDist = 400, GearShowAll = false, GearColor = Color3.fromRGB(255, 80, 200),
GearHigh = { "altyn", "maska", "kiver", "vulkan", "rys", "zabralo", "slick", "redut", "6b43", "6b13", "fortdefender", "korund", "zhuk", "gen4", "heavy" },
SkipFriends = true, FriendColor = Color3.fromRGB(80, 255, 110), FriendNames = { "1Latviankid" },
Aimbot = false, AimMode = "RMB", AimSmooth = 6, AimFOV = 150, AimPart = "Head", Wall = false, TargetAI = true,
Silent = false, SFOV = 120, SChance = 100, SPart = "Head", SCam = true,
ShowFOV = true, CircleThick = 1.5, CircleAlpha = 0.2, AimCircle = Color3.fromRGB(110, 120, 255), SilentCircle = Color3.fromRGB(255, 110, 130),
Fullbright = true, NoFog = true,
Persist = true, ScriptFile = "skeleton_esp.lua",
Key = Enum.KeyCode.RightShift, FullbrightKey = Enum.KeyCode.RightControl, FogKey = Enum.KeyCode.RightAlt,
}
local conns, alive = {}, true
local function on(sig, fn) conns[#conns + 1] = sig:Connect(fn) end
local function guiParent(o)
pcall(function() o.Parent = (gethui and gethui()) or G:GetService("CoreGui") end)
if not o.Parent then o.Parent = LP:WaitForChild("PlayerGui") end
end
local folder = Instance.new("Folder") guiParent(folder)
local chars, searched, gate = {}, {}, 0
local function getChar(p)
local c = p.Character
if c and c.Parent then return c end
c = chars[p]
if c and c.Parent then return c end
chars[p] = nil
local now = os.clock()
if now - (searched[p] or 0) < 3 or now - gate < 0.1 then return end
searched[p], gate = now, now
c = workspace:FindFirstChild(p.Name)
if not (c and c:IsA("Model")) then
c = nil
for _, ch in ipairs(workspace:GetChildren()) do
local m = ch:FindFirstChild(p.Name)
if m and m:IsA("Model") then c = m break end
end
end
chars[p] = c
return c
end
local function playerOf(inst)
while inst and inst ~= workspace do
if inst:IsA("Model") then
local p = Players:GetPlayerFromCharacter(inst) or Players:FindFirstChild(inst.Name)
if p and p:IsA("Player") then return p end
end
inst = inst.Parent
end
end
local function rootOf(m) return m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m:FindFirstChild("Head") end
local function friendly(p)
if not C.SkipFriends then return false end
local n = p.Name:lower()
for _, f in ipairs(C.FriendNames) do if f:lower() == n then return true end end
return false
end
local function isAlive(m) local h = m:FindFirstChildOfClass("Humanoid") return not h or h.Health > 0 end
local function partOf(m, n)
if n == "Torso" then return m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or rootOf(m) end
if n == "Root" then return rootOf(m) end
return m:FindFirstChild("Head") or rootOf(m)
end
local function hpColor(h) return Color3.fromHSV(math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1) * 0.33, 1, 1) end
local function labelText(name, hum, dist, n, h, d)
local t = {}
if n then t[#t + 1] = name end
if h and hum then t[#t + 1] = ("HP %d"):format(math.floor(hum.Health + 0.5)) end
if d then t[#t + 1] = ("[%d studs]"):format(math.floor(dist + 0.5)) end
return table.concat(t, "  ")
end
local function mkBB(rich)
local g = Instance.new("BillboardGui")
g.AlwaysOnTop, g.Size, g.StudsOffset, g.Enabled, g.Parent = true, UDim2.fromOffset(260, rich and 80 or 34), Vector3.new(0, rich and 3.6 or 2.9, 0), false, folder
local t = Instance.new("TextLabel")
t.BackgroundTransparency, t.Size, t.Font, t.TextSize, t.TextStrokeTransparency, t.Text, t.RichText, t.TextYAlignment, t.Parent = 1, UDim2.fromScale(1, 1), Enum.Font.GothamBold, 13, 0, "", rich or false, Enum.TextYAlignment.Bottom, g
return g, t
end
local WORDS = { "inventory", "backpack", "items", "stash", "loadout", "equip", "gear", "hotbar", "clothing", "armor", "weapon", "holster", "primary", "secondary", "pouch", "rig", "vest", "bag", "slot" }
local function invName(n) n = n:lower() for _, w in ipairs(WORDS) do if n:find(w, 1, true) then return true end end end
local rsRoot = {}
local function storage(p)
if rsRoot[p] and rsRoot[p].Parent then return rsRoot[p] end
local R = G:GetService("ReplicatedStorage")
local f = R:FindFirstChild("Players")
rsRoot[p] = (f and f:FindFirstChild(p.Name)) or R:FindFirstChild(p.Name)
return rsRoot[p]
end
local function getItems(p)
local out, seen, ch = {}, {}, getChar(p)
local function add(i, tag, src)
if seen[i] or #out >= 60 then return end
local n = i.Name:lower()
if i:IsA("JointInstance") or i:IsA("Constraint") or i:IsA("Attachment") or i:IsA("WeldConstraint")
or n:find("joint", 1, true) or n:find("motor6d", 1, true) or n:find("weld", 1, true) then return end
seen[i] = true out[#out + 1] = { i = i, tag = tag, src = src }
end
if ch then for _, t in ipairs(ch:GetChildren()) do if t:IsA("Tool") then add(t, "held") end end end
local function fill(c, d) for _, it in ipairs(c:GetChildren()) do if it:IsA("Folder") and d < 3 then fill(it, d + 1) else add(it, nil, c.Name) end end end
local function walk(r, d)
for _, c in ipairs(r:GetChildren()) do
if not c:IsA("BasePart") then
if invName(c.Name) then fill(c, 1)
elseif d < 3 and not c:IsA("Tool") and not c:IsA("Accessory") then walk(c, d + 1) end
end
end
end
for _, r in ipairs({ p, ch, storage(p) }) do if r then pcall(walk, r, 1) end end
if ch then for _, m in ipairs(ch:GetChildren()) do if m:IsA("Model") then add(m, "worn") end end end
return out
end
local icons = setmetatable({}, { __mode = "k" })
local function asset(v)
if type(v) == "number" then return "rbxassetid://" .. v end
if type(v) == "string" and v ~= "" then return v:match("^%d+$") and "rbxassetid://" .. v or v end
end
local function findIcon(it)
if icons[it] ~= nil then return icons[it] or nil end
local img = it:IsA("Tool") and asset(it.TextureId) or nil
for _, k in ipairs({ "Icon", "Image", "ImageId", "Thumbnail", "Texture", "TextureId" }) do img = img or asset(it:GetAttribute(k)) end
if not img then
for _, d in ipairs(it:GetDescendants()) do
if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" then img = d.Image break end
if d:IsA("StringValue") then
local n = d.Name:lower()
if n:find("icon") or n:find("image") or n:find("thumb") or n:find("texture") then img = asset(d.Value) if img then break end end
end
end
end
icons[it] = img or false
return img
end
local function pairs2(s) local t = {} for a, b in s:gmatch("(%S+) (%S+)") do t[#t + 1] = { a, b } end return t end
local R15 = pairs2("Head UpperTorso UpperTorso LowerTorso UpperTorso LeftUpperArm LeftUpperArm LeftLowerArm LeftLowerArm LeftHand UpperTorso RightUpperArm RightUpperArm RightLowerArm RightLowerArm RightHand LowerTorso LeftUpperLeg LeftUpperLeg LeftLowerLeg LeftLowerLeg LeftFoot LowerTorso RightUpperLeg RightUpperLeg RightLowerLeg RightLowerLeg RightFoot")
local R6 = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }
local hasDraw = pcall(function() Drawing.new("Line"):Remove() end)
local function mkLine()
if hasDraw then local l = Drawing.new("Line") l.Visible, l.Transparency = false, 1 return l end
local a = Instance.new("LineHandleAdornment") a.AlwaysOnTop, a.ZIndex, a.Visible, a.Parent = true, 5, false, folder
return a
end
local function hideLine(l) l.Visible = false if not hasDraw then l.Adornee = nil end end
local function kill(o) pcall(function() if hasDraw then o:Remove() else o:Destroy() end end) end
local esp = {}
local function entry(p)
local e = esp[p]
if not e then
e = { lines = {}, vis = {} }
e.g, e.t = mkBB(true)
for i = 1, 14 do e.lines[i] = mkLine() end
esp[p] = e
end
return e
end
local function hideLines(e)
if e.lon then e.lon, e.vis = false, {} for _, l in ipairs(e.lines) do hideLine(l) end end
end
local function hide(e)
e.shown = false hideLines(e)
if e.g.Enabled then e.g.Enabled = false end
end
local function build(e, ch)
e.ch, e.t0, e.parts, e.bones = ch, os.clock(), {}, {}
e.hum, e.root, e.head = ch:FindFirstChildOfClass("Humanoid"), rootOf(ch), ch:FindFirstChild("Head")
local idx = {}
local function id(n)
if idx[n] == nil then
local pt = ch:FindFirstChild(n)
if pt then e.parts[#e.parts + 1] = pt idx[n] = #e.parts else idx[n] = false end
end
return idx[n]
end
for _, b in ipairs(ch:FindFirstChild("UpperTorso") and R15 or R6) do
local a, c = id(b[1]), id(b[2])
if a and c then e.bones[#e.bones + 1] = { a, c } end
end
end
local function update(p)
local e = entry(p)
local ch = C.Enabled and p ~= LP and not (C.TeamCheck and p.Team ~= nil and p.Team == LP.Team) and getChar(p) or nil
if not ch then return hide(e) end
if e.ch ~= ch or os.clock() - e.t0 > 1 then build(e, ch) end
local root = e.root
if not root or not root.Parent or (e.hum and e.hum.Health <= 0) then return hide(e) end
local dist = (Camera.CFrame.Position - root.Position).Magnitude
if dist > C.MaxDist then return hide(e) end
e.shown, e.dist = true, dist
if not C.Skeleton then return hideLines(e) end
e.lon = true
local col = e.friend and C.FriendColor or ((C.WallCheck and e.seen == false) and C.WallColor or C.Color)
if e.col ~= col or e.th ~= C.Thickness then
e.col, e.th = col, C.Thickness
for _, l in ipairs(e.lines) do
if hasDraw then l.Color, l.Thickness = col, C.Thickness else l.Color3, l.Thickness = col, C.Thickness * 2 end
end
end
local parts, bones = e.parts, e.bones
if hasDraw then
local pts = {}
for i, part in ipairs(parts) do
local v, vis = Camera:WorldToViewportPoint(part.Position)
pts[i] = vis and v.Z > 0 and Vector2.new(v.X, v.Y) or false
end
for i = 1, 14 do
local b, l = bones[i], e.lines[i]
local a, c = b and pts[b[1]], b and pts[b[2]]
if a and c then
l.From, l.To = a, c
if not e.vis[i] then l.Visible, e.vis[i] = true, true end
elseif e.vis[i] then l.Visible, e.vis[i] = false, false end
end
else
for i = 1, 14 do
local b, l = bones[i], e.lines[i]
local rel = b and parts[b[1]].CFrame:PointToObjectSpace(parts[b[2]].Position)
if rel and rel.Magnitude > 0.001 then
l.Adornee, l.Length, l.CFrame, l.Visible = parts[b[1]], rel.Magnitude, CFrame.new(Vector3.zero, rel), true
else hideLine(l) end
end
end
end
on(Players.PlayerRemoving, function(p)
local e = esp[p]
if e then for _, l in ipairs(e.lines) do kill(l) end e.g:Destroy() esp[p] = nil end
chars[p] = nil
end)
local ai = {}
local consider
local function track(inst)
local m = inst.Parent
if not m or not m:IsA("Model") or ai[m] or m == LP.Character or playerOf(m) then return end
local a = { hl = Instance.new("Highlight") }
a.hl.Adornee, a.hl.DepthMode, a.hl.Enabled, a.hl.Parent = m, Enum.HighlightDepthMode.AlwaysOnTop, false, folder
a.g, a.t = mkBB()
ai[m] = a
on(m.AncestryChanged, function(_, par) if not par then a.hl:Destroy() a.g:Destroy() ai[m] = nil end end)
end
local function marker(d) return d:IsA("Humanoid") or (d.Name == "HumanoidRootPart" and d:IsA("BasePart")) end
task.spawn(function()
task.wait(2)
for i, d in ipairs(workspace:GetDescendants()) do
if marker(d) then pcall(track, d) end
pcall(consider, d)
if i % 400 == 0 then task.wait() end
end
end)
task.spawn(function()
while alive do
task.wait(15)
for i, d in ipairs(workspace:GetDescendants()) do
if marker(d) then pcall(track, d) end
if i % 800 == 0 then task.wait() end
end
end
end)
on(workspace.DescendantAdded, function(d)
if marker(d) then task.defer(pcall, track, d) end
pcall(consider, d)
end)
local function toSet(l) local t = {} for _, w in ipairs(l) do t[w] = true end return t end
local KEYW, CRATEW = toSet(C.KeyWords), toSet(C.CrateWords)
local P_OPEN, P_TAKE = toSet({ "open", "search", "loot", "unlock", "check", "rummage", "unpack" }), toSet({ "pick", "take", "grab", "collect", "pickup" })
local NOISE = toSet({ "door", "gate", "hatch", "window", "vehicle", "car", "truck", "jeep", "trader", "vendor", "elevator", "ladder", "switch", "lever", "generator" })
local function toks(n)
local t = {}
for w in n:gsub("(%l)(%u)", "%1 %2"):lower():gmatch("%a+") do t[#t + 1] = w end
return t
end
local function inCharacter(inst)
local p = inst.Parent
while p and p ~= workspace do
if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then return true end
p = p.Parent
end
return false
end
local function keyPart(inst)
if inst:IsA("BasePart") then return inst end
if inst:IsA("Tool") and inst:FindFirstChild("Handle") then return inst.Handle end
if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
return inst:FindFirstChildWhichIsA("BasePart", true)
end
local function info(inst)
if inst:IsA("ProximityPrompt") then
local owner = inst.Parent
if owner and owner:IsA("Attachment") then owner = owner.Parent end
if not owner then return end
local mdl, p = nil, owner
for _ = 1, 3 do
if not p or p == workspace then break end
if p:IsA("Model") then mdl = p break end
p = p.Parent
end
return (inst.ObjectText ~= "" and inst.ObjectText) or (mdl and mdl.Name) or owner.Name, owner
elseif inst:IsA("Model") or inst:IsA("Tool") or inst:IsA("BasePart") then
return inst.Name, inst
end
end
local loot, watch = {}, {}
local PRI = { Item = 1, Crate = 2, Key = 3, Watch = 4 }
local function addLoot(target, cat, name)
if not target or not target.Parent then return end
local cur = loot[target]
if cur then if PRI[cat] > PRI[cur.cat] then cur.cat = cat end return end
local p = target.Parent
for _ = 1, 3 do
if not p then break end
local pe = loot[p]
if pe and PRI[pe.cat] >= PRI[cat] then return end
p = p.Parent
end
if inCharacter(target) then return end
loot[target] = { cat = cat, name = name }
end
local GENERIC = { Part = true, MeshPart = true, Union = true, Handle = true, Wedge = true }
consider = function(inst)
if GENERIC[inst.Name] and inst:IsA("BasePart") then return end
local name, target = info(inst)
if not name then return end
if next(watch) and watch[name:lower()] then addLoot(target, "Watch", name) end
local tk, cat = toks(name), nil
if inst:IsA("ProximityPrompt") then
for _, w in ipairs(tk) do if NOISE[w] then return end end
for _, w in ipairs(toks(inst.ActionText)) do
if P_OPEN[w] then cat = "Crate" break end
if P_TAKE[w] then cat = "Item" break end
end
end
for _, w in ipairs(tk) do if KEYW[w] then cat = "Key" break end end
if not cat then for _, w in ipairs(tk) do if CRATEW[w] then cat = "Crate" break end end end
if cat then addLoot(target, cat, name) end
end
local FOLDERCAT = { Containers = "Crate", DroppedItems = "Item", QuestItems = "Item" }
local function scanFolders()
for fname, cat in pairs(FOLDERCAT) do
local f = workspace:FindFirstChild(fname)
if f then
local function walk(p, d)
for _, c in ipairs(p:GetChildren()) do
if c:IsA("Folder") and d < 3 then walk(c, d + 1)
elseif c:IsA("Model") or c:IsA("BasePart") or c:IsA("Tool") then
local k = cat
for _, w in ipairs(toks(c.Name)) do if KEYW[w] then k = "Key" break end end
addLoot(c, k, c.Name)
end
end
end
walk(f, 1)
end
end
end
local pool = {}
local CAT = { Key = { "🔑 ", "KeyColor", "KeyESP" }, Crate = { "📦 ", "CrateColor", "CrateESP" }, Item = { "• ", "ItemColor", "ItemESP" }, Watch = { "★ ", "WatchColor" } }
local function updateLoot()
local camPos, list = Camera.CFrame.Position, {}
for inst, e in pairs(loot) do
if not inst.Parent then loot[inst] = nil
else
local c = CAT[e.cat]
if not c[3] or C[c[3]] then
local part = (e.part and e.part.Parent) and e.part or keyPart(inst)
e.part = part
if part then
local d = (camPos - part.Position).Magnitude
if d <= C.LootDist then list[#list + 1] = { e, d } end
end
end
end
end
table.sort(list, function(x, y) return x[2] < y[2] end)
for i = 1, math.max(math.min(#list, 50), #pool) do
local it = list[i]
if it and i <= 50 then
if not pool[i] then local g, t = mkBB() pool[i] = { g = g, t = t } end
local e, c = it[1], CAT[it[1].cat]
pool[i].t.Text, pool[i].t.TextColor3 = ("%s%s  [%d studs]"):format(c[1], e.name, math.floor(it[2] + 0.5)), C[c[2]]
pool[i].g.Adornee, pool[i].g.Enabled = e.part, true
elseif pool[i] then pool[i].g.Enabled = false end
end
end
local searching = false
local function runSearch(q, done)
q = q:lower()
if q == "" or searching then return end
searching = true
task.spawn(function()
local res = {}
for i, d in ipairs(workspace:GetDescendants()) do
if d:IsA("Model") or d:IsA("Tool") or d:IsA("ProximityPrompt") then
local name, target = info(d)
if name and name:lower():find(q, 1, true) and target and not inCharacter(target) then
local k = name:lower()
local r = res[k]
if not r then r = { name = name, count = 0, list = {}, seen = {} } res[k] = r end
if not r.seen[target] then
r.seen[target] = true r.count += 1
if #r.list < 300 then r.list[#r.list + 1] = target end
end
end
end
if i % 3000 == 0 then task.wait() end
end
searching = false
done(res)
end)
end
local function setWatch(r, enable)
local k = r.name:lower()
if enable then
watch[k] = r.name
for _, t in ipairs(r.list) do addLoot(t, "Watch", r.name) end
else
watch[k] = nil
for t, e in pairs(loot) do if e.cat == "Watch" and e.name:lower() == k then loot[t] = nil end end
end
end
local visP = RaycastParams.new() visP.FilterType = Enum.RaycastFilterType.Exclude
local function getTarget(fov, partName)
local mp, list = UIS:GetMouseLocation(), {}
local function consider(m)
local part = partOf(m, partName)
if not part then return end
local sp, vis = Camera:WorldToViewportPoint(part.Position)
local d = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
if vis and sp.Z > 0 and d <= fov then list[#list + 1] = { part, m, d } end
end
for _, p in ipairs(Players:GetPlayers()) do
local ch = p ~= LP and getChar(p)
if ch and isAlive(ch) and not friendly(p) then consider(ch) end
end
if C.TargetAI then for m in pairs(ai) do if m.Parent and isAlive(m) then consider(m) end end end
table.sort(list, function(a, b) return a[3] < b[3] end)
for _, t in ipairs(list) do
if not C.Wall then return t[1] end
visP.FilterDescendantsInstances = { getChar(LP) or workspace, t[2] }
local o = Camera.CFrame.Position
if not workspace:Raycast(o, t[1].Position - o, visP) then return t[1] end
end
end
local fovGui = Instance.new("ScreenGui") fovGui.IgnoreGuiInset, fovGui.ResetOnSpawn, fovGui.DisplayOrder = true, false, 998 guiParent(fovGui)
local function circle()
local f = Instance.new("Frame") f.AnchorPoint, f.BackgroundTransparency, f.Visible = Vector2.new(0.5, 0.5), 1, false f.Parent = fovGui
Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
return f, Instance.new("UIStroke", f)
end
local aimC, aimS = circle()
local silC, silS = circle()
local silentTarget
local stats = { rays = 0, redirected = 0, mouse = 0, cam = 0, calls = {} }
local lock
local function lockOk(part)
if not (part and part.Parent) then return false end
local m = part:FindFirstAncestorOfClass("Model")
if not m or not isAlive(m) then return false end
local sp, vis = Camera:WorldToViewportPoint(part.Position)
if not vis or sp.Z <= 0 or (Vector2.new(sp.X, sp.Y) - UIS:GetMouseLocation()).Magnitude > C.AimFOV * 1.5 then return false end
local pl = Players:GetPlayerFromCharacter(m)
if pl and friendly(pl) then return false end
if C.Wall then
visP.FilterDescendantsInstances = { getChar(LP) or workspace, m }
local o = Camera.CFrame.Position
if workspace:Raycast(o, part.Position - o, visP) then return false end
end
return true
end
RS:BindToRenderStep("SkeletonAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
if not alive or not C.Aimbot then lock = nil return end
if C.AimMode == "RMB" and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then lock = nil return end
local cam = workspace.CurrentCamera
if lock and not lockOk(lock) then lock = nil end
lock = lock or getTarget(C.AimFOV, C.AimPart)
if lock then
local a = 1 - (1 - 1 / math.max(C.AimSmooth, 1)) ^ (math.min(dt, 0.1) * 60)
cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, lock.Position), a)
end
end)
local canHook = hookmetamethod and getnamecallmethod and checkcaller and true or false
local hooked = false
local wrap = newcclosure or function(f) return f end
local setnm = setnamecallmethod or function() end
local RAYM = { FindPartOnRay = 1, FindPartOnRayWithIgnoreList = 1, FindPartOnRayWithWhitelist = 1 }
local CAMM = { ViewportPointToRay = 1, ScreenPointToRay = 1 }
local function roll() return math.random(1, 100) <= C.SChance end
local function dirTo(o, mag) return (silentTarget.Position - o).Unit * mag end
local function installHooks()
if hooked or not canHook then return end
hooked = true
local oldN, oldI
oldN = hookmetamethod(G, "__namecall", wrap(function(self, ...)
if alive and (self == workspace or self == Camera) and not checkcaller() then
local m = getnamecallmethod()
local k = (self == workspace and "ws:" or "cam:") .. tostring(m)
stats.calls[k] = (stats.calls[k] or 0) + 1
if C.Silent and silentTarget then
local a = table.pack(...)
if self == workspace and m == "Raycast" then
stats.rays += 1
if typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" and a[2].Magnitude > 0 and roll() then
a[2] = dirTo(a[1], a[2].Magnitude) stats.redirected += 1
setnm(m) return oldN(self, table.unpack(a, 1, a.n))
end
elseif self == workspace and RAYM[m] then
stats.rays += 1
local r = a[1]
if typeof(r) == "Ray" and r.Direction.Magnitude > 0 and roll() then
a[1] = Ray.new(r.Origin, dirTo(r.Origin, r.Direction.Magnitude)) stats.redirected += 1
setnm(m) return oldN(self, table.unpack(a, 1, a.n))
end
elseif self == Camera and C.SCam and CAMM[m] then
setnm(m)
local r = oldN(self, ...)
if typeof(r) == "Ray" and roll() then stats.cam += 1 return Ray.new(r.Origin, dirTo(r.Origin, math.max(r.Direction.Magnitude, 1))) end
return r
end
end
setnm(m)
end
return oldN(self, ...)
end))
oldI = hookmetamethod(G, "__index", wrap(function(self, key)
if alive and C.Silent and silentTarget and not checkcaller() then
if self == Mouse and (key == "Hit" or key == "Target" or key == "UnitRay") and roll() then
stats.mouse += 1
if key == "Hit" then return CFrame.new(silentTarget.Position) end
if key == "Target" then return silentTarget end
local o = Camera.CFrame.Position
return Ray.new(o, dirTo(o, 1))
elseif self == workspace and key == "Raycast" then
local orig = oldI(self, key)
return wrap(function(w, o, d, ...)
if w == workspace and C.Silent and silentTarget and typeof(o) == "Vector3" and typeof(d) == "Vector3" and d.Magnitude > 0 and roll() then
stats.rays += 1 stats.redirected += 1 d = dirTo(o, d.Magnitude)
end
return orig(w, o, d, ...)
end)
end
end
return oldI(self, key)
end))
end
local orig = {}
local function setProp(o, p, v)
orig[o] = orig[o] or {}
if orig[o][p] == nil then orig[o][p] = o[p] end
if o[p] ~= v then o[p] = v end
end
local function restore(props)
for o, t in pairs(orig) do
for _, p in ipairs(props) do
if t[p] ~= nil then pcall(function() o[p] = t[p] end) t[p] = nil end
end
end
end
local FB, FOG = { "Brightness", "ClockTime", "GlobalShadows", "Ambient", "OutdoorAmbient", "ExposureCompensation" }, { "FogStart", "FogEnd", "Density", "Haze" }
local function lighting()
if C.Fullbright then
setProp(L, "Brightness", 2) setProp(L, "ClockTime", 14) setProp(L, "GlobalShadows", false)
setProp(L, "Ambient", Color3.fromRGB(190, 190, 190)) setProp(L, "OutdoorAmbient", Color3.fromRGB(190, 190, 190)) setProp(L, "ExposureCompensation", 0)
else restore(FB) end
if C.NoFog then
setProp(L, "FogStart", 1e9) setProp(L, "FogEnd", 1e9)
local atm = L:FindFirstChildOfClass("Atmosphere")
if atm then setProp(atm, "Density", 0) setProp(atm, "Haze", 0) end
else restore(FOG) end
end
on(RS.Heartbeat, function() pcall(lighting) end)
local function norm(n) return (n:lower():gsub("[%s_%-%.]", "")) end
local HIGH = {}
for i, w in ipairs(C.GearHigh) do HIGH[i] = norm(w) end
local EQUIP = { "equip", "armor", "clothing", "gear", "loadout", "rig", "vest", "helmet", "head", "body", "worn" }
local function esc(t) return (t:gsub("&", "&amp;"):gsub("<", "&lt;")) end
local GUNP = { "barrel", "muzzle", "magazine", "mag", "stock", "receiver", "trigger", "sight", "scope", "grip", "bolt", "slide", "handguard", "suppressor", "chamber", "flash", "handle" }
local HANDW = { "hand", "right arm", "rightarm", "left arm", "leftarm" }
local function isHand(p) local n = p.Name:lower() for _, w in ipairs(HANDW) do if n:find(w, 1, true) then return true end end end
local BADW = { "backpack", "hip", "pouch", "vest", "rig", "helmet", "armor", "armour", "mask", "bag", "holster", "sling" }
local function bad(n) n = n:lower() for _, w in ipairs(BADW) do if n:find(w, 1, true) then return true end end end
local function heldOf(ch)
for _, c in ipairs(ch:GetChildren()) do if c:IsA("Tool") and not bad(c.Name) then return c.Name end end
for _, a in ipairs({ ch, ch:FindFirstChildOfClass("Humanoid") or ch }) do
for k, v in pairs(a:GetAttributes()) do
local kn = k:lower()
if type(v) == "string" and v ~= "" and (kn:find("equip") or kn:find("held") or kn:find("current") or kn:find("tool") or kn:find("weapon")) and not bad(v) then return v end
end
end
for _, part in ipairs(ch:GetChildren()) do
if part:IsA("BasePart") and isHand(part) then
for _, j in ipairs(part:GetChildren()) do
if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
local o = j.Part0 == part and j.Part1 or j.Part0
local m = o and (o:FindFirstAncestorOfClass("Tool") or o:FindFirstAncestorOfClass("Model"))
if m and m ~= ch and not bad(m.Name) then return m.Name end
end
end
end
end
for _, c in ipairs(ch:GetChildren()) do
if c:IsA("Model") then
local n = 0
for _, d in ipairs(c:GetDescendants()) do
n += 1 if n > 120 then break end
if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
local p0, p1 = d.Part0, d.Part1
local o = p0 and p1 and ((p0:IsDescendantOf(c) and not p1:IsDescendantOf(c) and p1) or (p1:IsDescendantOf(c) and not p0:IsDescendantOf(c) and p0))
if o and isHand(o) and not bad(c.Name) then return c.Name end
end
end
end
end
end
local function gearInfo(p)
local names, seen, hits, guns, gseen = {}, {}, {}, {}, {}
local function gun(n) if not gseen[n] then gseen[n] = true guns[#guns + 1] = n end end
local function add(n)
local k = norm(n)
if seen[k] then return end
seen[k] = true names[#names + 1] = n
for _, w in ipairs(HIGH) do if k:find(w, 1, true) then hits[#hits + 1] = n break end end
end
local ch = getChar(p)
local models = {}
if ch then for _, c in ipairs(ch:GetChildren()) do
if c:IsA("Tool") then gun(c.Name) end
if c:IsA("Accessory") or c:IsA("Model") then add(c.Name) end
if c:IsA("Model") then
models[#models + 1] = c.Name
local n = 0
for _, d in ipairs(c:GetDescendants()) do
n += 1 if n > 150 then break end
local dn = d.Name:lower()
for _, w in ipairs(GUNP) do if dn:find(w, 1, true) then gun(c.Name) n = 1e9 break end end
if n >= 1e9 then break end
end
end
end end
for _, it in ipairs(getItems(p)) do
local src = it.src and it.src:lower()
local equipped = it.tag == "worn"
if src then for _, w in ipairs(EQUIP) do if src:find(w, 1, true) then equipped = true break end end end
if it.tag == "held" then gun(it.i.Name) end
if src then for _, w in ipairs({ "weapon", "primary", "secondary", "holster", "sling", "gun", "firearm" }) do if src:find(w, 1, true) then gun(it.i.Name) break end end end
if equipped then add(it.i.Name) end
end
if #guns == 0 and #models > 0 then for _, m in ipairs(models) do guns[#guns + 1] = m end end
local gt = table.concat({ table.unpack(guns, 1, 4) }, ", ")
if #hits > 0 then return "KITTED: " .. table.concat(hits, ", "), true, gt end
if C.GearShowAll and #names > 0 then return "Gear: " .. table.concat({ table.unpack(names, 1, 4) }, ", "), false, gt end
return "", false, gt
end
local acc, sAcc, lootTick = 0, 0, 0
local wallP = RaycastParams.new() wallP.FilterType = Enum.RaycastFilterType.Exclude
local function slow()
local camPos = Camera.CFrame.Position
if C.WallCheck then
local ignore = { LP.Character }
for _, e in pairs(esp) do if e.ch then ignore[#ignore + 1] = e.ch end end
wallP.FilterDescendantsInstances = ignore
for _, e in pairs(esp) do
local tgt = e.shown and (e.head or e.root)
if tgt then e.seen = workspace:Raycast(camPos, tgt.Position - camPos, wallP) == nil end
end
end
for p, e in pairs(esp) do
e.friend = friendly(p)
if C.GearESP and e.shown and e.dist <= C.GearDist then
if os.clock() - (e.gearAt or 0) > 2 then
e.gearAt = os.clock()
local ok, g, kit, gn = pcall(gearInfo, p)
e.gear, e.kit, e.guns = ok and g or "", ok and kit, ok and gn or ""
end
else e.gear, e.kit, e.guns = nil, nil, nil end
if C.ShowHeld and e.shown and e.dist <= C.GearDist and e.ch then
if os.clock() - (e.heldAt or 0) > 0.5 then e.heldAt = os.clock() local ok2, h = pcall(heldOf, e.ch) e.held = ok2 and h or nil end
else e.held = nil end
if e.shown and (C.Names or C.Health or C.Distance or e.held or (e.gear and e.gear ~= "")) then
local txt = labelText(p.Name, e.hum, e.dist, C.Names, C.Health, C.Distance)
if e.gear and e.gear ~= "" then
txt = txt .. ("\n<font color=\"#%s\">%s</font>"):format((e.kit and C.GearColor or Color3.fromRGB(170, 175, 190)):ToHex(), esc(e.gear))
end
if e.held then txt = txt .. ("\n<font color=\"#ffb347\">Holding: %s</font>"):format(esc(e.held)) end
e.t.Text = txt
e.t.TextColor3 = (C.Health and e.hum) and hpColor(e.hum) or C.Color
e.g.Adornee, e.g.Enabled = e.head or e.root, true
else e.g.Enabled = false end
end
lootTick += 1
if lootTick % 15 == 1 then pcall(scanFolders) end
if lootTick % 3 == 0 then pcall(updateLoot) end
local list = {}
for m, a in pairs(ai) do
a.hl.Enabled, a.g.Enabled = false, false
a.hum = a.hum or m:FindFirstChildOfClass("Humanoid")
a.root = (a.root and a.root.Parent) and a.root or rootOf(m)
if C.Enabled and C.AI and a.root and not (a.hum and a.hum.Health <= 0) then
local d = (camPos - a.root.Position).Magnitude
if d <= C.AIDist then list[#list + 1] = { a, m, d } end
end
end
table.sort(list, function(x, y) return x[3] < y[3] end)
for i = 1, math.min(#list, 30) do
local a, m, d = list[i][1], list[i][2], list[i][3]
a.hl.FillColor, a.hl.OutlineColor, a.hl.FillTransparency, a.hl.OutlineTransparency, a.hl.Enabled = C.AIColor, C.AIColor, C.AIFill, 0, i <= 16
if C.AIName or C.AIHealth or C.AIDistance then
a.t.Text = labelText(m.Name, a.hum, d, C.AIName, C.AIHealth, C.AIDistance)
a.t.TextColor3 = (C.AIHealth and a.hum) and hpColor(a.hum) or C.AIColor
a.g.Adornee, a.g.Enabled = a.root, true
end
end
end
on(RS.RenderStepped, function(dt)
Camera = workspace.CurrentCamera
for _, p in ipairs(Players:GetPlayers()) do pcall(update, p) end
acc += dt sAcc += dt
if acc >= 0.2 then acc = 0 pcall(slow) end
local mp = UIS:GetMouseLocation()
for _, v in ipairs({ { aimC, aimS, C.Aimbot, C.AimFOV, C.AimCircle }, { silC, silS, C.Silent, C.SFOV, C.SilentCircle } }) do
local show = C.ShowFOV and v[3]
v[1].Visible = show
if show then
v[1].Size, v[1].Position = UDim2.fromOffset(v[4] * 2, v[4] * 2), UDim2.fromOffset(mp.X, mp.Y)
v[2].Color, v[2].Thickness, v[2].Transparency = v[5], C.CircleThick, C.CircleAlpha
end
end
if sAcc >= 1 / 30 then sAcc = 0 silentTarget = C.Silent and getTarget(C.SFOV, C.SPart) or nil end
end)
local T = { bg1 = Color3.fromRGB(22, 5, 8), bg2 = Color3.fromRGB(3, 3, 4), side = Color3.fromRGB(8, 4, 6), panel = Color3.fromRGB(13, 9, 11), row = Color3.fromRGB(17, 12, 14), acc = Color3.fromRGB(255, 32, 52), acc2 = Color3.fromRGB(255, 96, 88), accD = Color3.fromRGB(120, 14, 26), txt = Color3.fromRGB(238, 230, 230), sub = Color3.fromRGB(140, 114, 118), off = Color3.fromRGB(44, 32, 35), good = Color3.fromRGB(110, 225, 150) }
local FONT, HEAD = Enum.Font.Code, Enum.Font.Michroma
local function tw(o, p, t, style) TS:Create(o, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play() end
local function loop(o, p, t) TS:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), p):Play() end
local function new(cls, props, parent)
local o = Instance.new(cls)
for k, v in pairs(props) do o[k] = v end
o.Parent = parent
return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, math.min(r or 3, 3)) }, o) end
local function grad(o, rot) return new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, T.acc2), ColorSequenceKeypoint.new(0.5, T.acc), ColorSequenceKeypoint.new(1, T.accD) }), Rotation = rot or 0 }, o) end
local function text(parent, t, props)
local p = { BackgroundTransparency = 1, Text = t, TextColor3 = T.txt, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }
for k, v in pairs(props or {}) do p[k] = v end
return new("TextLabel", p, parent)
end
local gui = new("ScreenGui", { Name = "GiannisPDLarp", ResetOnSpawn = false, DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
guiParent(gui)
local toastF = new("Frame", { Size = UDim2.fromOffset(250, 38), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 290, 1, -24), BackgroundColor3 = T.bg2, BorderSizePixel = 0 }, gui)
new("UIStroke", { Color = T.acc, Thickness = 1 }, toastF)
new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = T.acc, BorderSizePixel = 0 }, toastF)
local toastT = text(toastF, "", { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(14, 0) })
local toastTok = 0
local function toast(msg)
toastTok += 1
local my = toastTok
toastT.Text = "> " .. msg
tw(toastF, { Position = UDim2.new(1, -24, 1, -24) }, 0.3, Enum.EasingStyle.Back)
task.delay(1.8, function() if toastTok == my then tw(toastF, { Position = UDim2.new(1, 290, 1, -24) }, 0.25) end end)
end
local main = new("Frame", { Size = UDim2.fromOffset(700, 470), Position = UDim2.new(0.5, -350, 0.5, -235), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, gui)
new("UIGradient", { Color = ColorSequence.new(T.bg1, T.bg2), Rotation = 60 }, main)
local border = grad(new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1) }, main), 0)
local scale = new("UIScale", {}, main)
local function bracket(ax, ay)
local x, y = ax == 0 and 7 or -7, ay == 0 and 7 or -7
for _, d in ipairs({ { 18, 2 }, { 2, 18 } }) do
new("Frame", { Size = UDim2.fromOffset(d[1], d[2]), AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, x, ay, y), BackgroundColor3 = T.acc, BorderSizePixel = 0, ZIndex = 8 }, main)
end
end
bracket(0, 0) bracket(1, 0) bracket(0, 1) bracket(1, 1)
grad(new("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, main))
new("Frame", { Size = UDim2.new(0, 1, 1, -24), Position = UDim2.fromOffset(150, 0), BackgroundColor3 = T.accD, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4 }, main)
local glint = new("Frame", { Size = UDim2.fromOffset(120, 2), Position = UDim2.fromOffset(-120, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9 }, main)
new("UIGradient", { Color = ColorSequence.new(T.acc2), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, glint)
TS:Create(glint, TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Position = UDim2.fromOffset(700, 0) }):Play()
local side = new("Frame", { Size = UDim2.new(0, 150, 1, -24), BackgroundColor3 = T.side, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, main)
local logo = text(side, "GIANNIS PD LARP", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 14), Font = HEAD, TextSize = 14, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.new(1, 1, 1) }) grad(logo)
text(side, "// PROJECT DELTA", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 44), TextSize = 10, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", { Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 62), BackgroundColor3 = T.accD, BorderSizePixel = 0 }, side)
local tabBox = new("Frame", { Size = UDim2.new(1, -20, 1, -140), Position = UDim2.fromOffset(14, 70), BackgroundTransparency = 1 }, side)
new("UIListLayout", { Padding = UDim.new(0, 4) }, tabBox)
local ind = new("Frame", { Size = UDim2.fromOffset(3, 22), Position = UDim2.fromOffset(2, 76), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, side) grad(ind, 90)
local fpsT = text(side, "", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -56), TextSize = 11, TextColor3 = T.acc2, TextXAlignment = Enum.TextXAlignment.Center })
text(side, "DRAG TOP BAR TO MOVE", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -36), TextColor3 = T.sub, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Center })
local foot = new("Frame", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -24), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.2, BorderSizePixel = 0 }, main)
new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.accD, BorderSizePixel = 0 }, foot)
text(foot, "RSHIFT: MENU   RCTRL: FULLBRIGHT   RALT: NO FOG", { Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(160, 0), TextSize = 10, TextColor3 = T.sub })
local online = text(foot, "[ ONLINE ]", { Size = UDim2.fromOffset(100, 24), Position = UDim2.new(1, -110, 0, 0), TextSize = 11, TextColor3 = T.acc, TextXAlignment = Enum.TextXAlignment.Right })
loop(online, { TextTransparency = 0.7 }, 0.9)
local top = new("Frame", { Size = UDim2.new(1, -150, 0, 44), Position = UDim2.fromOffset(150, 0), BackgroundTransparency = 1 }, main)
local title = text(top, "", { Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(18, 0), Font = HEAD, TextSize = 14 })
local closeB = new("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -40, 0, 10), BackgroundColor3 = T.bg2, Text = "X", TextColor3 = T.acc, Font = FONT, TextSize = 14, AutoButtonColor = false }, top)
new("UIStroke", { Color = T.acc, Thickness = 1 }, closeB)
on(closeB.MouseEnter, function() tw(closeB, { BackgroundColor3 = T.acc, TextColor3 = Color3.new(1, 1, 1) }) end)
on(closeB.MouseLeave, function() tw(closeB, { BackgroundColor3 = T.bg2, TextColor3 = T.acc }) end)
do
local drag, d0, p0
on(top.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag, d0, p0 = true, i.Position, main.Position end end)
on(UIS.InputChanged, function(i) if drag and i.UserInputType == Enum.UserInputType.MouseMovement then local d = i.Position - d0 main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y) end end)
on(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end end)
end
local content = new("Frame", { Size = UDim2.new(1, -166, 1, -88), Position = UDim2.fromOffset(158, 52), BackgroundTransparency = 1 }, main)
local pages, tabs, cur = {}, {}, nil
local ORDER = { { "Visuals" }, { "Aim" }, { "Loot" }, { "Players" }, { "Misc" }, { "Debug" } }
local function newPage(name)
local s = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = T.acc, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, content)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, s)
pages[name] = s
return s
end
local function showTab(name)
cur = name title.Text = "// " .. name:upper()
for n, p in pairs(pages) do p.Visible = n == name end
local pg = pages[name]
pg.Position = UDim2.fromOffset(0, 14)
tw(pg, { Position = UDim2.fromOffset(0, 0) }, 0.22)
for i, o in ipairs(ORDER) do
local b, act = tabs[o[1]], o[1] == name
tw(b, { BackgroundTransparency = act and 0.78 or 1 })
b.TextColor3 = act and Color3.new(1, 1, 1) or T.sub
if act then tw(ind, { Position = UDim2.fromOffset(2, 70 + (i - 1) * 38 + 6) }, 0.22, Enum.EasingStyle.Back) end
end
end
local function row(pg, h, btn)
local p = { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.row, BorderSizePixel = 0 }
if btn then p.AutoButtonColor, p.Text = false, "" end
local r = new(btn and "TextButton" or "Frame", p, pg)
round(r)
local st = new("UIStroke", { Color = T.accD, Transparency = 0.6, Thickness = 1 }, r)
new("Frame", { Name = "Bar", Size = UDim2.new(0, 2, 1, -12), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = T.off, BorderSizePixel = 0 }, r)
on(r.MouseEnter, function() tw(r, { BackgroundColor3 = Color3.fromRGB(32, 14, 18) }) tw(st, { Transparency = 0.1 }) end)
on(r.MouseLeave, function() tw(r, { BackgroundColor3 = T.row }) tw(st, { Transparency = 0.6 }) end)
return r
end
local B = {}
function B.head(pg, t)
local f = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, pg)
text(f, "// " .. t:upper(), { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(4, 4), TextColor3 = T.acc, TextSize = 11 })
local ln = new("Frame", { Size = UDim2.new(1, -8, 0, 1), Position = UDim2.new(0, 4, 1, -2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, f)
local g = grad(ln) g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
end
function B.toggle(pg, t, k, cb)
local r = row(pg, 36, true)
local bar = r.Bar
text(r, t, { Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(14, 0) })
local pill = new("Frame", { Size = UDim2.fromOffset(46, 18), Position = UDim2.new(1, -58, 0.5, -9), BackgroundColor3 = T.off, BorderSizePixel = 0 }, r) round(pill, 2)
local lbl = text(pill, "OFF", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 11, TextColor3 = T.sub })
local function draw(anim)
local o = C[k]
lbl.Text, lbl.TextColor3 = o and "ON" or "OFF", o and Color3.new(1, 1, 1) or T.sub
local col = o and T.acc or T.off
if anim then tw(pill, { BackgroundColor3 = col }) tw(bar, { BackgroundColor3 = col }) else pill.BackgroundColor3, bar.BackgroundColor3 = col, col end
end
draw()
on(r.MouseButton1Click, function() C[k] = not C[k] draw(true) toast(t .. ": " .. (C[k] and "ON" or "OFF")) if cb then cb(C[k]) end end)
end
function B.slider(pg, t, k, mn, mx, st)
local r = row(pg, 52)
r.Bar.BackgroundColor3 = T.acc
text(r, t, { Size = UDim2.new(1, -120, 0, 24), Position = UDim2.fromOffset(14, 4) })
local val = text(r, "", { Size = UDim2.fromOffset(100, 24), Position = UDim2.new(1, -110, 0, 4), TextColor3 = T.acc2, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right })
local tr = new("Frame", { Size = UDim2.new(1, -28, 0, 4), Position = UDim2.new(0, 14, 1, -15), BackgroundColor3 = T.off, BorderSizePixel = 0 }, r)
local fill = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, tr) grad(fill)
local knob = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, tr)
new("UIStroke", { Color = T.acc, Thickness = 2 }, knob)
local function set(v)
v = math.clamp(math.floor(v / st + 0.5) * st, mn, mx)
local ratio = (v - mn) / (mx - mn)
C[k] = v fill.Size = UDim2.fromScale(ratio, 1) knob.Position = UDim2.fromScale(ratio, 0.5) val.Text = "[ " .. tostring(math.floor(v * 100 + 0.5) / 100) .. " ]"
end
set(C[k])
local drag
local function at(x) set(mn + (mx - mn) * math.clamp((x - tr.AbsolutePosition.X) / math.max(tr.AbsoluteSize.X, 1), 0, 1)) end
on(r.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = true at(i.Position.X) tw(knob, { Size = UDim2.fromOffset(14, 14) }, 0.1) end end)
on(UIS.InputChanged, function(i) if drag and i.UserInputType == Enum.UserInputType.MouseMovement then at(i.Position.X) end end)
on(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 and drag then drag = false tw(knob, { Size = UDim2.fromOffset(10, 10) }, 0.1) end end)
end
function B.cycle(pg, t, k, opts)
local r = row(pg, 36, true)
r.Bar.BackgroundColor3 = T.acc
text(r, t, { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(14, 0) })
local chip = new("Frame", { Size = UDim2.fromOffset(96, 20), Position = UDim2.new(1, -108, 0.5, -10), BackgroundColor3 = T.bg2, BorderSizePixel = 0 }, r)
new("UIStroke", { Color = T.accD, Thickness = 1 }, chip)
local v = text(chip, "< " .. C[k] .. " >", { Size = UDim2.fromScale(1, 1), TextColor3 = T.acc2, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center })
on(r.MouseButton1Click, function() C[k] = opts[(table.find(opts, C[k]) or 0) % #opts + 1] v.Text = "< " .. C[k] .. " >" toast(t .. ": " .. C[k]) end)
end
function B.color(pg, t, k)
local r = row(pg, 36)
text(r, t, { Size = UDim2.new(0, 150, 1, 0), Position = UDim2.fromOffset(14, 0) })
local h = new("Frame", { Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(160, 0), BackgroundTransparency = 1 }, r)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }, h)
for _, c in ipairs({ Color3.new(1, 1, 1), Color3.fromRGB(255, 50, 60), Color3.fromRGB(80, 230, 120), Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 220, 70), Color3.fromRGB(200, 100, 255), Color3.fromRGB(255, 150, 40) }) do
local b = new("TextButton", { Size = UDim2.fromOffset(18, 18), BackgroundColor3 = c, Text = "", AutoButtonColor = false }, h)
local st = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 1 }, b)
on(b.MouseEnter, function() tw(b, { Size = UDim2.fromOffset(22, 22) }, 0.1) end)
on(b.MouseLeave, function() tw(b, { Size = UDim2.fromOffset(18, 18) }, 0.1) end)
on(b.MouseButton1Click, function() C[k] = c st.Transparency = 0 tw(st, { Transparency = 1 }, 0.5) end)
end
end
function B.button(pg, t, _, cb)
local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = T.bg2, Text = t:upper(), TextColor3 = T.acc, Font = FONT, TextSize = 13, AutoButtonColor = false }, pg)
round(b) new("UIStroke", { Color = T.acc, Thickness = 1 }, b)
on(b.MouseEnter, function() tw(b, { BackgroundColor3 = T.acc, TextColor3 = Color3.new(1, 1, 1) }) end)
on(b.MouseLeave, function() tw(b, { BackgroundColor3 = T.bg2, TextColor3 = T.acc }) end)
on(b.MouseButton1Click, cb)
return b
end
local PARTS = { "Head", "Torso", "Root" }
local spec = {
Visuals = {
{ "head", "Skeleton ESP" }, { "toggle", "ESP Enabled", "Enabled" }, { "toggle", "Skeleton", "Skeleton" }, { "toggle", "Names", "Names" }, { "toggle", "Health", "Health" },
{ "toggle", "Distance (studs)", "Distance" }, { "toggle", "Hide Teammates", "TeamCheck" }, { "toggle", "Different Color Behind Walls", "WallCheck" },
{ "color", "Skeleton Color", "Color" }, { "color", "Behind Wall Color", "WallColor" }, { "slider", "Line Thickness", "Thickness", 1, 5, 0.5 },
{ "slider", "Max View Distance (studs)", "MaxDist", 100, 10000, 50 },
{ "head", "Gear Check (kitted)" }, { "toggle", "Gear Check", "GearESP" }, { "toggle", "Show Held Item", "ShowHeld" }, { "toggle", "Show Worn Gear Names", "GearShowAll" }, { "color", "Kitted Color", "GearColor" }, { "slider", "Gear Check Range (studs)", "GearDist", 25, 1500, 25 },
{ "head", "AI Highlight ESP" }, { "toggle", "AI Highlight", "AI" }, { "toggle", "AI Name", "AIName" }, { "toggle", "AI Health", "AIHealth" }, { "toggle", "AI Distance", "AIDistance" },
{ "color", "AI Color", "AIColor" }, { "slider", "Fill Transparency", "AIFill", 0, 1, 0.05 }, { "slider", "AI View Distance (studs)", "AIDist", 100, 10000, 50 },
},
Aim = {
{ "head", "Aimbot" }, { "toggle", "Aimbot", "Aimbot" }, { "cycle", "Active When", "AimMode", { "RMB", "Always" } }, { "slider", "Smoothness (1 = snap)", "AimSmooth", 1, 30, 1 },
{ "slider", "Aimbot FOV (px)", "AimFOV", 20, 800, 10 }, { "cycle", "Aim Part", "AimPart", PARTS },
{ "head", "Silent Aim" }, { "toggle", "Silent Aim", "Silent", function(v) if v then installHooks() end end }, { "slider", "Silent FOV (px)", "SFOV", 20, 800, 10 },
{ "slider", "Hit Chance (%)", "SChance", 1, 100, 1 }, { "cycle", "Silent Part", "SPart", PARTS }, { "toggle", "Redirect Camera Rays", "SCam" },
{ "head", "FOV Circles" }, { "toggle", "Show FOV Circles", "ShowFOV" }, { "slider", "Circle Thickness", "CircleThick", 1, 6, 0.5 }, { "slider", "Circle Transparency", "CircleAlpha", 0, 0.9, 0.05 },
{ "color", "Aimbot Circle Color", "AimCircle" }, { "color", "Silent Circle Color", "SilentCircle" },
{ "head", "Targeting" }, { "toggle", "Target AI", "TargetAI" }, { "toggle", "Never Aim At Friends", "SkipFriends" }, { "toggle", "Visible Only", "Wall" },
},
Loot = {
{ "head", "Loot ESP" }, { "toggle", "Key ESP", "KeyESP" }, { "toggle", "Crate / Container ESP", "CrateESP" }, { "toggle", "Item ESP (pickups)", "ItemESP" },
{ "slider", "Loot View Distance (studs)", "LootDist", 50, 10000, 50 },
{ "color", "Key Color", "KeyColor" }, { "color", "Crate Color", "CrateColor" }, { "color", "Item Color", "ItemColor" }, { "color", "Tracked Item Color", "WatchColor" },
},
Misc = {
{ "head", "World" }, { "toggle", "Fullbright", "Fullbright" }, { "toggle", "No Fog", "NoFog" },
{ "head", "Script" }, { "button", "Unload everything", nil, function() getgenv().SkeletonESP.Unload() end },
},
}
for ti, o in ipairs(ORDER) do
local name = o[1]
local pg = newPage(name)
for _, s in ipairs(spec[name] or {}) do B[s[1]](pg, table.unpack(s, 2, 7)) end
local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.acc, BackgroundTransparency = 1, Text = ("  %02d   %s"):format(ti, name:upper()), TextColor3 = T.sub, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false }, tabBox)
round(b, 9) tabs[name] = b
on(b.MouseEnter, function() if cur ~= name then tw(b, { BackgroundTransparency = 0.92 }) end end)
on(b.MouseLeave, function() if cur ~= name then tw(b, { BackgroundTransparency = 1 }) end end)
on(b.MouseButton1Click, function() showTab(name) end)
end
do
local pg = pages.Loot
B.head(pg, "Search & track an item")
local sr = row(pg, 42)
local sb = new("TextBox", { Size = UDim2.new(1, -108, 0, 28), Position = UDim2.fromOffset(8, 7), BackgroundColor3 = T.bg2, Text = "", PlaceholderText = "type an item / crate name, e.g. keycard", PlaceholderColor3 = T.sub, TextColor3 = T.txt, Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, sr)
round(sb, 8) new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, sb)
local go = new("TextButton", { Size = UDim2.fromOffset(84, 28), Position = UDim2.new(1, -92, 0, 7), BackgroundColor3 = Color3.new(1, 1, 1), Text = "Search", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false }, sr)
round(go, 8) grad(go, 20)
local stat = text(pg, "Searches everything loaded around you. Items far away may not be loaded yet.", { Size = UDim2.new(1, 0, 0, 30), TextColor3 = T.sub, TextSize = 11, TextWrapped = true })
local resBox = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, pg)
new("UIListLayout", { Padding = UDim.new(0, 5) }, resBox)
B.head(pg, "Tracked (always shown)")
local trBox = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, pg)
new("UIListLayout", { Padding = UDim.new(0, 5) }, trBox)
local lastRes, renderRes
local function renderTracked()
for _, x in ipairs(trBox:GetChildren()) do if x:IsA("Frame") then x:Destroy() end end
local any = false
for k, disp in pairs(watch) do
any = true
local r = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.row, BorderSizePixel = 0 }, trBox) round(r, 8)
text(r, "★ " .. disp, { Size = UDim2.new(1, -50, 1, 0), Position = UDim2.fromOffset(12, 0), TextColor3 = T.acc2 })
local x = new("TextButton", { Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -34, 0.5, -11), BackgroundColor3 = Color3.fromRGB(190, 60, 80), Text = "x", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false }, r) round(x, 6)
on(x.MouseButton1Click, function()
setWatch({ name = disp, list = {} }, false)
renderTracked() if lastRes then renderRes(lastRes) end
end)
end
if not any then local e = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 }, trBox) text(e, "Nothing tracked yet.", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(6, 0), TextColor3 = T.sub, TextSize = 11 }) end
end
function renderRes(res)
lastRes = res
for _, x in ipairs(resBox:GetChildren()) do if x:IsA("Frame") then x:Destroy() end end
local arr = {}
for _, r in pairs(res) do arr[#arr + 1] = r end
table.sort(arr, function(a, b) if a.count ~= b.count then return a.count > b.count end return a.name < b.name end)
stat.Text = #arr == 0 and "No matches around you. It may not be loaded yet, so move closer and search again." or ("%d matching names. Press Track to light them up."):format(#arr)
for i = 1, math.min(#arr, 40) do
local r = arr[i]
local f = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.row, BorderSizePixel = 0 }, resBox) round(f, 8)
text(f, ("%s   x%d"):format(r.name, r.count), { Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(12, 0), TextTruncate = Enum.TextTruncate.AtEnd })
local tracking = watch[r.name:lower()] ~= nil
local b = new("TextButton", { Size = UDim2.fromOffset(78, 24), Position = UDim2.new(1, -86, 0.5, -12), BackgroundColor3 = tracking and T.good or T.accD, Text = tracking and "Tracking" or "Track", TextColor3 = tracking and Color3.new(0, 0, 0) or Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false }, f) round(b, 7)
on(b.MouseButton1Click, function()
local now = watch[r.name:lower()] == nil
setWatch(r, now)
toast((now and "Tracking " or "Stopped ") .. r.name)
renderRes(res) renderTracked()
end)
end
end
local function doSearch()
if searching then return end
stat.Text = "Searching..."
runSearch(sb.Text, function(res) pcall(renderRes, res) end)
end
on(go.MouseButton1Click, doSearch)
on(sb.FocusLost, function(enter) if enter then doSearch() end end)
renderTracked()
end
pages.Players:Destroy()
local pp = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content) pages.Players = pp
local function panel(x, w)
local f = new("ScrollingFrame", { Size = UDim2.new(0, w, 1, -4), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = T.panel, BackgroundTransparency = 0.1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pp)
round(f, 12) new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, f)
new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.94 }, f)
return f
end
local plist, grid = panel(0, 136), panel(144, 370)
new("UIListLayout", { Padding = UDim.new(0, 5) }, plist)
new("UIGridLayout", { CellSize = UDim2.fromOffset(78, 94), CellPadding = UDim2.fromOffset(7, 7) }, grid)
local selected, lastSig
local function clear(c) for _, x in ipairs(c:GetChildren()) do if not x:IsA("UIListLayout") and not x:IsA("UIGridLayout") and not x:IsA("UIPadding") then x:Destroy() end end end
local function viewport(box, it)
local clone = it:Clone()
if not clone then return false end
local m = new("Model", {}) clone.Parent = m
local lo, hi
for _, d in ipairs(m:GetDescendants()) do
if d:IsA("BasePart") then
d.Anchored = true
local h, p = d.Size / 2, d.Position
lo, hi = lo and lo:Min(p - h) or p - h, hi and hi:Max(p + h) or p + h
elseif d:IsA("LuaSourceContainer") then d:Destroy() end
end
if not lo then m:Destroy() return false end
local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, box)
m.Parent = vp
local cam = new("Camera", {}, vp) vp.CurrentCamera = cam
local c = (lo + hi) / 2
cam.CFrame = CFrame.lookAt(c + Vector3.new(1, 0.7, 1).Unit * math.max((hi - lo).Magnitude, 0.5) * 1.4, c)
return true
end
local function card(entry_)
local it = entry_.i
local f = new("Frame", { BackgroundColor3 = T.row, BorderSizePixel = 0 }, grid) round(f, 10)
new("UIStroke", { Color = entry_.tag == "held" and T.good or Color3.new(1, 1, 1), Transparency = entry_.tag == "held" and 0.2 or 0.94, Thickness = 1.5 }, f)
local box = new("Frame", { Size = UDim2.fromOffset(66, 64), Position = UDim2.fromOffset(6, 5), BackgroundColor3 = T.bg2, BorderSizePixel = 0 }, f) round(box, 8)
local img = findIcon(it)
if img then new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit }, box)
else
local ok, made = pcall(viewport, box, it)
if not (ok and made) then grad(text(box, it.Name:sub(1, 2):upper(), { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })) end
end
local name = it.Name
if it:IsA("NumberValue") or it:IsA("IntValue") then name = name .. " x" .. tostring(it.Value) end
text(f, name, { Size = UDim2.new(1, -6, 0, 22), Position = UDim2.fromOffset(3, 70), TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = entry_.tag == "held" and T.good or T.txt })
end
local function refreshInv(force)
if not selected or not selected.Parent then
if lastSig ~= "none" then clear(grid) lastSig = "none" text(grid, "Pick a player on the left", { Size = UDim2.fromOffset(220, 30), TextColor3 = T.sub }) end
return
end
local items, sig = getItems(selected), { selected.Name }
for _, e in ipairs(items) do sig[#sig + 1] = e.i.Name .. (e.tag or "") end
sig = table.concat(sig, "|")
if sig == lastSig and not force then return end
lastSig = sig
clear(grid)
if #items == 0 then text(grid, "No items found.\nUse Debug > Dump.", { Size = UDim2.fromOffset(200, 40), TextColor3 = T.sub, TextWrapped = true }) return end
for _, e in ipairs(items) do pcall(card, e) end
end
local function rebuildPlayers()
clear(plist)
for _, p in ipairs(Players:GetPlayers()) do
if p ~= LP then
local sel = p == selected
local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = sel and T.acc or T.row, Text = "  " .. p.Name, TextColor3 = friendly(p) and C.FriendColor or T.txt, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false }, plist)
round(b, 8)
on(b.MouseEnter, function() if p ~= selected then tw(b, { BackgroundColor3 = Color3.fromRGB(40, 16, 21) }) end end)
on(b.MouseLeave, function() if p ~= selected then tw(b, { BackgroundColor3 = T.row }) end end)
on(b.MouseButton1Click, function() selected = p rebuildPlayers() refreshInv(true) end)
on(b.MouseButton2Click, function()
local at
for i, n in ipairs(C.FriendNames) do if n:lower() == p.Name:lower() then at = i end end
if at then table.remove(C.FriendNames, at) else C.FriendNames[#C.FriendNames + 1] = p.Name end
toast((at and "Unmarked " or "Friend: ") .. p.Name)
rebuildPlayers()
end)
end
end
end
on(Players.PlayerAdded, rebuildPlayers)
on(Players.PlayerRemoving, function(p) if p == selected then selected = nil end task.defer(rebuildPlayers) end)
rebuildPlayers()
local dbg = pages.Debug
local status = text(dbg, "", { Size = UDim2.new(1, 0, 0, 130), BackgroundTransparency = 0, BackgroundColor3 = T.row, Font = Enum.Font.Code, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 1 })
round(status) new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 8) }, status)
local function statusText()
local n, withChar, aiN, calls = 0, 0, 0, {}
for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then n += 1 if getChar(p) then withChar += 1 end end end
for _ in pairs(ai) do aiN += 1 end
for k, v in pairs(stats.calls) do calls[#calls + 1] = k .. "=" .. v end
table.sort(calls)
return ("Players: %d (characters found: %d)\nAI tracked: %d\nSilent target: %s\nHooks: %s\nRaycasts seen: %d  redirected: %d\nMouse reads: %d  Camera rays: %d\nCalls seen: %s"):format(
n, withChar, aiN, silentTarget and silentTarget:GetFullName() or "none", tostring(hooked), stats.rays, stats.redirected, stats.mouse, stats.cam,
#calls > 0 and table.concat({ table.unpack(calls, 1, 10) }, ", ") or "(enable Silent Aim first)")
end
local box = new("TextBox", { Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = T.row, Text = "Press the button, then copy this text.", TextColor3 = T.sub, Font = Enum.Font.Code, TextSize = 11, TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 3 }, dbg)
round(box) new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 8) }, box)
local function names(i, n) local t = {} for k, c in ipairs(i:GetChildren()) do if k > n then t[#t + 1] = "..." break end t[#t + 1] = c.Name .. "(" .. c.ClassName .. ")" end return table.concat(t, ", ") end
B.button(dbg, "Dump game info (clipboard + box below)", nil, function()
local o, me = {}, getChar(LP)
o[#o + 1] = ("Place %s | executor %s | Drawing %s getgc %s hook %s"):format(G.PlaceId, tostring(identifyexecutor and identifyexecutor() or "?"), tostring(hasDraw), tostring(getgc ~= nil), tostring(canHook))
o[#o + 1] = "workspace: " .. names(workspace, 50)
o[#o + 1] = "my char: " .. (me and me:GetFullName() .. " -> " .. names(me, 40) or "none")
o[#o + 1] = "ReplicatedStorage: " .. names(G:GetService("ReplicatedStorage"), 40)
if selected then
local c, s = getChar(selected), storage(selected)
o[#o + 1] = "selected " .. selected.Name .. ": char " .. (c and c:GetFullName() .. " -> " .. names(c, 40) or "none")
o[#o + 1] = "storage: " .. (s and s:GetFullName() .. " -> " .. names(s, 30) or "none")
for _, e in ipairs(getItems(selected)) do o[#o + 1] = "item: " .. e.i:GetFullName() .. " (" .. e.i.ClassName .. ") icon=" .. tostring(findIcon(e.i)) end
end
local k = 0
for m in pairs(ai) do k += 1 if k <= 5 then o[#o + 1] = "AI: " .. m:GetFullName() .. " -> " .. names(m, 12) end end
o[#o + 1] = statusText()
local s = table.concat(o, "\n")
pcall(print, s) if setclipboard then pcall(setclipboard, s) end
box.Text, box.TextColor3 = s, T.txt
toast("Dump copied")
end).LayoutOrder = 2
local open = true
local function setOpen(v)
open = v
if v then main.Visible, scale.Scale = true, 0.9 tw(scale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
else tw(scale, { Scale = 0.9 }, 0.12) task.delay(0.12, function() if not open then main.Visible = false end end) end
end
on(closeB.MouseButton1Click, function() setOpen(false) end)
on(UIS.InputBegan, function(i)
if UIS:GetFocusedTextBox() then return end
if i.KeyCode == C.Key then setOpen(not open)
elseif i.KeyCode == C.FullbrightKey then C.Fullbright = not C.Fullbright toast("Fullbright: " .. (C.Fullbright and "On" or "Off"))
elseif i.KeyCode == C.FogKey then C.NoFog = not C.NoFog toast("No Fog: " .. (C.NoFog and "On" or "Off")) end
end)
local fps = 60
on(RS.Heartbeat, function(dt)
fps += (1 / math.max(dt, 1e-3) - fps) * 0.05
if main.Visible then border.Rotation = (border.Rotation + dt * 45) % 360 end
end)
task.spawn(function()
while alive do
if main.Visible then
fpsT.Text = ("%d FPS"):format(math.floor(fps + 0.5))
if cur == "Players" then pcall(refreshInv) elseif cur == "Debug" then pcall(function() status.Text = statusText() end) end
end
task.wait(1)
end
end)
showTab("Visuals") setOpen(true)
if C.Persist and queue_on_teleport and isfile and isfile(C.ScriptFile) then
pcall(queue_on_teleport, ('local f = readfile("%s") if f then loadstring(f)() end'):format(C.ScriptFile))
end
getgenv().SkeletonESP = {
Config = C,
Unload = function()
alive = false
C.Fullbright, C.NoFog = false, false
pcall(lighting)
pcall(function() RS:UnbindFromRenderStep("SkeletonAim") end)
for _, c in ipairs(conns) do c:Disconnect() end
for _, e in pairs(esp) do for _, l in ipairs(e.lines) do kill(l) end end
for _, o in ipairs({ folder, fovGui, gui }) do pcall(function() o:Destroy() end) end
getgenv().SkeletonESP = nil
end,
}
