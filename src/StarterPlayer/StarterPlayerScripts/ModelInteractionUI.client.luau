local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local H = require(ReplicatedStorage:WaitForChild("UIHelpers"))

local function section(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then warn("UI section " .. name .. ": " .. err) end
end

local sheet
local openModelPanel
local showMessage

section("Style", function()
    -- Quiet modern object label: flat slate cards with fine borders and compact corners.
    -- Palette: blue-slate surfaces and pale ink from the neutral scene, amber accent for focus.
    sheet = H.sheet("ModelInteractionStyle", {
        Surface = Color3.fromRGB(241, 235, 222),
        SurfaceRaised = Color3.fromRGB(233, 225, 208),
        SurfaceSunken = Color3.fromRGB(218, 208, 188),
        Text = Color3.fromRGB(26, 33, 42),
        TextMuted = Color3.fromRGB(82, 92, 102),
        Accent = Color3.fromRGB(174, 36, 36),
        AccentStrong = Color3.fromRGB(34, 76, 136),
        OnAccent = Color3.fromRGB(241, 235, 222),
        Secondary = Color3.fromRGB(224, 214, 194),
        Positive = Color3.fromRGB(44, 108, 64),
        Danger = Color3.fromRGB(174, 36, 36),
        Highlight = Color3.fromRGB(164, 104, 28),
        Border = Color3.fromRGB(184, 168, 138),
        PadSm = UDim.new(0, 8),
        PadMd = UDim.new(0, 12),
        Radius = UDim.new(0, 2),
        FontDisplay = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold),
        FontBody = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Regular),
    })
    H.rule(sheet, ".Layout", {BackgroundTransparency = 1})
    H.rule(sheet, ".Word", {BackgroundTransparency = 1, TextColor3 = "$Text", FontFace = "$FontBody", TextSize = 16})
    H.rule(sheet, ".Caption", {BackgroundTransparency = 1, TextColor3 = "$TextMuted", FontFace = "$FontBody", TextSize = 16})
    H.rule(sheet, ".Title", {BackgroundTransparency = 1, TextColor3 = "$Text", FontFace = "$FontDisplay", TextSize = 20})
    H.rule(sheet, ".Value", {BackgroundTransparency = 1, TextColor3 = "$Text", FontFace = "$FontDisplay", TextSize = 20})
    H.rule(sheet, ".Icon", {BackgroundTransparency = 1, TextColor3 = "$Text"})
    local hint = H.rule(sheet, ".Hint", {BackgroundColor3 = "$SurfaceSunken", BackgroundTransparency = 0, TextColor3 = "$TextMuted", FontFace = "$FontBody", TextSize = 16})
    H.pad(hint, "$PadSm")
    H.rule(hint, "::UICorner", {CornerRadius = "$Radius"})
    local panel = H.rule(sheet, ".Panel", {BackgroundColor3 = "$Surface", BackgroundTransparency = 0})
    H.pad(panel, "$PadMd")
    H.rule(panel, "::UICorner", {CornerRadius = "$Radius"})
    H.rule(panel, "::UIStroke", {Color = "$Border", Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner})
    local card = H.rule(sheet, ".Card", {BackgroundColor3 = "$SurfaceRaised", BackgroundTransparency = 0})
    H.pad(card, "$PadMd")
    H.rule(card, "::UICorner", {CornerRadius = "$Radius"})
    H.rule(card, "::UIStroke", {Color = "$Border", Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner})
    local button = H.rule(sheet, ".QuietButton", {BackgroundColor3 = "$Secondary", BackgroundTransparency = 0, AutoButtonColor = false})
    H.pad(button, "$PadMd")
    H.rule(button, "::UICorner", {CornerRadius = "$Radius"})
    H.rule(button, "::UIStroke", {Color = "$Border", Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner})
    H.rule(button, "> .Icon", {TextColor3 = "$Text"}, 2)
    H.rule(button, "> .Word", {TextColor3 = "$Text", FontFace = "$FontBody", TextSize = 16}, 2)
    H.rule(button, "> .Hint", {TextColor3 = "$TextMuted"}, 2)
    H.rule(button, ":Hover", {BackgroundColor3 = "$Border"}, 2)
    H.rule(button, ":Press", {BackgroundColor3 = "$SurfaceSunken"}, 2)
    H.rule(sheet, ".Scrim", {BackgroundColor3 = "$SurfaceSunken", BackgroundTransparency = 0.28, TextTransparency = 1})
    H.rule(sheet, ".Scroll", {BackgroundTransparency = 1, ScrollBarImageColor3 = "$TextMuted"})
end)

section("Message", function()
    if not sheet then return end
    local gui = H.screen("InteractionMessages", 15, Enum.ScreenInsets.CoreUISafeInsets, sheet)
    local root = H.new("Frame", "Root", gui, "Layout", {Size = UDim2.fromScale(1, 1)})
    H.consoleScale(root)
    local card = H.new("Frame", "Message", root, "Card", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
        Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, Visible = false,
    })
    local text = H.label(card, "Text", "", {tag = "Word", wrap = 240})
    H.keepClearOfTouch(card, function(over) if over then card.Visible = false end end)
    local serial = 0
    showMessage = function(message)
        if type(message) ~= "string" or message == "" then return end
        serial += 1
        local current = serial
        text.Text = string.sub(message, 1, 200)
        card.Visible = true
        task.delay(3, function()
            if current == serial then card.Visible = false end
        end)
    end
end)

section("Interaction panel", function()
    if not sheet then return end
    local scrimGui = H.screen("InteractionScrim", 19, Enum.ScreenInsets.None, sheet)
    local scrim = H.new("TextButton", "Scrim", scrimGui, "Scrim", {Text = "", AutoButtonColor = false})
    local gui = H.screen("InteractionPanel", 20, Enum.ScreenInsets.CoreUISafeInsets, sheet)
    local root = H.new("Frame", "Root", gui, "Layout", {Size = UDim2.fromScale(1, 1)})
    H.consoleScale(root)
    local panel = H.new("Frame", "Panel", root, "Panel", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(320, 150), Visible = false,
    })
    local header = H.new("Frame", "Header", panel, "Layout", {Size = UDim2.new(1, 0, 0, 44)})
    local headerLayout = H.list(header, true, 12)
    headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    local title = H.label(header, "Title", "TERMINAL • SALA 29", {tag = "Title", order = 1})
    local flex = Instance.new("UIFlexItem")
    flex.FlexMode = Enum.UIFlexMode.Fill
    flex.Parent = title
    local dialog
    local close = H.button(header, "Close", {
        icon = "x", tag = "QuietButton", height = 44, order = 2,
        key = Enum.KeyCode.K, gamepad = Enum.KeyCode.ButtonB,
        onPress = function() if dialog then dialog.close() end end,
    })
    close.Selectable = true
    local scroll = H.new("ScrollingFrame", "Content", panel, "Scroll", {
        Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56),
        BorderSizePixel = 0, ScrollBarThickness = 5,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    })
    local content = H.new("Frame", "ObjectCard", scroll, "Card", {
        Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
    })
    local list = H.list(content, false, 8)
    H.label(content, "Caption", "SYSTEM / OBIEKT", {tag = "Caption", order = 1})
    local name = H.label(content, "ModelName", "Model", {tag = "Value", order = 2, wrap = 240})
    name.TextXAlignment = Enum.TextXAlignment.Left
    local function resizePanel()
        local available = root.AbsoluteSize
        if available.X <= 0 or available.Y <= 0 then return end
        local width = math.max(1, math.min(360, available.X - 24))
        local desired = 24 + 56 + list.AbsoluteContentSize.Y + 24
        local height = math.max(1, math.min(desired, available.Y - 24))
        panel.Size = UDim2.fromOffset(width, height)
    end
    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resizePanel)
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizePanel)
    dialog = H.dialog(panel, {scrim = scrim, first = close, freeze = true})
    local function showPanel(modelName)
        name.Text = type(modelName) == "string" and string.sub(modelName, 1, 100) or "Model"
        resizePanel()
        dialog.open()
        panel.Rotation = -1
        TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Rotation = 0}):Play()
    end
    openModelPanel = showPanel
    resizePanel()
end)

section("Server events", function()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local openEvent = remotes:WaitForChild("OpenModelPanel")
    local messageEvent = remotes:WaitForChild("PlayerMessage")
    openEvent.OnClientEvent:Connect(function(modelName)
        if openModelPanel then openModelPanel(modelName) end
    end)
    messageEvent.OnClientEvent:Connect(function(message)
        if showMessage then showMessage(message) end
    end)
end)
