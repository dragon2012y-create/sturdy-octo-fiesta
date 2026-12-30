--// DRAGON HUB v1.1 — "Dragon Tiles" edition (UI เขียนเองทั้งหมด ไม่ใช้ไลบรารี)
--// แนวคิด: การ์ดสี่เหลี่ยมมนขนาดเท่ากัน เรียงเป็นตาราง 3 คอลัมน์ ไม่มีแถวรก ๆ
--//   เปิดฟังก์ชัน = การ์ดนั้นเรืองแดง / แถบแท็บแบบแคปซูลเลื่อนได้ / กรอบแสงวิ่งรอบหน้าต่าง

local LOGO_URL  = "https://raw.githubusercontent.com/dragon2012y-create/effective-funicular/refs/heads/main/file_00000000a6049211a704ea35deee5948.png"
local LOGO_FILE = "DragonHub_logo_square.png"
local GUI_NAME  = "DragonHubSquare"

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Stats        = game:GetService("Stats")
local LocalPlayer  = Players.LocalPlayer

-- รันซ้ำ = ลบตัวเก่าก่อน
if getgenv and getgenv().DragonSquareUnload then pcall(getgenv().DragonSquareUnload) end
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function()
    local old = parentGui:FindFirstChild(GUI_NAME)
    if old then old:Destroy() end
end)

----------------------------------------------------------------
-- สี / ตัวช่วยสร้าง UI
----------------------------------------------------------------
local C = {
    bg     = Color3.fromRGB(11, 11, 14),
    panel2 = Color3.fromRGB(26, 26, 32),
    line   = Color3.fromRGB(38, 38, 46),
    lineHi = Color3.fromRGB(64, 64, 76),
    red    = Color3.fromRGB(232, 52, 60),
    redHot = Color3.fromRGB(255, 92, 98),
    redDeep= Color3.fromRGB(150, 24, 32),
    redDim = Color3.fromRGB(40, 18, 21),
    text   = Color3.fromRGB(240, 240, 246),
    sub    = Color3.fromRGB(150, 150, 164),
    mute   = Color3.fromRGB(96, 96, 110),
    green  = Color3.fromRGB(86, 200, 125),
}
local BOLD, MED = Enum.Font.GothamBold, Enum.Font.GothamMedium
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local function new(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, ch in ipairs(kids or {}) do ch.Parent = o end
    if parent then o.Parent = parent end
    return o
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function stroke(color, thick, trans)
    return new("UIStroke", {
        Color = color, Thickness = thick or 1, Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function text(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextColor3 = color or C.text, Font = font or MED,
        TextSize = size or 15, TextXAlignment = align or LEFT, TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent,
    })
end

-- เฟดโปร่งใสด้วย UIGradient (0 = ทึบ, 1 = โปร่ง)
local function fadeGrad(frame, a, b, rot)
    return new("UIGradient", { Rotation = rot or 0, Transparency = NumberSequence.new(a, b), Parent = frame })
end

-- โหลดรูปจากลิงก์ -> เซฟเป็นไฟล์ -> ใช้ซ้ำ (ต้องมี writefile / getcustomasset)
local function getImage(url, file)
    local ok, asset = pcall(function()
        if not (isfile and isfile(file)) then writefile(file, game:HttpGet(url)) end
        return (getcustomasset or getsynasset)(file)
    end)
    if ok and asset and asset ~= "" then return asset end
    return nil
end

----------------------------------------------------------------
-- หน้าต่างหลัก
----------------------------------------------------------------
local W, H = 720, 410
local HEADER, TILE_H = 60, 156

local Gui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, DisplayOrder = 999, Parent = parentGui,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(Gui) end end)

local Window = new("Frame", {
    Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = Gui,
})
local scaleObj = new("UIScale", { Parent = Window })
local popV = new("NumberValue", { Value = 1 })

-- แสงเรืองรอบหน้าต่าง 2 ชั้น (หายใจเข้าออก)
local glowA = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W + 8, H + 8),
    BackgroundTransparency = 1, Parent = Window,
}, { corner(23) })
local glowAS = stroke(C.red, 2, 0.82); glowAS.Parent = glowA
local glowB = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W + 22, H + 22),
    BackgroundTransparency = 1, Parent = Window,
}, { corner(30) })
local glowBS = stroke(C.red, 6, 0.94); glowBS.Parent = glowB

local Body = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Parent = Window,
}, {
    corner(18),
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(20, 15, 18), Color3.fromRGB(9, 9, 12)) }),
})
-- ขอบหน้าต่าง: ไล่สีแดง-ดำ หมุนวนช้าๆ
local edge = stroke(Color3.new(1, 1, 1), 1.5); edge.Parent = Body
local edgeGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.redHot), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(44, 30, 34)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(44, 30, 34)), ColorSequenceKeypoint.new(1, C.redHot),
    }),
    Parent = edge,
})

-- ปรับสเกลให้พอดีจอ + ซูมตอนเปิด/ปิด
local userScale, baseScale = 1, 1
local function applyScale() scaleObj.Scale = baseScale * userScale * popV.Value end
local function fitScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    baseScale = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 24) / H), 0.4, 1)
    applyScale()
end
connect(popV:GetPropertyChangedSignal("Value"), applyScale)
fitScale()
if workspace.CurrentCamera then connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitScale) end

----------------------------------------------------------------
-- ลากย้าย (ไม่ลากถ้ายังไม่ขยับเกิน 6 พิกเซล = นับเป็นการแตะ)
----------------------------------------------------------------
local locked = false
local function makeDraggable(handle, target, onTap, canDrag)
    local dragging, moved, startMouse, startPos = false, false, nil, nil
    connect(handle.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, moved = true, false
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
        startPos = target.Position
    end)
    connect(UIS.InputChanged, function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        if not moved and d.Magnitude < 6 then return end
        if canDrag and not canDrag() then return end
        moved = true
        local vp = workspace.CurrentCamera.ViewportSize
        target.Position = UDim2.fromScale(
            math.clamp(startPos.X.Scale + d.X / vp.X, 0.04, 0.96),
            math.clamp(startPos.Y.Scale + d.Y / vp.Y, 0.04, 0.96))
    end)
    connect(UIS.InputEnded, function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = false
        if not moved and onTap then onTap() end
    end)
end

----------------------------------------------------------------
-- โลโก้ (รูปจากลิงก์ ถ้าโหลดไม่ได้ใช้ตัว D สำรอง)
----------------------------------------------------------------
local logoImgs = {}
local function makeLogo(parent, size, x, y, radius, ring)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0, ClipsDescendants = true, Parent = parent,
    }, { corner(radius) })
    if ring then local s = stroke(C.red, ring); s.Parent = f end
    new("TextLabel", {
        Text = "D", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = C.redHot,
        Font = Enum.Font.GothamBlack, TextSize = math.floor(size * 0.6), Parent = f,
    })
    local im = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 2, Parent = f })
    table.insert(logoImgs, im)
    return f
end

----------------------------------------------------------------
-- ส่วนหัว: โลโก้ + ชื่อ / แท็บแคปซูล / FPS-PING / ย่อ-ปิด
----------------------------------------------------------------
local Header = new("TextButton", {
    Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, Parent = Body,
})
-- เส้นแสงบนสุด + แสงวิ่ง
local topLine = new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 3, Parent = Body })
fadeGrad(topLine, 0, 1, 0)
local shine = new("Frame", {
    Position = UDim2.fromOffset(-120, 0), Size = UDim2.fromOffset(120, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = Body,
})
new("UIGradient", {
    Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }),
    Parent = shine,
})
-- เส้นคั่นใต้หัว
local hLine = new("Frame", { Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BorderSizePixel = 0, Parent = Body })
fadeGrad(hLine, 1, 0, 0).Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1),
})

makeLogo(Header, 38, 16, 11, 11, 1.5)
new("TextLabel", {
    Text = 'DRAGON <font color="rgb(255,82,90)">HUB</font>', RichText = true, Position = UDim2.fromOffset(64, 11), Size = UDim2.fromOffset(150, 22),
    BackgroundTransparency = 1, TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, Parent = Header,
})
text(Header, "Dragon Tiles  v1.1", 64, 33, 150, 16, 11, C.mute, MED)

-- แท็บแคปซูล (ไฮไลต์เลื่อนไปมา)
local SEG, TAB_COUNT = 96, 7
local seg = new("ScrollingFrame", {   -- ปัดซ้าย/ขวาเพื่อดูแท็บที่เหลือ
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 13), Size = UDim2.fromOffset(SEG * 3 + 8, 34),
    CanvasSize = UDim2.fromOffset(SEG * TAB_COUNT + 8, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
    BackgroundColor3 = Color3.fromRGB(17, 17, 22), BorderSizePixel = 0, ZIndex = 5, Parent = Body,
}, { corner(17), stroke(C.line, 1) })
local pill = new("Frame", {
    Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(SEG, 26), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = seg,
}, { corner(13), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.redHot, C.redDeep) }) })
local tabBtns = {}
local function addSegTab(key, label, idx)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, BackgroundTransparency = 1, Font = BOLD, TextSize = 14, TextColor3 = C.sub,
        Position = UDim2.fromOffset(4 + (idx - 1) * SEG, 4), Size = UDim2.fromOffset(SEG, 26), ZIndex = 6, Parent = seg,
    })
    tabBtns[key] = { btn = b, idx = idx }
    return b
end

-- FPS / PING + ปุ่มย่อ / ปิด
local function roundBtn(xFromRight, label, hoverColor)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 22, TextColor3 = C.sub,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -xFromRight, 0, 15), Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Color3.fromRGB(20, 20, 26), BorderSizePixel = 0, ZIndex = 6, Parent = Body,
    }, { corner(15), stroke(C.line, 1) })
    connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundColor3 = hoverColor, TextColor3 = Color3.new(1, 1, 1) }) end)
    connect(b.MouseLeave, function() tween(b, 0.18, { BackgroundColor3 = Color3.fromRGB(20, 20, 26), TextColor3 = C.sub }) end)
    return b
end
local btnClose = roundBtn(16, "×", C.redDeep)
local statTx = new("TextLabel", {
    Text = "FPS --   PING --", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 15), Size = UDim2.fromOffset(150, 30),
    BackgroundTransparency = 1, TextColor3 = C.mute, Font = BOLD, TextSize = 11, TextXAlignment = RIGHT, Parent = Body,
})

----------------------------------------------------------------
-- หน้า + การ์ด
----------------------------------------------------------------
local pages = {}
local function newPage(key)
    local f = new("ScrollingFrame", {   -- เลื่อนขึ้น/ลงได้ ขนาดหน้าต่างเท่าเดิม
        Position = UDim2.fromOffset(13, HEADER + 11), Size = UDim2.new(1, -26, 1, -(HEADER + 24)),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = Body,
        CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.red,
    }, {
        new("UIPadding", { PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 1) }),
        new("UIGridLayout", {
            CellSize = UDim2.new(1 / 3, -10, 0, TILE_H), CellPadding = UDim2.fromOffset(12, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    })
    pages[key] = { frame = f, n = 0 }
    return pages[key]
end

local currentPage
local function showPage(key)
    for k, p in pairs(pages) do p.frame.Visible = (k == key) end
    local tb = tabBtns[key]
    tween(pill, 0.28, { Position = UDim2.fromOffset(4 + (tb.idx - 1) * SEG, 4) })
    for k, t in pairs(tabBtns) do tween(t.btn, 0.2, { TextColor3 = (k == key) and Color3.new(1, 1, 1) or C.sub }) end
    local f = pages[key].frame
    f.Position = UDim2.fromOffset(13, HEADER + 21)
    tween(f, 0.3, { Position = UDim2.fromOffset(13, HEADER + 11) })
    currentPage = key
end

-- การ์ดพื้นฐาน: ป้ายรหัส / สถานะ ON-OFF / ชื่อ / คำอธิบาย (ใส่ตัวควบคุมด้านล่างต่อ)
local function newTile(page, code, title, desc)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 26, 32), Color3.fromRGB(15, 15, 19)) }),
    })
    local st = stroke(C.line, 1); st.Parent = f
    local wash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f }, { corner(14) })
    fadeGrad(wash, 0.72, 1, 40)

    local badge = new("Frame", {
        Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Color3.fromRGB(10, 10, 13), BorderSizePixel = 0, Parent = f,
    }, { corner(11), stroke(C.lineHi, 1) })
    local badgeS = badge:FindFirstChildOfClass("UIStroke")
    local badgeT = text(badge, code, 0, 0, 38, 38, 13, C.sub, BOLD, CENTER)
    local stateT = new("TextLabel", {
        Text = "OFF", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 24), Size = UDim2.fromOffset(60, 16),
        BackgroundTransparency = 1, TextColor3 = C.mute, Font = BOLD, TextSize = 12, TextXAlignment = RIGHT, Parent = f,
    })
    local titleT = new("TextLabel", {
        Text = title, Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    new("TextLabel", {
        Text = desc, Position = UDim2.fromOffset(14, 87), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1,
        TextColor3 = C.sub, Font = MED, TextSize = 12, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })

    local t = { frame = f }
    function t.visual(v)
        tween(st, 0.2, { Color = v and C.red or C.line })
        tween(wash, 0.28, { BackgroundTransparency = v and 0 or 1 })
        tween(badge, 0.2, { BackgroundColor3 = v and C.red or Color3.fromRGB(10, 10, 13) })
        tween(badgeS, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(badgeT, 0.2, { TextColor3 = v and Color3.new(1, 1, 1) or C.sub })
        tween(titleT, 0.2, { TextColor3 = v and Color3.new(1, 1, 1) or C.text })
        stateT.Text = v and "ON" or "OFF"
        tween(stateT, 0.2, { TextColor3 = v and C.redHot or C.mute })
    end
    return t
end

-- สวิตช์ (กดตรงไหนของการ์ดก็สลับได้)
local function addSwitch(t, default, cb)
    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = t.frame })
    local track = new("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(54, 28),
        BackgroundColor3 = C.panel2, BorderSizePixel = 0, ZIndex = 3, Parent = t.frame,
    }, { corner(14), stroke(C.lineHi, 1) })
    local ts = track:FindFirstChildOfClass("UIStroke")
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = C.sub, BorderSizePixel = 0, ZIndex = 4, Parent = track,
    }, { corner(10) })
    local state = false
    local function set(v, silent)
        state = v
        t.visual(v)
        tween(track, 0.2, { BackgroundColor3 = v and C.red or C.panel2 })
        tween(ts, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(knob, 0.24, {
            Position = v and UDim2.new(1, -24, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or C.sub,
        })
        if not silent then cb(v) end
    end
    connect(hit.Activated, function() set(not state) end)
    if default then set(true, true) cb(true) end
    return set
end

-- ช่องพิมพ์ตัวเลข (ค่ามีผลตอนออกจากช่อง)
local function addNumber(t, default, cb, maxv)
    local current = default
    local box = new("TextBox", {
        Text = tostring(default), PlaceholderText = "ตัวเลข", PlaceholderColor3 = C.mute, ClearTextOnFocus = true,
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.fromOffset(112, 32), BackgroundColor3 = Color3.fromRGB(9, 9, 12),
        BorderSizePixel = 0, TextColor3 = C.text, Font = BOLD, TextSize = 16, ZIndex = 4, Parent = t.frame,
    }, { corner(9), stroke(C.lineHi, 1) })
    local bs = box:FindFirstChildOfClass("UIStroke")
    local under = new("Frame", { Position = UDim2.new(0, 10, 1, -3), Size = UDim2.fromOffset(0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 5, Parent = box })
    connect(box.Focused, function()
        tween(bs, 0.12, { Color = C.red })
        tween(under, 0.3, { Size = UDim2.fromOffset(92, 2) })
    end)
    connect(box.FocusLost, function()
        tween(bs, 0.18, { Color = C.lineHi })
        tween(under, 0.2, { Size = UDim2.fromOffset(0, 2) })
        local n = tonumber(box.Text)
        if n and n == n and n >= 0 then
            current = math.min(n, maxv or 1e5)
            cb(current)
        end
        box.Text = tostring(current)
    end)
    return box
end

-- สไลเดอร์ (ค่ามีผลตอนปล่อยนิ้ว)
local function addSlider(t, min, max, default, fmt, onRelease)
    local val = new("TextLabel", {
        Text = fmt(default), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 24), Size = UDim2.fromOffset(70, 16),
        BackgroundTransparency = 1, TextColor3 = C.redHot, Font = BOLD, TextSize = 13, TextXAlignment = RIGHT, Parent = t.frame,
    })
    local track = new("Frame", {
        Position = UDim2.new(0, 14, 1, -34), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = C.line, BorderSizePixel = 0, ZIndex = 3, Parent = t.frame,
    }, { corner(3) })
    local frac = (default - min) / (max - min)
    local fill = new("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track },
        { corner(3), new("UIGradient", { Color = ColorSequence.new(C.redDeep, C.redHot) }) })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(frac, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = track,
    }, { corner(8), stroke(C.red, 2) })
    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -50), Size = UDim2.new(1, 0, 0, 44), ZIndex = 5, Parent = t.frame })
    local dragging, value = false, default
    local function setFromX(x)
        local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = math.floor((min + f * (max - min)) * 100 + 0.5) / 100
        fill.Size = UDim2.fromScale(f, 1)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        val.Text = fmt(value)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            t.frame.Parent.ScrollingEnabled = false
            t.visual(true)
            tween(knob, 0.12, { Size = UDim2.fromOffset(20, 20) })
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            t.frame.Parent.ScrollingEnabled = true
            t.visual(false)
            tween(knob, 0.15, { Size = UDim2.fromOffset(16, 16) })
            onRelease(value)
        end
    end)
end

local function addChip(t, label)
    local chip = new("Frame", {
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.fromOffset(130, 32), BackgroundColor3 = Color3.fromRGB(9, 9, 12), BorderSizePixel = 0, Parent = t.frame,
    }, { corner(9), stroke(C.lineHi, 1) })
    text(chip, label, 0, 0, 130, 32, 13, C.text, BOLD, CENTER)
end

local function addButton(t, label, cb)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 14, TextColor3 = C.redHot, BackgroundColor3 = C.redDim, BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.new(1, -28, 0, 32), ZIndex = 4, Parent = t.frame,
    }, { corner(9), stroke(C.redDeep, 1) })
    local bs = b:FindFirstChildOfClass("UIStroke")
    connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundColor3 = C.redDeep, TextColor3 = Color3.new(1, 1, 1) }) tween(bs, 0.12, { Color = C.red }) end)
    connect(b.MouseLeave, function() tween(b, 0.18, { BackgroundColor3 = C.redDim, TextColor3 = C.redHot }) tween(bs, 0.18, { Color = C.redDeep }) end)
    connect(b.Activated, cb)
    return b
end

-- การ์ดตกแต่ง: โลโก้ + ข้อความ (ไม่ใช่ปุ่ม)
local function addBrandTile(page, line1, line2, line3, greenDot)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, ClipsDescendants = true, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.fromRGB(46, 16, 20), Color3.fromRGB(14, 14, 18)) }),
        stroke(C.redDeep, 1),
    })
    local big = makeLogo(f, 150, 96, 34, 24)
    big.BackgroundTransparency = 1
    for _, im in ipairs(big:GetChildren()) do
        if im:IsA("ImageLabel") then im.ImageTransparency = 0.82 end
        if im:IsA("TextLabel") then im.TextTransparency = 0.88 end
    end
    makeLogo(f, 40, 14, 14, 12, 1.5)
    new("TextLabel", {
        Text = line1, Position = UDim2.fromOffset(14, 66), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, RichText = true, Parent = f,
    })
    text(f, line2, 14, 90, 200, 16, 12, C.sub, MED)
    if greenDot then
        new("Frame", { Position = UDim2.new(0, 14, 1, -38), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.green, BorderSizePixel = 0, Parent = f }, { corner(4) })
        text(f, line3, 28, TILE_H - 46, 180, 24, 12, C.green, BOLD)
    else
        text(f, line3, 14, TILE_H - 38, 200, 24, 12, C.mute, BOLD)
    end
    return f
end


----------------------------------------------------------------
-- ปุ่มโลโก้ลอย (ตอนซ่อนเมนู) + เปิด/ปิดหน้าต่าง
----------------------------------------------------------------
local Float = new("TextButton", {
    Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.06, 0.32),
    Size = UDim2.fromOffset(54, 54), BackgroundTransparency = 1, Visible = false, ZIndex = 10, Parent = Gui,
})
local ring = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(54, 54),
    BackgroundTransparency = 1, Parent = Float,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local ringS = stroke(C.red, 2, 0.4); ringS.Parent = ring
makeLogo(Float, 54, 0, 0, 27, 2)

local shown = false
local function setShown(v)
    shown = v
    if v then
        Float.Visible = false
        Window.Visible = true
        popV.Value = 0.9
        tween(popV, 0.3, { Value = 1 })
    else
        tween(popV, 0.18, { Value = 0.9 })
        task.delay(0.18, function()
            if not shown then
                Window.Visible = false
                Float.Visible = true
            end
        end)
    end
end

connect(btnClose.Activated, function() setShown(false) end)
connect(UIS.InputBegan, function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightControl then setShown(not shown) end
end)
-- กันไม่ให้หน้าต่างขยับตามตอนปัดแถบแท็บ
local tabTouch = false
connect(seg.InputBegan, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then tabTouch = true end
end)
connect(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then tabTouch = false end
end)
makeDraggable(Header, Window, nil, function() return not locked and not tabTouch end)
makeDraggable(Float, Float, function() setShown(true) end)

-- ฟังก์ชันที่ใช้งานได้จริง
----------------------------------------------------------------
local S = { speed = false, speedVal = 32, noclip = false, inf = false, high = false, highVal = 100, fly = false, flyVal = 50, cam = false }
local origWalk = nil

local function getHum()
    local ch = LocalPlayer.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

connect(RunService.Heartbeat, function()
    local hum = getHum()
    if not hum then return end
    if S.speed then
        if not origWalk then origWalk = hum.WalkSpeed end
        if hum.WalkSpeed ~= S.speedVal then hum.WalkSpeed = S.speedVal end
    elseif origWalk then
        hum.WalkSpeed = origWalk
        origWalk = nil
    end
end)
connect(LocalPlayer.CharacterAdded, function() origWalk = nil end)

-- เดินทะลุ: จำชิ้นส่วนที่ปิดการชนไว้ ตอนปิดสวิตช์จะคืนค่าเดิม
local noclipParts = {}
local function restoreClip()
    for p in pairs(noclipParts) do pcall(function() p.CanCollide = true end) end
    noclipParts = {}
end
connect(RunService.Stepped, function()
    if not S.noclip then return end
    local ch = LocalPlayer.Character
    if not ch then return end
    for _, p in ipairs(ch:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            noclipParts[p] = true
            p.CanCollide = false
        end
    end
end)

-- กระโดดไม่จำกัด: กดกระโดดกลางอากาศได้เรื่อยๆ
connect(UIS.JumpRequest, function()
    if not S.inf then return end
    local hum = getHum()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- กระโดดสูง: ตอนกระโดดจะดันตัวขึ้นด้วยความแรงตามเลขที่พิมพ์ (ปกติของเกมประมาณ 50)
local function hookJump(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    connect(hum.StateChanged, function(_, state)
        if not S.high or state ~= Enum.HumanoidStateType.Jumping then return end
        RunService.Heartbeat:Wait()   -- รอให้เกมกระโดดก่อน แล้วค่อยทับความแรง
        local root = char:FindFirstChild("HumanoidRootPart")
        if S.high and root then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X, S.highVal, v.Z)
        end
    end)
end
connect(LocalPlayer.CharacterAdded, hookJump)
if LocalPlayer.Character then task.spawn(hookJump, LocalPlayer.Character) end

-- บิน: ดันตัวไปทางที่กล้องมอง (เงยกล้องขึ้น/ก้มลงก็บินขึ้น/ลงตาม) ปรับความเร็วได้ไม่จำกัดจากช่องพิมพ์
local flyBV, flyBG = nil, nil
local function stopFly()
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
    local hum = getHum()
    if hum then hum.PlatformStand = false end
end
local function startFly(hum, hrp)
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    flyBG.P = 9e4
    flyBG.CFrame = hrp.CFrame
    flyBG.Parent = hrp
    hum.PlatformStand = true
end
connect(RunService.RenderStepped, function()
    local hum = getHum()
    local hrp = hum and hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
    if not S.fly or not hum or not hrp or hum.Health <= 0 then
        if flyBV or flyBG then stopFly() end
        return
    end
    if not flyBV or flyBV.Parent ~= hrp then
        stopFly()
        startFly(hum, hrp)
    end
    local n = tonumber(S.flyVal) or 0
    if n ~= n or n < 0 then n = 0 end   -- กัน NaN/ติดลบ (พิมพ์ได้ไม่จำกัดเพดานบน)
    local cam = workspace.CurrentCamera
    local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
    local flat = Vector3.new(look.X, 0, look.Z)
    flat = (flat.Magnitude > 0.001) and flat.Unit or Vector3.zero
    local move = hum.MoveDirection
    local vel = Vector3.zero
    if move.Magnitude > 0.01 then
        local fwd = move:Dot(flat)
        vel = (move - flat * fwd) + look * fwd
    end
    local up = 0
    if UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then up += 1 end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then up -= 1 end
    vel = vel + Vector3.new(0, up, 0)
    if vel.Magnitude > 1 then vel = vel.Unit end
    flyBV.Velocity = vel * n
    if flat.Magnitude > 0 then
        flyBG.CFrame = CFrame.new(hrp.Position, hrp.Position + flat)
    end
end)
connect(LocalPlayer.CharacterAdded, function() flyBV, flyBG = nil, nil end)

-- ปลดล็อคมุมมอง: เอาขีดจำกัดระยะซูมกล้องที่เกมตั้งไว้ออก ซูมไกล/ใกล้ได้ไม่จำกัด
local origMinZoom, origMaxZoom = nil, nil
local function restoreCamZoom()
    if origMaxZoom then
        pcall(function()
            LocalPlayer.CameraMinZoomDistance = origMinZoom
            LocalPlayer.CameraMaxZoomDistance = origMaxZoom
        end)
    end
    origMinZoom, origMaxZoom = nil, nil
end
connect(RunService.Heartbeat, function()
    if S.cam then
        if not origMaxZoom then
            origMinZoom = LocalPlayer.CameraMinZoomDistance
            origMaxZoom = LocalPlayer.CameraMaxZoomDistance
        end
        if LocalPlayer.CameraMaxZoomDistance < 100000 then LocalPlayer.CameraMaxZoomDistance = 100000 end
        if LocalPlayer.CameraMinZoomDistance > 0 then LocalPlayer.CameraMinZoomDistance = 0 end
    elseif origMaxZoom then
        restoreCamZoom()
    end
end)

-- กันโปรดีด: ปิดการชนกับตัวผู้เล่นอื่น (เฉพาะฝั่งเรา) + ถ้ายังโดนเหวี่ยงแรงผิดปกติ ดึงกลับจุดเดิม
local antiFling = false
local flinging = false   -- ระหว่างดีด: กันโปรดีดหยุดทำงานชั่วคราว
local ghostParts = {}
local safeCF = nil
local function restoreGhost()
    for p in pairs(ghostParts) do pcall(function() p.CanCollide = true end) end
    ghostParts = {}
    safeCF = nil
end
-- ทำงานทุก 0.2 วินาที ไม่ใช่ทุกฟิสิกส์เฟรม (เดิมไล่ทุกชิ้นของทุกคนทุก Stepped จนหน่วงมาก)
local antiFlingAcc = 0
connect(RunService.Stepped, function(dt)
    if not antiFling or flinging then return end
    antiFlingAcc += dt
    if antiFlingAcc < 0.2 then return end
    antiFlingAcc = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            for _, p in ipairs(plr.Character:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    ghostParts[p] = true
                    p.CanCollide = false
                end
            end
        end
    end
end)
connect(RunService.Heartbeat, function()
    if not antiFling or flinging then return end
    local hum = getHum()
    local root = hum and hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
    if not root or hum.Health <= 0 then safeCF = nil return end
    -- เพดานความเร็ว: เผื่อค่าวิ่งเร็ว / กระโดดสูง / บิน ที่ตั้งไว้เอง
    local limit = 250
    if S.speed then limit = math.max(limit, S.speedVal * 1.5) end
    if S.high then limit = math.max(limit, S.highVal * 1.5) end
    if S.fly then limit = math.max(limit, S.flyVal * 1.5) end
    local v = root.AssemblyLinearVelocity
    local flung = Vector3.new(v.X, 0, v.Z).Magnitude > limit or v.Y > limit   -- ไม่นับตอนตกลงมา
    local spinning = root.AssemblyAngularVelocity.Magnitude > 50
    if flung or spinning then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if safeCF then root.CFrame = safeCF end
    elseif hum.FloorMaterial ~= Enum.Material.Air then
        safeCF = root.CFrame
    end
end)
connect(LocalPlayer.CharacterAdded, function() safeCF = nil end)

-- AFK: Roblox เตะเมื่อไม่ขยับนาน 20 นาที พอเกมแจ้งว่าเรานิ่ง ให้จำลองการคลิกเพื่อรีเซ็ตเวลา
local antiAfk = false
local VirtualUser = game:GetService("VirtualUser")
connect(LocalPlayer.Idled, function()
    if not antiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

----------------------------------------------------------------
-- ปิดสคริปต์ (ลบ UI + คืนค่าทุกอย่าง)
----------------------------------------------------------------
local unloadHooks = {}   -- ฟังก์ชันคืนค่าจากแต่ละส่วน ให้ unload เรียกตอนปิดสคริปต์
local espClearAll = function() end   -- ถูกนิยามทีหลังในส่วน ESP มอง
local prankClearAll = function() end    -- ถูกนิยามทีหลังในส่วนรายชื่อผู้เล่น (แท็บ แกล้ง)
local function unload()
    pcall(espClearAll)
    pcall(prankClearAll)
    for _, f in ipairs(unloadHooks) do pcall(f) end
    S.speed = false
    S.noclip = false
    S.inf = false
    S.high = false
    S.fly = false
    stopFly()
    restoreClip()
    S.cam = false
    restoreCamZoom()
    antiFling = false
    restoreGhost()
    antiAfk = false
    local hum = getHum()
    if hum and origWalk then hum.WalkSpeed = origWalk end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() popV:Destroy() end)
    pcall(function() Gui:Destroy() end)
    if getgenv then getgenv().DragonSquareUnload = nil end
end
if getgenv then getgenv().DragonSquareUnload = unload end

----------------------------------------------------------------
-- ตัวเลข FPS / PING / จำนวนผู้เล่น (การ์ดสถานะในหน้าตั้งค่า)
----------------------------------------------------------------
local statusRefs = {}
local function addStatusTile(page)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 26, 32), Color3.fromRGB(15, 15, 19)) }),
        stroke(C.line, 1),
    })
    text(f, "//  SYSTEM", 14, 16, 140, 16, 11, C.red, BOLD)
    local function stat(label, x)
        local num = new("TextLabel", {
            Text = "--", Position = UDim2.fromOffset(x, 54), Size = UDim2.fromOffset(64, 36), BackgroundTransparency = 1,
            TextColor3 = C.text, Font = BOLD, TextSize = 28, TextXAlignment = LEFT, Parent = f,
        })
        text(f, label, x, 94, 64, 14, 11, C.mute, BOLD)
        return num
    end
    statusRefs.fps = stat("FPS", 14)
    statusRefs.ping = stat("PING ms", 82)
    statusRefs.plr = stat("ผู้เล่น", 150)
end

----------------------------------------------------------------
-- สร้างหน้า
----------------------------------------------------------------
local pHome = newPage("home")
local pSet  = newPage("settings")
addSegTab("home", "หน้าหลัก", 1)
addSegTab("settings", "ตั้งค่า", 7)   -- อยู่ท้ายสุด ต่อจากแท็บทดลอง
local TEST_TAB_NAMES = { "มอง", "นายอำเภอ", "ฆ่าตะกร", "วาป/อื่นๆ", "แกล้ง" }   -- ชื่อแท็บ 1-5
for i = 1, 5 do
    newPage("test" .. i)
    addSegTab("test" .. i, TEST_TAB_NAMES[i] or ("ทดลอง" .. i), i + 1)
end
for k, tb in pairs(tabBtns) do connect(tb.btn.Activated, function() showPage(k) end) end

-- หน้าหลัก
local tSpd = newTile(pHome, "SP", "วิ่งเร็ว", "ใส่ความเร็วเท่าไรก็ได้")
addNumber(tSpd, 32, function(n) S.speedVal = n end)
addSwitch(tSpd, false, function(v) S.speed = v end)

local tFly = newTile(pHome, "FL", "บิน", "ปรับความเร็วได้ไม่จำกัด")
addNumber(tFly, 50, function(n) S.flyVal = n end, math.huge)
addSwitch(tFly, false, function(v) S.fly = v end)

local tHigh = newTile(pHome, "HJ", "กระโดดสูง", "ปกติ 50 ใส่เท่าไรก็ได้")
addNumber(tHigh, 100, function(n) S.highVal = n end, math.huge)
addSwitch(tHigh, false, function(v) S.high = v end)

local tClip = newTile(pHome, "NC", "เดินทะลุ", "ผ่านกำแพงและวัตถุได้")
addSwitch(tClip, false, function(v)
    S.noclip = v
    if not v then restoreClip() end
end)

local tInf = newTile(pHome, "IJ", "กระโดดไม่จำกัด", "กดกระโดดซ้ำกลางอากาศ")
addSwitch(tInf, false, function(v) S.inf = v end)

addBrandTile(pHome, 'DRAGON <font color="rgb(255,82,90)">HUB</font>', "Red Dragon edition", "ออนไลน์ · " .. LocalPlayer.Name, true)

-- หน้าตั้งค่า
local tLock = newTile(pSet, "LK", "ล็อกตำแหน่ง", "กันเผลอลากหน้าต่าง")
addSwitch(tLock, false, function(v) locked = v end)

local tScale = newTile(pSet, "SC", "ขนาด UI", "ปรับขนาดหน้าต่าง")
addSlider(tScale, 0.6, 1.3, 1, function(v) return string.format("%.2fx", v) end, function(v)
    userScale = v
    applyScale()
end)

local tKey = newTile(pSet, "KY", "เปิด / ปิดเมนู", "มือถือ: แตะโลโก้ที่ลอยอยู่")
addChip(tKey, "RightControl")

local tOff = newTile(pSet, "OFF", "ปิดสคริปต์", "ลบ UI ออกทั้งหมด")
addButton(tOff, "ปิดสคริปต์ (ลบ UI)", unload)

addStatusTile(pSet)
addBrandTile(pSet, "เกี่ยวกับ", "DRAGON HUB v1.1", "Dragon Tiles UI", false)

local tAnti = newTile(pSet, "AF", "กันโปรดีด", "กันคนอื่นเหวี่ยงตัวเรา")
addSwitch(tAnti, true, function(v)   -- เปิดไว้ตั้งแต่รันสคริปต์ (กินทรัพยากรพอสมควร ปิดได้จากการ์ด)
    antiFling = v
    if not v then restoreGhost() end
end)

local tAfk = newTile(pSet, "AK", "AFK", "กันโดนเตะตอนนิ่งนาน 20 นาที")
addSwitch(tAfk, true, function(v) antiAfk = v end)   -- เปิดไว้ตั้งแต่รันสคริปต์

local tCam = newTile(pSet, "CV", "ปลดล็อคมุมมอง", "ซูมกล้องได้ไม่จำกัดระยะ")
addSwitch(tCam, false, function(v) S.cam = v end)

-- ป้ายซ้ายกลางจอ: โผล่มาตอนกดเข้าเซิร์ฟเวอร์ (บอกจำนวนคน/ปิงของห้องที่เจอ) แล้วค่อยๆจางหายไปเอง
local hud = new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(126, 50),
    BackgroundColor3 = C.bg, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = Gui,
}, { corner(10), stroke(C.redDeep, 1) })
local hudStroke = hud:FindFirstChildOfClass("UIStroke")
hudStroke.Transparency = 1
local hudPlr = text(hud, "ผู้เล่น: --", 10, 6, 108, 18, 14, C.text, BOLD)
local hudPing = text(hud, "ปิง: --", 10, 26, 108, 18, 14, C.text, BOLD)
hudPlr.TextTransparency = 1
hudPing.TextTransparency = 1

-- เรียก flashHud(ผู้เล่น, ปิง) เพื่อให้ป้ายขึ้นมาสักครู่แล้วจางหายไปเอง (ปิง = nil คือไม่ต้องโชว์ปิง)
local hudToken = 0
local function flashHud(playersTxt, pingTxt)
    hudToken += 1
    local my = hudToken
    hud.Visible = true
    hudPlr.Text = "ผู้เล่น: " .. playersTxt
    hudPing.Visible = pingTxt ~= nil
    if pingTxt then hudPing.Text = "ปิง: " .. pingTxt end
    tween(hud, 0.18, { BackgroundTransparency = 0.25 })
    tween(hudStroke, 0.18, { Transparency = 0 })
    tween(hudPlr, 0.18, { TextTransparency = 0 })
    if pingTxt then tween(hudPing, 0.18, { TextTransparency = 0 }) end
    task.delay(2.6, function()
        if my ~= hudToken then return end
        tween(hud, 0.6, { BackgroundTransparency = 1 })
        tween(hudStroke, 0.6, { Transparency = 1 })
        tween(hudPlr, 0.6, { TextTransparency = 1 })
        tween(hudPing, 0.6, { TextTransparency = 1 })
        task.delay(0.62, function()
            if my == hudToken then hud.Visible = false end
        end)
    end)
end

-- เข้าเซิร์ฟเวอร์คนน้อยสุด / คนเยอะสุด (ดึงรายชื่อเซิร์ฟเวอร์สาธารณะของ Roblox)
-- most = true หาห้องคนเยอะสุดที่ยังไม่เต็ม, false หาห้องคนน้อยสุด,
-- "ping" หาห้องคนน้อยและปิงต่ำ, "pingmost" หาห้องคนเยอะและปิงต่ำ
local function findServer(most)
    local sortDesc = (most == true or most == "pingmost")
    local HttpService = game:GetService("HttpService")
    local cursor = ""
    for _ = 1, 5 do
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=" .. (sortDesc and "Desc" or "Asc") .. "&excludeFullGames=true&limit=100"
        if cursor ~= "" then url = url .. "&cursor=" .. HttpService:UrlEncode(cursor) end
        local data = HttpService:JSONDecode(game:HttpGet(url))
        local best
        local list, fewest, most_ = {}, math.huge, 0
        for _, sv in ipairs(data.data or {}) do
            if sv.id ~= game.JobId and type(sv.playing) == "number" and sv.playing < sv.maxPlayers then
                table.insert(list, sv)
                fewest = math.min(fewest, sv.playing)
                most_ = math.max(most_, sv.playing)
            end
        end
        for _, sv in ipairs(list) do
            if most == "ping" then
                -- ในกลุ่มห้องคนน้อย (มากกว่าห้องน้อยสุดไม่เกิน 2 คน) เลือกห้องที่ปิงต่ำสุด
                if sv.playing <= fewest + 2 and ((not best or (sv.ping or math.huge) < (best.ping or math.huge))) then
                    best = sv
                end
            elseif most == "pingmost" then
                -- ในกลุ่มห้องคนเยอะ (น้อยกว่าห้องเยอะสุดไม่เกิน 2 คน) เลือกห้องที่ปิงต่ำสุด
                if sv.playing >= most_ - 2 and ((not best or (sv.ping or math.huge) < (best.ping or math.huge))) then
                    best = sv
                end
            elseif not best or (most and sv.playing > best.playing) or (not most and sv.playing < best.playing) then
                best = sv
            end
        end
        if best then return best end
        if type(data.nextPageCursor) ~= "string" then break end
        cursor = data.nextPageCursor
    end
    return nil
end

local hopBusy = false
local function addHopTile(code, title, desc, label, most)
    local tile = newTile(pSet, code, title, desc)
    for _, o in ipairs(tile.frame:GetChildren()) do
        if o:IsA("TextLabel") and o.Text == title then   -- ชื่อยาว: ย่อตัวอักษรให้พอดีการ์ด
            o.TextScaled = true
            new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 10, Parent = o })
            if most == "ping" or most == "pingmost" then   -- ชื่อยาวมาก: แสดง 2 บรรทัด
                o.Position = UDim2.fromOffset(14, 53)
                o.Size = UDim2.new(1, -28, 0, 33)
                o.TextWrapped = true
                o.TextTruncate = Enum.TextTruncate.None
            end
        end
    end
    local hopBtn
    hopBtn = addButton(tile, label, function()
    if hopBusy then return end
    hopBusy = true
    hopBtn.Text = "กำลังค้นหา..."
    local ok, sv = pcall(findServer, most)
    local msg
    if not ok then
        msg = "โหลดรายชื่อไม่ได้"
    elseif not sv then
        msg = "ไม่พบเซิร์ฟเวอร์อื่น"
    else
        hopBtn.Text = "กำลังเข้า (" .. sv.playing .. " คน)"
        local pingTxt = nil
        if most ~= true and type(sv.ping) == "number" then pingTxt = tostring(math.floor(sv.ping + 0.5)) .. " ms" end
        flashHud(sv.playing .. "/" .. sv.maxPlayers, pingTxt)
        local tpOk = pcall(function()
            game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer)
        end)
        if tpOk then task.wait(8) end
        msg = "เข้าไม่ได้ ลองใหม่"
    end
    hopBtn.Text = msg
    task.wait(2)
    hopBtn.Text = label
    hopBusy = false
    end)
end

addHopTile("SV", "เข้าเซิฟเวอร์คนน้อยที่สุด", "ย้ายไปห้องที่คนน้อยสุด", "เข้าเซิฟเวอร์", false)
addHopTile("MX", "เข้าเซิร์ฟเวอร์คนเยอะที่สุด", "ย้ายไปห้องคนเยอะสุดที่ยังว่าง", "เข้าเซิร์ฟเวอร์", true)
addHopTile("LP", "เข้าเซิร์ฟเวอร์คนที่น้อยที่สุดและปิงน้อยที่สุด", "ห้องคนน้อย + ปิงต่ำ", "เข้าเซิร์ฟเวอร์", "ping")
addHopTile("MP", "เข้าเซิร์ฟเวอร์คนเยอะที่สุดและปิงน้อยสุด", "ห้องคนเยอะ + ปิงต่ำ", "เข้าเซิร์ฟเวอร์", "pingmost")

----------------------------------------------------------------
-- ESP บทบาท (แท็บ มอง): ผู้รอดชีวิต = เขียว / นายอำเภอ = น้ำเงิน / นักฆ่า = แดง
-- สมมติฐานการแยกบทบาท: นักฆ่าถือ "Knife", นายอำเภอถือ "Gun" (ตรวจจาก Backpack/Character)
-- ยังไม่ได้ยืนยันกับเวอร์ชันเกมนี้ ต้องทดสอบในเกมจริง
----------------------------------------------------------------
local ESP = { survivor = false, sheriff = false, murderer = false }
local ESP_COLORS = {
    survivor = Color3.fromRGB(0, 255, 90),
    sheriff  = Color3.fromRGB(0, 130, 255),
    murderer = Color3.fromRGB(255, 40, 40),
}
local espHL = {}   -- [Player] = Highlight ที่ผูกอยู่กับตัวละครของผู้เล่นนั้น

local function hasTool(plr, name)
    local bp = plr:FindFirstChildOfClass("Backpack")
    local ch = plr.Character
    if bp and bp:FindFirstChild(name) then return true end
    if ch and ch:FindFirstChild(name) then return true end
    return false
end

-- ข้อมูลบทบาทจากเกม: มาตั้งแต่ช่วงสุ่มบทบาท ก่อนแจกมีด/ปืน
local roleData = {}
local function takeRoles(t)
    if type(t) ~= "table" then return false end
    for _, info in pairs(t) do
        if type(info) == "table" and info.Role then
            roleData = t
            return true
        end
    end
    return false
end

task.spawn(function()
    local rs = game:GetService("ReplicatedStorage")
    local remotes = rs:WaitForChild("Remotes", 15)
    local gp = remotes and remotes:WaitForChild("Gameplay", 15)
    if not gp or not Gui.Parent then return end
    for _, name in ipairs({ "RoleSelect", "PlayerDataChanged" }) do
        local ev = gp:FindFirstChild(name)
        if ev and ev:IsA("RemoteEvent") then
            connect(ev.OnClientEvent, function(...)
                for n = 1, select("#", ...) do
                    if takeRoles((select(n, ...))) then break end
                end
            end)
        end
    end
    -- สำรอง: ถามเกมทุก 1 วินาที เฉพาะตอนเปิดมองอยู่
    local get = gp:FindFirstChild("GetCurrentPlayerData")
    while get and Gui.Parent do
        if ESP.survivor or ESP.sheriff or ESP.murderer then
            local ok, data = pcall(function() return get:InvokeServer() end)
            if ok and type(data) == "table" and not takeRoles(data) and next(data) == nil then
                roleData = {}   -- จบรอบแล้ว ล้างของเก่า
            end
        end
        task.wait(1)
    end
end)

local function roleOf(plr)
    if hasTool(plr, "Knife") then return "murderer" end
    if hasTool(plr, "Gun") then return "sheriff" end
    local info = roleData[plr.Name]
    if info then
        if info.Dead then return nil end
        if info.Role == "Murderer" then return "murderer" end
        if info.Role == "Sheriff" or info.Role == "Hero" then return "sheriff" end
    end
    return "survivor"
end

-- ป้ายบอกบทบาทเหนือหัว
local ROLE_NAMES = { survivor = "ผู้รอดชีวิต", sheriff = "นายอำเภอ", murderer = "นักฆ่า" }
local espTags = {}
local function setTag(plr, role)
    local tag = espTags[plr]
    local head = plr.Character and plr.Character:FindFirstChild("Head")
    if not role or not head then
        if tag then tag:Destroy() espTags[plr] = nil end
        return
    end
    if not tag or not tag.Parent then
        tag = new("BillboardGui", {
            Size = UDim2.fromOffset(160, 32), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true,
            Adornee = head, Parent = head,
        })
        new("TextLabel", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = BOLD, TextSize = 13,
            TextStrokeTransparency = 0.2, Parent = tag,
        })
        espTags[plr] = tag
    end
    tag.Adornee = head
    local label = tag:FindFirstChildOfClass("TextLabel")
    label.Text = plr.DisplayName .. "\n[" .. ROLE_NAMES[role] .. "]"
    label.TextColor3 = ESP_COLORS[role]
end

local function setHighlight(plr, color)
    local ch = plr.Character
    local hl = espHL[plr]
    if not color or not ch then
        if hl then
            pcall(function() hl:Destroy() end)
            espHL[plr] = nil
        end
        return
    end
    if not hl or hl.Parent ~= ch then
        if hl then pcall(function() hl:Destroy() end) end
        hl = Instance.new("Highlight")
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillTransparency = 0.6
        hl.OutlineTransparency = 0
        hl.Adornee = ch
        hl.Parent = ch
        espHL[plr] = hl
    end
    hl.FillColor = color
    hl.OutlineColor = color
end

local espAcc = 0
connect(RunService.Heartbeat, function(dt)
    espAcc += dt
    if espAcc < 0.2 then return end   -- อัปเดตทุก 0.2 วินาที ไม่ไล่ทุกเฟรม
    espAcc = 0
    for plr, hl in pairs(espHL) do
        if not plr.Parent then
            setTag(plr, nil)
            pcall(function() hl:Destroy() end)
            espHL[plr] = nil
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local role = roleOf(plr)
            local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            local alive = hum ~= nil and hum.Health > 0
            local on = role ~= nil and ESP[role] and alive
            setHighlight(plr, on and ESP_COLORS[role] or nil)
            setTag(plr, on and role or nil)
        end
    end
end)

espClearAll = function()
    for plr, hl in pairs(espHL) do
        pcall(function() hl:Destroy() end)
    end
    espHL = {}
    for _, tag in pairs(espTags) do pcall(function() tag:Destroy() end) end
    espTags = {}
    for k in pairs(ESP) do ESP[k] = false end
end

local tSurv = newTile(pages.test1, "SV", "มองผู้รอดชีวิต", "ไฮไลต์ผู้รอดชีวิตเป็นสีเขียว")
addSwitch(tSurv, false, function(v) ESP.survivor = v end)

local tSher = newTile(pages.test1, "SH", "มองนายอำเภอ", "ไฮไลต์นายอำเภอเป็นสีน้ำเงิน")
addSwitch(tSher, false, function(v) ESP.sheriff = v end)

local tMurd = newTile(pages.test1, "MR", "มองนักฆ่า", "ไฮไลต์นักฆ่าเป็นสีแดง")
addSwitch(tMurd, false, function(v) ESP.murderer = v end)

----------------------------------------------------------------
-- รายชื่อผู้เล่น (แท็บ แกล้ง): แสดงรูปโปรไฟล์ / กด "มอง" เพื่อดูจอผู้เล่นนั้น / กด "วาป" เพื่อไปหาผู้เล่น
-- การมองใช้ CameraSubject ของตัวละครเป้าหมาย (ฝั่งเราเท่านั้น) รูปโปรไฟล์ดึงจาก GetUserThumbnailAsync
----------------------------------------------------------------
----------------------------------------------------------------
-- แท็บ นายอำเภอ: ปุ่มวงกลมล็อคยิงนักฆ่า
-- ใช้ Gun.Shoot:FireServer(originCFrame, targetCFrame) ตามดัมพ์ MM2
----------------------------------------------------------------
-- จุดที่แตะเลือกบนพื้น (พิกัดโลก) ใช้กับ "วาปนักฆ่าแล้วปา 1 ครั้ง"
local pickMode, pickSpot = false, nil

local function spotFromScreen(x, y)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local ray = cam:ViewportPointToRay(x, y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    if not hit then return nil end
    return hit.Position + Vector3.new(0, 3, 0)   -- ยกขึ้น 3 studs กันจมพื้น (ค่าเดา ยังไม่ได้ทดสอบ)
end

connect(UIS.InputBegan, function(i, gp)
    if not pickMode or gp then return end
    if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local p = spotFromScreen(i.Position.X, i.Position.Y)
    if p then
        pickSpot = p
        pickMode = false
    end
end)

local MurdererPin = {}   -- ให้ส่วนปามีดเรียกยึดนักฆ่าไว้หน้าเราได้
do
    local lockPos, tpShot, busy = false, false, false
    local leadMs = 100   -- ค่ายิงดักหน้า (มิลลิวินาที) ปรับได้ในการ์ด

    local btn = new("ImageButton", {
        Name = "ShootCircle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 0.55),
        Size = UDim2.fromOffset(72, 72), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        AutoButtonColor = false, ScaleType = Enum.ScaleType.Crop, Visible = false, ZIndex = 50, Parent = Gui,
    }, { corner(36) })
    local ring = stroke(C.red, 3); ring.Parent = btn
    local msg = new("TextLabel", {
        Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(180, 18),
        BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.3,
        Font = BOLD, TextSize = 13, ZIndex = 51, Parent = btn,
    })

    task.spawn(function()
        local asset = getImage(LOGO_URL, LOGO_FILE)
        if asset then btn.Image = asset end
    end)

    local msgId = 0
    local function say(s)
        msgId = msgId + 1
        local id = msgId
        msg.Text = s
        task.delay(1.2, function() if id == msgId then msg.Text = "" end end)
    end

    local function alive(plr)
        local ch = plr.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0
    end

    local function findMurderer()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and alive(plr) and hasTool(plr, "Knife") then return plr end
        end
        -- สำรอง: ถามข้อมูลบทบาทจากเกม
        local ok, data = pcall(function()
            return game:GetService("ReplicatedStorage").Remotes.Gameplay.GetCurrentPlayerData:InvokeServer()
        end)
        if ok and type(data) == "table" then
            for name, info in pairs(data) do
                local plr = Players:FindFirstChild(name)
                if plr and plr ~= LocalPlayer and alive(plr) and type(info) == "table" and info.Role == "Murderer" then
                    return plr
                end
            end
        end
        return nil
    end

    local function shoot()
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return say("ตัวละครยังไม่พร้อม") end

        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        local gun = ch:FindFirstChild("Gun") or (bp and bp:FindFirstChild("Gun"))
        if not gun then return say("ยังไม่มีปืน") end

        if gun.Parent ~= ch then
            hum:EquipTool(gun)
            task.wait(0.2)
        end
        if gun.Parent ~= ch then return say("ถือปืนไม่สำเร็จ") end

        local remote = gun:FindFirstChild("Shoot")
        if not remote then return say("ไม่พบ Gun.Shoot") end

        local murderer = findMurderer()
        if not murderer then return say("หานักฆ่าไม่เจอ") end

        local tch = murderer.Character
        local part = tch and (tch:FindFirstChild("UpperTorso") or tch:FindFirstChild("HumanoidRootPart"))
        local root = tch and tch:FindFirstChild("HumanoidRootPart")
        local myRoot = ch:FindFirstChild("HumanoidRootPart")
        if not (part and root and myRoot) then return say("เป้ายังไม่โหลด") end

        -- จุดเล็ง = กลางตัว + ดักหน้าตามความเร็วเป้า
        local function aimPoint()
            local vel = root.AssemblyLinearVelocity
            return part.Position + Vector3.new(vel.X, vel.Y * 0.2, vel.Z) * (leadMs / 1000)
        end

        -- เช็กสิ่งกีดขวางแบบเดียวกับปืนของเกม: ข้ามชิ้นโปร่งใสและแท็ก WeaponPassthrough
        local function clear(from, to)
            local ignore = { ch, tch }
            for _, p in ipairs(game:GetService("CollectionService"):GetTagged("WeaponPassthrough")) do
                table.insert(ignore, p)
            end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            for _ = 1, 30 do
                params.FilterDescendantsInstances = ignore
                local hit = workspace:Raycast(from, to - from, params)
                if not hit then return true end
                if hit.Instance.Transparency < 1 then return false end
                table.insert(ignore, hit.Instance)
            end
            return false
        end

        -- ส่งค่าแบบเดียวกับปืนจริง: จุดยิง = GunRaycastAttachment ของเรา ไม่ย้ายจุดปลอม
        local function fire()
            local att = myRoot:FindFirstChild("GunRaycastAttachment")
            local origin = att and att.WorldCFrame or myRoot.CFrame
            remote:FireServer(origin, CFrame.new(aimPoint()))
        end

        local hum2 = tch:FindFirstChildOfClass("Humanoid")

        if clear(myRoot.Position, aimPoint()) then
            fire()
        elseif not tpShot then
            return say("มีกำแพงบัง")
        else
            -- หาจุดรอบตัวนักฆ่าที่มองเห็นกัน แล้ววาปไปยิงจากตรงนั้น
            local spot
            local cf = root.CFrame
            for _, dir in ipairs({ -cf.LookVector, cf.RightVector, -cf.RightVector, cf.LookVector }) do
                local p = root.Position + Vector3.new(dir.X, 0, dir.Z) * 10
                if clear(p, part.Position) then spot = p break end
            end
            if not spot then return say("ไม่มีมุมยิง") end

            local home = myRoot.CFrame
            local ok, err = pcall(function()
                local hold = math.clamp(LocalPlayer:GetNetworkPing() * 2 + 0.1, 0.2, 0.6)
                local t0 = os.clock()
                repeat
                    myRoot.CFrame = CFrame.lookAt(spot, Vector3.new(root.Position.X, spot.Y, root.Position.Z))
                    myRoot.AssemblyLinearVelocity = Vector3.zero
                    RunService.Heartbeat:Wait()
                until os.clock() - t0 >= hold   -- รอให้เซิร์ฟเห็นตำแหน่งใหม่ก่อนยิง
                if hum.Health > 0 and gun.Parent == ch then fire() end
                task.wait(0.15)
            end)
            if LocalPlayer.Character == ch and hum.Health > 0 then
                myRoot.CFrame = home
                myRoot.AssemblyLinearVelocity = Vector3.zero
            end
            if not ok then error(err) end
        end

        -- แจ้งผล จะได้รู้ว่าเข้าจริงไหม
        say("ยิงแล้ว...")
        local t1 = os.clock()
        repeat task.wait(0.1) until os.clock() - t1 > 1 or not hum2 or hum2.Health <= 0
        say((not hum2 or hum2.Health <= 0) and "โดน!" or "ไม่โดน")
    end

    local function tap()
        if busy then return end
        busy = true
        local ok, err = pcall(shoot)
        if not ok then warn("[DragonHub] shoot: " .. tostring(err)); say("ยิงไม่สำเร็จ") end
        task.wait(0.3)
        busy = false
    end

    -- ลาก/แตะ: ติดตามเฉพาะนิ้วที่กดปุ่ม จอยเดินจะได้ไม่รบกวน
    local active, startAt, startPos, moved
    connect(btn.InputBegan, function(i)
        if active then return end
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        active, startAt, startPos, moved = i, i.Position, btn.Position, false
    end)
    connect(UIS.InputChanged, function(i)
        if not active or lockPos then return end
        local mouseDrag = active.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if i ~= active and not mouseDrag then return end
        local d = i.Position - startAt
        if not moved and d.Magnitude < 8 then return end
        moved = true
        btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
    connect(UIS.InputEnded, function(i)
        if not active then return end
        local mouseUp = active.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1
        if i ~= active and not mouseUp then return end
        active = nil
        if not moved then task.spawn(tap) end
    end)

    local tCircle = newTile(pages.test2, "AIM", "ปุ่มยิงนักฆ่า", "แตะวงกลม = ถือปืนแล้วยิง")
    addSwitch(tCircle, false, function(v) btn.Visible = v end)

    local tPin = newTile(pages.test2, "LK", "ล็อคปุ่มวงกลม", "กันปุ่มเลื่อนตอนกดยิง")
    addSwitch(tPin, false, function(v) lockPos = v end)

    local tTp = newTile(pages.test2, "TP", "วาปไปยิง", "มีกำแพงบัง = วาปไปยิง")
    addSwitch(tTp, false, function(v) tpShot = v end)

    local tLead = newTile(pages.test2, "LD", "ดักหน้า (ms)", "พลาดหลังเป้า = เพิ่ม")
    addNumber(tLead, leadMs, function(n) leadMs = n end, 500)

    -- วาปนักฆ่ามาหน้าเรา แล้วยิงอัตโนมัติ (ฝั่งเราเท่านั้น: จอของนักฆ่าไม่เปลี่ยน)
    -- ยิงเฉพาะตอนมีแนวยิงโล่ง และรอให้เซิร์ฟเห็นตำแหน่งก่อนยิงทุกนัด
    -- ความแม่นยำ 100% รับประกันไม่ได้: เซิร์ฟเวอร์เป็นคนตรวจระยะ/คูลดาวน์/ตำแหน่งจริง
    local autoOn, autoTok = false, 0

    -- วาปนักฆ่ามาหน้าเราครั้งเดียว (2 studs ข้างหน้า หันหน้าเข้าหาเรา) แล้วยึดไว้ที่จุดนั้น ตั้งตรง ไม่ขยับ ไม่ตามเรา
    -- ฝั่งเราเท่านั้น: เซิร์ฟเวอร์ยังเห็นนักฆ่าที่ตำแหน่งจริงของเขา
    local pinRoot = nil
    local pinCF = nil
    local pinParts = {}    -- { part = BasePart, off = ระยะจากรากตอนยึด } ทั้งตัวนักฆ่า ไม่ใช่แค่ราก
    local pinBuilt = false
    local pinHold = false   -- true = ยึดนักฆ่าไว้ (จากสวิตช์วาป หรือจากปามีดครั้งเดียว)
    local pinFollow = false -- true = ไม่ได้เลือกจุด: นักฆ่าติดตัวเราตลอดเวลา (2 studs หน้า)
    local pinMyRoot = nil

    local function unpinMurderer()
        for _, e in ipairs(pinParts) do
            pcall(function() e.part.Anchored = false end)
        end
        pinParts = {}
        pinBuilt = false
        pinRoot = nil
        pinCF = nil
        pinFollow = false
        pinMyRoot = nil
    end

    table.insert(unloadHooks, unpinMurderer)
    MurdererPin.pinTo = function(root, myRoot, customSpot)
        unpinMurderer()
        pinHold = true
        pinRoot = root
        pinFollow = customSpot == nil
        pinMyRoot = myRoot
        local spot = customSpot or (myRoot.CFrame * CFrame.new(0, 0, -2)).Position
        pinCF = CFrame.lookAt(spot, Vector3.new(myRoot.Position.X, spot.Y, myRoot.Position.Z))
    end
    MurdererPin.release = function()
        unpinMurderer()
        pinHold = autoOn   -- ถ้าสวิตช์วาปยังเปิดอยู่ ยังต้องยึดต่อ
    end
    connect(RunService.Heartbeat, function()
        if not (pinHold and pinRoot and pinCF) then return end
        if not pinRoot.Parent then unpinMurderer() return end
        if pinFollow and pinMyRoot and pinMyRoot.Parent then
            -- ติดตัวเรา: อัปเดตจุดหน้าเราทุกเฟรม ถ้าเราขยับนักฆ่าก็ตามไป
            local spot = (pinMyRoot.CFrame * CFrame.new(0, 0, -2)).Position
            pinCF = CFrame.lookAt(spot, Vector3.new(pinMyRoot.Position.X, spot.Y, pinMyRoot.Position.Z))
        end
        if not pinBuilt then
            -- จดระยะของทุกชิ้นจากรากตอนยังไม่ได้ย้าย แล้วยึดทั้งตัว ตัวจะได้ไม่ขยับตามแรงจากเซิร์ฟ/แอนิเมชันฝั่งเรา
            local base = pinRoot.CFrame
            for _, p in ipairs(pinRoot.Parent:GetDescendants()) do
                if p:IsA("BasePart") then
                    table.insert(pinParts, { part = p, off = base:ToObjectSpace(p.CFrame) })
                    p.Anchored = true
                    p.CanCollide = false
                end
            end
            pinBuilt = true
        end
        -- ทุกเฟรมวางทั้งตัวกลับตำแหน่งโลกเดิม (ไม่ตามเรา) ไม่มีความเร็ว
        for _, e in ipairs(pinParts) do
            if e.part.Parent then
                e.part.CFrame = pinCF * e.off
                e.part.AssemblyLinearVelocity = Vector3.zero
                e.part.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end)

    local function clearLine(from, to, ignore)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        for _ = 1, 30 do
            params.FilterDescendantsInstances = ignore
            local hit = workspace:Raycast(from, to - from, params)
            if not hit then return true end
            if hit.Instance.Transparency < 1 then return false end
            table.insert(ignore, hit.Instance)
        end
        return false
    end

    local function autoLoop(tok)
        task.spawn(function()
            while autoOn and tok == autoTok and Gui.Parent do
                local ch = LocalPlayer.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
                local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
                local gun = ch and (ch:FindFirstChild("Gun") or (bp and bp:FindFirstChild("Gun")))
                local murderer = findMurderer()
                local tch = murderer and murderer.Character
                local root = tch and tch:FindFirstChild("HumanoidRootPart")
                local part = tch and (tch:FindFirstChild("UpperTorso") or root)
                local thum = tch and tch:FindFirstChildOfClass("Humanoid")

                if not (hum and myRoot and gun and root and part and thum) or hum.Health <= 0 or thum.Health <= 0 then
                    unpinMurderer()
                    task.wait(0.3)
                else
                    if pinRoot ~= root then
                        -- วาปครั้งเดียวตอนได้เป้าใหม่: วางไว้หน้าเราตอนนี้ แล้วให้ยืนนิ่งตรงนั้น
                        unpinMurderer()
                        pinRoot = root
                        local spot = (myRoot.CFrame * CFrame.new(0, 0, -2)).Position
                        pinCF = CFrame.lookAt(spot, Vector3.new(myRoot.Position.X, spot.Y, myRoot.Position.Z))
                    end
                    if gun.Parent ~= ch then
                        hum:EquipTool(gun)
                        task.wait(0.2)
                    end
                    local remote = gun:FindFirstChild("Shoot")
                    if not remote or gun.Parent ~= ch then
                        task.wait(0.3)
                    else
                        -- รอให้เซิร์ฟเห็นตำแหน่งนักฆ่าที่วางไว้หน้าเราก่อนยิง (ตามค่าปิง)
                        task.wait(math.clamp(LocalPlayer:GetNetworkPing() * 2 + 0.1, 0.2, 0.6))
                        if autoOn and tok == autoTok and root.Parent then
                            -- เช็กกำแพงจากตำแหน่งนักฆ่าตอนนี้ แบบเดียวกับปืนของเกม
                            local ignore = { ch, tch }
                            for _, q in ipairs(game:GetService("CollectionService"):GetTagged("WeaponPassthrough")) do
                                table.insert(ignore, q)
                            end
                            if clearLine(myRoot.Position, part.Position, ignore) then
                                local att = myRoot:FindFirstChild("GunRaycastAttachment")
                                local origin = att and att.WorldCFrame or myRoot.CFrame
                                remote:FireServer(origin, CFrame.new(part.Position))
                                say("ยิงแล้ว...")
                            else
                                say("ยังมีกำแพงบัง")
                            end
                            -- คูลดาวน์ของปืน (ค่า Cooldown บนปืนถ้ามี ไม่มีใช้ 0.5 วินาที ยังไม่ได้ยืนยันจากเกม)
                            task.wait(math.clamp(tonumber(gun:GetAttribute("Cooldown")) or 0.5, 0.1, 3))
                        end
                    end
                end
                task.wait()
            end
            unpinMurderer()
        end)
    end

    local tBring = newTile(pages.test2, "BR", "วาปนักฆ่าแล้วยิง", "วาปมาหน้าเรา ยิงอัตโนมัติ")
    addSwitch(tBring, false, function(v)
        autoTok += 1
        autoOn = v
        pinHold = v
        if v then
            autoLoop(autoTok)
        else
            unpinMurderer()   -- ปิดสวิตช์ = ปล่อยนักฆ่าให้ขยับได้ทันที
        end
    end)
end

----------------------------------------------------------------
-- แท็บ ฆ่าตะกร: ปุ่มวงกลมปามีด (ทำแบบเดียวกับปุ่มยิงของนายอำเภอ)
-- ใช้ Knife.Events.KnifeThrown:FireServer(Handle.CFrame, จุดเป้า) ตามดัมพ์ MM2
-- เป้า = ผู้เล่นที่มีชีวิตและไม่ใช่นักฆ่า ที่อยู่ใกล้เราที่สุด
----------------------------------------------------------------
do
    local busy = false
    local lockPos = false   -- ล็อคแล้ว = ลากปุ่มไม่ได้ (แตะปาได้ปกติ)
    local CollectionService = game:GetService("CollectionService")

    local btn = new("ImageButton", {
        Name = "ThrowCircle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 0.8),
        Size = UDim2.fromOffset(72, 72), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        AutoButtonColor = false, ScaleType = Enum.ScaleType.Crop, Visible = false, ZIndex = 50, Parent = Gui,
    }, { corner(36), stroke(C.redHot, 3) })
    local msg = new("TextLabel", {
        Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(180, 18),
        BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.3,
        Font = BOLD, TextSize = 13, ZIndex = 51, Parent = btn,
    })

    task.spawn(function()
        local asset = getImage(LOGO_URL, LOGO_FILE)
        if asset then btn.Image = asset end
    end)

    local msgId = 0
    local function say(s)
        msgId = msgId + 1
        local id = msgId
        msg.Text = s
        task.delay(1.2, function() if id == msgId then msg.Text = "" end end)
    end

    local function alive(plr)
        local ch = plr.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0
    end

    local function findVictim(myRoot)
        local best, bestDist = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and alive(plr) and roleOf(plr) ~= "murderer" then
                local r = plr.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    local d = (r.Position - myRoot.Position).Magnitude
                    if d < bestDist then best, bestDist = plr, d end
                end
            end
        end
        return best
    end

    -- เช็กกำแพงแบบเดียวกับปืน: ข้ามชิ้นโปร่งใสและแท็ก WeaponPassthrough
    local function clear(from, to, ignore)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        for _ = 1, 30 do
            params.FilterDescendantsInstances = ignore
            local hit = workspace:Raycast(from, to - from, params)
            if not hit then return true end
            if hit.Instance.Transparency < 1 then return false end
            table.insert(ignore, hit.Instance)
        end
        return false
    end

    -- forced = เป้าที่ระบุเอง (ใช้โหมดฆ่าทุกคน) ถ้าไม่ส่งมาจะเลือกคนใกล้สุดเหมือนเดิม
    -- pile = { center = Vector3, chars = {Model...} } ใช้โหมดฆ่าทุกคน: ปาครั้งเดียวไปที่จุดกองรวม
    local function throw(forced, pile)
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (hum and myRoot) or hum.Health <= 0 then return say("ตัวละครยังไม่พร้อม") end

        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        local knife = ch:FindFirstChild("Knife") or (bp and bp:FindFirstChild("Knife"))
        if not knife then return say("ยังไม่มีมีด") end
        if knife.Parent ~= ch then
            hum:EquipTool(knife)
            task.wait(0.2)
        end
        if knife.Parent ~= ch then return say("ถือมีดไม่สำเร็จ") end

        -- เลียนแบบเกม: ต้องชาร์จก่อนปา ค่า ThrowSpeed ของมีดคือเวลาชาร์จ (วินาที) ตามโค้ดของเกม
        -- เดิมสคริปต์ปาทันทีโดยไม่ชาร์จ ซึ่งน่าจะเป็นสาเหตุที่เซิร์ฟเวอร์ไม่รับการปา
        local charge = math.clamp(tonumber(knife:GetAttribute("ThrowSpeed")) or 0.5, 0.1, 2)
        say("ชาร์จ...")
        task.wait(charge)
        if knife.Parent ~= ch or hum.Health <= 0 then return say("ปาไม่สำเร็จ") end

        local handle = knife:FindFirstChild("Handle")
        local events = knife:FindFirstChild("Events")
        local remote = events and events:FindFirstChild("KnifeThrown")
        if not (handle and remote) then return say("ไม่พบ KnifeThrown") end

        local ignore = { ch }
        local aim
        local victim, tch, root, thum

        if pile then
            -- โหมดกองรวม: เล็งจุดกลางกอง ไม่ดักหน้าเป้าคนเดียว
            aim = pile.center
            for _, c in ipairs(pile.chars) do table.insert(ignore, c) end
        else
            victim = forced or findVictim(myRoot)
            if not victim or not alive(victim) then return say("หาเป้าไม่เจอ") end
            tch = victim.Character
            local part = tch:FindFirstChild("UpperTorso") or tch:FindFirstChild("HumanoidRootPart")
            root = tch:FindFirstChild("HumanoidRootPart")
            thum = tch:FindFirstChildOfClass("Humanoid")
            if not (part and root and thum) then return say("เป้ายังไม่โหลด") end

            -- ดักหน้า: ความเร็วลูกมีดในโค้ดภาพของเกมใช้ 96 studs/วินาที (ไม่ใช่ค่าชาร์จ) ยังไม่ได้ทดสอบในเกม
            local speed = 96
            local flight = (part.Position - handle.Position).Magnitude / speed
            local vel = root.AssemblyLinearVelocity
            aim = part.Position + Vector3.new(vel.X, vel.Y * 0.2, vel.Z) * flight
            table.insert(ignore, tch)
        end

        for _, p in ipairs(CollectionService:GetTagged("WeaponPassthrough")) do
            table.insert(ignore, p)
        end
        if not clear(handle.Position, aim, ignore) then return say("มีกำแพงบัง") end

        remote:FireServer(handle.CFrame, CFrame.new(aim))
        if pile or forced then return true end   -- โหมดฆ่าทุกคน: ไม่รอผล ปาคนต่อไปทันที
        say("ปาแล้ว...")
        local t1 = os.clock()
        repeat task.wait(0.1) until os.clock() - t1 > 1.5 or thum.Health <= 0 or not victim.Parent
        say(thum.Health <= 0 and "โดน!" or "ไม่โดน")
    end

    local function tap()
        if busy then return end
        busy = true
        local ok, err = pcall(throw)
        if not ok then warn("[DragonHub] throw knife: " .. tostring(err)); say("ปาไม่สำเร็จ") end
        task.wait(0.6)   -- คูลดาวน์กันปารัว
        busy = false
    end

    -- ลาก/แตะ: ติดตามเฉพาะนิ้วที่กดปุ่ม
    local active, startAt, startPos, moved
    connect(btn.InputBegan, function(i)
        if active then return end
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        active, startAt, startPos, moved = i, i.Position, btn.Position, false
    end)
    connect(UIS.InputChanged, function(i)
        if not active or lockPos then return end
        local mouseDrag = active.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if i ~= active and not mouseDrag then return end
        local d = i.Position - startAt
        if not moved and d.Magnitude < 8 then return end
        moved = true
        btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
    connect(UIS.InputEnded, function(i)
        if not active then return end
        local mouseUp = active.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1
        if i ~= active and not mouseUp then return end
        active = nil
        if not moved then task.spawn(tap) end
    end)

    local tThrow = newTile(pages.test3, "TH", "ปุ่มปามีด", "แตะวงกลม = ถือมีดแล้วปาใส่คนใกล้สุด")
    addSwitch(tThrow, false, function(v) btn.Visible = v end)

    local tThrowLock = newTile(pages.test3, "LK", "ล็อคปุ่มปามีด", "กันลากปุ่มปามีดโดนเลื่อนตอนกด")
    addSwitch(tThrowLock, false, function(v) lockPos = v end)

    -- ฆ่าทุกคน: วาปทุกคนมาอยู่หน้าเรา (ฝั่งเราเท่านั้น จอของเขาไม่เปลี่ยน) แล้วปาทีละคนอัตโนมัติ
    -- ความเร็วจำกัดตามเกม: ต้องชาร์จ และคูลดาวน์ = 2 เท่าของเวลาชาร์จ (ตามโค้ดภาพของเกม)
    local killAll, killTok = false, 0

    -- กองล็อก: ทุกเฟรมจะวางทุกคนที่อยู่ในรายการลงช่องของตัวเอง ตั้งตรง ไม่มีความเร็ว และยึด (Anchored) ไว้
    -- ฝั่งเราเท่านั้น: ตัวละครคนอื่นยังขยับจริงบนเซิร์ฟเวอร์ ไม่ได้หยุดตามเรา
    local SLOT = 0.6   -- ระยะช่อง (stud) น้อยกว่าความกว้างตัว = ซ้อนกันติดๆ
    local pile = { plrs = {}, anchored = {} }

    local function pileFacing(myRoot)
        local center = (myRoot.CFrame * CFrame.new(0, 0, -6)).Position
        return center, CFrame.lookAt(center, Vector3.new(myRoot.Position.X, center.Y, myRoot.Position.Z))
    end

    local function releasePile()
        for part in pairs(pile.anchored) do
            pcall(function() part.Anchored = false end)
        end
        pile.anchored = {}
        pile.plrs = {}
        pile.cf = nil
    end
    table.insert(unloadHooks, releasePile)

    connect(RunService.Heartbeat, function()
        if #pile.plrs == 0 then return end
        local ch = LocalPlayer.Character
        local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local facing = pile.cf
        if not facing then return end
        for i, plr in ipairs(pile.plrs) do
            local c = plr.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if r and r.Parent and alive(plr) then
                local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
                r.CFrame = facing * CFrame.new((col - 1.5) * SLOT, 0, -row * SLOT)
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
                if not pile.anchored[r] then
                    r.Anchored = true
                    pile.anchored[r] = true
                    for _, p in ipairs(c:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = false end
                    end
                end
            end
        end
    end)

    local function killAllLoop(tok)
        task.spawn(function()
            while killAll and tok == killTok and Gui.Parent do
                local ch = LocalPlayer.Character
                local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if not (myRoot and hum) or hum.Health <= 0 then
                    task.wait(0.3)
                else
                    local list = {}
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and alive(plr) then table.insert(list, plr) end
                    end
                    releasePile()
                    pile.plrs = list
                    local center, facing0 = pileFacing(myRoot)
                    pile.cf = facing0   -- ตรึงกองไว้ตรงนี้ในโลก ไม่ตามตัวเราตอนเดิน
                    local chars = {}
                    for _, plr in ipairs(list) do
                        if plr.Character then table.insert(chars, plr.Character) end
                    end
                    -- ปาครั้งเดียวไปที่จุดกลางกอง (ลูกมีดชนคนแรกที่โดน) แล้วรอคูลดาวน์ตามเกมก่อนรอบถัดไป
                    if #chars > 0 then
                        busy = true
                        local okThrow, fired = pcall(throw, nil, { center = center, chars = chars })
                        busy = false
                        if okThrow and fired then
                            local knife = ch:FindFirstChild("Knife")
                            local charge = math.clamp(tonumber(knife and knife:GetAttribute("ThrowSpeed")) or 0.5, 0.1, 2)
                            task.wait(2 * charge)   -- คูลดาวน์ตามเกม
                        else
                            task.wait(0.3)
                        end
                    end
                    task.wait(0.05)
                end
            end
        end)
    end

    local tKillAll = newTile(pages.test3, "KA", "ฆ่าทุกคน", "วาปทุกคนมาหน้าเรา แล้วปาอัตโนมัติ")
    addSwitch(tKillAll, false, function(v)
        killTok += 1
        killAll = v
        if v then
            killAllLoop(killTok)
        else
            releasePile()   -- ปิดสวิตช์ = ปล่อยทุกคนให้ขยับได้ตามปกติ
        end
    end)

    -- วาปนักฆ่ามาหน้าเรา แล้วปามีด 1 ครั้งไปที่ตัวนักฆ่า แล้วปิดสวิตช์เอง
    -- ข้อจำกัด: เซิร์ฟเวอร์เช็กตำแหน่งจริงของนักฆ่า ถ้าไม่ตรงกับที่เห็นฝั่งเรา การปาจะพลาด และ 100% รับประกันไม่ได้
    local onceBusy = false
    local function throwMurdererOnce()
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (hum and myRoot) or hum.Health <= 0 then return say("ตัวละครยังไม่พร้อม") end

        local murderer
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and alive(plr) and hasTool(plr, "Knife") then murderer = plr break end
        end
        if not murderer then return say("หานักฆ่าไม่เจอ") end
        local tch = murderer.Character
        local root = tch:FindFirstChild("HumanoidRootPart")
        local thum = tch:FindFirstChildOfClass("Humanoid")
        local part = tch:FindFirstChild("UpperTorso") or root
        if not (root and thum and part) then return say("เป้ายังไม่โหลด") end

        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        local knife = ch:FindFirstChild("Knife") or (bp and bp:FindFirstChild("Knife"))
        if not knife then return say("ยังไม่มีมีด") end
        if knife.Parent ~= ch then
            hum:EquipTool(knife)
            task.wait(0.2)
        end
        if knife.Parent ~= ch then return say("ถือมีดไม่สำเร็จ") end
        local handle = knife:FindFirstChild("Handle")
        local events = knife:FindFirstChild("Events")
        local remote = events and events:FindFirstChild("KnifeThrown")
        if not (handle and remote) then return say("ไม่พบ KnifeThrown") end

        -- วาปนักฆ่ามาหน้าเรา แล้วยึดไว้ให้เซิร์ฟเห็นตำแหน่งใหม่ก่อน
        -- วาปนักฆ่ามาที่จุดที่เลือก (ถ้าไม่ได้เลือกใช้หน้าเรา 2 studs)
        MurdererPin.pinTo(root, myRoot, pickSpot)
        pickSpot = nil   -- ใช้ครั้งเดียว รอบถัดไปต้องเลือกใหม่
        task.wait(math.clamp(LocalPlayer:GetNetworkPing() * 2 + 0.1, 0.2, 0.6))

        -- ชาร์จตามเกม แล้วปา
        local charge = math.clamp(tonumber(knife:GetAttribute("ThrowSpeed")) or 0.5, 0.1, 2)
        say("ชาร์จ...")
        task.wait(charge)
        if knife.Parent ~= ch or hum.Health <= 0 then
            MurdererPin.release()
            return say("ปาไม่สำเร็จ")
        end

        local ignore = { ch, tch }
        for _, p in ipairs(CollectionService:GetTagged("WeaponPassthrough")) do
            table.insert(ignore, p)
        end
        local aim = part.Position
        if not clear(handle.Position, aim, ignore) then
            MurdererPin.release()
            return say("มีกำแพงบัง")
        end
        remote:FireServer(handle.CFrame, CFrame.new(aim))
        say("ปาแล้ว...")
        local t1 = os.clock()
        repeat task.wait(0.1) until os.clock() - t1 > 1.5 or thum.Health <= 0
        say(thum.Health <= 0 and "โดน!" or "ไม่โดน")
        MurdererPin.release()
    end

    local setOnce
    local tOnce = newTile(pages.test3, "1X", "วาปนักฆ่าแล้วปา 1 ครั้ง", "วาปมาหน้า ปาครั้งเดียวแล้วปิดเอง")
    setOnce = addSwitch(tOnce, false, function(v)
        if not v or onceBusy then return end
        onceBusy = true
        task.spawn(function()
            local ok, err = pcall(throwMurdererOnce)
            if not ok then
                warn("[DragonHub] throw once: " .. tostring(err))
                say("ปาไม่สำเร็จ")
                MurdererPin.release()
            end
            onceBusy = false
            setOnce(false, true)   -- ปาเสร็จ = ปิดสวิตช์เอง
        end)
    end)

    local tPick = newTile(pages.test3, "PK", "เลือกจุดวาป", "เปิดแล้วแตะพื้นตรงจุดที่ต้องการ")
    addSwitch(tPick, false, function(v) pickMode = v end)
end

----------------------------------------------------------------
-- แท็บ วาป/อื่นๆ: เก็บปืนอัตโนมัติ
-- สมมติฐาน: ปืนที่ตกชื่อ "GunDrop" อยู่ใน workspace (ดัมพ์ที่มีไม่มีชื่อนี้ ต้องทดสอบในเกม)
----------------------------------------------------------------
do
    local enabled, busy, nextTry = false, false, 0
    local drops = {}   -- [Instance] = true

    local function track(o)
        if o.Name == "GunDrop" and (o:IsA("BasePart") or o:IsA("Model")) then
            drops[o] = true
            return true
        end
        return false
    end

    local function dropPart()
        for o in pairs(drops) do
            if not o:IsDescendantOf(workspace) then
                drops[o] = nil
            else
                local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
                if p then return p end
            end
        end
        return nil
    end

    local function ready()
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) or hum.Health <= 0 then return nil end
        if hasTool(LocalPlayer, "Gun") or hasTool(LocalPlayer, "Knife") then return nil end
        return ch, hum, hrp
    end

    local function waitGun(sec, step)
        local t0 = os.clock()
        repeat
            if hasTool(LocalPlayer, "Gun") then return true end
            if step then step() end
            RunService.Heartbeat:Wait()
        until os.clock() - t0 >= sec or not enabled
        return hasTool(LocalPlayer, "Gun")
    end

    local function grab()
        if not enabled or busy or os.clock() < nextTry then return end
        local ch, hum, hrp = ready()
        if not ch then return end
        local part = dropPart()
        if not part then return end
        busy = true

        local ok, err = pcall(function()
            -- 1) แตะปืนจากระยะไกล ตัวเราไม่ต้องขยับ
            if firetouchinterest then
                firetouchinterest(hrp, part, 0)
                firetouchinterest(hrp, part, 1)
                if waitGun(0.12) then return end
            end
            -- 2) สำรอง: วาปไปเก็บแล้วกลับจุดเดิม
            if not part.Parent or hum.Health <= 0 then return end
            local home = hrp.CFrame
            local moved, moveErr = pcall(waitGun, 0.5, function()
                if part.Parent and hum.Health > 0 then
                    hrp.CFrame = part.CFrame
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
            end)
            if LocalPlayer.Character == ch and hum.Health > 0 then
                hrp.CFrame = home
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
            if not moved then error(moveErr) end
        end)

        if not ok then warn("[DragonHub] grab gun: " .. tostring(err)) end
        if not hasTool(LocalPlayer, "Gun") then nextTry = os.clock() + 1.5 end   -- กันวาปรัวตอนเก็บไม่ติด
        busy = false
    end

    for _, o in ipairs(workspace:GetDescendants()) do track(o) end
    connect(workspace.DescendantAdded, function(o)
        if track(o) then task.defer(grab) end   -- ปืนตกปุ๊บ เก็บทันที
    end)

    local acc = 0
    connect(RunService.Heartbeat, function(dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        if enabled and not busy then task.spawn(grab) end
    end)

    local tGrab = newTile(pages.test4, "GG", "เก็บปืนอัตโนมัติ", "ปืนตกปุ๊บ ดูดเข้าตัวทันที")
    addSwitch(tGrab, false, function(v)
        enabled = v
        nextTry = 0
    end)
end

----------------------------------------------------------------
-- แท็บ วาป/อื่นๆ: ดีดนักฆ่า / ดีดนายอำเภอ (กดหนึ่งครั้ง = หนึ่งรอบ แล้วสวิตช์ปิดเอง)
-- ฟังก์ชันเดียวกัน ต่างกันที่เครื่องมือที่ใช้หาเป้า: นักฆ่าถือ Knife, นายอำเภอถือ Gun
----------------------------------------------------------------
-- picker (ไม่บังคับ): ฟังก์ชันเลือกเป้าเอง รับ ok(plr) คืน Player หรือ nil; ไม่ส่งมาก็หาจาก toolName เหมือนเดิม
local function makeFlingTile(code, title, desc, toolName, waitMsg, missMsg, picker)
    local busy = false
    local tile = newTile(pages.test4, code, title, desc)
    local note = text(tile.frame, "", 14, 118, 130, 16, 12, C.redHot, BOLD)

    local function stopAll(ch)
        for _, p in ipairs(ch:GetDescendants()) do
            if p:IsA("BasePart") then
                p.AssemblyLinearVelocity = Vector3.zero
                p.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end

    -- หาตัวนักฆ่า: ดูคนถือมีดก่อน ถ้ายังไม่แจกมีด (ช่วงนับเลข) ถามบทบาทจากเกม
    local function findTarget()
        local function ok(plr)
            if plr == LocalPlayer then return false end   -- เดิมตรงนี้ทำให้ error แล้วหยุดเงียบ
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            return hum ~= nil and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart") ~= nil
        end
        if picker then return picker(ok) end
        -- ดีดเฉพาะตอนนักฆ่าได้มีดแล้ว: ช่วงนับเลขลองแล้วตัวเราปลิวหลุดแมพ
        for _, plr in ipairs(Players:GetPlayers()) do
            if ok(plr) and hasTool(plr, toolName) then return plr end
        end
        return nil
    end

    local function fling()
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) or hum.Health <= 0 then return "ตัวยังไม่พร้อม" end

        local target = findTarget()
        local tch = target and target.Character
        local root = tch and tch:FindFirstChild("HumanoidRootPart")
        local thum = tch and tch:FindFirstChildOfClass("Humanoid")
        if not (root and thum) or thum.Health <= 0 then return missMsg end

        -- ปิดของที่ขัดการชนชั่วคราว (กันโปรดีดด้วย) เพื่อให้ตัวเราชนเป้าได้จริง
        local oldAnti, oldClip, oldFly = antiFling, S.noclip, S.fly
        flinging = true
        antiFling, S.noclip, S.fly = false, false, false
        stopFly()
        restoreGhost()
        restoreClip()
        for _, p in ipairs(tch:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end

        local home = hrp.CFrame
        local start = root.Position
        local oldFallen = workspace.FallenPartsDestroyHeight
        local flung = false
        local bv

        local ok, err = pcall(function()
            pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)   -- กันตายถ้าหลุดใต้แมพ
            hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
            bv = new("BodyVelocity", { MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero, Parent = hrp })

            local offsets = { Vector3.new(0, 1.5, 0), Vector3.new(0, -1.5, 0), Vector3.new(2, 1.5, -2), Vector3.new(-2, -1.5, 2) }
            local t0, i, angle = os.clock(), 0, 0
            repeat
                i = i % #offsets + 1
                angle = angle + 100
                -- เกาะเป้า: ดักหน้าตามทิศที่วิ่ง สลับบน/ล่าง แล้วหมุน
                local lead = thum.MoveDirection * (root.AssemblyLinearVelocity.Magnitude / 1.25)
                hrp.CFrame = CFrame.new(root.Position + offsets[i] + lead) * CFrame.Angles(math.rad(angle), 0, 0)
                hrp.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
                hrp.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
                RunService.Heartbeat:Wait()
                flung = root.AssemblyLinearVelocity.Magnitude > 500 or (root.Position - start).Magnitude > 300
            until flung or os.clock() - t0 > 2.5 or not root.Parent or hum.Health <= 0 or thum.Health <= 0
        end)

        flinging = false
        safeCF = nil
        -- ดึงตัวกลับ: หยุดทุกชิ้นจนกว่าจะนิ่งที่จุดเดิมจริง
        if bv then bv:Destroy() end
        if LocalPlayer.Character == ch and hrp.Parent then
            for _ = 1, 6 do
                -- ตรึงตัวไว้ที่จุดเดิมให้แรงเหวี่ยงหายจริง แล้วค่อยปล่อย
                hrp.Anchored = true
                stopAll(ch)
                hrp.CFrame = home + Vector3.new(0, 1, 0)
                task.wait(0.5)
                stopAll(ch)
                hrp.Anchored = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                task.wait(0.4)
                if not hrp.Parent or ((hrp.Position - home.Position).Magnitude < 15
                    and hrp.AssemblyLinearVelocity.Magnitude < 60) then break end
            end
            stopAll(ch)
            hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        end
        pcall(function() workspace.FallenPartsDestroyHeight = oldFallen end)
        antiFling, S.noclip, S.fly = oldAnti, oldClip, oldFly

        if not ok then warn("[DragonHub] fling: " .. tostring(err)) return "เกิดข้อผิดพลาด" end
        return flung and "ดีดออกแล้ว!" or "ดีดไม่ติด"
    end

    local set
    local token = 0
    set = addSwitch(tile, false, function(v)
        token = token + 1
        local mine = token
        if not v then
            if not busy then note.Text = "" end
            return
        end
        task.spawn(function()
            -- เปิดค้างรอไว้ได้: รู้ตัวนักฆ่าเมื่อไรดีดทันที (กดซ้ำ = ยกเลิก)
            local t0 = os.clock()
            while mine == token and tile.frame.Parent do
                local good, found = pcall(findTarget)
                if not good then
                    warn("[DragonHub] findTarget: " .. tostring(found))
                    note.Text = "หาเป้าผิดพลาด"
                    set(false, true)
                    return
                end
                if not busy and found then break end
                note.Text = waitMsg
                if os.clock() - t0 > 60 then
                    note.Text = "หมดเวลารอ"
                    set(false, true)
                    return
                end
                task.wait(0.25)
            end
            if mine ~= token or not tile.frame.Parent then return end

            busy = true
            note.Text = "กำลังดีด..."
            local ok, result = pcall(fling)
            note.Text = ok and result or "เกิดข้อผิดพลาด"
            if not ok then warn("[DragonHub] fling: " .. tostring(result)) end
            busy = false
            set(false, true)
            task.wait(2)
            if mine == token then note.Text = "" end
        end)
    end)
end

makeFlingTile("FX", "ดีดนักฆ่า", "กด 1 ครั้ง = ดีด 1 รอบ", "Knife", "รอแจกมีด...", "หานักฆ่าไม่เจอ")
makeFlingTile("FS", "ดีดนายอำเภอ", "กด 1 ครั้ง = ดีด 1 รอบ", "Gun", "รอแจกปืน...", "หานายอำเภอไม่เจอ")

-- ดีดผู้เล่น: เลือกผู้รอดชีวิตที่อยู่ใกล้เราที่สุดแค่คนเดียว (ไม่ใช่นักฆ่า/นายอำเภอ และยังไม่ตาย)
local function nearestSurvivor(ok)
    local ch = LocalPlayer.Character
    local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if ok(plr) and roleOf(plr) == "survivor" then
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            local d = (r.Position - myRoot.Position).Magnitude
            if d < bestDist then best, bestDist = plr, d end
        end
    end
    return best
end
makeFlingTile("PL", "ดีดผู้เล่น", "ผู้รอดชีวิตใกล้สุด 1 คน", nil, "รอหาผู้รอดชีวิต...", "หาผู้รอดชีวิตไม่เจอ", nearestSurvivor)

local prankPage = pages.test5
local spectating = nil        -- Player ที่กำลังมองอยู่
local selectedPlr = nil
local thumbCache = {}
local cardList = {}
local lastKey = nil
local controlsN = 0

local function setSpectate(plr)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        spectating = plr
        cam.CameraSubject = hum
    else
        spectating = nil
        cam.CameraSubject = getHum() or cam.CameraSubject
    end
end

local function teleportTo(plr)
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local theirHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if myHRP and theirHRP then
        myHRP.CFrame = theirHRP.CFrame * CFrame.new(0, 0, 3)
    end
end

local function loadThumb(plr, img)
    if thumbCache[plr.UserId] then
        pcall(function() img.Image = thumbCache[plr.UserId] end)
        return
    end
    task.spawn(function()
        local ok, content = pcall(function()
            return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and content then
            thumbCache[plr.UserId] = content
            pcall(function() img.Image = content end)
        end
    end)
end

local function buildCard(plr, order)
    local t = newTile(prankPage, "", plr.DisplayName, "@" .. plr.Name)
    t.frame.LayoutOrder = order
    local img = new("ImageLabel", {
        Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop, ZIndex = 3, Parent = t.frame,
    }, { corner(11) })
    loadThumb(plr, img)

    local hit = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = t.frame,
    })
    local function mkBtn(label, x)
        return new("TextButton", {
            Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 13, TextColor3 = C.redHot,
            BackgroundColor3 = C.redDim, BorderSizePixel = 0, Position = UDim2.fromOffset(x, TILE_H - 40),
            Size = UDim2.fromOffset(98, 28), ZIndex = 4, Parent = t.frame,
        }, { corner(8), stroke(C.redDeep, 1) })
    end
    local btnSpec = mkBtn("มอง", 14)
    local btnTp = mkBtn("วาป", 118)

    local card = { frame = t.frame, plr = plr, visual = t.visual }
    connect(hit.Activated, function()
        if selectedPlr == plr then selectedPlr = nil else selectedPlr = plr end
        for _, c in ipairs(cardList) do c.visual(c.plr == selectedPlr) end
    end)
    connect(btnSpec.Activated, function()
        if spectating == plr then setSpectate(nil) else setSpectate(plr) end
    end)
    connect(btnTp.Activated, function() teleportTo(plr) end)
    t.visual(selectedPlr == plr)
    return card
end

local function rebuildList()
    for _, c in ipairs(cardList) do pcall(function() c.frame:Destroy() end) end
    cardList = {}
    local i = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            i += 1
            cardList[#cardList + 1] = buildCard(plr, 100 + i)
        end
    end
    prankPage.n = controlsN + #cardList
    local rows = math.ceil(prankPage.n / 3)
    prankPage.frame.CanvasSize = UDim2.fromOffset(0, math.max(rows * (TILE_H + 12) - 10, 0))
end

-- ปุ่มควบคุม: หยุดมอง (กลับไปดูตัวเอง)
local tStop = newTile(prankPage, "XS", "หยุดมอง", "กลับไปดูตัวเอง")
addButton(tStop, "หยุดมอง", function() setSpectate(nil) end)
controlsN = prankPage.n

prankClearAll = function()
    if spectating then setSpectate(nil) end
    selectedPlr = nil
end

local prankAcc = 0
connect(RunService.Heartbeat, function(dt)
    prankAcc += dt
    if prankAcc < 1 then return end   -- ตรวจทุก 1 วินาที
    prankAcc = 0
    -- ผู้เล่นที่กำลังมองออกไป หรือเปลี่ยนตัวละคร (เช่น ตายเกิดใหม่) ให้กลับไปมองตัวเองหรือผูกกล้องใหม่
    if spectating then
        local hum = spectating.Character and spectating.Character:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        if not spectating.Parent or not hum then
            setSpectate(nil)
        elseif cam and cam.CameraSubject ~= hum then
            cam.CameraSubject = hum
        end
    end
    local ids = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then ids[#ids + 1] = tostring(plr.UserId) end
    end
    local key = table.concat(ids, ",")
    if key ~= lastKey then
        lastKey = key
        rebuildList()
    end
end)

-- ตั้งความสูงที่เลื่อนได้ตามจำนวนการ์ด (3 การ์ดต่อแถว)
for _, p in pairs(pages) do
    local rows = math.ceil(p.n / 3)
    p.frame.CanvasSize = UDim2.fromOffset(0, math.max(rows * (TILE_H + 12) - 10, 0))
end

----------------------------------------------------------------
-- แอนิเมชัน (ทำงานเฉพาะตอนเมนู/ปุ่มลอยแสดงอยู่) + FPS/Ping
----------------------------------------------------------------
do
    local fpsAcc, fpsN = 0, 0
    local glowAcc = 0
    connect(RunService.RenderStepped, function(dt)
        local t = os.clock()
        if Window.Visible then
            -- แอนิเมชันขอบ/แสงวิ่ง อัปเดตราว 20 ครั้งต่อวินาที (เดิมทุกเฟรม ทำให้กระตุกบนมือถือตอนเปิดเมนู)
            glowAcc += dt
            if glowAcc >= 0.05 then
                glowAcc = 0
                edgeGrad.Rotation = (t * 50) % 360
                local s = (math.sin(t * 2) + 1) / 2
                glowAS.Transparency = 0.86 - 0.1 * s
                glowBS.Transparency = 0.95 - 0.06 * s
                shine.Position = UDim2.fromOffset(-120 + ((t * 0.35) % 1) * (W + 240), 0)
            end
        end
        if Float.Visible then
            local p = (t * 1.1) % 1
            ring.Size = UDim2.fromOffset(54 + 22 * p, 54 + 22 * p)
            ringS.Transparency = 0.35 + 0.65 * p
        end
        fpsAcc += dt
        fpsN += 1
        if fpsAcc >= 0.5 then
            local fps = math.floor(fpsN / fpsAcc + 0.5)
            local ping = 0
            pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
            statTx.Text = string.format("FPS %d   PING %dms", fps, ping)
            if statusRefs.fps then
                statusRefs.fps.Text = tostring(fps)
                statusRefs.ping.Text = tostring(ping)
                statusRefs.plr.Text = tostring(#Players:GetPlayers())
            end
            fpsAcc, fpsN = 0, 0
        end
    end)
end

----------------------------------------------------------------
-- โหลดโลโก้จากลิงก์ (ไม่ได้ก็ใช้ตัว D สำรอง) แล้วเปิดเมนู
----------------------------------------------------------------
task.spawn(function()
    local asset = getImage(LOGO_URL, LOGO_FILE)
    if asset then
        for _, im in ipairs(logoImgs) do im.Image = asset end
    end
end)

showPage("home")
setShown(true)
