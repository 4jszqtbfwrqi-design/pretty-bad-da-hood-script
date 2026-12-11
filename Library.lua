-- dumped by @yoqaf on discord
-- [6] --
-- rawr session=2c3363c2 hwid=99965e44 ts=1797006982785
InputService = game:GetService('UserInputService');
TextService = game:GetService('TextService');
CoreGui = game:GetService('CoreGui');
Teams = game:GetService('Teams');
Players = game:GetService('Players');
RunService = game:GetService('RunService')
TweenService = game:GetService('TweenService');
RenderStepped = RunService.RenderStepped;
LocalPlayer = Players.LocalPlayer;
Mouse = LocalPlayer:GetMouse();
HttpService = game:GetService('HttpService');
UserInputService = InputService;
ProtectGui = protectgui or (syn and syn.protect_gui) or (function() end);

local function DetectMobile()
    local ok, p = pcall(function()
        return tostring(InputService:GetPlatform()):lower()
    end)
    if not ok then return false end
    return (p:match('ios') or p:match('android') or p:match('ipad') or p:match('iphone')) ~= nil
end

API_BASE        = "https://ur-4.vercel.app/api"
LogoAssetFolder = "woodie/assets/images"
LogoAssetPath   = LogoAssetFolder .. "/mainlogo.png"

function _getSession()
    local S = getgenv and getgenv().__RAWR_SESSION
    if S and S.session_id and S.session_key_str and S.hwid then return S end
    return nil
end

function _signGet(pathname, search)
    local H = getgenv and getgenv().__RAWR_HASH
    local S = _getSession()
    if not H or not S then return nil end
    local hs = game:GetService("HttpService")
    local nonce = hs:GenerateGUID(false):gsub("%-", ""):sub(1, 32)
    local ts = tostring(math.floor(DateTime.now().UnixTimestampMillis))
    local bodyHash = H.hmac_cached and H.hmac_cached("", "{}") or H.hmac("", "{}")
    if type(bodyHash) ~= "string" or #bodyHash ~= 64 then return nil end
    local msg = "GET|" .. pathname .. (search or "") .. "|" .. nonce .. "|" .. ts .. "|" .. bodyHash
    local sig = H.hmac_cached and H.hmac_cached(S.session_key_str, msg) or H.hmac(S.session_key_str, msg)
    if type(sig) ~= "string" or #sig ~= 64 then return nil end
    return {
        ["x-session"]   = S.session_id,
        ["x-nonce"]     = nonce,
        ["x-timestamp"] = ts,
        ["x-signature"] = sig,
        ["x-hwid"]      = S.hwid,
    }
end

function _b64ToBin(str)
    local H = getgenv and getgenv().__RAWR_HASH
    if H and H.base64_to_bin then
        local ok, r = pcall(H.base64_to_bin, str)
        if ok and type(r) == "string" then return r end
    end
    local map = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #map do lookup[map:sub(i, i)] = i - 1 end
    local out, buf, bits = {}, 0, 0
    for i = 1, #str do
        local c = str:sub(i, i)
        if c == "=" then break end
        local v = lookup[c]
        if v then
            buf = buf * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                out[#out + 1] = string.char(math.floor(buf / (2 ^ bits)) % 256)
                buf = buf % (2 ^ bits)
            end
        end
    end
    return table.concat(out)
end

function _binToB64(s)
    local H = getgenv and getgenv().__RAWR_HASH
    if H and H.bin_to_base64 then
        local ok, r = pcall(H.bin_to_base64, s)
        if ok and type(r) == "string" then return r end
    end
    return nil
end

function _hmacHex(keyStr, msg)
    local H = getgenv and getgenv().__RAWR_HASH
    if H and H.hmac then
        local ok, r = pcall(H.hmac, keyStr, msg)
        if ok and type(r) == "string" and #r == 64 then return r end
    end
    return nil
end

function _ctrDecrypt(dec, ctB64, keyB64, ivB64)
    local noPad = function(s) return (s:gsub("=+$", "")) end
    local variants = {
        { ctB64, keyB64, ivB64, "CTR" },
        { ctB64, keyB64, ivB64, "ctr" },
        { ctB64, keyB64, ivB64 },
        { noPad(ctB64), noPad(keyB64), noPad(ivB64), "CTR" },
        { noPad(ctB64), noPad(keyB64), noPad(ivB64), "ctr" },
    }
    for _, args in ipairs(variants) do
        local ok, r = pcall(dec, args[1], args[2], args[3], args[4])
        if ok and type(r) == "string" and #r > 0 then return r end
    end
    return nil
end

function _fetchMainlogo()
    local S = _getSession()
    if not S then return nil end

    local pathname = "/api/asset/mainlogo"
    local search   = "?s=" .. S.session_id
    local headers  = _signGet(pathname, search)
    if not headers then return nil end

    local req = (syn and syn.request) or (http and http.request) or request
    if not req then return nil end

    local ok, resp = pcall(req, {
        Url     = API_BASE .. "/asset/mainlogo?s=" .. S.session_id,
        Method  = "GET",
        Headers = headers,
    })
    if not ok or type(resp) ~= "table" then return nil end
    if tonumber(resp.StatusCode) ~= 200 then return nil end
    if type(resp.Body) ~= "string" or #resp.Body == 0 then return nil end
    
    if resp.Body:sub(1, 1) ~= "{" then
        return resp.Body
    end

    local hs = game:GetService("HttpService")
    local okJson, data = pcall(function() return hs:JSONDecode(resp.Body) end)
    if not okJson or type(data) ~= "table"
        or not data.iv_b64 or not data.tag_hex or not data.ciphertext_b64 then
        return nil
    end

    local keyStr = S.session_key_str
    if type(keyStr) ~= "string" or #keyStr ~= 32 then return nil end

    local ivBin = _b64ToBin(data.iv_b64)
    local ctBin = _b64ToBin(data.ciphertext_b64)
    if type(ivBin) ~= "string" or #ivBin ~= 16 then return nil end
    if type(ctBin) ~= "string" or #ctBin == 0 then return nil end

    local expectedTag = _hmacHex(keyStr, ivBin .. ctBin)
    if expectedTag ~= data.tag_hex then return nil end

    local dec = (syn and syn.crypt and syn.crypt.decrypt) or (crypt and crypt.decrypt)
    if not dec then return nil end
    local keyB64 = _binToB64(keyStr)
    if not keyB64 then return nil end

    return _ctrDecrypt(dec, data.ciphertext_b64, keyB64, data.iv_b64)
end

function EnsureLogoAsset()
    if not isfolder("woodie") then makefolder("woodie") end
    if not isfolder("woodie/assets") then makefolder("woodie/assets") end
    if not isfolder(LogoAssetFolder) then makefolder(LogoAssetFolder) end

    if not isfile(LogoAssetPath) or #readfile(LogoAssetPath) == 0 then
        local data = _fetchMainlogo()
        if type(data) == "string" and #data > 0 then
            pcall(writefile, LogoAssetPath, data)
        end
    end

    if isfile(LogoAssetPath) then
        local GetCustomAsset = getcustomasset or getsynasset
        if GetCustomAsset then
            local aok, asset = pcall(GetCustomAsset, LogoAssetPath)
            if aok then return asset end
        end
    end

    return nil
end

local LogoAsset = EnsureLogoAsset()

local ScreenGui = Instance.new('ScreenGui');
ProtectGui(ScreenGui);

ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global;
ScreenGui.Parent = CoreGui;

local function IsClick(Input)
    return Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch
end

local function IsHeld(Input)
    if Input.UserInputType == Enum.UserInputType.Touch then
        return Input.UserInputState ~= Enum.UserInputState.End
            and Input.UserInputState ~= Enum.UserInputState.Cancel
    end
    return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local Toggles = {};
local Options = {};

getgenv().Toggles = Toggles;
getgenv().Options = Options;

local Library = {
    Registry = {};
    RegistryMap = {};

    HudRegistry = {};

    FontColor = Color3.fromRGB(255, 255, 255);
    MainColor = Color3.fromRGB(28, 28, 28);
    BackgroundColor = Color3.fromRGB(20, 20, 20);
    AccentColor = Color3.fromRGB(0, 85, 255);
    OutlineColor = Color3.fromRGB(50, 50, 50);
    RiskColor = Color3.fromRGB(255, 50, 50),

    Black = Color3.new(0, 0, 0);
    WindowColor = Color3.fromRGB(28, 28, 28);
    PanelColor = Color3.fromRGB(28, 28, 28);
    GroupboxColor = Color3.fromRGB(20, 20, 20);
    InlineColor = Color3.fromRGB(50, 50, 50);
    ElementColor = Color3.fromRGB(28, 28, 28);
    HoverColor = Color3.fromRGB(0, 85, 255);
    TextStrokeColor = Color3.new(0, 0, 0);
    PlaceholderColor = Color3.fromRGB(190, 190, 190);
    Placeholders = setmetatable({}, { __mode = 'v' });
    Font = Enum.Font.Code,

    OpenedFrames = {};
    DependencyBoxes = {};
    Searchables = {};
    IsMobile = DetectMobile();

    -- settings context menus (Toggle:AddSettings)
    SettingsMenus = {};

    -- default position for Library:Notify (see Library:SetNotifyPosition)
    NotifyPosition = 'topleft';
    NotifyAreas = {};
    NotifyCounter = 0;

    Signals = {};
    ScreenGui = ScreenGui;
};

RainbowStep = 0
Hue = 0

table.insert(Library.Signals, RenderStepped:Connect(function(Delta)
    RainbowStep = RainbowStep + Delta

    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400);

        if Hue > 1 then
            Hue = 0;
        end;

        Library.CurrentRainbowHue = Hue;
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1);
    end
end))

local function GetPlayersString()
    local PlayerList = Players:GetPlayers();

    for i = 1, #PlayerList do
        PlayerList[i] = PlayerList[i].Name;
    end;

    table.sort(PlayerList, function(str1, str2) return str1 < str2 end);

    return PlayerList;
end;

local function GetTeamsString()
    local TeamList = Teams:GetTeams();

    for i = 1, #TeamList do
        TeamList[i] = TeamList[i].Name;
    end;

    table.sort(TeamList, function(str1, str2) return str1 < str2 end);
    
    return TeamList;
end;

function Library:SafeCallback(f, ...)
    if (not f) then
        return;
    end;

    if not Library.NotifyOnError then
        return f(...);
    end;

    local success, event = pcall(f, ...);

    if not success then
        local _, i = event:find(":%d+: ");

        if not i then
            return Library:Notify(event);
        end;

        return Library:Notify(event:sub(i + 1), 3);
    end;
end;

function Library:AttemptSave()
    if Library.SaveManager then
        Library.SaveManager:Save();
    end;
end;

function Library:Create(Class, Properties)
    local _Instance = Class;

    if type(Class) == 'string' then
        _Instance = Instance.new(Class);
    end;

    for Property, Value in next, Properties do
        _Instance[Property] = Value;
    end;

    if Properties.PlaceholderColor3 ~= nil and _Instance:IsA('TextBox') and Properties.PlaceholderColor3 == Library.PlaceholderColor then
        table.insert(Library.Placeholders, _Instance);
    end;

    return _Instance;
end;

-- animation helpers
function Library:Tween(Inst, Time, Props, Style)
    local T = TweenService:Create(Inst, TweenInfo.new(Time, Style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), Props);
    T:Play();
    return T;
end;

function Library:PopIn(Inst, From, Time)
    local Scale = Inst:FindFirstChild('PopScale');
    if not Scale then
        Scale = Instance.new('UIScale');
        Scale.Name = 'PopScale';
        Scale.Parent = Inst;
    end;
    Scale.Scale = From or 0.92;
    Library:Tween(Scale, Time or 0.18, { Scale = 1 });
end;

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1;

    local Stroke = Library:Create('UIStroke', {
        Color = Library.TextStrokeColor;
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Parent = Inst;
    });

    Library:AddToRegistry(Stroke, { Color = 'TextStrokeColor' });
end;

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create('TextLabel', {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = 16;
        TextStrokeTransparency = 0;
    });

    Library:ApplyTextStroke(_Instance);

    Library:AddToRegistry(_Instance, {
        TextColor3 = 'FontColor';
    }, IsHud);

    return Library:Create(_Instance, Properties);
end;

function Library:MakeDraggable(Instance, Cutoff)
    Instance.Active = true;

    Instance.InputBegan:Connect(function(Input)
        if IsClick(Input) then
            if Library:MouseIsOverOpenedFrame(Instance) then return end
            local ObjPos = Vector2.new(
                Mouse.X - Instance.AbsolutePosition.X,
                Mouse.Y - Instance.AbsolutePosition.Y
            );

            if ObjPos.Y > (Cutoff or 40) then
                return;
            end;

            local LastX, LastY;

            while IsHeld(Input) do
                local X, Y = Mouse.X, Mouse.Y;

                if X ~= LastX or Y ~= LastY then
                    LastX, LastY = X, Y;
                    Instance.Position = UDim2.fromOffset(
                        X - ObjPos.X + (Instance.Size.X.Offset * Instance.AnchorPoint.X),
                        Y - ObjPos.Y + (Instance.Size.Y.Offset * Instance.AnchorPoint.Y)
                    );
                end;

                RenderStepped:Wait();
            end;
        end;
    end)
end;

function Library:AddToolTip(InfoStr, HoverInstance)
    local X, Y = Library:GetTextBounds(InfoStr, Library.Font, 14);
    local Tooltip = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,

        Size = UDim2.fromOffset(X + 5, Y + 4),
        ZIndex = 100,
        Parent = Library.ScreenGui,

        Visible = false,
    })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(3, 1),
        Size = UDim2.fromOffset(X, Y);
        TextSize = 14;
        Text = InfoStr,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = Tooltip.ZIndex + 1,

        Parent = Tooltip;
    });

    Library:AddToRegistry(Tooltip, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });

    Library:AddToRegistry(Label, {
        TextColor3 = 'FontColor',
    });

    local IsHovering = false

    HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame(HoverInstance) then
            return
        end

        IsHovering = true

        Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tooltip.Visible = true

        while IsHovering do
            RunService.Heartbeat:Wait()
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end
    end)

    HoverInstance.MouseLeave:Connect(function()
        IsHovering = false
        Tooltip.Visible = false
    end)
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault)
    HighlightInstance.MouseEnter:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, Properties do
            local Value = Library[ColorIdx] or ColorIdx;
            if typeof(Value) == 'Color3' then
                Library:Tween(Instance, 0.12, { [Property] = Value });
            else
                Instance[Property] = Value;
            end;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)

    HighlightInstance.MouseLeave:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, PropertiesDefault do
            local Value = Library[ColorIdx] or ColorIdx;
            if typeof(Value) == 'Color3' then
                Library:Tween(Instance, 0.12, { [Property] = Value });
            else
                Instance[Property] = Value;
            end;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)
end;

-- Ctx is the GuiObject being interacted with. Anything inside a settings popup
-- (or inside a parent of a nested popup) is never blocked by that popup.
function Library:MouseIsOverOpenedFrame(Ctx, IgnorePopups)
    for Frame, _ in next, Library.OpenedFrames do
        if Library:IsMouseOverFrame(Frame) then
            return true;
        end;
    end;

    if IgnorePopups then
        return false;
    end;

    local Allowed = {};

    if typeof(Ctx) == 'Instance' then
        for _, Menu in next, Library.SettingsMenus do
            if Ctx:IsDescendantOf(Menu.Outer) then
                local Walk, Guard = Menu, 0;
                while Walk and Guard < 16 do
                    Guard = Guard + 1;
                    Allowed[Walk] = true;
                    Walk = Walk.ParentSettings;
                end;
                break;
            end;
        end;
    end;

    for _, Menu in next, Library.SettingsMenus do
        if Menu.Opened and not Allowed[Menu] and Library:IsMouseOverFrame(Menu.Outer) then
            return true;
        end;
    end;

    return false;
end;

function Library:IsMouseOverFrame(Frame)
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;

    if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then

        return true;
    end;
end;

-- raises the ZIndex of an instance and everything inside it
function Library:BumpZIndex(Inst, Amount)
    if Inst:IsA('GuiObject') then
        Inst.ZIndex = Inst.ZIndex + Amount;
    end;

    for _, Desc in next, Inst:GetDescendants() do
        if Desc:IsA('GuiObject') then
            Desc.ZIndex = Desc.ZIndex + Amount;
        end;
    end;
end;

-- closes every open settings context menu (Toggle:AddSettings)
function Library:CloseSettingsMenus()
    for _, Menu in next, Library.SettingsMenus do
        if Menu.Opened then
            Menu:Hide();
        end;
    end;
end;

function Library:OnLongPress(Inst, Callback, Time)
    Inst.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.Touch then return end
        local Start = Input.Position

        task.delay(Time or 0.4, function()
            if IsHeld(Input) and (Input.Position - Start).Magnitude < 12 then
                Library.LongPressActive = true
                Callback()
                while IsHeld(Input) do RenderStepped:Wait() end
                task.wait(0.2)
                Library.LongPressActive = false
            end
        end)
    end)
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update();
    end;
end;

function Library:AddSearchable(Box, Info, Inst, Kind)
    if Info.Searchable ~= true then return end
    local Text = Info.Text
    if type(Text) ~= 'string' or Text == '' then return end

    local Cur, Guard = Box, 0
    local WindowTab, TabboxTab, GroupName

    while Cur and Guard < 16 do
        Guard = Guard + 1
        -- elements living inside a settings context menu can't be jumped to
        if Cur.NoSearch then return end
        WindowTab = WindowTab or Cur.WindowTab
        TabboxTab = TabboxTab or Cur.TabboxTab
        GroupName = GroupName or Cur.GroupName
        Cur = Cur.ParentBox
    end

    local Path = WindowTab and WindowTab.Name or ''
    if GroupName and GroupName ~= '' then
        Path = Path .. ' > ' .. GroupName
    end

    table.insert(Library.Searchables, {
        Text = Text;
        TextLower = Text:lower();
        Hay = (Text .. ' ' .. Path .. ' ' .. tostring(Info.Keywords or '')):lower();
        Path = Path;
        Instance = Inst;
        Kind = Kind;
        Owner = Box;
        WindowTab = WindowTab;
        TabboxTab = TabboxTab;
    });
end;

function Library:IsSearchableAvailable(Entry)
    local Inst = Entry.Instance
    if not Inst or not Inst.Parent or not Inst:IsDescendantOf(ScreenGui) then
        return false
    end

    local Cur, Guard = Entry.Owner, 0
    while Cur and Guard < 16 do
        Guard = Guard + 1
        if Cur.Holder and not Cur.Holder.Visible then
            return false
        end
        Cur = Cur.ParentBox
    end

    return true
end;

function Library:GoToSearchable(Entry)
    if not Library:IsSearchableAvailable(Entry) then
        return Library:Notify('That element is currently hidden.', 2)
    end

    if Entry.WindowTab then Entry.WindowTab:ShowTab() end
    if Entry.TabboxTab then Entry.TabboxTab:Show() end

    task.spawn(function()
        RenderStepped:Wait();

        local Inst = Entry.Instance
        if not Inst or not Inst.Parent then return end

        local Side = Inst:FindFirstAncestorWhichIsA('ScrollingFrame')
        if Side then
            local Y = Inst.AbsolutePosition.Y - Side.AbsolutePosition.Y + Side.CanvasPosition.Y
            local Max = math.max(Side.AbsoluteCanvasSize.Y - Side.AbsoluteSize.Y, 0)

            TweenService:Create(Side, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                CanvasPosition = Vector2.new(0, math.clamp(Y - 24, 0, Max))
            }):Play()
        end

        local W = Entry.Kind == 'Toggle' and (Inst.Parent.AbsoluteSize.X - 2) or (Inst.AbsoluteSize.X + 6)

        local Flash = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BackgroundTransparency = 0.7;
            BorderSizePixel = 0;
            Position = UDim2.fromOffset(-3, -3);
            Size = UDim2.fromOffset(W, Inst.AbsoluteSize.Y + 6);
            ZIndex = 12;
            Parent = Inst;
        });

        TweenService:Create(Flash, TweenInfo.new(1.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.4), {
            BackgroundTransparency = 1
        }):Play()

        task.delay(1.8, function() Flash:Destroy() end)
    end)
end;

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB;
end;

function Library:GetTextBounds(Text, Font, Size, Resolution)
    local Bounds = TextService:GetTextSize(Text, Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end;

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color);
    return Color3.fromHSV(H, S, V / 1.5);
end;
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor);
Library.GradientColor = Library:GetDarkerColor(Library.MainColor);

Library.ColorTransparency = { BackgroundColor = 0; MainColor = 0; AccentColor = 0; ElementColor = 0; FontColor = 0; TextStrokeColor = 0; WindowColor = 0; PanelColor = 0; GroupboxColor = 0; GradientColor = 0; };
Library.TransparencyCache = {};   -- shared with the open/close fade in CreateWindow
Library.IsOpen = false;
Library.WindowOuter = nil;

-- sets a transparency prop and keeps the open/close fade cache in sync
function Library:SetTransparencyProp(Inst, Prop, Value)
    local Cache = Library.TransparencyCache[Inst];

    if Cache and Cache[Prop] ~= nil then
        Cache[Prop] = Value;
        if not Library.IsOpen then
            return; -- menu is faded out, it will fade in to the new value
        end;
    end;

    Inst[Prop] = Value;
end;

-- applies the transparency of whatever colour key an instance is registered to
-- (backgrounds, text and the text stroke each have their own transparency slot)
function Library:ApplyColorTransparency(Inst)
    if Inst:IsA('UIGradient') then
        if Inst.Parent and Library.RegistryMap[Inst] then
            Inst.Transparency = NumberSequence.new(Library.ColorTransparency.GradientColor or 0);
        end;
        return;
    end;

    local Window = Library.WindowOuter;
    if not Window or not Inst.Parent then return end;

    local Reg = Library.RegistryMap[Inst];
    if not Reg then return end;

    local Gui = Inst:IsA('UIStroke') and Inst.Parent or Inst;
    if not Gui:IsA('GuiObject') then return end;

    -- only the main window, and not the search results list (zindex 30+)
    if not Inst:IsDescendantOf(Window) or Gui.ZIndex >= 30 then return end;

    local Properties = Reg.Properties;

    if Inst:IsA('UIStroke') then
        local T = type(Properties.Color) == 'string' and Library.ColorTransparency[Properties.Color];
        if T then Library:SetTransparencyProp(Inst, 'Transparency', T) end;
        return;
    end;

    local TextKey = Properties.TextColor3;
    if type(TextKey) == 'string' and (Inst:IsA('TextLabel') or Inst:IsA('TextBox') or Inst:IsA('TextButton')) then
        local T = Library.ColorTransparency[TextKey];
        if T then Library:SetTransparencyProp(Inst, 'TextTransparency', T) end;
    end;

    local Key = Properties.BackgroundColor3;
    if type(Key) ~= 'string' then return end;

    local T = Library.ColorTransparency[Key];
    if T == nil then return end;

    Library:SetTransparencyProp(Inst, 'BackgroundTransparency', T);

    -- the black outline frame behind an inset frame would show through, so match it
    local Parent = Inst.Parent;
    if Parent and Parent:IsA('Frame') and Inst.BorderMode == Enum.BorderMode.Inset then
        local ParentReg = Library.RegistryMap[Parent];
        if not (ParentReg and ParentReg.Properties.BackgroundColor3) then
            Library:SetTransparencyProp(Parent, 'BackgroundTransparency', T);
        end;
    end;
end;

function Library:AddToRegistry(Instance, Properties, IsHud)
    local Idx = #Library.Registry + 1;
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    };

    table.insert(Library.Registry, Data);
    Library.RegistryMap[Instance] = Data;

    if IsHud then
        table.insert(Library.HudRegistry, Data);
    end;

    if (type(Properties.TextColor3) == 'string' and Instance:IsA('GuiObject'))
        or (type(Properties.Color) == 'string' and Instance:IsA('UIStroke')) then
        -- labels are registered before they are parented, so apply once they land in the window
        Instance:GetPropertyChangedSignal('Parent'):Connect(function()
            task.defer(Library.ApplyColorTransparency, Library, Instance);
        end);
        Library:ApplyColorTransparency(Instance);
    end;

    if Instance:IsA('UIGradient') then
        Library:ApplyColorTransparency(Instance);
    end;

    if Properties.BackgroundColor3 and Instance:IsA('GuiObject') then
        -- some elements swap their background color at runtime (tabs, toggles), so re-apply when it changes
        Instance:GetPropertyChangedSignal('BackgroundColor3'):Connect(function()
            task.defer(Library.ApplyColorTransparency, Library, Instance);
        end);

        Library:ApplyColorTransparency(Instance);
    end;
end;

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance];

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx);
            end;
        end;

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx);
            end;
        end;

        Library.RegistryMap[Instance] = nil;
    end;
end;

function Library:UpdateColorsUsingRegistry()
    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            if type(ColorIdx) == 'string' then
                Object.Instance[Property] = Library[ColorIdx];
            elseif type(ColorIdx) == 'function' then
                Object.Instance[Property] = ColorIdx()
            end
        end;

        Library:ApplyColorTransparency(Object.Instance);
    end;

    for _, Box in next, Library.Placeholders do
        if Box.Parent then Box.PlaceholderColor3 = Library.PlaceholderColor end;
    end;
end;

-- Source: an asset id, rbxassetid:// link, http(s) url (downloaded once and cached) or a file in your workspace
function Library:SetBackgroundImage(Source, Transparency, Tint)
    local Label = Library.BackgroundImageLabel;
    if not Label then return end;

    Library.BackgroundImageTransparency = Transparency or Library.BackgroundImageTransparency or 0.5;
    if Tint then Label.ImageColor3 = Tint end;

    local function Show(Image)
        Label.Image = Image or '';
        Library:SetTransparencyProp(Label, 'ImageTransparency', (Image and Image ~= '') and Library.BackgroundImageTransparency or 1);
    end;

    if Source == nil or Source == '' then
        Show(nil);
        return;
    end;

    if Source == Library.BackgroundImageSource and Label.Image ~= '' then
        Show(Label.Image);
        return;
    end;
    Library.BackgroundImageSource = Source;

    Source = tostring(Source);
    if Source:match('^%d+$') then
        Show('rbxassetid://' .. Source);
    elseif Source:match('^rbxassetid://') or Source:match('^rbxasset://') then
        Show(Source);
    elseif Source:match('^https?://') then
        task.spawn(function()
            local Send = request or http_request or (syn and syn.request);
            if not (Send and writefile and getcustomasset) then return Library:Notify('Background image needs request, writefile and getcustomasset', 4) end;

            local Name = 'rawr_bg_' .. tostring(#Source) .. '_' .. Source:gsub('%W', ''):sub(-24) .. '.png';
            if not (isfile and isfile(Name)) then
                local Ok, Res = pcall(Send, { Url = Source, Method = 'GET' });
                if not (Ok and Res and Res.Body and #Res.Body > 100) then return Library:Notify('Could not download the background image', 4) end;
                writefile(Name, Res.Body);
            end;

            local Ok, Asset = pcall(getcustomasset, Name);
            if Ok and Source == Library.BackgroundImageSource then Show(Asset) end;
        end);
    elseif getcustomasset and isfile and isfile(Source) then
        local Ok, Asset = pcall(getcustomasset, Source);
        if Ok then Show(Asset) end;
    else
        Library:Notify('Background image not found', 3);
    end;
end;

function Library:GiveSignal(Signal)
    -- Only used for signals not attached to library instances, as those should be cleaned up on object destruction by Roblox
    table.insert(Library.Signals, Signal)
end

function Library:Unload()
    -- Unload all of the signals
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        Connection:Disconnect()
    end

     -- Call our unload callback, maybe to undo some hooks etc
    if Library.OnUnload then
        Library.OnUnload()
    end

    ScreenGui:Destroy()
end

function Library:OnUnload(Callback)
    Library.OnUnload = Callback
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance);
    end;
end))

-- forward declared so the addons below (AddSettings) can build groupbox-like containers
local BaseGroupbox = {};
local BaseAddons = {};

do
    local Funcs = {};

    function Funcs:AddColorPicker(Idx, Info)
        local ToggleLabel = self.TextLabel;
        -- local Container = self.Container;

        assert(Info.Default, 'AddColorPicker: Missing default value.');

        local ColorPicker = {
            Value = Info.Default;
            Transparency = Info.Transparency or 0;
            Type = 'ColorPicker';
            Title = type(Info.Title) == 'string' and Info.Title or 'Color picker',
            Callback = Info.Callback or function(Color) end;
        };

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color3.toHSV(Color);

            ColorPicker.Hue = H;
            ColorPicker.Sat = S;
            ColorPicker.Vib = V;
        end;

        ColorPicker:SetHSVFromRGB(ColorPicker.Value);

        local DisplayFrame = Library:Create('Frame', {
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 28, 0, 14);
            ZIndex = 6;
            Parent = ToggleLabel;
        });

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        local CheckerFrame = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(0, 27, 0, 13);
            ZIndex = 5;
            Image = 'http://www.roblox.com/asset/?id=12977615774';
            Visible = not not Info.Transparency;
            Parent = DisplayFrame;
        });

        local PickerFrameOuter = Library:Create('Frame', {
            Name = 'Color';
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, Info.Transparency and 271 or 253);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        });

        local function UpdatePickerPosition()
            if not PickerFrameOuter.Visible then return end
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18);
        end

        DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(UpdatePickerPosition)
        PickerFrameOuter:GetPropertyChangedSignal('Visible'):Connect(function()
            UpdatePickerPosition()
            if PickerFrameOuter.Visible then Library:PopIn(PickerFrameOuter) end
        end)

        local PickerFrameInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        });

        local Highlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local SatVibMapOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 4, 0, 25);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local SatVibMapInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        });

        local SatVibMap = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = 'rbxassetid://4155801252';
            Parent = SatVibMapInner;
        });

        local CursorOuter = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        });

        local CursorInner = Library:Create('ImageLabel', {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 208, 0, 25);
            Size = UDim2.new(0, 15, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local HueSelectorInner = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        });

        local HueCursor = Library:Create('Frame', { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        });

        local HueBoxOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(4, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner;
        });

        local HueBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        });

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        });

        local HueBox = Library:Create('TextBox', {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Library.PlaceholderColor;
            PlaceholderText = 'Hex color',
            Text = '#FFFFFF',
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 20,
            Parent = HueBoxInner;
        });

        Library:ApplyTextStroke(HueBox);

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner
        });

        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild('TextBox'), {
            Text = '255, 255, 255',
            PlaceholderText = 'RGB color',
            TextColor3 = Library.FontColor
        });

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor;
        
        if Info.Transparency then 
            TransparencyBoxOuter = Library:Create('Frame', {
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(4, 251);
                Size = UDim2.new(1, -8, 0, 15);
                ZIndex = 19;
                Parent = PickerFrameInner;
            });

            TransparencyBoxInner = Library:Create('Frame', {
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            });

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = 'OutlineColor' });

            Library:Create('ImageLabel', {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = 'http://www.roblox.com/asset/?id=12978095818';
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            });

            TransparencyCursor = Library:Create('Frame', { 
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            });
        end;

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(5, 5);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = 14;
            Text = ColorPicker.Title,--Info.Default;
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        });


        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create('Frame', {
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            });

            Library:Create('UIListLayout', {
                Name = 'Layout',
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            });

            Library:Create('UIPadding', {
                Name = 'Padding',
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            });

            local function updateMenuPosition()
                if not ContextMenu.Container.Visible then return end
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA('TextLabel') then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(updateMenuPosition)
            ContextMenu.Container:GetPropertyChangedSignal('Visible'):Connect(function()
                updateMenuPosition()
                if ContextMenu.Container.Visible then Library:PopIn(ContextMenu.Container) end
            end)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });

            function ContextMenu:Show()
                self.Container.Visible = true
            end

            function ContextMenu:Hide()
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if type(Callback) ~= 'function' then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = 13;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                });

                Library:OnHighlight(Button, Button, 
                    { TextColor3 = 'AccentColor' },
                    { TextColor3 = 'FontColor' }
                );

                Button.InputBegan:Connect(function(Input)
                    if not IsClick(Input) then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption('Copy color', function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify('Copied color!', 2)
            end)

            ContextMenu:AddOption('Paste color', function()
                if not Library.ColorClipboard then
                    return Library:Notify('You have not copied a color!', 2)
                end
                ColorPicker:SetValueRGB(Library.ColorClipboard)
            end)


            ContextMenu:AddOption('Copy HEX', function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify('Copied hex code to clipboard!', 2)
            end)

            ContextMenu:AddOption('Copy RGB', function()
                pcall(setclipboard, table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', '))
                Library:Notify('Copied RGB values to clipboard!', 2)
            end)

        end

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(Highlight, { BackgroundColor3 = 'AccentColor'; });
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = 'ElementColor'; BorderColor3 = 'InlineColor'; });
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = 'ElementColor'; BorderColor3 = 'InlineColor'; });
        Library:AddToRegistry(RgbBox, { TextColor3 = 'FontColor', });
        Library:AddToRegistry(HueBox, { TextColor3 = 'FontColor', });

        local SequenceTable = {};

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)));
        end;

        local HueSelectorGradient = Library:Create('UIGradient', {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        });

        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == 'Color3' then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match('(%d+),%s*(%d+),%s*(%d+)')
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib);
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1);

            Library:Create(DisplayFrame, {
                BackgroundColor3 = ColorPicker.Value;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            });

            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value;
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0);
            end;

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0);
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0);

            HueBox.Text = '#' .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', ')

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value);
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value);
        end;

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func;
            Func(ColorPicker.Value)
        end;

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == 'Color' then
                    Frame.Visible = false;
                    Library.OpenedFrames[Frame] = nil;
                end;
            end;

            PickerFrameOuter.Visible = true;
            Library.OpenedFrames[PickerFrameOuter] = true;
        end;

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false;
            Library.OpenedFrames[PickerFrameOuter] = nil;
        end;

        function ColorPicker:SetValue(HSV, Transparency)
            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3]);

            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        SatVibMap.InputBegan:Connect(function(Input)
            if IsClick(Input) then
                while IsHeld(Input) do
                    local MinX = SatVibMap.AbsolutePosition.X;
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X;
                    local MouseX = math.clamp(Mouse.X, MinX, MaxX);

                    local MinY = SatVibMap.AbsolutePosition.Y;
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y;
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY);

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX);
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();

                    RenderStepped:Wait();
                end;

                Library:AttemptSave();
            end;
        end);

        HueSelectorInner.InputBegan:Connect(function(Input)
            if IsClick(Input) then
                while IsHeld(Input) do
                    local MinY = HueSelectorInner.AbsolutePosition.Y;
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y;
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY);

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();

                    RenderStepped:Wait();
                end;

                Library:AttemptSave();
            end;
        end);

        DisplayFrame.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Library:MouseIsOverOpenedFrame(DisplayFrame) then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end;
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame(DisplayFrame) then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end);

        -- [TOUCH] long press opens the copy/paste menu (right click replacement)
        Library:OnLongPress(DisplayFrame, function()
            ContextMenu:Show()
            ColorPicker:Hide()
        end)

        if TransparencyBoxInner then
            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if IsClick(Input) then
                    while IsHeld(Input) do
                        local MinX = TransparencyBoxInner.AbsolutePosition.X;
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X;
                        local MouseX = math.clamp(Mouse.X, MinX, MaxX);

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX));

                        ColorPicker:Display();

                        RenderStepped:Wait();
                    end;

                    Library:AttemptSave();
                end;
            end);
        end;

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if IsClick(Input) then
                local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ColorPicker:Hide();
                end;

                if not Library:IsMouseOverFrame(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end;

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if not Library:IsMouseOverFrame(ContextMenu.Container) and not Library:IsMouseOverFrame(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        -- when living inside a settings context menu, the picker has to draw above it
        if self.Groupbox and self.Groupbox.InSettings then
            Library:BumpZIndex(PickerFrameOuter, 10);
            Library:BumpZIndex(ContextMenu.Container, 10);
        end;

        ColorPicker:Display();
        ColorPicker.DisplayFrame = DisplayFrame

        Options[Idx] = ColorPicker;

        return self;
    end;

    function Funcs:AddKeyPicker(Idx, Info)
        local ParentObj = self;
        local ToggleLabel = self.TextLabel;
        local Container = self.Container;

        assert(Info.Default, 'AddKeyPicker: Missing default value.');

        local KeyPicker = {
            Value = Info.Default;
            Toggled = false;
            Mode = Info.Mode or 'Toggle'; -- Always, Toggle, Hold
            Type = 'KeyPicker';
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;

            SyncToggleState = Info.SyncToggleState or false;
        };

        if KeyPicker.SyncToggleState then
            Info.Modes = { 'Toggle' }
            Info.Mode = 'Toggle'
        end

        local PickOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        });

        local PickInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        });

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 13;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        });

        local ModeSelectOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
            Size = UDim2.new(0, 60, 0, (#(Info.Modes or { 'Always', 'Toggle', 'Hold' }) + 2) * 15 + 2);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        });

        local function UpdateModePosition()
            if not ModeSelectOuter.Visible then return end;
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
        end;

        ToggleLabel:GetPropertyChangedSignal('AbsolutePosition'):Connect(UpdateModePosition);
        ModeSelectOuter:GetPropertyChangedSignal('Visible'):Connect(function()
            UpdateModePosition();
            if ModeSelectOuter.Visible then Library:PopIn(ModeSelectOuter) end;
        end);

        local ModeSelectInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        });

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        });

        local ContainerLabel = Library:CreateLabel({
            TextXAlignment = Enum.TextXAlignment.Left;
            Size = UDim2.new(1, 0, 0, 18);
            TextSize = 13;
            Visible = false;
            ZIndex = 110;
            Parent = Library.KeybindContainer;
        },  true);

        local Modes = Info.Modes or { 'Always', 'Toggle', 'Hold' };
        local ModeButtons = {};

        for Idx, Mode in next, Modes do
            local ModeButton = {};

            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            });

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect();
                end;

                KeyPicker.Mode = Mode;

                Label.TextColor3 = Library.AccentColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'AccentColor';

                ModeSelectOuter.Visible = false;
            end;

            function ModeButton:Deselect()
                KeyPicker.Mode = nil;

                Label.TextColor3 = Library.FontColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'FontColor';
            end;

            Label.InputBegan:Connect(function(Input)
                if IsClick(Input) then
                    ModeButton:Select();
                    Library:AttemptSave();
                end;
            end);

            if Mode == KeyPicker.Mode then
                ModeButton:Select();
            end;

            ModeButtons[Mode] = ModeButton;
        end;

        local Picking = false;
        local StartPicking;

        function KeyPicker:Unbind()
            KeyPicker.Value = 'None';
            KeyPicker.Toggled = false;
            DisplayLabel.Text = 'None';
            Library:SafeCallback(KeyPicker.ChangedCallback, Enum.KeyCode.Unknown);
            Library:SafeCallback(KeyPicker.Changed, Enum.KeyCode.Unknown);
            Library:AttemptSave();
            KeyPicker:Update();
        end;

        for _, Action in next, { 'Set key', 'Unbind' } do
            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Action;
                ZIndex = 16;
                Parent = ModeSelectInner;
            });

            Label.InputBegan:Connect(function(Input)
                if IsClick(Input) then
                    ModeSelectOuter.Visible = false;

                    if Action == 'Unbind' then
                        if not Picking then KeyPicker:Unbind() end;
                    else
                        StartPicking();
                    end;
                end;
            end);
        end;

        function KeyPicker:Update()
            if Info.NoUI then
                return;
            end;

            local State = KeyPicker:GetState();

            ContainerLabel.Text = string.format('[%s] %s (%s)', KeyPicker.Value, Info.Text, KeyPicker.Mode);

            ContainerLabel.Visible = true;
            ContainerLabel.TextColor3 = State and Library.AccentColor or Library.FontColor;

            Library.RegistryMap[ContainerLabel].Properties.TextColor3 = State and 'AccentColor' or 'FontColor';

            local YSize = 0
            local XSize = 0

            for _, Label in next, Library.KeybindContainer:GetChildren() do
                if Label:IsA('TextLabel') and Label.Visible then
                    YSize = YSize + 18;
                    if (Label.TextBounds.X > XSize) then
                        XSize = Label.TextBounds.X
                    end
                end;
            end;

            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10, 210), 0, YSize + 23)
        end;

        function KeyPicker:GetState()
            if KeyPicker.Mode == 'Always' then
                return true;
            elseif KeyPicker.Mode == 'Hold' then
                if KeyPicker.Value == 'None' then
                    return false;
                end

                local Key = KeyPicker.Value;

                if Key == 'MB1' or Key == 'MB2' or Key == 'MB3' then
                    return Key == 'MB1' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                        or Key == 'MB2' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                        or Key == 'MB3' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3);
                else
                    return InputService:IsKeyDown(Enum.KeyCode[KeyPicker.Value]);
                end;
            else
                return KeyPicker.Toggled;
            end;
        end;

        function KeyPicker:SetValue(Data)
            local Key, Mode = Data[1], Data[2];
            DisplayLabel.Text = Key;
            KeyPicker.Value = Key;
            ModeButtons[Mode]:Select();
            KeyPicker:Update();
        end;

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:DoClick()
            if ParentObj.Type == 'Toggle' and KeyPicker.SyncToggleState then
                ParentObj:SetValue(not ParentObj.Value)
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)
        end

        function StartPicking()
            if Picking then return end;
            Picking = true;

            DisplayLabel.Text = '';

            local Break;

            task.spawn(function()
                local Dots = 0;
                while (not Break) do
                    Dots = Dots % 3 + 1;
                    DisplayLabel.Text = string.rep('.', Dots);
                    task.wait(0.4);
                end;
            end);

            -- so the click that started picking is not captured
            task.wait(0.2);

            local Event;
            Event = InputService.InputBegan:Connect(function(Input)
                local Key;
                local Code = Input.KeyCode;

                if Input.UserInputType == Enum.UserInputType.Keyboard then
                    Key = Input.KeyCode.Name;
                elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    Key = 'MB1';
                elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                    Key = 'MB2';
                elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
                    Key = 'MB3';
                end;

                if not Key then
                    return;
                end;

                Break = true;
                Event:Disconnect();

                -- backspace, or clicking the box again, unbinds
                if Key == 'Backspace' or (Key == 'MB1' and Library:IsMouseOverFrame(PickOuter)) then
                    Picking = false;
                    KeyPicker:Unbind();
                    return;
                end;

                DisplayLabel.Text = Key;
                KeyPicker.Value = Key;

                Library:SafeCallback(KeyPicker.ChangedCallback, Code or Input.UserInputType)
                Library:SafeCallback(KeyPicker.Changed, Code or Input.UserInputType)

                Library:AttemptSave();

                -- wait a frame so this same press does not also trigger the new bind
                task.defer(function()
                    Picking = false;
                    KeyPicker:Update();
                end);
            end);
        end;

        PickOuter.InputBegan:Connect(function(Input)
            if Library:MouseIsOverOpenedFrame(PickOuter) then
                return;
            end;

            -- [TOUCH] tapping the box opens the menu (set key / unbind / mode)
            if Input.UserInputType == Enum.UserInputType.Touch then
                ModeSelectOuter.Visible = not ModeSelectOuter.Visible;
            elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                StartPicking();
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                ModeSelectOuter.Visible = true;
            end;
        end);

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if InputService:GetFocusedTextBox() then
                return;
            end;

            if (not Picking) and Input.KeyCode == Enum.KeyCode.Backspace and Library:IsMouseOverFrame(PickOuter) then
                -- only when the box is really on screen
                local Node = PickOuter;
                while Node and Node:IsA('GuiObject') and Node.Visible do
                    Node = Node.Parent;
                end;

                if Node and not Node:IsA('GuiObject') then
                    KeyPicker:Unbind();
                    return;
                end;
            end;

            if (not Picking) then
                if KeyPicker.Mode == 'Toggle' then
                    local Key = KeyPicker.Value;

                    if Key == 'MB1' or Key == 'MB2' or Key == 'MB3' then
                        if Key == 'MB1' and Input.UserInputType == Enum.UserInputType.MouseButton1
                        or Key == 'MB2' and Input.UserInputType == Enum.UserInputType.MouseButton2
                        or Key == 'MB3' and Input.UserInputType == Enum.UserInputType.MouseButton3 then
                            KeyPicker.Toggled = not KeyPicker.Toggled
                            KeyPicker:DoClick()
                        end;
                    elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            KeyPicker.Toggled = not KeyPicker.Toggled;
                            KeyPicker:DoClick()
                        end;
                    end;
                end;

                KeyPicker:Update();
            end;

            if IsClick(Input) then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize;

                -- [TOUCH] don't instantly close the menu on the same tap that opened it
                if (Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y)
                    and not Library:IsMouseOverFrame(PickOuter) then

                    ModeSelectOuter.Visible = false;
                end;
            end;
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if InputService:GetFocusedTextBox() then
                return;
            end;

            if (not Picking) then
                KeyPicker:Update();
            end;
        end))

        -- when living inside a settings context menu, the mode menu has to draw above it
        if self.Groupbox and self.Groupbox.InSettings then
            Library:BumpZIndex(ModeSelectOuter, 10);
        end;

        KeyPicker:Update();

        Options[Idx] = KeyPicker;

        return self;
    end;

    function Funcs:AddSettings(Idx, Info)
        if type(Idx) == 'table' and Info == nil then
            Info = Idx;
            Idx = nil;
        end;

        Info = Info or {};

        local ParentObj = self;
        local ToggleLabel = self.TextLabel;

        assert(ToggleLabel, 'AddSettings: can only be attached to a Toggle or a Label.');

        local Width = math.max(tonumber(Info.Width) or 200, 120);
        local ZOffset = 7;

        local Settings = {
            Type = 'Settings';
            Opened = false;
            Title = type(Info.Title) == 'string' and Info.Title or (type(Info.Text) == 'string' and Info.Text or 'Settings');
            Callback = Info.Callback or function(IsOpen) end;

            Width = Width;
            Children = {};

            -- sizing hints read by AddSlider / AddToggle so they fit the narrower popup
            SliderMaxSize = Width - 16;
            ToggleLabelWidth = Width - 33;
            ToggleRegionWidth = math.max(Width - 33 - 46, 40);

            IsSettings = true;
            InSettings = true;
            NoSearch = true;
        };

        -- find owning groupbox / parent settings menu (for nesting)
        Settings.ParentBox = self.Groupbox;

        do
            local Walk, Guard = self.Groupbox, 0;
            while Walk and Guard < 16 do
                Guard = Guard + 1;
                if Walk.IsSettings then
                    Settings.ParentSettings = Walk;
                    break;
                end;
                Walk = Walk.ParentBox;
            end;
        end;

        -- ---- the button on the toggle ----
        local GearOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 15, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        });

        local GearInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = GearOuter;
        });

        Library:AddToRegistry(GearInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local IconParts = {};

        if type(Info.Icon) == 'string' and Info.Icon ~= '' then
            local Img = Library:Create('ImageLabel', {
                AnchorPoint = Vector2.new(0.5, 0.5);
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.new(0, 11, 0, 11);
                Image = Info.Icon;
                ImageColor3 = Library.FontColor;
                ZIndex = 8;
                Parent = GearInner;
            });

            Library:AddToRegistry(Img, { ImageColor3 = 'FontColor'; });
            table.insert(IconParts, { Inst = Img; Prop = 'ImageColor3'; });
        else
            for i = 0, 2 do
                local Line = Library:Create('Frame', {
                    BackgroundColor3 = Library.FontColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0.5, -4, 0, 3 + (i * 3));
                    Size = UDim2.new(0, 8, 0, 1);
                    ZIndex = 8;
                    Parent = GearInner;
                });

                Library:AddToRegistry(Line, { BackgroundColor3 = 'FontColor'; });
                table.insert(IconParts, { Inst = Line; Prop = 'BackgroundColor3'; });
            end;
        end;

        local function SetIconColor(Key)
            for _, Part in next, IconParts do
                Part.Inst[Part.Prop] = Library[Key];

                local Reg = Library.RegistryMap[Part.Inst];
                if Reg then
                    Reg.Properties[Part.Prop] = Key;
                end;
            end;
        end;

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, GearOuter);
        end;

        -- ---- the popup ----
        local PopupOuter = Library:Create('Frame', {
            Name = 'SettingsMenu';
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.fromOffset(Width, 24);
            Visible = false;
            ZIndex = 10;
            Parent = ScreenGui;
        });

        -- invisible button underneath the contents: stops clicks reaching what is behind
        Library:Create('TextButton', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Text = '';
            AutoButtonColor = false;
            ZIndex = 10;
            Parent = PopupOuter;
        });

        local PopupInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 11;
            Parent = PopupOuter;
        });

        Library:AddToRegistry(PopupInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local PopupHighlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 12;
            Parent = PopupInner;
        });

        Library:AddToRegistry(PopupHighlight, {
            BackgroundColor3 = 'AccentColor';
        });

        local PopupTitle = Library:CreateLabel({
            Size = UDim2.new(1, -8, 0, 18);
            Position = UDim2.new(0, 4, 0, 2);
            TextSize = 14;
            Text = Settings.Title;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 12;
            Parent = PopupInner;
        });

        local PopupContainer = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 4, 0, 20);
            Size = UDim2.new(1, -4, 1, -20);
            ZIndex = 11;
            Parent = PopupInner;
        });

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = PopupContainer;
        });

        -- everything the groupbox functions create inside the popup gets lifted above the main window
        local Bumped = setmetatable({}, { __mode = 'k' });

        PopupContainer.DescendantAdded:Connect(function(Desc)
            task.defer(function()
                if Bumped[Desc] or not Desc.Parent then
                    return;
                end;

                if Desc:IsA('GuiObject') then
                    Bumped[Desc] = true;
                    Desc.ZIndex = Desc.ZIndex + ZOffset;
                end;
            end);
        end);

        Settings.Outer = PopupOuter;
        Settings.Container = PopupContainer;
        Settings.Button = GearOuter;
        Settings.TitleLabel = PopupTitle;

        setmetatable(Settings, BaseGroupbox);

        function Settings:Resize()
            local Size = 0;

            for _, Element in next, PopupContainer:GetChildren() do
                if (not Element:IsA('UIListLayout')) and Element.Visible then
                    Size = Size + Element.Size.Y.Offset;
                end;
            end;

            PopupOuter.Size = UDim2.fromOffset(Width, 20 + Size + 2 + 2);
        end;

        function Settings:SetTitle(Text)
            Settings.Title = Text;
            PopupTitle.Text = Text;
        end;

        local function UpdatePosition()
            local BtnPos, BtnSize = GearOuter.AbsolutePosition, GearOuter.AbsoluteSize;
            local View = ScreenGui.AbsoluteSize;
            local W, H = PopupOuter.AbsoluteSize.X, PopupOuter.AbsoluteSize.Y;

            local X = BtnPos.X;
            local Y = BtnPos.Y + BtnSize.Y + 3;

            -- keep it on screen
            if X + W > View.X - 4 then
                X = math.max(BtnPos.X + BtnSize.X - W, 4);
            end;

            if Y + H > View.Y - 4 then
                Y = math.max(BtnPos.Y - H - 3, 4);
            end;

            PopupOuter.Position = UDim2.fromOffset(X, Y);
        end;

        GearOuter:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            if Settings.Opened then
                UpdatePosition();
            end;
        end);

        PopupOuter:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
            if Settings.Opened then
                UpdatePosition();
            end;
        end);

        function Settings:Show()
            -- close every other menu except the ones this one is nested in
            local Keep, Walk = {}, Settings;
            while Walk do
                Keep[Walk] = true;
                Walk = Walk.ParentSettings;
            end;

            for _, Other in next, Library.SettingsMenus do
                if (not Keep[Other]) and Other.Opened then
                    Other:Hide();
                end;
            end;

            Settings.Opened = true;
            Settings:Resize();
            PopupOuter.Visible = true;
            UpdatePosition();
            Library:PopIn(PopupOuter);
            SetIconColor('AccentColor');

            Library:SafeCallback(Settings.Callback, true);
            Library:SafeCallback(Settings.Changed, true);
        end;

        function Settings:Hide()
            if not Settings.Opened then
                return;
            end;

            Settings.Opened = false;
            PopupOuter.Visible = false;
            SetIconColor('FontColor');

            for _, Child in next, Settings.Children do
                Child:Hide();
            end;

            Library:SafeCallback(Settings.Callback, false);
            Library:SafeCallback(Settings.Changed, false);
        end;

        function Settings:Toggle()
            if Settings.Opened then
                Settings:Hide();
            else
                Settings:Show();
            end;
        end;

        function Settings:OnChanged(Func)
            Settings.Changed = Func;
            Func(Settings.Opened);
        end;

        function Settings:ContainsMouse()
            if PopupOuter.Visible and Library:IsMouseOverFrame(PopupOuter) then
                return true;
            end;

            for _, Child in next, Settings.Children do
                if Child:ContainsMouse() then
                    return true;
                end;
            end;

            return false;
        end;

        GearOuter.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Library:MouseIsOverOpenedFrame(GearOuter) then
                Settings:Toggle();
            end;
        end);

        -- click anywhere else closes it
        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if not Settings.Opened then
                return;
            end;

            if not IsClick(Input) then
                return;
            end;

            if Settings:ContainsMouse() or Library:IsMouseOverFrame(GearOuter) then
                return;
            end;

            -- color pickers / dropdown lists belonging to the popup count as "inside"
            if Library:MouseIsOverOpenedFrame(nil, true) then
                return;
            end;

            Settings:Hide();
        end));

        Settings:AddBlank(3);
        Settings:Resize();

        table.insert(Library.SettingsMenus, Settings);

        if Settings.ParentSettings then
            table.insert(Settings.ParentSettings.Children, Settings);
        end;

        if type(Idx) == 'string' then
            Options[Idx] = Settings;
        end;

        ParentObj.Settings = Settings;

        return Settings;
    end;

    BaseAddons.__index = Funcs;
    BaseAddons.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;

-- (BaseGroupbox is forward declared above so settings menus can use it)

do
    local Funcs = {};

    function Funcs:AddBlank(Size)
        local Groupbox = self;
        local Container = Groupbox.Container;

        return Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            ZIndex = 1;
            Parent = Container;
        });
    end;

    function Funcs:AddLabel(Text, DoesWrap)
        local Label = {};

        local Groupbox = self;
        local Container = Groupbox.Container;

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 15);
            TextSize = 14;
            Text = Text;
            TextWrapped = DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });

        if DoesWrap then
            local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create('UIListLayout', {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            });
        end

        Label.TextLabel = TextLabel;
        Label.Container = Container;
        Label.Groupbox = Groupbox;

        function Label:SetText(Text)
            TextLabel.Text = Text

            if DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize();
        end

        if (not DoesWrap) then
            setmetatable(Label, BaseAddons);
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Label;
    end;

    function Funcs:AddButton(...)
        -- TODO: Eventually redo this
        local Button = {};
        local function ProcessButtonParams(Class, Obj, ...)
            local Props = select(1, ...)
            if type(Props) == 'table' then
                Obj.Text = Props.Text
                Obj.Func = Props.Func
                Obj.DoubleClick = Props.DoubleClick
                Obj.Tooltip = Props.Tooltip
                Obj.Searchable = Props.Searchable
                Obj.Keywords = Props.Keywords
            else
                Obj.Text = select(1, ...)
                Obj.Func = select(2, ...)
            end

            assert(type(Obj.Func) == 'function', 'AddButton: `Func` callback is missing.');
        end

        ProcessButtonParams('Button', Button, ...)

        local Groupbox = self;
        local Container = Groupbox.Container;

        local function CreateBaseButton(Button)
            local Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 20);
                ZIndex = 5;
            });

            local Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            });

            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
            });

            Library:Create('UIGradient', {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
                });
                Rotation = 90;
                Parent = Inner;
            });

            Library:AddToRegistry(Outer, {
                BorderColor3 = 'Black';
            });

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = 'ElementColor';
                BorderColor3 = 'InlineColor';
            });

            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = 'AccentColor' },
                { BorderColor3 = 'Black' }
            );

            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new('BindableEvent')
                local connection = event:Once(function(...)

                    if type(validator) == 'function' and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame(Button.Outer) then
                    return false
                end

                if not IsClick(Input) then
                    return false
                end

                return true
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if not ValidateClick(Input) then return end
                if Button.Locked then return end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'AccentColor' })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = 'Are you sure?'
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'FontColor' })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, 'Locked', false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func);
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)
        Library:AddSearchable(Groupbox, Button, Button.Outer, 'Button')

        function Button:AddTooltip(tooltip)
            if type(tooltip) == 'string' then
                Library:AddToolTip(tooltip, self.Outer)
            end
            return self
        end


        -- Button:AddButton(...) puts up to four buttons side by side on one row; SubButton:AddButton works too
        local Row = { Button }
        local function AddToRow(...)
            if #Row >= 4 then return Row[#Row] end
            local SubButton = {}

            ProcessButtonParams('SubButton', SubButton, ...)

            table.insert(Row, SubButton)
            local N = #Row
            Button.Outer.Size = UDim2.new(1 / N, -(4 + 4 * (N - 1)) / N, 0, 20)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(N - 1, 4 * (N - 1), 0, 0)
            SubButton.Outer.Size = UDim2.new(1, 0, 1, 0)
            SubButton.Outer.Parent = Button.Outer

            function SubButton:AddTooltip(tooltip)
                if type(tooltip) == 'string' then
                    Library:AddToolTip(tooltip, self.Outer)
                end
                return SubButton
            end

            function SubButton:AddButton(...)
                return AddToRow(...)
            end

            if type(SubButton.Tooltip) == 'string' then
                SubButton:AddTooltip(SubButton.Tooltip)
            end

            InitEvents(SubButton)
            Library:AddSearchable(Groupbox, SubButton, SubButton.Outer, 'Button')
            return SubButton
        end

        function Button:AddButton(...)
            return AddToRow(...)
        end

        if type(Button.Tooltip) == 'string' then
            Button:AddTooltip(Button.Tooltip)
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Button;
    end;

    function Funcs:AddDivider()
        local Groupbox = self;
        local Container = self.Container

        local Divider = {
            Type = 'Divider',
        }

        Groupbox:AddBlank(2);
        local DividerOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 5);
            ZIndex = 5;
            Parent = Container;
        });

        local DividerInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DividerOuter;
        });

        Library:AddToRegistry(DividerOuter, {
            BorderColor3 = 'Black';
        });

        Library:AddToRegistry(DividerInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        Groupbox:AddBlank(9);
        Groupbox:Resize();
    end

    function Funcs:AddInput(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Textbox = {
            Value = Info.Default or '';
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Type = 'Input';
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });

        Groupbox:AddBlank(1);

        local TextBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });

        local TextBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        });

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = 'ElementColor';
            BorderColor3 = 'InlineColor';
        });

        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = 'HoverColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, TextBoxOuter)
        end

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        });

        local Container = Library:Create('Frame', {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create('TextBox', {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Library.PlaceholderColor;
            PlaceholderText = Info.Placeholder or '';

            Text = Info.Default or '';
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            ZIndex = 7;
            Parent = Container;
        });

        Library:ApplyTextStroke(Box);

        function Textbox:SetValue(Text)
            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength);
            end;

            if Textbox.Numeric then
                if (not tonumber(Text)) and Text:len() > 0 then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text;
            Box.Text = Text;

            Library:SafeCallback(Textbox.Callback, Textbox.Value);
            Library:SafeCallback(Textbox.Changed, Textbox.Value);
        end;

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end)
        else
            Box:GetPropertyChangedSignal('Text'):Connect(function()
                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end);
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = Container.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal('Text'):Connect(Update)
        Box:GetPropertyChangedSignal('CursorPosition'):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Library:AddToRegistry(Box, {
            TextColor3 = 'FontColor';
        });

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func;
            Func(Textbox.Value);
        end;

        Library:AddSearchable(Groupbox, Info, TextBoxOuter, 'Input');

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        Options[Idx] = Textbox;

        return Textbox;
    end;

    function Funcs:AddToggle(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Toggle = {
            Value = Info.Default or false;
            Type = 'Toggle';

            Callback = Info.Callback or function(Value) end;
            Addons = {},
            Risky = Info.Risky,
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        Toggle.Groupbox = Groupbox;

        local ToggleOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            ZIndex = 5;
            Parent = Container;
        });

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = 'Black';
        });

        local ToggleInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        });

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = 'ElementColor';
            BorderColor3 = 'InlineColor';
        });

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(0, Groupbox.ToggleLabelWidth or 216, 1, 0);
            Position = UDim2.new(1, 6, 0, 0);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleInner;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 4);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        });

        local ToggleRegion = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, Groupbox.ToggleRegionWidth or 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        });

        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = 'HoverColor' },
            { BorderColor3 = 'Black' }
        );

        local MaxRegion = Groupbox.ToggleRegionWidth or 170;
        local TextW = Library:GetTextBounds(Info.Text, Library.Font, 14);

        local function UpdateRegion()
            local W = math.min(MaxRegion, 13 + 6 + TextW + 4);
            local BaseX = ToggleOuter.AbsolutePosition.X;

            for _, Child in next, ToggleLabel:GetChildren() do
                if Child:IsA('GuiObject') and Child.Visible then
                    W = math.min(W, Child.AbsolutePosition.X - BaseX - 4);
                end;
            end;

            ToggleRegion.Size = UDim2.new(0, math.max(W, 13), 1, 0);
        end;

        local function MouseOverAddon()
            for _, Child in next, ToggleLabel:GetChildren() do
                if Child:IsA('GuiObject') and Child.Visible then
                    local P, S = Child.AbsolutePosition, Child.AbsoluteSize;
                    if Mouse.X >= P.X - 2 and Mouse.X <= P.X + S.X + 2
                        and Mouse.Y >= P.Y and Mouse.Y <= P.Y + S.Y then
                        return true;
                    end;
                end;
            end;
            return false;
        end;

        ToggleLabel.ChildAdded:Connect(function(Child)
            if Child:IsA('GuiObject') then
                local LastOffset;
                Child:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
                    local Offset = Child.AbsolutePosition.X - ToggleOuter.AbsolutePosition.X;
                    if Offset ~= LastOffset then
                        LastOffset = Offset;
                        UpdateRegion();
                    end;
                end);
                Child:GetPropertyChangedSignal('Visible'):Connect(UpdateRegion);
                task.defer(UpdateRegion);
            end;
        end);

        task.defer(UpdateRegion);
        task.delay(0.15, UpdateRegion);

        function Toggle:UpdateColors()
            Toggle:Display();
        end;

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, ToggleRegion)
        end

        function Toggle:Display()
            Library:Tween(ToggleInner, 0.15, {
                BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.ElementColor;
                BorderColor3 = Toggle.Value and Library.AccentColorDark or Library.InlineColor;
            });

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and 'AccentColor' or 'ElementColor';
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and 'AccentColorDark' or 'InlineColor';

            Library:ApplyColorTransparency(ToggleInner);
        end;

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func;
            Func(Toggle.Value);
        end;

        function Toggle:SetValue(Bool)
            Bool = (not not Bool);

            Toggle.Value = Bool;
            Toggle:Display();

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == 'KeyPicker' and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value);
            Library:SafeCallback(Toggle.Changed, Toggle.Value);
            Library:UpdateDependencyBoxes();
        end;

        ToggleRegion.InputBegan:Connect(function(Input)
            if IsClick(Input)
                and not Library:MouseIsOverOpenedFrame(ToggleRegion)
                and not MouseOverAddon() then
                Toggle:SetValue(not Toggle.Value)
                Library:AttemptSave();
            end;
        end);

        if Toggle.Risky then
            Library:RemoveFromRegistry(ToggleLabel)
            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = 'RiskColor' })
        end

        Library:AddSearchable(Groupbox, Info, ToggleOuter, 'Toggle');

        Toggle:Display();
        Groupbox:AddBlank(Info.BlankSize or 5 + 2);
        Groupbox:Resize();

        Toggle.TextLabel = ToggleLabel;
        Toggle.Container = Container;
        setmetatable(Toggle, BaseAddons);

        Toggles[Idx] = Toggle;

        Library:UpdateDependencyBoxes();

        return Toggle;
    end;

    function Funcs:AddSlider(Idx, Info, Host)
        assert(Info.Default, 'AddSlider: Missing default value.');
        assert(Info.Text, 'AddSlider: Missing slider text.');
        assert(Info.Min, 'AddSlider: Missing minimum value.');
        assert(Info.Max, 'AddSlider: Missing maximum value.');
        assert(Info.Rounding, 'AddSlider: Missing rounding value.');

        local Slider = {
            Value = Info.Default;
            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            MaxSize = self.SliderMaxSize or 232;
            Type = 'Slider';
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        -- a slider that shares a row always shows its name inside the bar
        if Host then Info.Compact = true end

        if not Info.Compact then
            Slider.TopLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });

            Slider.TopBlank = Groupbox:AddBlank(3);
        end

        local SliderOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            ZIndex = 5;
            Parent = Host and Host.Outer or Container;
        });
        Slider.Outer = SliderOuter;
        Slider.Info = Info;
        Slider.Row = Host and Host.Row or { Slider };

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = 'Black';
        });

        local SliderInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        });

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = 'ElementColor';
            BorderColor3 = 'InlineColor';
        });

        local Fill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderColor3 = Library.AccentColorDark;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        });

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = 'AccentColor';
            BorderColor3 = 'AccentColorDark';
        });

        local HideBorderRight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(1, 0, 0, 0);
            Size = UDim2.new(0, 1, 1, 0);
            ZIndex = 8;
            Parent = Fill;
        });

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = 'AccentColor';
        });

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 14;
            Text = 'Infinite';
            ZIndex = 9;
            Parent = SliderInner;
        });

        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = 'HoverColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, SliderOuter)
        end

        function Slider:UpdateColors()
            Fill.BackgroundColor3 = Library.AccentColor;
            Fill.BorderColor3 = Library.AccentColorDark;
        end;

        function Slider:Display()
            local Suffix = Info.Suffix or '';

            if Info.Compact then
                DisplayLabel.Text = Info.Text .. ': ' .. Slider.Value .. Suffix
            elseif Info.HideMax then
                DisplayLabel.Text = string.format('%s', Slider.Value .. Suffix)
            else
                DisplayLabel.Text = string.format('%s/%s', Slider.Value .. Suffix, Slider.Max .. Suffix);
            end

            local X = math.ceil(Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, Slider.MaxSize));
            Library:Tween(Fill, 0.1, { Size = UDim2.new(0, X, 1, 0) });

            HideBorderRight.Visible = not (X == Slider.MaxSize or X == 0);
        end;

        -- keep the bar width in step with the row when sliders share it
        function Slider:Share()
            if Slider.Shared then return end
            Slider.Shared = true
            SliderInner:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
                local W = SliderInner.AbsoluteSize.X - 2
                if W > 20 then
                    Slider.MaxSize = W
                    Slider:Display()
                end
            end)
            task.defer(function()
                local W = SliderInner.AbsoluteSize.X - 2
                if W > 20 then
                    Slider.MaxSize = W
                    Slider:Display()
                end
            end)
        end

        function Slider:AddSlider(Idx2, Info2)
            local head = Host or Slider
            if #head.Row >= 3 then return head.Row[#head.Row] end
            return Groupbox:AddSlider(Idx2, Info2, head)
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func;
            Func(Slider.Value);
        end;

        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value);
            end;


            return tonumber(string.format('%.' .. Slider.Rounding .. 'f', Value))
        end;

        function Slider:GetValueFromXOffset(X)
            return Round(Library:MapValue(X, 0, Slider.MaxSize, Slider.Min, Slider.Max));
        end;

        function Slider:SetValue(Str)
            local Num = tonumber(Str);

            if (not Num) then
                return;
            end;

            Num = math.clamp(Num, Slider.Min, Slider.Max);

            Slider.Value = Num;
            Slider:Display();

            Library:SafeCallback(Slider.Callback, Slider.Value);
            Library:SafeCallback(Slider.Changed, Slider.Value);
        end;

        SliderInner.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Library:MouseIsOverOpenedFrame(SliderInner) then
                local mPos = Mouse.X;
                local gPos = Fill.Size.X.Offset;
                local Diff = mPos - (Fill.AbsolutePosition.X + gPos);

                -- [TOUCH] stop the tab from scrolling while dragging the slider
                local Scroll = SliderOuter:FindFirstAncestorWhichIsA('ScrollingFrame')
                if Scroll then Scroll.ScrollingEnabled = false end

                while IsHeld(Input) do
                    local nMPos = Mouse.X;
                    local nX = math.clamp(gPos + (nMPos - mPos) + Diff, 0, Slider.MaxSize);

                    local nValue = Slider:GetValueFromXOffset(nX);
                    local OldValue = Slider.Value;
                    Slider.Value = nValue;

                    Slider:Display();

                    if nValue ~= OldValue then
                        Library:SafeCallback(Slider.Callback, Slider.Value);
                        Library:SafeCallback(Slider.Changed, Slider.Value);
                    end;

                    RenderStepped:Wait();
                end;

                if Scroll then Scroll.ScrollingEnabled = true end

                Library:AttemptSave();
            end;
        end);

        if Library.IsMobile and not Groupbox.InSettings then
        SliderInner:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
            local W = SliderInner.AbsoluteSize.X - 2
            if W > 20 then
                Slider.MaxSize = W
                Slider:Display()
                end
            end)
        end

        Library:AddSearchable(Groupbox, Info, SliderOuter, 'Slider');

        Slider:Display();

        if Host then
            local n = #Host.Row
            SliderOuter.Size = UDim2.new(1, 0, 1, 0)
            SliderOuter.Position = UDim2.new(n, 4 * n, 0, 0)
            table.insert(Host.Row, Slider)
            n = #Host.Row
            Host.Outer.Size = UDim2.new(1 / n, -(4 + 4 * (n - 1)) / n, 0, 13)
            Host.Info.Compact = true
            if Host.TopLabel then Host.TopLabel.Visible = false Host.TopLabel.Size = UDim2.new(1, 0, 0, 0) end
            if Host.TopBlank then Host.TopBlank.Size = UDim2.new(1, 0, 0, 0) end
            Host:Share()
            Slider:Share()
            for _, member in ipairs(Host.Row) do member:Display() end
            Groupbox:Resize();
        else
            Groupbox:AddBlank(Info.BlankSize or 6);
            Groupbox:Resize();
        end

        Options[Idx] = Slider;

        return Slider;
    end;

    function Funcs:AddDropdown(Idx, Info)
        if Info.SpecialType == 'Player' then
            Info.Values = GetPlayersString();
            Info.AllowNull = true;
        elseif Info.SpecialType == 'Team' then
            Info.Values = GetTeamsString();
            Info.AllowNull = true;
        end;

        assert(Info.Values, 'AddDropdown: Missing dropdown value list.');
        assert(Info.AllowNull or Info.Default, 'AddDropdown: Missing default value. Pass `AllowNull` as true if this was intentional.')

        if (not Info.Text) then
            Info.Compact = true;
        end;

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            Multi = Info.Multi;
            Type = 'Dropdown';
            SpecialType = Info.SpecialType; -- can be either 'Player' or 'Team'
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local RelativeOffset = 0;

        if not Info.Compact then
            local DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });

            Groupbox:AddBlank(3);
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA('UIListLayout') then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset;
            end;
        end;

        local DropdownOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = 'Black';
        });

        local DropdownInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        });

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = 'ElementColor';
            BorderColor3 = 'InlineColor';
        });

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        });

        local DropdownArrow = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = 'http://www.roblox.com/asset/?id=6282522798';
            ZIndex = 8;
            Parent = DropdownInner;
        });

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = '--';
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = true;
            ZIndex = 7;
            Parent = DropdownInner;
        });

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = 'HoverColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, DropdownOuter)
        end

        local MAX_DROPDOWN_ITEMS = 8;

        local ListOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        });

        local function RecalculateListPosition()
            if not ListOuter.Visible then return end;
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1);
        end;

        local function RecalculateListSize(YSize)
            ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X, YSize or (MAX_DROPDOWN_ITEMS * 20 + 2))
        end;

        RecalculateListPosition();
        RecalculateListSize();

        DropdownOuter:GetPropertyChangedSignal('AbsolutePosition'):Connect(RecalculateListPosition);
        ListOuter:GetPropertyChangedSignal('Visible'):Connect(RecalculateListPosition);

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        });

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = 'ElementColor';
            BorderColor3 = 'InlineColor';
        });

        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        });

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = 'AccentColor'
        })

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        });

        function Dropdown:Display()
            local Values = Dropdown.Values;
            local Str = '';

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. Value .. ', ';
                    end;
                end;

                Str = Str:sub(1, #Str - 2);
            else
                Str = Dropdown.Value or '';
            end;

            ItemList.Text = (Str == '' and '--' or Str);
        end;

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {};

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value);
                end;

                return T;
            else
                return Dropdown.Value and 1 or 0;
            end;
        end;

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values;
            local Buttons = {};

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA('UIListLayout') then
                    Element:Destroy();
                end;
            end;

            local Count = 0;

            for Idx, Value in next, Values do
                local Table = {};

                Count = Count + 1;

                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    ZIndex = 23;
                    Active = true,
                    Parent = Scrolling;
                });

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'ElementColor';
                    BorderColor3 = 'InlineColor';
                });

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Value;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    ZIndex = 25;
                    Parent = Button;
                });

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = 'HoverColor', ZIndex = 24 },
                    { BorderColor3 = 'InlineColor', ZIndex = 23 }
                );

                local Selected;

                if Info.Multi then
                    Selected = Dropdown.Value[Value];
                else
                    Selected = Dropdown.Value == Value;
                end;

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value];
                    else
                        Selected = Dropdown.Value == Value;
                    end;

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or Library.FontColor;
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and 'AccentColor' or 'FontColor';
                end;

                ButtonLabel.InputBegan:Connect(function(Input)
                    if IsClick(Input) then
                        local Try = not Selected;

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value[Value] = true;
                                else
                                    Dropdown.Value[Value] = nil;
                                end;
                            else
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value = Value;
                                else
                                    Dropdown.Value = nil;
                                end;

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton();
                                end;
                            end;

                            Table:UpdateButton();
                            Dropdown:Display();

                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);

                            Library:AttemptSave();
                        end;
                    end;
                end);

                Table:UpdateButton();
                Dropdown:Display();

                Buttons[Button] = Table;
            end;

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * 20) + 1);

            local Y = math.clamp(Count * 20, 0, MAX_DROPDOWN_ITEMS * 20) + 1;
            RecalculateListSize(Y);
        end;

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues;
            end;

            Dropdown:BuildDropdownList();
        end;

        function Dropdown:OpenDropdown()
            ListOuter.Visible = true;
            Library.OpenedFrames[ListOuter] = true;

            local Count = #Dropdown.Values;
            local Height = math.clamp(Count * 20, 0, MAX_DROPDOWN_ITEMS * 20) + 1;
            ListOuter.ClipsDescendants = true;
            ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X, 0);
            Library:Tween(ListOuter, 0.18, { Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X, Height) });
            Library:Tween(DropdownArrow, 0.18, { Rotation = 180 });
        end;

        function Dropdown:CloseDropdown()
            ListOuter.Visible = false;
            Library.OpenedFrames[ListOuter] = nil;
            Library:Tween(DropdownArrow, 0.18, { Rotation = 0 });
        end;

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func;
            Func(Dropdown.Value);
        end;

        function Dropdown:SetValue(Val)
            if Dropdown.Multi then
                local nTable = {};

                for Value, Bool in next, Val do
                    if table.find(Dropdown.Values, Value) then
                        nTable[Value] = true
                    end;
                end;

                Dropdown.Value = nTable;
            else
                if (not Val) then
                    Dropdown.Value = nil;
                elseif table.find(Dropdown.Values, Val) then
                    Dropdown.Value = Val;
                end;
            end;

            Dropdown:BuildDropdownList();

            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);
        end;

        DropdownOuter.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Library:MouseIsOverOpenedFrame(DropdownOuter) then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown();
                else
                    Dropdown:OpenDropdown();
                end;
            end;
        end);

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if ListOuter.Visible and IsClick(Input) then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown();
                end;
            end;
        end));

        Dropdown:BuildDropdownList();
        Dropdown:Display();

        local Defaults = {}

        if type(Info.Default) == 'string' then
            local Idx = table.find(Dropdown.Values, Info.Default)
            if Idx then
                table.insert(Defaults, Idx)
            end
        elseif type(Info.Default) == 'table' then
            for _, Value in next, Info.Default do
                local Idx = table.find(Dropdown.Values, Value)
                if Idx then
                    table.insert(Defaults, Idx)
                end
            end
        elseif type(Info.Default) == 'number' and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index];
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList();
            Dropdown:Display();
        end
        
        Library:AddSearchable(Groupbox, Info, DropdownOuter, 'Dropdown');

        Groupbox:AddBlank(Info.BlankSize or 5);
        Groupbox:Resize();

        Options[Idx] = Dropdown;

        return Dropdown;
    end;

    function Funcs:AddDependencyBox()
        local Depbox = {
            Dependencies = {};
        };
        
        local Groupbox = self;
        local Container = Groupbox.Container;

        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        });

        local Frame = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        });
        
        Depbox.ParentBox = Groupbox;
        Depbox.Holder = Holder;

        -- keep the sizing hints of settings menus so nested elements still fit
        Depbox.SliderMaxSize = Groupbox.SliderMaxSize;
        Depbox.ToggleLabelWidth = Groupbox.ToggleLabelWidth;
        Depbox.ToggleRegionWidth = Groupbox.ToggleRegionWidth;
        Depbox.InSettings = Groupbox.InSettings;

        local Layout = Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        });

        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y);
            Groupbox:Resize();
        end;

        Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Depbox:Resize();
        end);

        Holder:GetPropertyChangedSignal('Visible'):Connect(function()
            Depbox:Resize();
        end);

        function Depbox:Update()
            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1];
                local Value = Dependency[2];

                if Elem.Type == 'Toggle' and Elem.Value ~= Value then
                    Holder.Visible = false;
                    Depbox:Resize();
                    return;
                end;
            end;

            Holder.Visible = true;
            Depbox:Resize();
        end;

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(type(Dependency) == 'table', 'SetupDependencies: Dependency is not of type `table`.');
                assert(Dependency[1], 'SetupDependencies: Dependency is missing element argument.');
                assert(Dependency[2] ~= nil, 'SetupDependencies: Dependency is missing value argument.');
            end;

            Depbox.Dependencies = Dependencies;
            Depbox:Update();
        end;

        Depbox.Container = Frame;

        setmetatable(Depbox, BaseGroupbox);

        table.insert(Library.DependencyBoxes, Depbox);

        return Depbox;
    end;

    BaseGroupbox.__index = Funcs;
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;

-- =====================================================================
-- Notifications
--
--   Library:Notify('Text')                       -> top left, 5 seconds
--   Library:Notify('Text', 15)                   -> top left, 15 seconds
--   Library:Notify('Text', 15, 'topright')       -> top right
--   Library:Notify('Text', 'bottom')             -> (time optional) bottom, 5 seconds
--
-- Positions: topleft, top, topright, left, center, right,
--            bottomleft, bottom, bottomright
-- (also accepts things like 'top right', 'top_right', 'tr', 'bl', 'middle'...)
--
-- Library:SetNotifyPosition('topright') changes the default for all notifications.
-- =====================================================================
local NotifyPositions = {
    topleft     = { Anchor = Vector2.new(0, 0);   Position = UDim2.new(0, 0, 0, 40);     Align = Enum.HorizontalAlignment.Left;   Reverse = false; };
    top         = { Anchor = Vector2.new(0.5, 0); Position = UDim2.new(0.5, 0, 0, 40);   Align = Enum.HorizontalAlignment.Center; Reverse = false; };
    topright    = { Anchor = Vector2.new(1, 0);   Position = UDim2.new(1, -10, 0, 40);   Align = Enum.HorizontalAlignment.Right;  Reverse = false; };
    left        = { Anchor = Vector2.new(0, 0.5); Position = UDim2.new(0, 0, 0.5, 0);    Align = Enum.HorizontalAlignment.Left;   Reverse = false; };
    center      = { Anchor = Vector2.new(0.5, 0.5); Position = UDim2.new(0.5, 0, 0.5, 0); Align = Enum.HorizontalAlignment.Center; Reverse = false; };
    right       = { Anchor = Vector2.new(1, 0.5); Position = UDim2.new(1, -10, 0.5, 0); Align = Enum.HorizontalAlignment.Right;  Reverse = false; };
    bottomleft  = { Anchor = Vector2.new(0, 1);   Position = UDim2.new(0, 0, 1, -10);    Align = Enum.HorizontalAlignment.Left;   Reverse = true; };
    bottom      = { Anchor = Vector2.new(0.5, 1); Position = UDim2.new(0.5, 0, 1, -10);  Align = Enum.HorizontalAlignment.Center; Reverse = true; };
    bottomright = { Anchor = Vector2.new(1, 1);   Position = UDim2.new(1, -10, 1, -10);  Align = Enum.HorizontalAlignment.Right;  Reverse = true; };
};

local NotifyAliases = {
    tl = 'topleft'; lefttop = 'topleft';
    t = 'top'; topmiddle = 'top'; topcenter = 'top'; uppermiddle = 'top';
    tr = 'topright'; righttop = 'topright';
    l = 'left'; middleleft = 'left'; centerleft = 'left';
    c = 'center'; middle = 'center'; centre = 'center'; middlecenter = 'center';
    r = 'right'; middleright = 'right'; centerright = 'right';
    bl = 'bottomleft'; leftbottom = 'bottomleft';
    b = 'bottom'; bottommiddle = 'bottom'; bottomcenter = 'bottom';
    br = 'bottomright'; rightbottom = 'bottomright';
};

local function NormalizeNotifyPosition(Pos)
    if type(Pos) ~= 'string' then
        return nil;
    end;

    local Key = (Pos:lower():gsub('[^%a]', ''));

    if NotifyPositions[Key] then
        return Key;
    end;

    return NotifyAliases[Key];
end;

function Library:GetNotificationArea(PositionName)
    local Key = NormalizeNotifyPosition(PositionName)
        or NormalizeNotifyPosition(Library.NotifyPosition)
        or 'topleft';

    local Area = Library.NotifyAreas[Key];

    if Area and Area.Parent then
        return Area, Key;
    end;

    local Data = NotifyPositions[Key];

    Area = Library:Create('Frame', {
        Name = 'Notifications_' .. Key;
        AnchorPoint = Data.Anchor;
        AutomaticSize = Enum.AutomaticSize.Y;
        BackgroundTransparency = 1;
        Position = Data.Position;
        Size = UDim2.new(0, 600, 0, 0);
        ZIndex = 100;
        Parent = ScreenGui;
    });

    Library:Create('UIListLayout', {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        HorizontalAlignment = Data.Align;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Area;
    });

    Library.NotifyAreas[Key] = Area;

    return Area, Key;
end;

function Library:SetNotifyPosition(PositionName)
    local Key = NormalizeNotifyPosition(PositionName);

    if not Key then
        return false;
    end;

    Library.NotifyPosition = Key;
    return true;
end;

-- < Create other UI elements >
do
    -- kept for backwards compatibility (the default top left area)
    Library.NotificationArea = Library:GetNotificationArea('topleft');

    local WatermarkOuter = Library:Create('Frame', {
        AnchorPoint = Vector2.new(0.5, 0);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0.5, 0, 0, 8);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    });

    local WatermarkInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    });

    Library:AddToRegistry(WatermarkInner, {
        BorderColor3 = 'AccentColor';
    });

    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 202;
        Parent = WatermarkInner;
    });

    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library.GradientColor),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library.GradientColor),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });

    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 5, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = InnerFrame;
    });

    Library.Watermark = WatermarkOuter;
    Library.WatermarkText = WatermarkLabel;
    Library:MakeDraggable(Library.Watermark);



    local KeybindOuter = Library:Create('Frame', {
        AnchorPoint = Vector2.new(0, 0.5);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = false;
        ZIndex = 100;
        Parent = ScreenGui;
    });

    local KeybindInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    });

    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);

    local ColorFrame = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        ZIndex = 102;
        Parent = KeybindInner;
    });

    Library:AddToRegistry(ColorFrame, {
        BackgroundColor3 = 'AccentColor';
    }, true);

    local KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 20);
        Position = UDim2.fromOffset(5, 2),
        TextXAlignment = Enum.TextXAlignment.Left,

        Text = 'Keybinds';
        ZIndex = 104;
        Parent = KeybindInner;
    });

    local KeybindContainer = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -20);
        Position = UDim2.new(0, 0, 0, 20);
        ZIndex = 1;
        Parent = KeybindInner;
    });

    Library:Create('UIListLayout', {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    });

    Library:Create('UIPadding', {
        PaddingLeft = UDim.new(0, 5),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter;
    Library.KeybindContainer = KeybindContainer;
    Library:MakeDraggable(KeybindOuter);
end;

function Library:SetWatermarkVisibility(Bool)
    Library.Watermark.Visible = Bool;
end;

function Library:SetWatermark(Text)
    local X, Y = Library:GetTextBounds(Text, Library.Font, 14);
    Library.Watermark.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3);
    Library:SetWatermarkVisibility(true)

    Library.WatermarkText.Text = Text;
end;

function Library:Notify(Text, Time, Position)
    -- allow Library:Notify('text', 'topright') without a duration
    if type(Time) == 'string' and Position == nil and NormalizeNotifyPosition(Time) then
        Position = Time;
        Time = nil;
    end;

    Text = tostring(Text);

    local Area, PositionKey = Library:GetNotificationArea(Position);
    local PositionData = NotifyPositions[PositionKey];

    Library.NotifyCounter = Library.NotifyCounter + 1;

    local XSize, YSize = Library:GetTextBounds(Text, Library.Font, 14);

    YSize = YSize + 7

    local NotifyOuter = Library:Create('Frame', {
        BorderColor3 = Color3.new(0, 0, 0);
        LayoutOrder = PositionData.Reverse and -Library.NotifyCounter or Library.NotifyCounter;
        Size = UDim2.new(0, 0, 0, YSize);
        ClipsDescendants = true;
        ZIndex = 100;
        Parent = Area;
    });

    local NotifyInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = NotifyOuter;
    });

    Library:AddToRegistry(NotifyInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);

    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 102;
        Parent = NotifyInner;
    });

    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library.GradientColor),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library.GradientColor),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });

    local NotifyLabel = Library:CreateLabel({
        Position = UDim2.new(0, 4, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        Text = Text;
        TextXAlignment = Enum.TextXAlignment.Left;
        TextSize = 14;
        ZIndex = 103;
        Parent = InnerFrame;
    });

    local LeftColor = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, -1, 0, -1);
        Size = UDim2.new(0, 3, 1, 2);
        ZIndex = 104;
        Parent = NotifyOuter;
    });

    Library:AddToRegistry(LeftColor, {
        BackgroundColor3 = 'AccentColor';
    }, true);

    pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize + 8 + 4, 0, YSize), 'Out', 'Quad', 0.4, true);

    task.spawn(function()
        wait(tonumber(Time) or 5);

        pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, 0, 0, YSize), 'Out', 'Quad', 0.4, true);

        wait(0.4);

        NotifyOuter:Destroy();
    end);
end;

function Library:CreateWindow(...)
    local Arguments = { ... }
    local Config = { AnchorPoint = Vector2.zero }

    if type(...) == 'table' then
        Config = ...;
    else
        Config.Title = Arguments[1]
        Config.AutoShow = Arguments[2] or false;
    end

    if type(Config.Title) ~= 'string' then Config.Title = 'No title' end
    if type(Config.TabPadding) ~= 'number' then Config.TabPadding = 0 end
    if type(Config.MenuFadeTime) ~= 'number' then Config.MenuFadeTime = 0.2 end

    if typeof(Config.Position) ~= 'UDim2' then Config.Position = UDim2.fromOffset(175, 50) end
    if typeof(Config.Size) ~= 'UDim2' then Config.Size = UDim2.fromOffset(550, 600) end

    if Config.Center then
        Config.AnchorPoint = Vector2.new(0.5, 0.5)
        Config.Position = UDim2.fromScale(0.5, 0.5)
    end

    local BaseW, BaseH = Config.Size.X.Offset, Config.Size.Y.Offset

    local function GetFittedSize()
        local View = ScreenGui.AbsoluteSize
        if View.X < 50 or View.Y < 50 then
            View = workspace.CurrentCamera.ViewportSize
        end
        return math.max(math.min(BaseW, View.X - 16), 300), math.max(math.min(BaseH, View.Y - 16), 220)
    end

    if Library.IsMobile then
        local W, H = GetFittedSize()
        Config.Size = UDim2.fromOffset(W, H)
        Config.AnchorPoint = Vector2.new(0.5, 0.5)
        Config.Position = UDim2.fromScale(0.5, 0.5)
    end

    local Window = {
        Tabs = {};
    };

    local Outer = Library:Create('Frame', {
        AnchorPoint = Config.AnchorPoint,
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderSizePixel = 0;
        Position = Config.Position,
        Size = Config.Size,
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
    });

    -- everything inside this frame is affected by the color transparency system
    Library.WindowOuter = Outer;

    if Library.IsMobile then
        Library:GiveSignal(ScreenGui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
            local W, H = GetFittedSize()
            Outer.Size = UDim2.fromOffset(W, H)
            Outer.Position = UDim2.fromScale(0.5, 0.5)
        end))
    end

    local Inner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = Outer;
    });

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = 'WindowColor';
        BorderColor3 = 'AccentColor';
    });

    local LOGO_WIDTH  = 300
    local LOGO_HEIGHT = 100
    local LogoAsset = EnsureLogoAsset()
    local TopOffset = 0

    if LogoAsset then
        Library:Create('ImageLabel', {
            Name = "WindowLogo";
            BackgroundTransparency = 1;
            AnchorPoint = Vector2.new(1, 1);
            Position = UDim2.new(1, 0, 0, -2);
            Size = UDim2.new(0, 200, 0, 150);
            Image = LogoAsset;
            ScaleType = Enum.ScaleType.Fit;
            ZIndex = 10;
            Parent = Inner;
        });
    end

    Library:MakeDraggable(Outer, 25 + TopOffset);

    local WindowLabel = Library:CreateLabel({
        Position = UDim2.new(0, 7, 0, TopOffset);
        Size = UDim2.new(0, 0, 0, 25);
        Text = Config.Title or '';
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = Inner;
    });

    local MainSectionOuter = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 25);
        Size = UDim2.new(1, -16, 1, -33);
        ZIndex = 1;
        Parent = Inner;
    });

    Library:AddToRegistry(MainSectionOuter, {
        BackgroundColor3 = 'BackgroundColor';
        BorderColor3 = 'OutlineColor';
    });

    local MainSectionInner = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionOuter;
    });

    Library:AddToRegistry(MainSectionInner, {
        BackgroundColor3 = 'BackgroundColor';
    });

    -- optional picture behind everything (visible through the transparent slots)
    local BackgroundImage = Library:Create('ImageLabel', {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Image = '';
        ImageTransparency = 1;
        ScaleType = Enum.ScaleType.Crop;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionInner;
    });
    Library.BackgroundImageLabel = BackgroundImage;

    local TabArea = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 8, 0, 8);
        Size = UDim2.new(1, -16, 0, 21);
        ZIndex = 1;
        Parent = MainSectionInner;
    });

    local TabListLayout = Library:Create('UIListLayout', {
        Padding = UDim.new(0, Config.TabPadding);
        FillDirection = Enum.FillDirection.Horizontal;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = TabArea;
    });

    local TabContainer = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 30);
        Size = UDim2.new(1, -16, 1, -38);
        ZIndex = 2;
        Parent = MainSectionInner;
    });
    

    Library:AddToRegistry(TabContainer, {
        BackgroundColor3 = 'PanelColor';
        BorderColor3 = 'OutlineColor';
    });

    if Config.Search ~= false then
        local ROW_H, MAX_ROWS = 30, 6

        local SearchOuter = Library:Create('Frame', {
            AnchorPoint = Vector2.new(1, 0);
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(1, -8, 0, 3);
            Size = UDim2.new(0, 160, 0, 19);
            ZIndex = 5;
            Parent = Inner;
        });

        local SearchInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SearchOuter;
        });

        Library:AddToRegistry(SearchInner, { BackgroundColor3 = 'ElementColor'; BorderColor3 = 'InlineColor'; });
        Library:OnHighlight(SearchOuter, SearchOuter, { BorderColor3 = 'HoverColor' }, { BorderColor3 = 'Black' });

        local SearchBox = Library:Create('TextBox', {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -8, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Library.PlaceholderColor;
            PlaceholderText = 'Search...';
            Text = '';
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ClearTextOnFocus = false;
            ZIndex = 7;
            Parent = SearchInner;
        });
        Library:ApplyTextStroke(SearchBox);
        Library:AddToRegistry(SearchBox, { TextColor3 = 'FontColor' });

        local ResultsOuter = Library:Create('Frame', {
            AnchorPoint = Vector2.new(1, 0);
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(1, -8, 0, 25);
            Size = UDim2.fromOffset(260, 0);
            Visible = false;
            ZIndex = 30;
            Parent = Inner;
        });

        local ResultsInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 31;
            Parent = ResultsOuter;
        });
        Library:AddToRegistry(ResultsInner, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor'; });

        local ResultsScroll = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 31;
            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png';
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png';
            ScrollBarThickness = 3;
            ScrollBarImageColor3 = Library.AccentColor;
            Parent = ResultsInner;
        });
        Library:AddToRegistry(ResultsScroll, { ScrollBarImageColor3 = 'AccentColor' });

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ResultsScroll;
        });

        local FirstEntry

        local function CloseResults()
            ResultsOuter.Visible = false
            Library.OpenedFrames[ResultsOuter] = nil
        end

        local function Refresh(Query)
            for _, Child in next, ResultsScroll:GetChildren() do
                if not Child:IsA('UIListLayout') then Child:Destroy() end
            end
            FirstEntry = nil

            Query = (Query:lower():gsub('^%s+', ''):gsub('%s+$', ''))
            if Query == '' then return CloseResults() end

            local Tokens = {}
            for Token in Query:gmatch('%S+') do table.insert(Tokens, Token) end

            local Matches = {}
            for _, E in next, Library.Searchables do
                if Library:IsSearchableAvailable(E) then
                    local Ok = true
                    for _, Token in next, Tokens do
                        if not E.Hay:find(Token, 1, true) then Ok = false break end
                    end
                    if Ok then
                        local Pos = E.TextLower:find(Query, 1, true)
                        E.Score = (Pos == 1 and 0) or (Pos and 1) or 2
                        table.insert(Matches, E)
                    end
                end
            end

            table.sort(Matches, function(a, b)
                if a.Score ~= b.Score then return a.Score < b.Score end
                return a.TextLower < b.TextLower
            end)

            for i = #Matches, 26, -1 do table.remove(Matches, i) end
            FirstEntry = Matches[1]

            if #Matches == 0 then
                Library:CreateLabel({
                    Size = UDim2.new(1, 0, 0, ROW_H);
                    TextSize = 14;
                    Text = 'No results';
                    ZIndex = 33;
                    Parent = ResultsScroll;
                });
            end

            for _, E in next, Matches do
                local Row = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, ROW_H);
                    Active = true;
                    ZIndex = 33;
                    Parent = ResultsScroll;
                });
                Library:AddToRegistry(Row, { BackgroundColor3 = 'ElementColor'; BorderColor3 = 'InlineColor'; });

                Library:CreateLabel({
                    Position = UDim2.new(0, 6, 0, 2);
                    Size = UDim2.new(1, -12, 0, 14);
                    TextSize = 14;
                    Text = E.Text;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    Active = false;
                    ZIndex = 35;
                    Parent = Row;
                });

                local Sub = Library:CreateLabel({
                    Position = UDim2.new(0, 6, 0, 16);
                    Size = UDim2.new(1, -12, 0, 12);
                    TextSize = 11;
                    Text = E.Path;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    Active = false;
                    ZIndex = 35;
                    Parent = Row;
                });
                Library:RemoveFromRegistry(Sub)
                Sub.TextColor3 = Color3.fromRGB(150, 150, 150)

                Library:OnHighlight(Row, Row, { BorderColor3 = 'HoverColor' }, { BorderColor3 = 'InlineColor' });

                Row.InputBegan:Connect(function(Input)
                    if IsClick(Input) then
                        CloseResults()
                        SearchBox:ReleaseFocus()
                        Library:GoToSearchable(E)
                    end
                end)
            end

            local Count = math.max(#Matches, 1)
            ResultsScroll.CanvasSize = UDim2.fromOffset(0, Count * ROW_H)
            ResultsOuter.Size = UDim2.fromOffset(260, math.min(Count, MAX_ROWS) * ROW_H + 2)
            ResultsOuter.Visible = true
            Library.OpenedFrames[ResultsOuter] = true
        end

        SearchBox:GetPropertyChangedSignal('Text'):Connect(function() Refresh(SearchBox.Text) end)
        SearchBox.Focused:Connect(function()
            if SearchBox.Text ~= '' then Refresh(SearchBox.Text) end
        end)
        SearchBox.FocusLost:Connect(function(Enter)
            if Enter and FirstEntry then
                local E = FirstEntry
                CloseResults()
                Library:GoToSearchable(E)
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if IsClick(Input) and ResultsOuter.Visible then
                if not Library:IsMouseOverFrame(ResultsOuter) and not Library:IsMouseOverFrame(SearchOuter) then
                    CloseResults()
                end
            end
        end))
    end

    function Window:SetWindowTitle(Title)
        WindowLabel.Text = Title;
    end;

    function Window:AddTab(Name)
        local Tab = {
            Name = Name;
            Groupboxes = {};
            Tabboxes = {};
        };

        local TabButtonWidth = Library:GetTextBounds(Name, Library.Font, 16);

        local TabButton = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.new(0, TabButtonWidth + 8 + 4, 1, 0);
            ZIndex = 1;
            Parent = TabArea;
        });

        Library:AddToRegistry(TabButton, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, -1);
            Text = Name;
            ZIndex = 1;
            Parent = TabButton;
        });

        -- hidden via Visible (not transparency) so it doesn't fight the color transparency system
        local Blocker = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 0, 1, 0);
            Size = UDim2.new(1, 0, 0, 1);
            Visible = false;
            ZIndex = 3;
            Parent = TabButton;
        });

        Library:AddToRegistry(Blocker, {
            BackgroundColor3 = 'MainColor';
        });

        local TabFrame = Library:Create('Frame', {
            Name = 'TabFrame',
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        });

        local LeftSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 8 - 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 0, 507 + 2);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });

        local RightSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 4 + 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 0, 507 + 2);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        });

        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild('UIListLayout'):GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y);
            end);
        end;

        function Tab:ShowTab()
            if TabFrame.Visible then return end;

            for _, Tab in next, Window.Tabs do
                Tab:HideTab();
            end;

            Blocker.Visible = true;
            TabButton.BackgroundColor3 = Library.MainColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'MainColor';
            Library:ApplyColorTransparency(TabButton);
            TabFrame.Position = UDim2.fromOffset(0, 40);
            TabFrame.Visible = true;
            Library:Tween(TabFrame, 0.4, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quart);

            -- groupboxes and tabboxes pop in one after another
            for _, Side in next, { LeftSide, RightSide } do
                local Order = 0;
                for _, Box in next, Side:GetChildren() do
                    if Box:IsA('GuiObject') then
                        local Scale = Box:FindFirstChild('PopScale') or Instance.new('UIScale');
                        Scale.Name = 'PopScale';
                        Scale.Scale = 0.8;
                        Scale.Parent = Box;

                        task.delay(Order * 0.06, function()
                            Library:Tween(Scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back);
                        end);
                        Order = Order + 1;
                    end;
                end;
            end;
        end;

        function Tab:HideTab()
            Blocker.Visible = false;
            TabButton.BackgroundColor3 = Library.BackgroundColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'BackgroundColor';
            Library:ApplyColorTransparency(TabButton);
            TabFrame.Visible = false;
        end;

        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position;
            TabListLayout:ApplyLayout();
        end;

        function Tab:AddGroupbox(Info)
            local Groupbox = {};

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 507 + 2);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'GroupboxColor';
                BorderColor3 = 'OutlineColor';
            });

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'GroupboxColor';
            });

            local Highlight = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = BoxInner;
            });

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = 'AccentColor';
            });

            local GroupboxLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 5;
                Parent = BoxInner;
            });

            local Container = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, -4, 1, -20);
                ZIndex = 1;
                Parent = BoxInner;
            });

            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            });

            function Groupbox:Resize()
                local Size = 0;

                for _, Element in next, Groupbox.Container:GetChildren() do
                    if (not Element:IsA('UIListLayout')) and Element.Visible then
                        Size = Size + Element.Size.Y.Offset;
                    end;
                end;

                BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
            end;

            Groupbox.Container = Container;
            Groupbox.WindowTab = Tab;
            Groupbox.GroupName = Info.Name;
            setmetatable(Groupbox, BaseGroupbox);

            Groupbox:AddBlank(3);
            Groupbox:Resize();

            Tab.Groupboxes[Info.Name] = Groupbox;

            return Groupbox;
        end;

        function Tab:AddLeftGroupbox(Name)
            return Tab:AddGroupbox({ Side = 1; Name = Name; });
        end;

        function Tab:AddRightGroupbox(Name)
            return Tab:AddGroupbox({ Side = 2; Name = Name; });
        end;

        function Tab:AddTabbox(Info)
            local OwnerTab = Tab;
            local Tabbox = {
                Tabs = {};
            };

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 0);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'GroupboxColor';
                BorderColor3 = 'OutlineColor';
            });

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'GroupboxColor';
            });

            local Highlight = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 10;
                Parent = BoxInner;
            });

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = 'AccentColor';
            });

            local TabboxButtons = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 1);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 5;
                Parent = BoxInner;
            });

            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            });
            
            function Tabbox:AddTab(Name)
                local Tab = {};
                Tab.WindowTab = OwnerTab;
                Tab.TabboxTab = Tab;
                Tab.GroupName = Name;

                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Color3.new(0, 0, 0);
                    Size = UDim2.new(0.5, 0, 1, 0);
                    ZIndex = 6;
                    Parent = TabboxButtons;
                });

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor';
                });

                local ButtonLabel = Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                });

                local Block = Library:Create('Frame', {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0, 0, 1, 0);
                    Size = UDim2.new(1, 0, 0, 1);
                    Visible = false;
                    ZIndex = 9;
                    Parent = Button;
                });

                Library:AddToRegistry(Block, {
                    BackgroundColor3 = 'GroupboxColor';
                });

                local Container = Library:Create('Frame', {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 4, 0, 20);
                    Size = UDim2.new(1, -4, 1, -20);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                });

                Library:Create('UIListLayout', {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                });

                function Tab:Show()
                    if not Container.Visible then
                        Container.Position = UDim2.new(0, 44, 0, 20);
                        Library:Tween(Container, 0.35, { Position = UDim2.new(0, 4, 0, 20) }, Enum.EasingStyle.Quart);
                    end;

                    for _, Tab in next, Tabbox.Tabs do
                        Tab:Hide();
                    end;

                    Container.Visible = true;
                    Block.Visible = true;

                    Button.BackgroundColor3 = Library.BackgroundColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'BackgroundColor';
                    Library:ApplyColorTransparency(Button);

                    Tab:Resize();
                end;

                function Tab:Hide()
                    Container.Visible = false;
                    Block.Visible = false;

                    Button.BackgroundColor3 = Library.MainColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'MainColor';
                    Library:ApplyColorTransparency(Button);
                end;

                function Tab:Resize()
                    local TabCount = 0;

                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1;
                    end;

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA('UIListLayout') then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0);
                        end;
                    end;

                    if (not Container.Visible) then
                        return;
                    end;

                    local Size = 0;

                    for _, Element in next, Tab.Container:GetChildren() do
                        if (not Element:IsA('UIListLayout')) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset;
                        end;
                    end;

                    BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
                end;

                Button.InputBegan:Connect(function(Input)
                    if IsClick(Input) and not Library:MouseIsOverOpenedFrame(Button) then
                        Tab:Show();
                        Tab:Resize();
                    end;
                end);

                Tab.Container = Container;
                Tabbox.Tabs[Name] = Tab;

                setmetatable(Tab, BaseGroupbox);

                Tab:AddBlank(3);
                Tab:Resize();

                -- Show first tab (number is 2 cus of the UIListLayout that also sits in that instance)
                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show();
                end;

                return Tab;
            end;

            Tab.Tabboxes[Info.Name or ''] = Tabbox;

            return Tabbox;
        end;

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 1; });
        end;

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 2; });
        end;

        TabButton.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Library:MouseIsOverOpenedFrame(TabButton) then
                Tab:ShowTab();
            end;
        end);

        -- This was the first tab added, so we show it by default.
        if #TabContainer:GetChildren() == 1 then
            Tab:ShowTab();
        end;

        Window.Tabs[Name] = Tab;
        return Tab;
    end;

    local ModalElement = Library:Create('TextButton', {
        BackgroundTransparency = 1;
        Size = UDim2.new(0, 0, 0, 0);
        Visible = true;
        Text = '';
        Modal = false;
        Parent = ScreenGui;
    });

    local TransparencyCache = Library.TransparencyCache;
    local Toggled = false;
    local Fading = false;

    function Library:Toggle()
        if Fading then
            return;
        end;

        local FadeTime = Config.MenuFadeTime;
        Fading = true;
        Toggled = (not Toggled);
        Library.IsOpen = Toggled;
        ModalElement.Modal = Toggled;

        -- settings context menus live outside of the window, so close them with it
        if not Toggled then
            Library:CloseSettingsMenus();
        end;

        if Toggled then
            -- A bit scuffed, but if we're going from not toggled -> toggled we want to show the frame immediately so that the fade is visible.
            Outer.Visible = true;
            Library:PopIn(Outer, 0.94, 0.25);
        end;

        -- [TOUCH] the fake triangle cursor is only for mouse devices
        if Toggled and (InputService.MouseEnabled or not InputService.TouchEnabled) then
            task.spawn(function()
                -- TODO: add cursor fade?
                local State = InputService.MouseIconEnabled;

                local Cursor = Drawing.new('Triangle');
                Cursor.Thickness = 1;
                Cursor.Filled = true;
                Cursor.Visible = true;

                local CursorOutline = Drawing.new('Triangle');
                CursorOutline.Thickness = 1;
                CursorOutline.Filled = false;
                CursorOutline.Color = Color3.new(0, 0, 0);
                CursorOutline.Visible = true;

                while Toggled and ScreenGui.Parent do
                    InputService.MouseIconEnabled = false;

                    local mPos = InputService:GetMouseLocation();

                    Cursor.Color = Library.AccentColor;

                    Cursor.PointA = Vector2.new(mPos.X, mPos.Y);
                    Cursor.PointB = Vector2.new(mPos.X + 16, mPos.Y + 6);
                    Cursor.PointC = Vector2.new(mPos.X + 6, mPos.Y + 16);

                    CursorOutline.PointA = Cursor.PointA;
                    CursorOutline.PointB = Cursor.PointB;
                    CursorOutline.PointC = Cursor.PointC;

                    RenderStepped:Wait();
                end;

                InputService.MouseIconEnabled = State;

                Cursor:Remove();
                CursorOutline:Remove();
            end);
        end;

        for _, Desc in next, Outer:GetDescendants() do
            local Properties = {};

            if Desc:IsA('ImageLabel') then
                table.insert(Properties, 'ImageTransparency');
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('TextLabel') or Desc:IsA('TextBox') then
                table.insert(Properties, 'TextTransparency');
            elseif Desc:IsA('Frame') or Desc:IsA('ScrollingFrame') then
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('UIStroke') then
                table.insert(Properties, 'Transparency');
            end;

            local Cache = TransparencyCache[Desc];

            if (not Cache) then
                Cache = {};
                TransparencyCache[Desc] = Cache;
            end;

            for _, Prop in next, Properties do
                if not Cache[Prop] then
                    Cache[Prop] = Desc[Prop];
                end;

                if Cache[Prop] == 1 then
                    continue;
                end;

                TweenService:Create(Desc, TweenInfo.new(FadeTime, Enum.EasingStyle.Linear), { [Prop] = Toggled and Cache[Prop] or 1 }):Play();
            end;
        end;

        task.wait(FadeTime);

        Outer.Visible = Toggled;

        Fading = false;
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed)
        if type(Library.ToggleKeybind) == 'table' and Library.ToggleKeybind.Type == 'KeyPicker' and Library.ToggleKeybind.Value ~= 'None' then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end
        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    -- [TOUCH] on-screen button to open/close the menu (no RightShift on mobile)
    if InputService.TouchEnabled and Config.MobileButton ~= false then
        local MenuBtn = Library:Create('TextButton', {
            AnchorPoint = Vector2.new(1, 0);
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.AccentColor;
            Position = UDim2.new(1, -10, 0, 10);
            Size = UDim2.fromOffset(60, 30);
            Font = Library.Font;
            Text = 'Menu';
            TextSize = 14;
            TextColor3 = Library.FontColor;
            AutoButtonColor = false;
            ZIndex = 300;
            Parent = ScreenGui;
        });

        Library:AddToRegistry(MenuBtn, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'AccentColor';
            TextColor3 = 'FontColor';
        });

        MenuBtn.MouseButton1Click:Connect(function()
            task.spawn(Library.Toggle)
        end);
    end

    if Config.AutoShow then task.spawn(Library.Toggle) end

    Window.Holder = Outer;

    return Window;
end;

local function OnPlayerChange()
    local PlayerList = GetPlayersString();

    for _, Value in next, Options do
        if Value.Type == 'Dropdown' and Value.SpecialType == 'Player' then
            Value:SetValues(PlayerList);
        end;
    end;
end;

Players.PlayerAdded:Connect(OnPlayerChange);
Players.PlayerRemoving:Connect(OnPlayerChange);
-- ==================================================================
-- 3D lyrics. One global table, no top level locals.
-- ==================================================================
RawrLyrics = {
    Running = false, Ctx = nil, Groups = {}, Pool = {}, Glyphs = {}, Accents = {},
    Rows = {}, Connections = {}, Turn = 0,
    Defaults = {
        Look = "Bricks", Layout = "Standing", Mode = "Centered", BrickAnim = "Rise", Idle = "None",
        Size = 1.8, Distance = 30, Height = 0, Offset = 0, Depth = 1,
        Material = "Brick", Animation = "Rise", Font = "GothamBlack",
        Color = "White",
    },
    Options = {},
}
for key, value in pairs(RawrLyrics.Defaults) do RawrLyrics.Options[key] = value end

-- 5x5 pixel font, one number (0-31) per row, top to bottom
for char, rows in ("A:14,17,31,17,17 B:30,17,30,17,30 C:15,16,16,16,15 D:30,17,17,17,30 E:31,16,30,16,31 "
    .. "F:31,16,30,16,16 G:15,16,19,17,15 H:17,17,31,17,17 I:31,4,4,4,31 J:7,2,2,18,12 K:17,18,28,18,17 "
    .. "L:16,16,16,16,31 M:17,27,21,17,17 N:17,25,21,19,17 O:14,17,17,17,14 P:30,17,30,16,16 "
    .. "Q:14,17,21,18,13 R:30,17,30,18,17 S:15,16,14,1,30 T:31,4,4,4,4 U:17,17,17,17,14 V:17,17,17,10,4 "
    .. "W:17,17,21,27,17 X:17,10,4,10,17 Y:17,10,4,4,4 Z:31,2,4,8,31 0:14,19,21,25,14 1:4,12,4,4,14 "
    .. "2:30,1,14,16,31 3:30,1,14,1,30 4:18,18,31,2,2 5:31,16,30,1,30 6:14,16,30,17,14 7:31,1,2,4,4 "
    .. "8:14,17,14,17,14 9:14,17,15,1,14 !:4,4,4,0,4 ?:14,1,6,0,4 .:0,0,0,0,4 ,:0,0,0,4,8 "
    .. "':4,4,0,0,0 -:0,0,14,0,0 ^:4,0,12,16,14 ~:4,0,4,4,4"):gmatch("(%S):([%d,]+)") do
    RawrLyrics.Glyphs[char] = {}
    for value in rows:gmatch("%d+") do table.insert(RawrLyrics.Glyphs[char], tonumber(value)) end
end

-- Cyrillic and Greek letters that have no Latin look-alike
for char, rows in ("1:31,16,30,17,30 2:31,16,16,16,16 3:14,10,10,31,17 4:21,21,14,21,21 5:30,1,6,1,30 "
    .. "6:17,19,21,25,17 7:15,9,9,9,17 8:31,17,17,17,17 9:14,21,21,14,4 a:17,17,17,31,1 b:17,17,15,1,1 "
    .. "c:21,21,21,21,31 d:21,21,21,31,1 e:24,8,14,9,14 f:17,17,25,21,25 g:16,16,30,17,30 h:30,1,7,1,30 "
    .. "i:18,21,29,21,18 j:15,17,15,9,17 k:4,10,10,17,31 l:14,17,31,17,14 m:4,10,10,17,17 n:31,0,14,0,31 "
    .. "o:31,8,4,8,31 p:21,21,14,4,4 q:14,17,17,10,27"):gmatch("(%S):([%d,]+)") do
    RawrLyrics.Glyphs["#" .. char] = {}
    for value in rows:gmatch("%d+") do table.insert(RawrLyrics.Glyphs["#" .. char], tonumber(value)) end
end

-- other scripts: every listed character is drawn with the glyph named in front of it
RawrLyrics.Alphabet = {}
for glyph, list in pairs({
    A = "АаΑα", B = "ВвΒβ", E = "ЕеЀΕε", K = "КкΚκ", M = "МмΜ", H = "НнΗη", O = "ОоΟοσς", P = "РрΡρ", C = "СсЄє",
    T = "ТтΤτ", X = "ХхΧχ", Y = "УуΥυ", I = "ІіΙι", J = "Јј", S = "Ѕѕ", Z = "Ζζ", N = "Νν", U = "μ",
    ["#1"] = "Бб", ["#2"] = "ГгҐґΓγ", ["#3"] = "Дд", ["#4"] = "Жж", ["#5"] = "Зз", ["#6"] = "ИиЙй",
    ["#7"] = "Лл", ["#8"] = "ПпΠπ", ["#9"] = "ФфΦφ", ["#a"] = "Цц", ["#b"] = "Чч", ["#c"] = "Шш",
    ["#d"] = "Щщ", ["#e"] = "Ъъ", ["#f"] = "Ыы", ["#g"] = "Ьь", ["#h"] = "Ээ", ["#i"] = "Юю",
    ["#j"] = "Яя", ["#k"] = "Δδ", ["#l"] = "Θθ", ["#m"] = "Λλ", ["#n"] = "Ξξ", ["#o"] = "Σ", ["#p"] = "Ψψ",
    ["#q"] = "Ωω",
}) do
    for _, code in utf8.codes(list) do RawrLyrics.Alphabet[code] = { glyph } end
end
for code, base in pairs({ [0x419] = "#6", [0x439] = "#6", [0x401] = "E", [0x451] = "E", [0x407] = "I", [0x457] = "I" }) do
    RawrLyrics.Alphabet[code] = { base, "acute" }
end
for _, code in utf8.codes("άΆ") do RawrLyrics.Alphabet[code] = { "A", "acute" } end
for _, code in utf8.codes("έΈ") do RawrLyrics.Alphabet[code] = { "E", "acute" } end
for _, code in utf8.codes("ήΉ") do RawrLyrics.Alphabet[code] = { "H", "acute" } end
for _, code in utf8.codes("ίΐΊϊ") do RawrLyrics.Alphabet[code] = { "I", "acute" } end
for _, code in utf8.codes("όΌ") do RawrLyrics.Alphabet[code] = { "O", "acute" } end
for _, code in utf8.codes("ύΰΎϋ") do RawrLyrics.Alphabet[code] = { "Y", "acute" } end
for _, code in utf8.codes("ώΏ") do RawrLyrics.Alphabet[code] = { "#q", "acute" } end

-- accented letters are drawn as the base letter plus a mark brick (Spanish, French, German...)
for base, list in pairs({
    A = "ÀÁÂÃÄÅàáâãäåĄąĂăĀāẠạẢảẤấẦầẨẩẪẫẬậẮắẰằẲẳẴẵẶặ", C = "ÇçĆćČč", D = "ĎďĐđ",
    E = "ÈÉÊËèéêëĘęĚěĒēẸẹẺẻẼẽẾếỀềỂểỄễỆệ", G = "Ğğ", I = "ÌÍÎÏìíîïİıỈỉỊị", N = "ÑñŃńŇň",
    O = "ÒÓÔÕÖØòóôõöøŐőŌōỌọỎỏỐốỒồỔổỖỗỘộỚớỜờỞởỠỡỢợ", R = "ŘřŔŕ", T = "ŤťŢţ",
    U = "ÙÚÛÜùúûüŮůŰűŪūỤụỦủỨứỪừỬửỮữỰự", Y = "ÝýÿỲỳỴỵỶỷỸỹ", L = "ŁłĽľĹĺ", S = "ŚśŠšŞş", Z = "ŹźŻżŽž",
}) do
    for _, code in utf8.codes(list) do
        RawrLyrics.Accents[code] = { base, (code == 209 or code == 241) and "tilde" or "acute" }
        RawrLyrics.Alphabet[code] = RawrLyrics.Accents[code]
    end
end

-- text -> list of {glyph, mark}. Returns nil when a character cannot be drawn with bricks
-- (Chinese, Japanese, Korean, Arabic, Thai...): those words become a 3D plaque instead.
function RawrLyrics.Letters(text)
    if not utf8.len(text) then return nil end
    text = text:gsub("’", "'"):gsub("‘", "'"):gsub("“", "'"):gsub("”", "'"):gsub("—", "-"):gsub("–", "-"):gsub("…", "...")
    local out = {}
    for _, code in utf8.codes(text) do
        if code == 191 then
            table.insert(out, { "^" })
        elseif code == 161 then
            table.insert(out, { "~" })
        elseif RawrLyrics.Alphabet[code] then
            table.insert(out, RawrLyrics.Alphabet[code])
        elseif code < 128 then
            local char = string.char(code):upper()
            if char ~= "^" and char ~= "~" and RawrLyrics.Glyphs[char] then table.insert(out, { char }) end
        elseif code >= 0x2000 and code <= 0x206F or code == 0xA0 or code == 0x266A or code == 0x266B then
            -- spaces and punctuation without a glyph are skipped
        elseif code >= 0x300 and code <= 0x36F then
            -- combining marks are skipped
        else
            return nil
        end
    end
    return out
end

-- Every other script (Chinese, Japanese, Korean, Arabic, Hebrew, Thai, Hindi...) is drawn from the
-- GNU Unifont bitmap font (16 pixel rows). It is downloaded once and cached next to the Spotify files.
RawrLyrics.Font = { Data = nil, Cache = {}, State = "idle" }
RawrLyrics.FontUrls = {
    "https://raw.githubusercontent.com/libsdl-org/SDL/33dadbf137a09e19328e5b6800235d49f673d315/test/unifont-13.0.06.hex",
    "https://raw.githubusercontent.com/libsdl-org/SDL/main/test/unifont-13.0.06.hex",
}

function RawrLyrics.LoadFont()
    local font = RawrLyrics.Font
    if font.State ~= "idle" then return end
    font.State = "loading"
    task.spawn(function()
        local library = RawrLyrics.Ctx and RawrLyrics.Ctx.Library
        local base = (library and library.Directory) or "spotifyforRawr"
        local path = base .. "/Spotify/unifont.hex"
        local data
        pcall(function()
            if isfile and readfile and isfile(path) then
                local body = readfile(path)
                if #body > 1000000 then data = body end
            end
        end)
        if not data then
            local send = request or http_request or (syn and syn.request)
            for _, url in ipairs(RawrLyrics.FontUrls) do
                if data or not send then break end
                local ok, response = pcall(send, { Url = url, Method = "GET" })
                local body = ok and response and response.Body
                if body and #body > 1000000 and body:match("^%x+:") then
                    data = body
                    pcall(function()
                        if writefile then
                            if makefolder then pcall(makefolder, base) pcall(makefolder, base .. "/Spotify") end
                            writefile(path, body)
                        end
                    end)
                end
            end
        end
        if data then
            font.Data = "\n" .. (data:gsub("\r", ""))
            font.State = "ready"
        else
            font.State = "failed"
        end
    end)
end

-- {Cols = 8 or 16, Rows = {16 numbers}} for one character, or nil
function RawrLyrics.Bitmap(code)
    local font = RawrLyrics.Font
    local cached = font.Cache[code]
    if cached ~= nil then return cached or nil end
    if not font.Data then return nil end
    local _, stop = font.Data:find(string.format("\n%04X:", code), 1, true)
    if not stop then font.Cache[code] = false return nil end
    local hex = font.Data:match("^(%x+)", stop + 1)
    if not hex or (#hex ~= 32 and #hex ~= 64) then font.Cache[code] = false return nil end
    local per = #hex / 16
    local glyph = { Cols = per * 4, Rows = {} }
    for row = 1, 16 do glyph.Rows[row] = tonumber(hex:sub((row - 1) * per + 1, row * per), 16) end
    font.Cache[code] = glyph
    return glyph
end

-- a word as a list of bitmaps; nil while the font is still downloading or when a character is missing
function RawrLyrics.BitmapWord(text)
    if not utf8.len(text) then return nil end
    local out, right = {}, 0
    for _, code in utf8.codes(text) do
        if (code >= 0x300 and code <= 0x36F) or (code >= 0x200B and code <= 0x200F) or code == 0xFE0F or code == 0xA0 then
            -- invisible
        else
            local glyph = RawrLyrics.Bitmap(code)
            if not glyph then return nil end
            table.insert(out, glyph)
            if (code >= 0x590 and code <= 0x8FF) or (code >= 0xFB1D and code <= 0xFEFF) then right += 1 end
        end
    end
    if #out == 0 then return nil end
    if right * 2 > #out then
        -- right-to-left scripts read from the right
        for i = 1, #out // 2 do out[i], out[#out - i + 1] = out[#out - i + 1], out[i] end
    end
    return out
end

-- width, in pixel-font cells, of a word drawn as a plaque
function RawrLyrics.PlaqueWidth(text)
    local width = 0
    for _, code in utf8.codes(text) do
        width += (code >= 0x2E80 and code <= 0xFFFF and not (code >= 0xFB00 and code <= 0xFDFF)
            or code >= 0x1F000) and 6.4 or 4.6
    end
    return math.max(width, 5)
end

function RawrLyrics.ColorFor(emphasis)
    local library, mode = RawrLyrics.Ctx.Library, RawrLyrics.Options.Color
    if mode == "Rainbow" then
        return library.CurrentRainbowColor or library.AccentColor
    elseif mode == "Accent" then
        return emphasis and library.FontColor or library.AccentColor
    end
    return emphasis and library.AccentColor or library.FontColor
end

function RawrLyrics.Params()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { workspace.CurrentCamera, game:GetService("Players").LocalPlayer.Character }
    return params
end

-- characters never count as floor; this list is rebuilt every couple of seconds, not every frame
function RawrLyrics.IgnoreList()
    local now = os.clock()
    if RawrLyrics.IgnoreAt and now - RawrLyrics.IgnoreAt < 2 then return RawrLyrics.Ignore end
    RawrLyrics.IgnoreAt = now
    local ignore = { workspace.CurrentCamera }
    for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
        if player.Character then table.insert(ignore, player.Character) end
    end
    RawrLyrics.Ignore = ignore
    return ignore
end

-- height of the solid floor under a point (ignores characters and invisible parts)
function RawrLyrics.Ground(point, fallback)
    local cache = RawrLyrics.GroundCache
    local now = os.clock()
    -- same spot (within a couple of studs) and recent: reuse the last answer
    if cache and now - cache.At < 0.2 and (cache.X - point.X) ^ 2 + (cache.Z - point.Z) ^ 2 < 4 then
        return cache.Height
    end

    local params = RawrLyrics.RayParams
    if not params then
        params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        RawrLyrics.RayParams = params
    end
    local ignore = table.clone(RawrLyrics.IgnoreList())
    local height = fallback
    for _ = 1, 6 do
        params.FilterDescendantsInstances = ignore
        local hit = workspace:Raycast(point, Vector3.new(0, -300, 0), params)
        if not hit then break end
        if hit.Instance:IsA("Terrain") or (hit.Instance.CanCollide and hit.Instance.Transparency < 0.9) then
            height = hit.Position.Y
            break
        end
        table.insert(ignore, hit.Instance)
    end
    RawrLyrics.GroundCache = { At = now, X = point.X, Z = point.Z, Height = height }
    return height
end

-- in front of the player, turned at most 45 degrees to either side (one answer per angle per frame)
function RawrLyrics.Anchor(camera, angle)
    local frame = RawrLyrics.FrameId or 0
    local memo = RawrLyrics.AnchorMemo
    if not memo or memo.Frame ~= frame then
        memo = { Frame = frame }
        RawrLyrics.AnchorMemo = memo
    end
    local key = angle or 0
    local hit = memo[key]
    if hit then return hit[1], hit[2] end

    local character = game:GetService("Players").LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local origin = root and root.Position or camera.CFrame.Position
    local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
    if look.Magnitude < 0.01 then look = camera.CFrame.UpVector * Vector3.new(1, 0, 1) end
    look = CFrame.Angles(0, math.rad(angle or 0), 0):VectorToWorldSpace(look.Unit)
    local spot = origin + look * RawrLyrics.Options.Distance
    local height = RawrLyrics.Ground(Vector3.new(spot.X, origin.Y + 4, spot.Z), origin.Y - 3)
    spot = Vector3.new(spot.X, height, spot.Z)
    local cframe = CFrame.lookAt(spot, spot + look)
    memo[key] = { cframe, origin }
    return cframe, origin
end

function RawrLyrics.NextAngle()
    RawrLyrics.Turn = RawrLyrics.Turn % 5 + 1
    return ({ 0, -30, 30, -45, 45 })[RawrLyrics.Turn]
end

function RawrLyrics.NewPart()
    local part = Instance.new("Part")
    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
    part.CastShadow = false
    part.Transparency = 1
    return part
end

function RawrLyrics.Prewarm()
    if RawrLyrics.Options.Look ~= "Bricks" then return end
    local pool = RawrLyrics.Pool
    if #pool >= 500 then return end
    for _ = 1, 25 do table.insert(pool, RawrLyrics.NewPart()) end
end

function RawrLyrics.Take()
    local part = table.remove(RawrLyrics.Pool) or RawrLyrics.NewPart()
    part.Material = Enum.Material[RawrLyrics.Options.Material]
    part.Transparency = 1
    return part
end

function RawrLyrics.Free(group)
    for _, item in ipairs(group.Items) do
        if item.Plaque then
            item.Part:Destroy()
        elseif item.Part then
            item.Part.Parent = nil
            table.insert(RawrLyrics.Pool, item.Part)
        end
    end
    if group.Holder then group.Holder:Destroy() end
end

function RawrLyrics.Clear()
    for _, group in ipairs(RawrLyrics.Groups) do RawrLyrics.Free(group) end
    RawrLyrics.Groups = {}
end

-- retire the oldest groups, keeping the newest "keep" standing
function RawrLyrics.Retire(keep)
    local live = 0
    for i = #RawrLyrics.Groups, 1, -1 do
        local group = RawrLyrics.Groups[i]
        if not group.Retired then
            live += 1
            if live > keep then group.Retired = os.clock() end
        end
    end
end

-- break words into rows, then screens of two rows
function RawrLyrics.Screens(words, limit)
    local screens, rows, row, length = {}, {}, {}, 0
    for index, word in ipairs(words) do
        local size = 0
        if utf8.len(word.Text) then
            for _, code in utf8.codes(word.Text) do
                size += ((code >= 0x2E80 and code < 0xFB00) or (code >= 0xFF00 and code < 0xFFF0)) and 2 or 1
            end
        else
            size = #word.Text
        end
        if #row > 0 and length + size + 1 > limit then
            table.insert(rows, row)
            row, length = {}, 0
        end
        if #rows == 2 then
            table.insert(screens, rows)
            rows = {}
        end
        table.insert(row, word)
        length += size + 1
    end
    if #row > 0 then table.insert(rows, row) end
    if #rows > 0 then table.insert(screens, rows) end
    return screens
end

function RawrLyrics.BuildBricks(rows, camera)
    local options = RawrLyrics.Options
    local orbit = options.Layout == "Orbit"
    local flat = options.Layout == "Flat"
    local radius = options.Distance
    local unit = options.Size / 5
    local angle = RawrLyrics.NextAngle()
    local anchor = RawrLyrics.Anchor(camera, angle)

    -- measure first so words with unknown alphabets can fall back to text
    local prepared, widest = {}, 1
    for _, row in ipairs(rows) do
        local entry = { Width = 0 }
        for _, word in ipairs(row) do
            local letters = RawrLyrics.Letters(word.Text)
            local item = { Letters = letters, Time = word.Time, Emphasis = (utf8.len(word.Text) or 0) > 6 }
            if letters then
                entry.Width += (#letters + 1) * 6
            else
                RawrLyrics.LoadFont()
                item.Bitmap = RawrLyrics.BitmapWord(word.Text)
            end
            if item.Bitmap then
                local studs = 0
                for _, glyph in ipairs(item.Bitmap) do studs += (glyph.Cols + 1) * options.Size / 14 end
                entry.Width += studs / unit + 6
            elseif not letters then
                item.Plaque, item.Span = word.Text, RawrLyrics.PlaqueWidth(word.Text)
                entry.Width += item.Span + 6
            end
            table.insert(entry, item)
        end
        widest = math.max(widest, entry.Width - 6)
        table.insert(prepared, entry)
    end

    local group = { Items = {}, Born = os.clock(), Angle = angle }
    for rowIndex, row in ipairs(prepared) do
        -- "front" of the anchor faces away from the player, so screen right is local +X
        local x = -(row.Width - 6) * unit / 2
        for _, word in ipairs(row) do
            local count = 0
            if word.Plaque then
                local span = word.Span * unit
                local part = Instance.new("Part")
                part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
                part.CastShadow = false
                part.Material = Enum.Material[options.Material]
                part.Transparency = 1
                local target
                if flat then
                    part.Size = Vector3.new(span, unit * 5 * 1.55, unit * options.Depth)
                    target = CFrame.new(x + span / 2, unit * options.Depth / 2, (rowIndex - #prepared) * unit * 10)
                        * CFrame.Angles(-math.rad(90), 0, 0)
                else
                    part.Size = Vector3.new(span, unit * 5, unit * options.Depth * 1.5)
                    target = CFrame.new(x + span / 2, (2.5 + (#prepared - rowIndex) * 7) * unit, 0)
                    if orbit then
                        local theta = (x + span / 2) / radius
                        target = CFrame.new(radius * math.sin(theta), target.Y, radius * (1 - math.cos(theta)))
                            * CFrame.Angles(0, -theta, 0)
                    end
                end
                local gui = Instance.new("SurfaceGui")
                gui.Face = Enum.NormalId.Back
                gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
                gui.PixelsPerStud = 40
                gui.LightInfluence = 0
                gui.Parent = part
                local label = Instance.new("TextLabel")
                label.BackgroundTransparency = 1
                label.Size = UDim2.fromScale(1, 1)
                label.TextScaled = true
                label.Font = Enum.Font.GothamBold
                label.TextStrokeTransparency = 0.6
                label.TextTransparency = 1
                label.Text = word.Plaque
                label.Parent = gui
                part.CFrame = anchor * target - Vector3.new(0, 4, 0)
                part.Parent = camera
                table.insert(group.Items, {
                    Part = part, Target = target, Time = word.Time, WordTime = word.Time, Emphasis = word.Emphasis,
                    Shade = 0.9, Plaque = true, Label = label, Pop = orbit,
                })
                x += span + unit * 6
                continue
            end
            if word.Bitmap then
                local u = options.Size / 14
                local function BitBrick(px, r, length, time, span)
                    local part = RawrLyrics.Take()
                    local target
                    local mid = r + (span - 1) / 2
                    if flat then
                        part.Size = Vector3.new(u * length * 0.96, unit * options.Depth, u * 1.5 * span - u * 0.06)
                        target = CFrame.new(px, unit * options.Depth / 2,
                            (mid - 8.5) * u * 1.5 + (rowIndex - #prepared) * unit * 10)
                    else
                        part.Size = Vector3.new(u * length * 0.96, u * span - u * 0.04, unit * options.Depth * 1.5)
                        target = CFrame.new(px, 2.5 * unit + (8.5 - mid) * u + 1.5 * u + (#prepared - rowIndex) * 7 * unit, 0)
                        if orbit then
                            local theta = px / radius
                            target = CFrame.new(radius * math.sin(theta), target.Y, radius * (1 - math.cos(theta)))
                                * CFrame.Angles(0, -theta, 0)
                        end
                    end
                    part.CFrame = anchor * target - Vector3.new(0, 4, 0)
                    part.Parent = camera
                    count += 1
                    table.insert(group.Items, {
                        Part = part, Target = target, Time = time,
                        Emphasis = word.Emphasis, Pop = orbit, WordTime = word.Time,
                        Shade = 1 - (r - 1) * 0.02,
                    })
                end
                for _, glyph in ipairs(word.Bitmap) do
                    local cols, rows = glyph.Cols, glyph.Rows
                    local used = {}
                    for r = 1, 16 do
                        local bits = rows[r]
                        for column = 0, cols - 1 do
                            if not (used[r] and used[r][column]) and bit32.btest(bits, bit32.lshift(1, cols - 1 - column)) then
                                -- widest run on this row, then as many rows below with the same run
                                local length = 1
                                while column + length < cols and not (used[r] and used[r][column + length])
                                    and bit32.btest(bits, bit32.lshift(1, cols - 1 - column - length)) do
                                    length += 1
                                end
                                local height = 1
                                while r + height <= 16 do
                                    local below, ok = rows[r + height], true
                                    for k = 0, length - 1 do
                                        if used[r + height] and used[r + height][column + k]
                                            or not bit32.btest(below, bit32.lshift(1, cols - 1 - column - k)) then
                                            ok = false
                                            break
                                        end
                                    end
                                    if not ok then break end
                                    height += 1
                                end
                                for rr = r, r + height - 1 do
                                    used[rr] = used[rr] or {}
                                    for k = 0, length - 1 do used[rr][column + k] = true end
                                end
                                BitBrick(x + (column + length / 2) * u, r, length, word.Time + (16 - r) * 12 + count, height)
                            end
                        end
                    end
                    x += (glyph.Cols + 1) * u
                end
                x += unit * 6
                continue
            end
            local function Brick(px, line, length, time)
                local part = RawrLyrics.Take()
                local target
                if flat then
                    part.Size = Vector3.new(unit * length * 0.96, unit * options.Depth, unit * 1.5)
                    target = CFrame.new(px, unit * options.Depth / 2,
                        (line - 3) * unit * 1.55 + (rowIndex - #prepared) * unit * 10)
                else
                    part.Size = Vector3.new(unit * length * 0.96, unit * 0.96, unit * options.Depth * 1.5)
                    target = CFrame.new(px, (5.5 - line + (#prepared - rowIndex) * 7) * unit, 0)
                    if orbit then
                        local theta = px / radius
                        target = CFrame.new(radius * math.sin(theta), target.Y, radius * (1 - math.cos(theta)))
                            * CFrame.Angles(0, -theta, 0)
                    end
                end
                part.CFrame = anchor * target - Vector3.new(0, 4, 0)
                part.Parent = camera
                count += 1
                table.insert(group.Items, {
                    Part = part, Target = target, Time = time,
                    Emphasis = word.Emphasis, Pop = orbit, WordTime = word.Time,
                    Shade = 1 - math.max(line - 1, 0) * 0.06,
                })
            end

            for _, letter in ipairs(word.Letters) do
                local glyph = RawrLyrics.Glyphs[letter[1]]
                for line = 1, 5 do
                    local column = 0
                    while column < 5 do
                        if bit32.btest(glyph[line], bit32.rshift(16, column)) then
                            local length = 1
                            while column + length < 5 and bit32.btest(glyph[line], bit32.rshift(16, column + length)) do
                                length += 1
                            end
                            Brick(x + (column + length / 2) * unit, line, length, word.Time + (5 - line) * 30 + count * 2)
                            column += length
                        else
                            column += 1
                        end
                    end
                end
                if letter[2] == "tilde" then
                    Brick(x + 2.5 * unit, -0.3, 3, word.Time + 150)
                elseif letter[2] == "acute" then
                    Brick(x + 3 * unit, -0.3, 1, word.Time + 150)
                end
                x += unit * 6
            end
            x += unit * 6
        end
    end
    table.insert(RawrLyrics.Groups, group)
    return true
end

function RawrLyrics.BuildText(rows, camera)
    local options = RawrLyrics.Options
    local ok, font = pcall(function() return Enum.Font[options.Font] end)
    font = ok and font or Enum.Font.GothamBlack
    local follow = options.Mode == "Centered"
    local height = follow and 1.4 * options.Size / 1.8 or options.Size

    local measured, width = {}, 0
    for _, row in ipairs(rows) do
        local entry = { Width = -height * 0.3 }
        for _, word in ipairs(row) do
            local size = game:GetService("TextService"):GetTextSize(word.Text, 100, font, Vector2.new(10000, 1000))
            local w = size.X / 100 * height * 1.05
            table.insert(entry, { Word = word, Width = w, X = entry.Width + height * 0.3 })
            entry.Width += w + height * 0.3
        end
        width = math.max(width, entry.Width)
        table.insert(measured, entry)
    end
    local totalW, totalH = width + height * 2, #measured * height + height * 2

    local part = Instance.new("Part")
    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
    part.Transparency, part.Size = 1, Vector3.new(0.1, 0.1, 0.1)

    local group = { Items = {}, Born = os.clock(), Holder = part, Follow = follow }
    if not follow then
        group.Base = (RawrLyrics.Anchor(camera) * CFrame.new(0, totalH / 2 + options.Height, 0)).Position
    end
    local gui
    do
        part.Position = group.Base or camera.CFrame.Position + camera.CFrame.LookVector * 13
        gui = Instance.new("BillboardGui")
        gui.Size = UDim2.fromScale(totalW, totalH)
        gui.AlwaysOnTop = follow
        gui.LightInfluence = 0
        gui.ClipsDescendants = false
        gui.Adornee = part
        gui.Parent = part
    end

    for rowIndex, row in ipairs(measured) do
        for _, item in ipairs(row) do
            local left = (totalW - row.Width) / 2 + item.X
            local entry = {
                Time = item.Word.Time,
                CX = (left + item.Width / 2) / totalW,
                CY = (height * (rowIndex - 0.5) + height) / totalH,
                W = item.Width / totalW, H = height / totalH,
                Emphasis = (utf8.len(item.Word.Text) or 0) > 6,
            }
            for _, name in ipairs({ "Shadow", "Label" }) do
                local label = Instance.new("TextLabel")
                label.AnchorPoint = Vector2.new(0.5, 0.5)
                label.BackgroundTransparency = 1
                label.Font = font
                label.TextScaled = true
                label.Text = item.Word.Text
                label.TextTransparency = 1
                label.ZIndex = name == "Label" and 42 or 41
                label.TextColor3 = name == "Label" and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
                label.Position = UDim2.fromScale(entry.CX, entry.CY)
                label.Size = UDim2.fromScale(entry.W, entry.H)
                label.Parent = gui
                entry[name] = label
            end
            table.insert(group.Items, entry)
        end
    end
    part.Parent = camera
    table.insert(RawrLyrics.Groups, group)
end

-- every message and lyric goes through here so the chosen style is always used
function RawrLyrics.Show(rows, camera)
    local options = RawrLyrics.Options
    RawrLyrics.Retire(0)
    if options.Look == "Bricks" and RawrLyrics.BuildBricks(rows, camera) then return end
    RawrLyrics.BuildText(rows, camera)
end

-- how a brick arrives (offset from its place, shrinking to zero as t goes 0 -> 1) and how it idles
function RawrLyrics.Entrance(brick, t, origin, here)
    local options = RawrLyrics.Options
    local e = (1 - t) ^ 3
    local seed = brick.Seed
    if not seed then
        seed = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)
        brick.Seed = seed
    end
    local offset
    local style = options.BrickAnim
    if style == "Drop" then
        offset = Vector3.new(0, 7 * e, 0)
    elseif style == "Scatter" then
        offset = seed * 9 * e
    elseif style == "Spiral" then
        local angle = e * 7 + seed.X * 3
        offset = Vector3.new(math.cos(angle) * 6 * e, -3 * e, math.sin(angle) * 6 * e)
    elseif style == "Slide" then
        offset = Vector3.new((seed.X >= 0 and 1 or -1) * 14 * e, 0, 0)
    elseif style == "Fly" then
        offset = (origin - here) * e * 0.9
    elseif style == "Fade" then
        offset = Vector3.zero
    else
        offset = Vector3.new(0, -4 * e, 0)
    end
    local idle = options.Idle
    if idle ~= "None" and t >= 1 then
        local now = os.clock()
        local x = brick.Target.X
        if idle == "Float" then
            offset += Vector3.new(0, math.sin(now * 1.6 + seed.X * 3) * 0.12 * options.Size, 0)
        elseif idle == "Ripple" then
            offset += Vector3.new(0, math.sin(now * 3 - x * 0.4) * 0.22 * options.Size, 0)
        elseif idle == "Sway" then
            offset += Vector3.new(math.sin(now * 1.2 + brick.Target.Y * 0.3) * 0.25 * options.Size, 0, 0)
        end
    end
    return offset
end

function RawrLyrics.Animate(group, camera, ms)
    local leaving = group.Retired and math.clamp((os.clock() - group.Retired) / 0.45, 0, 1) or 0
    if leaving >= 1 then return false end
    local style = RawrLyrics.Options.Animation

    if group.Holder then
        do
            local base = group.Follow and camera.CFrame:PointToWorldSpace(Vector3.new(0, -3 + RawrLyrics.Options.Height, -13)) or group.Base
            group.Holder.Position = base + Vector3.new(0, leaving * leaving, 0)
        end
        for _, word in ipairs(group.Items) do
            local t = group.Retired and (word.T or 0) or math.clamp((ms - word.Time + 120) / 300, 0, 1)
            word.T = t
            local eased = 1 - (1 - t) ^ 3
            local alpha = eased * (1 - leaving)
            local shift = style == "Fade" and 0 or (1 - eased) * word.H * (style == "Drop" and -0.8 or 0.8)
            word.Label.Position = UDim2.fromScale(word.CX, word.CY + shift)
            word.Label.TextTransparency = 1 - alpha
            word.Shadow.Position = UDim2.fromScale(word.CX + word.H * 0.03, word.CY + shift + word.H * 0.07)
            word.Shadow.TextTransparency = 1 - alpha * 0.55
            word.Label.TextColor3 = RawrLyrics.ColorFor(word.Emphasis)
        end
        return true
    end

    -- bricks follow the player; a finished verse flies back into them
    local anchor, origin = RawrLyrics.Anchor(camera, group.Angle)
    group.Height = group.Height and group.Height + (anchor.Y - group.Height) * 0.2 or anchor.Y
    anchor += Vector3.new(0, group.Height - anchor.Y, 0)
    local pull = leaving * leaving
    local options = RawrLyrics.Options
    local now = os.clock()

    -- colours do not depend on the brick, so ask once per frame instead of once per brick
    local plain, strong = RawrLyrics.ColorFor(false), RawrLyrics.ColorFor(true)
    local recolored = group.LastPlain ~= plain or group.LastStrong ~= strong
    group.LastPlain, group.LastStrong = plain, strong

    -- nothing to recompute: every brick has arrived, nothing idles or glows and the anchor has not moved
    local still = pull == 0 and options.Idle == "None" and options.Layout ~= "Orbit"
    local last = group.LastAnchor
    local moved = not last or (last.Position - anchor.Position).Magnitude > 0.005
        or last.LookVector:Dot(anchor.LookVector) < 0.999999
    if still and group.Settled and not moved and not recolored and not group.Retired then
        return true
    end
    group.LastAnchor = anchor

    local ring, pivot
    if options.Layout == "Orbit" then
        ring = true
        pivot = anchor * CFrame.new(0, 0, options.Distance)
            * CFrame.Angles(0, math.sin(now * 0.5) * 0.06, 0) * CFrame.new(0, 0, -options.Distance)
    end

    local parts, frames = group.Parts, group.Frames
    if not parts then parts, frames = {}, {}; group.Parts, group.Frames = parts, frames end
    local count, allIn = 0, true

    for _, brick in ipairs(group.Items) do
        local t = group.Retired and (brick.T or 0) or math.clamp((ms - brick.Time + 120) / 220, 0, 1)
        brick.T = t
        if t < 1 then allIn = false end
        local alpha = t <= 0 and 1 or leaving
        if brick.Alpha ~= alpha then
            brick.Alpha = alpha
            brick.Part.Transparency = alpha
            if brick.Label then brick.Label.TextTransparency = alpha end
        end
        local color = brick.Emphasis and strong or plain
        if brick.Color ~= color and not (brick.Pop and brick.Glow) then
            brick.Color = color
            brick.Part.Color = Color3.new(color.R * brick.Shade, color.G * brick.Shade, color.B * brick.Shade)
            if brick.Label then
                local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
                brick.Label.TextColor3 = light > 0.55 and Color3.new(0.05, 0.05, 0.05) or Color3.new(1, 1, 1)
                brick.Label.TextStrokeColor3 = light > 0.55 and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
            end
        end

        local frame = (ring and pivot or anchor) * brick.Target
        if t < 1 or options.Idle ~= "None" then
            frame += RawrLyrics.Entrance(brick, t, origin, (anchor * brick.Target).Position)
        end
        if brick.Pop then
            -- the word being sung steps toward you and glows
            local glow = group.Retired and 0 or math.clamp(1 - (ms - brick.WordTime) / 700, 0, 1)
            if ms < brick.WordTime then glow = 0 end
            if glow > 0 or brick.Glow then
                allIn = false
                frame *= CFrame.new(0, 0, glow * glow * options.Size * 0.9)
                local lit = (brick.Emphasis and strong or plain):Lerp(Color3.new(1, 1, 1), glow * 0.7)
                if not brick.Label then
                    brick.Part.Color = Color3.new(lit.R * brick.Shade, lit.G * brick.Shade, lit.B * brick.Shade)
                    brick.Color = nil
                end
                brick.Glow = glow > 0
            end
        end
        if pull > 0 then
            frame += (origin - frame.Position) * pull
        end
        count += 1
        parts[count] = brick.Part
        frames[count] = frame
    end
    group.Settled = allIn and not group.Retired
    for index = #parts, count + 1, -1 do parts[index], frames[index] = nil, nil end
    if count > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
    return true
end

function RawrLyrics.Words(line, finish)
    local words = {}
    if line.Words then
        local joining = false
        for _, part in ipairs(line.Words) do
            local text = part.Text:match("^%s*(.-)%s*$")
            if text ~= "" then
                if joining and words[#words] and not part.Text:match("^%s") then
                    words[#words].Text ..= text
                else
                    table.insert(words, { Text = text, Time = part.Time })
                end
                joining = not part.Text:match("%s$")
            else
                joining = false
            end
        end
        return words
    end
    for text in line.Text:gmatch("%S+") do table.insert(words, { Text = text }) end
    local step = math.min((finish - line.Time) * 0.5, #words * 450) / math.max(#words, 1)
    for i, word in ipairs(words) do word.Time = line.Time + (i - 1) * step end
    return words
end

-- steady song clock: small corrections from polling never move it backwards (stops flicker)
function RawrLyrics.Clock(track, dt)
    local reported = track.Progress
    if track.IsPlaying then reported = math.min(reported + (tick() - track.UpdatedAt) * 1000, track.Duration) end
    if not RawrLyrics.Time or math.abs(reported - RawrLyrics.Time) > 1500 then
        if RawrLyrics.Time then RawrLyrics.Seeked = true end
        RawrLyrics.Time = reported
    elseif track.IsPlaying then
        RawrLyrics.Time += math.max(0, dt * 1000 + (reported - RawrLyrics.Time) * math.min(dt * 2, 1))
    end
    return RawrLyrics.Time
end

function RawrLyrics.Reset()
    RawrLyrics.Clear()
    RawrLyrics.Key, RawrLyrics.Pending, RawrLyrics.StatusAt = nil, nil, nil
end

function RawrLyrics.Message(text, camera, ms)
    local words = {}
    for word in text:gmatch("%S+") do table.insert(words, { Text = word, Time = ms }) end
    RawrLyrics.Pending = nil
    RawrLyrics.Show(RawrLyrics.Screens(words, 12)[1], camera)
end

function RawrLyrics.Update(dt)
    local camera, ctx = workspace.CurrentCamera, RawrLyrics.Ctx
    if not camera then return end
    RawrLyrics.FrameId = (RawrLyrics.FrameId or 0) + 1
    RawrLyrics.Prewarm()
    local track = ctx.Track()
    local id = track and track.TrackId or ""
    if id ~= RawrLyrics.Track then
        RawrLyrics.Track, RawrLyrics.Time, RawrLyrics.Changed = id, nil, os.clock()
        RawrLyrics.Key, RawrLyrics.Pending = nil, nil
        RawrLyrics.Retire(0)
        if track then ctx.Load(track) end
    end

    local ms = track and RawrLyrics.Clock(track, dt) + RawrLyrics.Options.Offset or 0
    if RawrLyrics.Seeked then
        RawrLyrics.Seeked, RawrLyrics.Key, RawrLyrics.Pending = false, nil, nil
        RawrLyrics.Retire(0)
    end

    local cached = track and ctx.Cache(id)
    local status, lines
    if not track then
        status = "No song playing"
    elseif not cached then
        -- short delay so cached songs never flash a loading message
        if os.clock() - RawrLyrics.Changed > 0.5 then status = "Loading lyrics..." end
    elseif cached.Instrumental then
        status = "Instrumental"
    elseif cached.HasSynced then
        lines = cached.Parsed
    elseif (cached.Plain or "") ~= "" then
        if not cached.Estimated then
            local texts = {}
            for raw in cached.Plain:gmatch("[^\r\n]+") do
                if raw:match("%S") then table.insert(texts, raw) end
            end
            cached.Estimated = {}
            for i, text in ipairs(texts) do
                cached.Estimated[i] = { Time = track.Duration * (0.05 + 0.9 * (i - 1) / #texts), Text = text }
            end
        end
        lines = cached.Estimated
    else
        status = "No lyrics found"
    end

    if status then
        if RawrLyrics.Key ~= status then
            RawrLyrics.Key, RawrLyrics.StatusAt = status, os.clock()
            RawrLyrics.Message(status, camera, ms)
        elseif os.clock() - RawrLyrics.StatusAt > 5 then
            RawrLyrics.Retire(0)
        end
    elseif lines then
        local index
        for i, line in ipairs(lines) do
            if line.Time > ms + 120 then break end
            index = i
        end
        local line = index and lines[index]
        -- ignore tiny backward jumps
        if line and RawrLyrics.Key ~= line then
            RawrLyrics.Key = line
            local finish = lines[index + 1] and lines[index + 1].Time or line.Time + 5000
            local words = RawrLyrics.Words(line, finish)
            RawrLyrics.Pending = { Screens = RawrLyrics.Screens(words, 12), Finish = finish }
            if #words == 0 then RawrLyrics.Retire(0) end
        end
        local pending = RawrLyrics.Pending
        if pending and pending.Screens[1] and ms + 120 >= pending.Screens[1][1][1].Time then
            RawrLyrics.Show(table.remove(pending.Screens, 1), camera)
        end
        if pending and ms > pending.Finish + 300 then RawrLyrics.Retire(0) end
    end

    for i = #RawrLyrics.Groups, 1, -1 do
        local group = RawrLyrics.Groups[i]
        -- anything already on screen after a rebuild or message finishes its entrance
        if not RawrLyrics.Animate(group, camera, status and ms + (os.clock() - group.Born) * 1000 or ms) then
            RawrLyrics.Free(group)
            table.remove(RawrLyrics.Groups, i)
        end
    end
end

function RawrLyrics.Enable(on)
    on = on and true or false
    if on == RawrLyrics.Running or not RawrLyrics.Ctx then return end
    RawrLyrics.Running = on
    local run = game:GetService("RunService")
    if not on then
        run:UnbindFromRenderStep("RawrLyrics")
        RawrLyrics.Clear()
        for _, part in ipairs(RawrLyrics.Pool) do part:Destroy() end
        RawrLyrics.Pool = {}
    else
        RawrLyrics.Reset()
        RawrLyrics.Track = nil
        run:BindToRenderStep("RawrLyrics", Enum.RenderPriority.Camera.Value + 1, function(dt)
            local ok, err = pcall(RawrLyrics.Update, dt)
            if not ok then
                warn("[Spotify] 3D lyrics error: " .. tostring(err))
                RawrLyrics.Enable(false)
                RawrLyrics.Refresh()
            end
        end)
    end
    RawrLyrics.Refresh()
end

function RawrLyrics.Save()
    pcall(function()
        writefile(RawrLyrics.Ctx.Folder .. "/lyrics3d.json", game:GetService("HttpService"):JSONEncode(RawrLyrics.Options))
    end)
end

function RawrLyrics.Refresh()
    for _, row in ipairs(RawrLyrics.Rows) do
        row.Frame.Visible = not row.When or row.When()
        if row.Show then row.Show() end
    end
end

function RawrLyrics.Changed_(rebuild)
    if rebuild and RawrLyrics.Running then RawrLyrics.Reset() end
    RawrLyrics.Refresh()
    RawrLyrics.Save()
end

function RawrLyrics.Frame(height, when, show)
    local ctx = RawrLyrics.Ctx
    local frame = ctx.New("TextButton", {
        Name = "\0", Parent = ctx.Items["SettingsScroll"], LayoutOrder = #RawrLyrics.Rows,
        Size = UDim2.new(1, -6, 0, height), AutoButtonColor = false, Text = "",
        BackgroundColor3 = ctx.Library.BackgroundColor, BorderColor3 = ctx.Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset, ZIndex = 3,
    }, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })
    table.insert(RawrLyrics.Rows, { Frame = frame, When = when, Show = show })
    return frame
end

function RawrLyrics.Label(parent, text, align)
    local ctx = RawrLyrics.Ctx
    return ctx.New("TextLabel", {
        Name = "\0", Parent = parent, Font = ctx.Library.Font, TextSize = 13, Text = text,
        Position = UDim2.new(0, 6, 0, 0), Size = UDim2.new(1, -12, 0, 20), BackgroundTransparency = 1,
        TextXAlignment = align or Enum.TextXAlignment.Left, TextColor3 = ctx.Library.FontColor, ZIndex = 4,
    }, { TextColor3 = "FontColor" })
end

function RawrLyrics.Header(text, when)
    RawrLyrics.Label(RawrLyrics.Frame(20, when), "— " .. text .. " —", Enum.TextXAlignment.Center)
end

function RawrLyrics.Button(text, callback, when)
    local frame = RawrLyrics.Frame(20, when)
    RawrLyrics.Label(frame, text, Enum.TextXAlignment.Center)
    RawrLyrics.Ctx.Connect(frame.MouseButton1Click, callback)
end

-- left click: next, right click: previous
function RawrLyrics.Choice(name, key, choices, when)
    local value
    local function Index()
        for i, choice in ipairs(choices) do
            if choice[2] == RawrLyrics.Options[key] then return i end
        end
        return 1
    end
    local frame = RawrLyrics.Frame(20, when, function() value.Text = "< " .. choices[Index()][1] .. " >" end)
    RawrLyrics.Label(frame, name)
    value = RawrLyrics.Label(frame, "", Enum.TextXAlignment.Right)
    local function Cycle(step)
        RawrLyrics.Options[key] = choices[(Index() - 1 + step) % #choices + 1][2]
        RawrLyrics.Changed_(true)
    end
    RawrLyrics.Ctx.Connect(frame.MouseButton1Click, function() Cycle(1) end)
    RawrLyrics.Ctx.Connect(frame.MouseButton2Click, function() Cycle(-1) end)
end

-- draggable bar; "set" receives 0..1
function RawrLyrics.Bar(parent, y, set, done)
    local ctx, input = RawrLyrics.Ctx, game:GetService("UserInputService")
    local bar = ctx.New("TextButton", {
        Name = "\0", Parent = parent, Text = "", AutoButtonColor = false,
        Position = UDim2.new(0, 6, 0, y), Size = UDim2.new(1, -12, 0, 8),
        BackgroundColor3 = Color3.fromRGB(60, 60, 60), BorderSizePixel = 0, ZIndex = 4,
    })
    ctx.Connect(bar.InputBegan, function(key)
        local touch = key.UserInputType == Enum.UserInputType.Touch
        if key.UserInputType ~= Enum.UserInputType.MouseButton1 and not touch then return end
        local scroll = ctx.Items["SettingsScroll"]
        scroll.ScrollingEnabled = false
        repeat
            local x = touch and key.Position.X or input:GetMouseLocation().X
            set(math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1))
            game:GetService("RunService").RenderStepped:Wait()
        until (touch and key.UserInputState == Enum.UserInputState.End)
            or (not touch and not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
        scroll.ScrollingEnabled = true
        done()
    end)
    return bar
end

function RawrLyrics.Slider(name, key, low, high, step, unit, when)
    local value, fill
    local frame = RawrLyrics.Frame(32, when, function()
        value.Text = tostring(RawrLyrics.Options[key]) .. unit
        fill.Size = UDim2.fromScale(math.clamp((RawrLyrics.Options[key] - low) / (high - low), 0, 1), 1)
    end)
    RawrLyrics.Label(frame, name)
    value = RawrLyrics.Label(frame, "", Enum.TextXAlignment.Right)
    local bar = RawrLyrics.Bar(frame, 20, function(alpha)
        local raw = low + math.floor((high - low) * alpha / step + 0.5) * step
        RawrLyrics.Options[key] = math.floor(raw * 10 + 0.5) / 10
        RawrLyrics.Refresh()
    end, function() RawrLyrics.Changed_(true) end)
    fill = RawrLyrics.Ctx.New("Frame", {
        Name = "\0", Parent = bar, BorderSizePixel = 0, ZIndex = 5,
        BackgroundColor3 = RawrLyrics.Ctx.Library.AccentColor,
    }, { BackgroundColor3 = "AccentColor" })
end

function RawrLyrics.Setup(ctx)
    if RawrLyrics.Running then RawrLyrics.Enable(false) end
    RawrLyrics.Ctx, RawrLyrics.Rows = ctx, {}
    pcall(function()
        local saved = game:GetService("HttpService"):JSONDecode(readfile(ctx.Folder .. "/lyrics3d.json"))
        for key, value in pairs(saved) do
            if type(value) == type(RawrLyrics.Defaults[key]) then RawrLyrics.Options[key] = value end
        end
    end)

    if not table.find({ "White", "Accent", "Rainbow" }, RawrLyrics.Options.Color) then
        RawrLyrics.Options.Color = "White"
    end

    RawrLyrics.Options.Distance = math.clamp(RawrLyrics.Options.Distance, 20, 70)
    if RawrLyrics.Options.Distance == 20 then RawrLyrics.Options.Distance = 30 end

    ctx.Items["SettingsTab"] = ctx.New("TextButton", {
        Name = "\0", Font = ctx.Library.Font, TextSize = 14, Parent = ctx.Items["LyricsFrame"],
        TextColor3 = ctx.Inactive, Text = "Setup", BackgroundTransparency = 1, AutoButtonColor = false,
        TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.75, 0, 0, 6),
        Size = UDim2.new(0.25, -8, 0, 14), BorderSizePixel = 0, ZIndex = 2,
    })
    ctx.Items["SettingsScroll"] = ctx.New("ScrollingFrame", {
        Name = "\0", Parent = ctx.Items["LyricsFrame"], Position = UDim2.new(0, 8, 0, 28),
        Size = UDim2.new(1, -16, 1, -36), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 2, Visible = false, ZIndex = 2,
    })
    ctx.New("UIListLayout", { Name = "\0", Parent = ctx.Items["SettingsScroll"],
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) })
    ctx.Connect(ctx.Items["SettingsTab"].MouseButton1Click, function() ctx.SelectTab("settings") end)

    local function Bricks() return RawrLyrics.Options.Look == "Bricks" end
    local function Text() return RawrLyrics.Options.Look == "Text" end
    local function Placed() return Bricks() or (Text() and RawrLyrics.Options.Mode == "World") end

    -- the on/off switch is never saved, so 3D lyrics always start off
    local state
    local toggle = RawrLyrics.Frame(22, nil, function()
        state.Text = RawrLyrics.Running and "ON" or "OFF"
    end)
    RawrLyrics.Label(toggle, "3D lyrics")
    state = RawrLyrics.Label(toggle, "OFF", Enum.TextXAlignment.Right)
    ctx.Connect(toggle.MouseButton1Click, function() RawrLyrics.Enable(not RawrLyrics.Running) end)

    RawrLyrics.Header("STYLE")
    RawrLyrics.Choice("Type", "Look", { { "Bricks", "Bricks" }, { "Text", "Text" } })
    RawrLyrics.Choice("Text style", "Mode", { { "Centered", "Centered" }, { "In world", "World" } }, Text)
    RawrLyrics.Choice("Font", "Font", {
        { "Bold", "GothamBlack" }, { "Rounded", "FredokaOne" }, { "Comic", "LuckiestGuy" }, { "Pixel", "Arcade" },
        { "Bangers", "Bangers" }, { "Creepy", "Creepster" }, { "SciFi", "SciFi" }, { "Antique", "Antique" },
        { "Cartoon", "Cartoon" }, { "Code", "Code" }, { "Michroma", "Michroma" }, { "Marker", "PermanentMarker" },
        { "Handwritten", "IndieFlower" }, { "Oswald", "Oswald" }, { "Sarpanch", "Sarpanch" },
        { "Typewriter", "SpecialElite" }, { "Nunito", "Nunito" },
    }, Text)
    RawrLyrics.Choice("Layout", "Layout", { { "Standing", "Standing" }, { "Flat", "Flat" }, { "Orbit", "Orbit" } }, Bricks)
    RawrLyrics.Choice("Entrance", "BrickAnim", { { "Rise", "Rise" }, { "Drop", "Drop" }, { "Scatter", "Scatter" },
        { "Spiral", "Spiral" }, { "Slide", "Slide" }, { "Fly in", "Fly" }, { "Fade", "Fade" } }, Bricks)
    RawrLyrics.Choice("Idle motion", "Idle", { { "None", "None" }, { "Float", "Float" }, { "Ripple", "Ripple" },
        { "Sway", "Sway" } }, Bricks)
    RawrLyrics.Choice("Material", "Material", { { "Brick", "Brick" }, { "Smooth", "SmoothPlastic" }, { "Neon", "Neon" },
        { "Wood", "WoodPlanks" }, { "Glass", "Glass" }, { "Slate", "Slate" }, { "Ice", "Ice" }, { "Metal", "Metal" } }, Bricks)
    RawrLyrics.Slider("Thickness", "Depth", 0.4, 2.4, 0.2, "x", Bricks)
    RawrLyrics.Choice("Animation", "Animation", { { "Rise", "Rise" }, { "Drop", "Drop" }, { "Fade", "Fade" } }, Text)

    RawrLyrics.Header("POSITION")
    RawrLyrics.Slider("Letter height", "Size", 0.6, 6, 0.2, " studs")
    RawrLyrics.Slider("Distance", "Distance", 20, 70, 1, " studs", Placed)
    RawrLyrics.Slider("Height", "Height", -4, 10, 0.5, " studs", Text)
    RawrLyrics.Slider("Timing", "Offset", -1000, 1000, 50, " ms")

    RawrLyrics.Header("COLOR")
    RawrLyrics.Choice("Color", "Color", { { "White", "White" }, { "Accent", "Accent" }, { "Rainbow", "Rainbow" } })
    RawrLyrics.Refresh()
end

function Library:CreateSpotifyPlayer()
    local Spotify = {}
    local InputService      = UserInputService
    local UserInputService  = UserInputService

    local Request = request
        or http_request
        or (syn and syn.request)
        or (getgenv and getgenv().http and getgenv().http.request)
    local GetCustomAsset = getcustomasset or getsynasset

    local SpotifyFolder = (Library.Directory or "spotifyforRawr") .. "/Spotify"
    local CacheFolder   = SpotifyFolder .. "/Cache"
    local TokenPath     = (Library.Directory or "spotifyforRawr") .. "/token.txt"
    local PlaceholderImage = "rbxasset://textures/ui/GuiImagePlaceholder.png"
    local PollInterval  = 2      -- seconds between polls while playing
    local IdleInterval  = 5      -- seconds while paused / hidden

    local LyricsFolder = SpotifyFolder .. "/Lyrics"

    -- creates every level of a path; never errors
    local function EnsureFolder(path)
        local built
        for part in path:gmatch("[^/\\]+") do
            built = built and (built .. "/" .. part) or part
            pcall(function()
                if not isfolder(built) then makefolder(built) end
            end)
        end
    end
    EnsureFolder(CacheFolder)
    EnsureFolder(LyricsFolder)

    local ThemeInactiveText = Color3.fromRGB(180, 180, 180)
    local SKIP_ASSET_ID = "rbxassetid://9607545497"

    local Connections = {}
    local Destroyed = false

    local function Connect(signal, callback)
        local conn = signal:Connect(callback)
        table.insert(Connections, conn)
        return conn
    end

    local function New(Class, Props, RegProps, Hud)
        local inst = Library:Create(Class, Props)
        if RegProps then Library:AddToRegistry(inst, RegProps, Hud) end
        return inst
    end

    local function Tween(inst, Props, Info)
        if not inst or not inst.Parent then return end
        TweenService:Create(
            inst,
            Info or TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
            Props
        ):Play()
    end

    local function ReadToken()
        local ok, text = pcall(function()
            if not isfile(TokenPath) then writefile(TokenPath, "") return "" end
            return readfile(TokenPath)
        end)
        if not ok or type(text) ~= "string" then return "" end
        return (text:gsub("^%s*(.-)%s*$", "%1"))
    end

    local function DecodeTokenConfig(RawToken)
        local Clean = (RawToken or ""):gsub("^%s*(.-)%s*$", "%1")
        if Clean == "" then
            return { Raw="", AccessToken="", RefreshToken="", ClientId="", ClientSecret="", ExpiresAt=0 }
        end
        if Clean:sub(1,1) ~= "{" then
            return { Raw=Clean, AccessToken=Clean, RefreshToken="", ClientId="", ClientSecret="", ExpiresAt=math.huge }
        end
        local ok, parsed = pcall(HttpService.JSONDecode, HttpService, Clean)
        if not ok or type(parsed) ~= "table" then
            return { Raw=Clean, AccessToken="", RefreshToken="", ClientId="", ClientSecret="", ExpiresAt=0 }
        end
        return {
            Raw = Clean,
            AccessToken  = tostring(parsed.access_token  or parsed.token or ""):gsub("^%s*(.-)%s*$","%1"),
            RefreshToken = tostring(parsed.refresh_token or ""):gsub("^%s*(.-)%s*$","%1"),
            ClientId     = tostring(parsed.client_id     or ""):gsub("^%s*(.-)%s*$","%1"),
            ClientSecret = tostring(parsed.client_secret or ""):gsub("^%s*(.-)%s*$","%1"),
            ExpiresAt    = tonumber(parsed.expires_at) or 0,
        }
    end

    local function EncodeTokenConfig(Config)
        if not Config then return "" end
        if (Config.RefreshToken or "") == "" then return Config.AccessToken or "" end
        local ok, enc = pcall(HttpService.JSONEncode, HttpService, {
            access_token=Config.AccessToken or "", refresh_token=Config.RefreshToken or "",
            client_id=Config.ClientId or "", client_secret=Config.ClientSecret or "",
            expires_at=math.floor(tonumber(Config.ExpiresAt) or 0),
        })
        return ok and enc or ""
    end

    local function WriteToken(ConfigOrToken)
        local text = type(ConfigOrToken) == "table" and EncodeTokenConfig(ConfigOrToken) or (ConfigOrToken or "")
        pcall(writefile, TokenPath, text)
    end

    local TokenConfig = DecodeTokenConfig(ReadToken())
    local Token = TokenConfig.AccessToken

    local CollapsedSize = UDim2.new(0, 248, 0, 100)
    local ExpandedSize  = UDim2.new(0, 540, 0, 310)
    local ResultButtons = {}
    local SearchResults = {}
    local SearchTrackResults = {}
    local SearchAlbumBrowse
    local CurrentTrack
    local IsExpanded = false
    local Seeking = false
    local SearchRequestId = 0
    local SearchDelay = 0.35
    local SearchFilter = "track"
    local SearchPageSize    = 10
    local SearchMaxResults  = 50
    local SearchOffset      = 0
    local SearchHasMore     = false
    local SearchLoadingMore = false
    local SearchActiveQuery = ""
    local SearchGen         = 0
    local IsVisible = true
    local CustomPosition
    local LastKnownPlaying = false
    local CoverSpin = 0
    local CoverSpeed = 0
    local SkippingTo = false
    local Volume = 50
    local PreMuteVolume = 50
    local VolumeDragging = false
    local VolumeLockUntil = 0
    local LastVolumeSent = 0

    local Net = { RateUntil = 0, Refreshing = false, Again = false, QueueAt = 0, QueueKey = nil,
                  PlayLockUntil = 0, SeekLockUntil = 0, BrowseGen = 0 }
    local Lyr = { Pool = {}, Painted = 0, ShownFor = nil, LoadingFor = nil }
    local Images = { Memory = {}, Pending = {}, Queue = {}, FailedAt = {}, Active = 0,
                     Bound = setmetatable({}, { __mode = "k" }) }

    local LyricsCache           = {}
    local CurrentLyrics         = {}
    local CurrentLyricsSynced   = false
    local CurrentLyricsTrackId  = nil
    local CurrentLyricsLoading  = false
    local CurrentHighlightIndex = 0
    local SidebarTab            = "queue"
    local LyricsRequestId       = 0

    local ContextMenuFrame      = nil
    local ContextMenuTrack      = nil

    local PlayUri
    local AddToQueue
    local RefreshSoon
    local MakeRequest
    local LoadRecent

    local Items = {}
    local Icons = {}
    local QueueRows = {}

    local UserProfile = nil
    local ProfileLoading = false
    local ProfileAttempted = false

    local SetImage, PickImage
    do
        local function Extension(data)
            if type(data) ~= "string" or #data < 64 then return nil end
            if data:sub(1, 3) == "\255\216\255" then return ".jpg" end
            if data:sub(1, 4) == "\137PNG" then return ".png" end
            return nil
        end

        local function KeyFor(url)
            local hash = 5381
            for i = 1, #url do hash = (hash * 33 + url:byte(i)) % 4294967296 end
            return string.format("%06x", hash % 16777216)
        end

        local Locations = { "", "spotify_img/", CacheFolder .. "/" }
        local Preferred

        local function PathIn(location, name)
            if location == "" then return "s" .. name end
            return location .. name
        end

        local function ToAsset(path)
            local ok, asset = pcall(function() return getcustomasset(path) end)
            if not ok and getsynasset then
                ok, asset = pcall(function() return getsynasset(path) end)
            end
            if ok and asset then return tostring(asset) end
            return nil
        end

        local function LoadFromDisk(key)
            for _, location in ipairs(Locations) do
                for _, ext in ipairs({ ".jpg", ".png" }) do
                    local path = PathIn(location, key .. ext)
                    local ok, data = pcall(function() return isfile(path) and readfile(path) or nil end)
                    if ok and data and Extension(data) == ext then
                        local asset = ToAsset(path)
                        if asset then
                            Preferred = location
                            return asset
                        end
                    end
                end
            end
            return nil
        end

        local function Save(name, data)
            local order = Preferred and { Preferred } or Locations
            for _, location in ipairs(order) do
                if location ~= "" then EnsureFolder((location:gsub("/$", ""))) end
                local path = PathIn(location, name)
                if pcall(writefile, path, data) then
                    local asset = ToAsset(path)
                    if asset then
                        Preferred = location
                        return asset
                    end
                    if delfile then pcall(delfile, path) end
                end
            end
            return nil
        end

        local function Download(url)
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if ok and Extension(body) then return body end
            if Request then
                local sent, resp = pcall(Request, { Url = url, Method = "GET" })
                if sent and resp and resp.StatusCode == 200 and Extension(resp.Body) then
                    return resp.Body
                end
            end
            return nil
        end

        local function Fetch(url)
            local key = KeyFor(url)
            local asset = LoadFromDisk(key)
            if asset then return asset end
            for attempt = 1, 3 do
                if Destroyed then return nil end
                local data = Download(url)
                if data then
                    -- a getcustomasset failure won't fix itself by downloading again
                    return Save(key .. Extension(data), data)
                end
                if attempt < 3 then task.wait(0.5 * attempt) end
            end
            return nil
        end

        local function Pump()
            while not Destroyed and Images.Active < 4 and #Images.Queue > 0 do
                local url = table.remove(Images.Queue, 1)
                Images.Active += 1
                task.spawn(function()
                    local ok, asset = pcall(Fetch, url)
                    asset = ok and asset or nil
                    Images.Active -= 1
                    local waiting = Images.Pending[url]
                    Images.Pending[url] = nil
                    if asset then
                        Images.Memory[url] = asset
                        Images.FailedAt[url] = nil
                    else
                        Images.FailedAt[url] = os.clock()
                    end
                    if asset and waiting and not Destroyed then
                        for label in pairs(waiting) do
                            -- skip labels that were reused for another picture
                            if Images.Bound[label] == url then
                                pcall(function() label.Image = asset end)
                            end
                        end
                    end
                    Pump()
                end)
            end
        end

        -- shows the placeholder at once and swaps the picture in when ready
        function SetImage(label, url, priority)
            if Destroyed or not label then return end
            Images.Bound[label] = url
            if not GetCustomAsset or type(url) ~= "string" or url == "" then
                label.Image = PlaceholderImage
                return
            end
            if Images.Memory[url] then
                label.Image = Images.Memory[url]
                return
            end
            label.Image = PlaceholderImage
            local waiting = Images.Pending[url]
            if waiting then
                waiting[label] = true
                return
            end
            if Images.FailedAt[url] and os.clock() - Images.FailedAt[url] < 15 then return end
            Images.Pending[url] = { [label] = true }
            table.insert(Images.Queue, priority and 1 or (#Images.Queue + 1), url)
            Pump()
        end

        -- Spotify lists images largest first and may return only one
        function PickImage(images, preferred)
            if type(images) ~= "table" then return nil end
            for i = preferred, 1, -1 do
                if images[i] and images[i].url then return images[i].url end
            end
            return nil
        end
    end

    local function CreateControlButton(Key, Parent, Image, FrameSize, IconSize, IconOffsetY)
        local btn = New("TextButton", {
            Name="\0", Parent=Parent,
            Size=UDim2.new(0, FrameSize, 0, 20),
            BorderSizePixel=0, AutoButtonColor=false,
            BackgroundTransparency=1, Text="",
        })
        Items[Key] = btn
        Icons[Key] = New("ImageLabel", {
            Name="\0", Parent=btn,
            AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(0.5,0,0.5,IconOffsetY or 0),
            Size=UDim2.new(0,IconSize,0,IconSize),
            BorderSizePixel=0, BackgroundTransparency=1,
            Image=Image, ImageColor3=Library.FontColor,
        })
    end

    if Library.ScreenGui and Library.ScreenGui.ZIndexBehavior == Enum.ZIndexBehavior.Global then
        Library.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    end

    Items["SpotifyPlayer"] = New("Frame", {
        Name="\0", Parent=Library.ScreenGui,
        Position=UDim2.new(0, 30, 0, 250),
        Size=CollapsedSize,
        BackgroundColor3=Library.MainColor,
        BorderColor3=Color3.new(0, 0, 0),
        ClipsDescendants=true,
        ZIndex = 50,
    }, { BackgroundColor3='MainColor'; BorderColor3='Black' })
    Library:MakeDraggable(Items["SpotifyPlayer"], 24)

    Items["InnerBacking"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(0,0,0,0), Size=UDim2.new(1,0,1,0),
        BackgroundColor3=Library.MainColor,
        BorderColor3=Library.OutlineColor,
        BorderMode=Enum.BorderMode.Inset,
        ZIndex=0,
    }, { BackgroundColor3='MainColor'; BorderColor3='OutlineColor' })

    Items["AccentLiner"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Size=UDim2.new(1,0,0,2), BorderSizePixel=0,
        BackgroundColor3=Library.AccentColor,
        ZIndex=2,
    }, { BackgroundColor3='AccentColor' })

    Items["SearchBackground"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(0, 10, 0, -60),
        Size=UDim2.new(0, 250, 0, 24),
        BorderSizePixel=0, BackgroundColor3=Library.BackgroundColor,
        Visible=false,
        ZIndex=1,
    }, { BackgroundColor3='BackgroundColor' })

    New("UIStroke", { Name="\0", Parent=Items["SearchBackground"],
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border, LineJoinMode=Enum.LineJoinMode.Miter,
        Color=Library.OutlineColor, Thickness=1, BorderOffset=UDim.new(0,1) }, { Color='OutlineColor' })

    Items["SearchInput"] = New("TextBox", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["SearchBackground"],
        AnchorPoint=Vector2.new(0,0.5),
        PlaceholderColor3=ThemeInactiveText,
        PlaceholderText="search spotify",
        Size=UDim2.new(1,-66,0,15),
        TextColor3=Library.FontColor, Text="",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        Position=UDim2.new(0,6,0.5,-1),
        ClearTextOnFocus=false, BorderSizePixel=0,
        ZIndex=2,
    }, { TextColor3='FontColor' })

    Items["FilterButton"] = New("TextButton", {
        Name="\0", Font=Library.Font, TextSize=13,
        Parent=Items["SearchBackground"],
        AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-4,0.5,0),
        Size=UDim2.new(0,54,0,18),
        BackgroundTransparency=1, AutoButtonColor=false,
        TextColor3=Library.AccentColor, Text="Tracks",
        TextXAlignment=Enum.TextXAlignment.Right,
        BorderSizePixel=0,
        ZIndex=2,
    }, { TextColor3='AccentColor' })

    Items["ProfileFrame"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        AnchorPoint=Vector2.new(1, 0),
        Position=UDim2.new(1, -28, 0, 10),
        Size=UDim2.new(0, 240, 0, 24),
        BackgroundTransparency=1,
        BorderSizePixel=0,
        Visible=false,
        ClipsDescendants=false,
        ZIndex=5,
    })

    Items["ProfileName"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=13,
        Parent=Items["ProfileFrame"],
        Position=UDim2.new(0, 0, 0, 0),
        Size=UDim2.new(1, -30, 0, 13),
        TextColor3=Library.FontColor,
        Text="Loading...",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Right,
        BorderSizePixel=0,
        TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=5,
    }, { TextColor3='FontColor' })

    Items["ProfileSub"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=11,
        Parent=Items["ProfileFrame"],
        Position=UDim2.new(0, 0, 0, 13),
        Size=UDim2.new(1, -30, 0, 11),
        TextColor3=ThemeInactiveText,
        Text="",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Right,
        BorderSizePixel=0,
        ZIndex=5,
    })

    Items["ProfileAvatarFrame"] = New("Frame", {
        Name="\0", Parent=Items["ProfileFrame"],
        AnchorPoint=Vector2.new(1, 0),
        Position=UDim2.new(1, 0, 0, 0),
        Size=UDim2.new(0, 24, 0, 24),
        BackgroundColor3=Library.BackgroundColor,
        BorderSizePixel=0,
        ClipsDescendants=true,
        ZIndex=5,
    }, { BackgroundColor3='BackgroundColor' })
    New("UICorner", { Name="\0", Parent=Items["ProfileAvatarFrame"], CornerRadius=UDim.new(0.5, 0) })

    Items["ProfileAvatar"] = New("ImageLabel", {
        Name="\0", Parent=Items["ProfileAvatarFrame"],
        Size=UDim2.new(1, 0, 1, 0),
        BackgroundTransparency=1,
        Image=PlaceholderImage,
        ScaleType=Enum.ScaleType.Crop,
        ZIndex=5,
    })
    New("UICorner", { Name="\0", Parent=Items["ProfileAvatar"], CornerRadius=UDim.new(0.5, 0) })

    Items["SearchResults"] = New("ScrollingFrame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(0, 10, 0, -220),
        Size=UDim2.new(0, 250, 0, 178),
        BorderSizePixel=0, CanvasSize=UDim2.new(),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y,
        ScrollBarThickness=0,
        BackgroundColor3=Library.MainColor,
        Visible=false,
        ZIndex=1,
    }, { BackgroundColor3='MainColor' })

    New("UIStroke", { Name="\0", Parent=Items["SearchResults"],
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border, LineJoinMode=Enum.LineJoinMode.Miter,
        Color=Library.OutlineColor, Thickness=1, BorderOffset=UDim.new(0,1) }, { Color='OutlineColor' })

    New("UIListLayout", { Name="\0", Parent=Items["SearchResults"],
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,4),
        HorizontalAlignment=Enum.HorizontalAlignment.Center })

    for Index = 1, 60 do
        local Row = {}
        Row.Frame = New("Frame", {
            Name="\0", Parent=Items["SearchResults"],
            Size=UDim2.new(1,-8,0,42),
            BorderSizePixel=0, BackgroundTransparency=1,
            BackgroundColor3=Library.MainColor, Visible=false,
            ZIndex=2,
        })
        Row.Divider = New("Frame", {
            Name="\0", Parent=Row.Frame,
            AnchorPoint=Vector2.new(0.5,1),
            Position=UDim2.new(0.5,0,1,-1),
            Size=UDim2.new(1,-22,0,1), BorderSizePixel=0,
            BackgroundColor3=Library.OutlineColor,
            ZIndex=2,
        }, { BackgroundColor3='OutlineColor' })
        Row.Cover = New("ImageLabel", {
            Name="\0", Parent=Row.Frame,
            Image=PlaceholderImage, BackgroundTransparency=1,
            ScaleType=Enum.ScaleType.Crop,
            Size=UDim2.new(0,34,0,34),
            Position=UDim2.new(0,4,0,4), BorderSizePixel=0,
            ZIndex=2,
        })
        Row.Title = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=Library.FontColor,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,44,0,4),
            Size=UDim2.new(1,-48,0,17),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        }, { TextColor3='FontColor' })
        Row.Album = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=ThemeInactiveText,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,44,0,22),
            Size=UDim2.new(1,-48,0,16),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        })
        Row.Button = New("TextButton", {
            Name="\0", Parent=Row.Frame,
            Size=UDim2.new(1,0,1,0),
            BorderSizePixel=0, BackgroundTransparency=1, Text="",
            ZIndex=3,
        })
        ResultButtons[Index] = Row
    end

    Items["LyricsFrame"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(1,10,0,10),
        Size=UDim2.new(0,260,0,178),
        BorderSizePixel=0, BackgroundColor3=Library.MainColor,
        BorderColor3=Library.OutlineColor,
        BorderMode=Enum.BorderMode.Inset,
        Visible=false,
        ZIndex=1,
    }, { BackgroundColor3='MainColor'; BorderColor3='OutlineColor' })

    Items["QueueTab"] = New("TextButton", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["LyricsFrame"], TextColor3=Library.AccentColor,
        Text="Queue", BackgroundTransparency=1, AutoButtonColor=false,
        TextXAlignment=Enum.TextXAlignment.Left,
        Position=UDim2.new(0,8,0,6),
        Size=UDim2.new(0.25,-8,0,14), BorderSizePixel=0,
        ZIndex=2,
    }, { TextColor3='AccentColor' })

    Items["RecentTab"] = New("TextButton", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["LyricsFrame"], TextColor3=ThemeInactiveText,
        Text="Recent", BackgroundTransparency=1, AutoButtonColor=false,
        TextXAlignment=Enum.TextXAlignment.Center,
        Position=UDim2.new(0.25,0,0,6),
        Size=UDim2.new(0.25,0,0,14), BorderSizePixel=0,
        ZIndex=2,
    })

    Items["LyricsTab"] = New("TextButton", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["LyricsFrame"], TextColor3=ThemeInactiveText,
        Text="Lyrics", BackgroundTransparency=1, AutoButtonColor=false,
        TextXAlignment=Enum.TextXAlignment.Center,
        Position=UDim2.new(0.5,0,0,6),
        Size=UDim2.new(0.25,0,0,14), BorderSizePixel=0,
        ZIndex=2,
    })

    Items["QueueScroll"] = New("ScrollingFrame", {
        Name="\0", Parent=Items["LyricsFrame"],
        Position=UDim2.new(0,8,0,24),
        Size=UDim2.new(1,-16,1,-32),
        BorderSizePixel=0, BackgroundTransparency=1,
        CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y,
        ScrollBarThickness=1,
        ScrollBarImageColor3=Library.OutlineColor,
        ZIndex=2,
    }, { ScrollBarImageColor3='OutlineColor' })

    New("UIListLayout", { Name="\0", Parent=Items["QueueScroll"],
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2),
        HorizontalAlignment=Enum.HorizontalAlignment.Center })

    Items["QueueEmpty"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["QueueScroll"], TextColor3=ThemeInactiveText,
        Text="Nothing is currently playing.",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
        Size=UDim2.new(1,-8,0,20),
        BorderSizePixel=0, TextWrapped=true, RichText=true,
        ZIndex=2,
    })

    for Index = 1, 12 do
        local Row = {}
        Row.Frame = New("Frame", {
            Name="\0", Parent=Items["QueueScroll"],
            Size=UDim2.new(1,-8,0,38),
            BorderSizePixel=0, BackgroundTransparency=1,
            BackgroundColor3=Library.MainColor, Visible=false,
            ZIndex=2,
        })
        Row.Cover = New("ImageLabel", {
            Name="\0", Parent=Row.Frame,
            Image=PlaceholderImage, BackgroundTransparency=1,
            ScaleType=Enum.ScaleType.Crop,
            Size=UDim2.new(0,30,0,30),
            Position=UDim2.new(0,4,0,4), BorderSizePixel=0,
            ZIndex=2,
        })
        New("UICorner", { Name="\0", Parent=Row.Cover, CornerRadius=UDim.new(0,3) })
        Row.Title = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=Library.FontColor,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,40,0,2),
            Size=UDim2.new(1,-44,0,17),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        }, { TextColor3='FontColor' })
        Row.Artist = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=ThemeInactiveText,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,40,0,19),
            Size=UDim2.new(1,-44,0,16),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        })
        Row.Button = New("TextButton", {
            Name="\0", Parent=Row.Frame,
            Size=UDim2.new(1,0,1,0),
            BorderSizePixel=0, BackgroundTransparency=1, Text="",
            ZIndex=3,
        })
        Connect(Row.Button.MouseEnter, function()
            if Row.Frame.Visible then
                Tween(Row.Frame, { BackgroundTransparency = 0.85, BackgroundColor3 = Library.AccentColor }, TweenInfo.new(0.1))
            end
        end)
        Connect(Row.Button.MouseLeave, function()
            Tween(Row.Frame, { BackgroundTransparency = 1 }, TweenInfo.new(0.1))
        end)
        Connect(Row.Button.MouseButton1Click, function()
            if not Row.Frame.Visible then return end
            if SkippingTo then return end
            local t = Row.Track
            if not t or not t.Uri or t.Uri == "" then return end
            SkippingTo = true
            task.spawn(function()
                pcall(function()
                    local d = MakeRequest("me/player")
                    local contextUri = nil
                    if type(d) == "table" and type(d.context) == "table" then
                        contextUri = d.context.uri
                    end
                    if contextUri and contextUri ~= "" then
                        local played = MakeRequest("me/player/play", "PUT", true, {
                            context_uri = contextUri,
                            offset = { uri = t.Uri },
                            position_ms = 0,
                        })
                        -- manually queued songs are not part of the context
                        if not played then PlayUri(t.Uri) end
                    else
                        PlayUri(t.Uri)
                    end
                end)
                task.wait(0.7)
                SkippingTo = false
                Net.QueueKey = nil
                Spotify:Refresh()
            end)
        end)
        Row.Track = nil
        Row.Index = Index
        QueueRows[Index] = Row
    end

    Items["LyricsScroll"] = New("ScrollingFrame", {
        Name="\0", Parent=Items["LyricsFrame"],
        Position=UDim2.new(0,8,0,24),
        Size=UDim2.new(1,-16,1,-32),
        BorderSizePixel=0, BackgroundTransparency=1,
        CanvasSize=UDim2.new(), ScrollBarThickness=1,
        ScrollBarImageColor3=Library.OutlineColor,
        Visible=false,
        ZIndex=2,
    }, { ScrollBarImageColor3='OutlineColor' })

    Items["LyricsText"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["LyricsScroll"], TextColor3=ThemeInactiveText,
        Text="Expand the player to load lyrics.",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
        Size=UDim2.new(1,-8,0,0),
        BorderSizePixel=0, TextWrapped=true, RichText=true,
        ZIndex=2,
    })

    Items["PlayerArea"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        BackgroundTransparency=1,
        Position=UDim2.new(0,10,0,10),
        Size=UDim2.new(1,-20,0,68),
        BorderSizePixel=0,
        ZIndex=2,
    })

    Items["CoverFrame"] = New("Frame", {
        Name="\0", Parent=Items["PlayerArea"],
        Position=UDim2.new(0,0,0,5),
        Size=UDim2.new(0,60,0,60),
        BorderSizePixel=0,
        BackgroundTransparency=1,
        ZIndex=3,
    })

    local CoverMask = New("Frame", {
        Name="\0", Parent=Items["CoverFrame"],
        Size=UDim2.new(1,0,1,0), BorderSizePixel=0,
        BackgroundTransparency=1, ClipsDescendants=true,
        ZIndex=3,
    })

    Items["Cover"] = New("ImageLabel", {
        Name="\0", Parent=CoverMask,
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(0.5,0,0.5,0),
        Image=PlaceholderImage, BackgroundTransparency=1,
        ScaleType=Enum.ScaleType.Crop,
        Size=UDim2.new(1,0,1,0), BorderSizePixel=0,
        Rotation=0,
        ZIndex=3,
    })
    New("UICorner", { Name="\0", Parent=Items["Cover"], CornerRadius=UDim.new(0.5,0) })

    Items["Info"] = New("Frame", {
        Name="\0", Parent=Items["PlayerArea"],
        BackgroundTransparency=1,
        Position=UDim2.new(0,68,0,2),
        Size=UDim2.new(1,-186,0,53),
        BorderSizePixel=0,
        ZIndex=3,
    })
    New("UIListLayout", { Name="\0", Parent=Items["Info"],
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2) })

    Items["Title"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14, Parent=Items["Info"],
        TextColor3=Library.FontColor, Text="Spotify", BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        Size=UDim2.new(1,0,0,17), BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=3,
    }, { TextColor3='FontColor' })
    Items["Artist"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14, Parent=Items["Info"],
        TextColor3=ThemeInactiveText, Text="No track detected", BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        Size=UDim2.new(1,0,0,16), BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=3,
    })
    Items["Album"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14, Parent=Items["Info"],
        TextColor3=ThemeInactiveText, Text="Waiting for Spotify", BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        Size=UDim2.new(1,0,0,16), BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=3,
    })

    Items["ProgressFrame"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(0,0,1,-3), Size=UDim2.new(1,0,0,3),
        BorderSizePixel=0, BackgroundColor3=Library.BackgroundColor,
        ZIndex=3,
    }, { BackgroundColor3='BackgroundColor' })

    Items["ProgressFill"] = New("Frame", {
        Name="\0", Parent=Items["ProgressFrame"],
        Size=UDim2.new(0,0,1,0), BorderSizePixel=0,
        BackgroundColor3=Library.AccentColor,
        ZIndex=3,
    }, { BackgroundColor3='AccentColor' })

    Items["ProgressHitbox"] = New("TextButton", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        Position=UDim2.new(0,0,1,-14), Size=UDim2.new(1,0,0,14),
        BackgroundTransparency=1, BorderSizePixel=0, Text="",
        ZIndex=4,
    })

    Items["Time"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14, Parent=Items["PlayerArea"],
        TextColor3=ThemeInactiveText, Text="0:00 / 0:00", BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        Position=UDim2.new(0,68,0,58), Size=UDim2.new(0,90,0,12),
        BorderSizePixel=0,
        ZIndex=3,
    })

    Items["Controls"] = New("Frame", {
        Name="\0", Parent=Items["PlayerArea"], BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-6,0.5,0),
        Size=UDim2.new(0,132,0,24), BorderSizePixel=0,
        ZIndex=3,
    })
    New("UIListLayout", { Name="\0", Parent=Items["Controls"],
        FillDirection=Enum.FillDirection.Horizontal,
        HorizontalAlignment=Enum.HorizontalAlignment.Center,
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,4) })

    CreateControlButton("Shuffle",   Items["Controls"], "rbxassetid://9607545176", 12, 12, 0)
    CreateControlButton("Previous",  Items["Controls"], SKIP_ASSET_ID,            16, 16, 0)
    CreateControlButton("PlayPause", Items["Controls"], "rbxassetid://9622475855", 20, 20, 0)
    CreateControlButton("Skip",      Items["Controls"], SKIP_ASSET_ID,            16, 16, 0)
    CreateControlButton("Repeat",    Items["Controls"], "rbxassetid://9607545605", 12, 12, 0)

    if Icons["Previous"] then
        Icons["Previous"].Rotation = 180
    end

    Items["VolumeBar"] = New("Frame", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        AnchorPoint=Vector2.new(1,0),
        Position=UDim2.new(1,-5,0,28),
        Size=UDim2.new(0,4,1,-44),
        BorderSizePixel=0, BackgroundColor3=Library.BackgroundColor,
        ZIndex=6,
    }, { BackgroundColor3='BackgroundColor' })

    Items["VolumeFill"] = New("Frame", {
        Name="\0", Parent=Items["VolumeBar"],
        AnchorPoint=Vector2.new(0,1),
        Position=UDim2.new(0,0,1,0),
        Size=UDim2.new(1,0,0.5,0), BorderSizePixel=0,
        BackgroundColor3=Library.AccentColor,
        ZIndex=6,
    }, { BackgroundColor3='AccentColor' })

    New("UICorner", { Name="\0", Parent=Items["VolumeBar"],  CornerRadius=UDim.new(0.5, 0) })
    New("UICorner", { Name="\0", Parent=Items["VolumeFill"], CornerRadius=UDim.new(0.5, 0) })

    Items["VolumeHitbox"] = New("TextButton", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        AnchorPoint=Vector2.new(1,0),
        Position=UDim2.new(1,-1,0,24),
        Size=UDim2.new(0,10,1,-36),
        BackgroundTransparency=1, BorderSizePixel=0, Text="",
        ZIndex=7,
    })

    local function SetVolumeUI(v)
        if not Items["VolumeFill"] then return end
        v = math.clamp(math.floor((tonumber(v) or 0) + 0.5), 0, 100)
        Volume = v
        Items["VolumeFill"].Size = UDim2.new(1, 0, v / 100, 0)
    end
    SetVolumeUI(50)

    if Icons["Previous"] then
        Icons["Previous"].Rotation = 180
    end

    Items["ExpandButton"] = New("ImageButton", {
        Name="\0", Parent=Items["SpotifyPlayer"],
        AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-8,0,8),
        Size=UDim2.new(0,14,0,14), BorderSizePixel=0, AutoButtonColor=false,
        Image="rbxassetid://9607545497", Rotation=0,
        ImageColor3=Library.FontColor, BackgroundTransparency=1,
        ZIndex=6,
    }, { ImageColor3='FontColor' })

    local function CloseContextMenu()
        if ContextMenuFrame then
            ContextMenuFrame:Destroy()
            ContextMenuFrame = nil
        end
        ContextMenuTrack = nil
    end

    local function EnsureContextMenu()
        if ContextMenuFrame and ContextMenuFrame.Parent then return ContextMenuFrame end

        ContextMenuFrame = New("Frame", {
            Name="\0", Parent=Library.ScreenGui,
            BackgroundColor3=Library.MainColor,
            BackgroundTransparency=0,
            BorderSizePixel=0,
            Size=UDim2.new(0, 160, 0, 0),
            AutomaticSize=Enum.AutomaticSize.Y,
            Visible=false,
            ZIndex=200,
        }, { BackgroundColor3='MainColor' })
        New("UIStroke", { Name="\0", Parent=ContextMenuFrame,
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border, LineJoinMode=Enum.LineJoinMode.Miter,
            Color=Library.Black, Thickness=1 }, { Color='Black' })
        New("UIStroke", { Name="\0", Parent=ContextMenuFrame,
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border, LineJoinMode=Enum.LineJoinMode.Miter,
            Color=Library.OutlineColor, Thickness=1, BorderOffset=UDim.new(0,1) }, { Color='OutlineColor' })

        New("UIListLayout", { Name="\0", Parent=ContextMenuFrame,
            SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,0) })
        New("UIPadding", { Name="\0", Parent=ContextMenuFrame,
            PaddingTop=UDim.new(0,4), PaddingBottom=UDim.new(0,4) })

        return ContextMenuFrame
    end

    local function AddContextOption(text, callback, isDestructive)
        local menu = EnsureContextMenu()

        local btn = New("TextButton", {
            Name="\0", Parent=menu,
            Size=UDim2.new(1,0,0,26), BorderSizePixel=0,
            BackgroundTransparency=1, AutoButtonColor=false,
            Font=Library.Font, TextSize=14,
            TextColor3=isDestructive and Color3.fromRGB(230,90,90) or Library.FontColor,
            TextXAlignment=Enum.TextXAlignment.Left,
            Text=text,
        })
        New("UIPadding", { Name="\0", Parent=btn, PaddingLeft=UDim.new(0,10) })

        Connect(btn.MouseEnter, function()
            Tween(btn, { BackgroundTransparency = 0.7, BackgroundColor3 = Library.AccentColor }, TweenInfo.new(0.1))
        end)
        Connect(btn.MouseLeave, function()
            Tween(btn, { BackgroundTransparency = 1 }, TweenInfo.new(0.1))
        end)

        Connect(btn.MouseButton1Click, function()
            local track = ContextMenuTrack
            CloseContextMenu()
            if callback and track then callback(track) end
        end)
    end

    local function ShowContextMenu(track, mouseX, mouseY)
        CloseContextMenu()
        ContextMenuTrack = track

        EnsureContextMenu()
        ContextMenuFrame.Visible = true

        AddContextOption("Play now", function(t)
            if t.Uri and t.Uri ~= "" then
                PlayUri(t.Uri)
                RefreshSoon()
            end
        end)

        if track.Uri and track.Uri:find("^spotify:track:") then
            AddContextOption("Add to queue", function(t)
                if t.Uri and t.Uri ~= "" then
                    AddToQueue(t.Uri)
                    Library:Notify("Added to queue", 2)
                    RefreshSoon()
                end
            end)
        end

        local viewport = workspace.CurrentCamera.ViewportSize
        local menuSize = ContextMenuFrame.AbsoluteSize
        local x = math.clamp(mouseX, 8, viewport.X - menuSize.X - 8)
        local y = math.clamp(mouseY, 8, viewport.Y - menuSize.Y - 8)
        ContextMenuFrame.Position = UDim2.new(0, x, 0, y)
    end

    Connect(InputService.InputBegan, function(input)
        local ut = input.UserInputType
        if ut ~= Enum.UserInputType.MouseButton1
            and ut ~= Enum.UserInputType.MouseButton2
            and ut ~= Enum.UserInputType.Touch then return end
        if not ContextMenuFrame or not ContextMenuFrame.Visible then return end
        local mx, my = input.Position.X, input.Position.Y
        local pos  = ContextMenuFrame.AbsolutePosition
        local size = ContextMenuFrame.AbsoluteSize
        if mx < pos.X or mx > pos.X + size.X
            or my < pos.Y or my > pos.Y + size.Y then
            CloseContextMenu()
        end
    end)

-- recents tab
    Items["RecentScroll"] = New("ScrollingFrame", {
        Name="\0", Parent=Items["LyricsFrame"],
        Position=UDim2.new(0,8,0,24),
        Size=UDim2.new(1,-16,1,-32),
        BorderSizePixel=0, BackgroundTransparency=1,
        CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y,
        ScrollBarThickness=1,
        ScrollBarImageColor3=Library.OutlineColor,
        Visible=false,
        ZIndex=2,
    }, { ScrollBarImageColor3='OutlineColor' })

    New("UIListLayout", { Name="\0", Parent=Items["RecentScroll"],
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2),
        HorizontalAlignment=Enum.HorizontalAlignment.Center })

    Items["RecentEmpty"] = New("TextLabel", {
        Name="\0", Font=Library.Font, TextSize=14,
        Parent=Items["RecentScroll"], TextColor3=ThemeInactiveText,
        Text="Loading recent tracks…",
        BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
        Size=UDim2.new(1,-8,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        BorderSizePixel=0, TextWrapped=true,
        ZIndex=2,
    })

    local RecentRows = {}
    for Index = 1, 12 do
        local Row = {}
        Row.Frame = New("Frame", {
            Name="\0", Parent=Items["RecentScroll"],
            Size=UDim2.new(1,-8,0,38),
            BorderSizePixel=0, BackgroundTransparency=1,
            BackgroundColor3=Library.MainColor, Visible=false,
            ZIndex=2,
        })
        Row.Cover = New("ImageLabel", {
            Name="\0", Parent=Row.Frame,
            Image=PlaceholderImage, BackgroundTransparency=1,
            ScaleType=Enum.ScaleType.Crop,
            Size=UDim2.new(0,30,0,30),
            Position=UDim2.new(0,4,0,4), BorderSizePixel=0,
            ZIndex=2,
        })
        New("UICorner", { Name="\0", Parent=Row.Cover, CornerRadius=UDim.new(0,3) })
        Row.Title = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=Library.FontColor,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,40,0,2),
            Size=UDim2.new(1,-44,0,17),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        }, { TextColor3='FontColor' })
        Row.Artist = New("TextLabel", {
            Name="\0", Font=Library.Font, TextSize=14,
            Parent=Row.Frame, TextColor3=ThemeInactiveText,
            Text="", BackgroundTransparency=1,
            TextXAlignment=Enum.TextXAlignment.Left,
            Position=UDim2.new(0,40,0,19),
            Size=UDim2.new(1,-44,0,16),
            BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
            ZIndex=2,
        })
        Row.Button = New("TextButton", {
            Name="\0", Parent=Row.Frame,
            Size=UDim2.new(1,0,1,0),
            BorderSizePixel=0, BackgroundTransparency=1, Text="",
            ZIndex=3,
        })
        Connect(Row.Button.MouseEnter, function()
            if Row.Frame.Visible then
                Tween(Row.Frame, { BackgroundTransparency = 0.85, BackgroundColor3 = Library.AccentColor }, TweenInfo.new(0.1))
            end
        end)
        Connect(Row.Button.MouseLeave, function()
            Tween(Row.Frame, { BackgroundTransparency = 1 }, TweenInfo.new(0.1))
        end)
        Connect(Row.Button.MouseButton1Click, function()
            -- [TOUCH] releasing a long-press must not also play the track
            if Library.LongPressActive then return end
            if not Row.Frame.Visible or not Row.Track then return end
            PlayUri(Row.Track.Uri)
            RefreshSoon()
        end)
        Connect(Row.Button.MouseButton2Click, function()
            if not Row.Frame.Visible or not Row.Track then return end
            local mouse = UserInputService:GetMouseLocation()
            ShowContextMenu(Row.Track, mouse.X, mouse.Y)
        end)
        -- [TOUCH] long press = right click
        Library:OnLongPress(Row.Button, function()
            if not Row.Frame.Visible or not Row.Track then return end
            local mouse = UserInputService:GetMouseLocation()
            ShowContextMenu(Row.Track, mouse.X, mouse.Y)
        end)
        Row.Track = nil
        RecentRows[Index] = Row
    end

    local function SetRecentDisplay(tracks, emptyText)
        local count = 0
        if type(tracks) == "table" then
            for _, t in ipairs(tracks) do
                if count >= #RecentRows then break end
                count = count + 1
                local row = RecentRows[count]
                row.Frame.Visible = true
                SetImage(row.Cover, t.Cover)
                row.Title.Text    = t.Title or "Unknown track"
                row.Artist.Text   = t.Artist or "Unknown artist"
                row.Track         = t
            end
        end
        for i = count + 1, #RecentRows do
            RecentRows[i].Frame.Visible = false
            RecentRows[i].Track = nil
        end
        Items["RecentEmpty"].Visible = (count == 0)
        if count == 0 then
            Items["RecentEmpty"].Text = emptyText or "No recent tracks."
        end
    end

    local function FormatTime(ms)
        local total = math.max(math.floor((ms or 0) / 1000), 0)
        return string.format("%d:%02d", math.floor(total/60), total % 60)
    end

    local function SetProgress(current, total, instant)
        local safeTotal = math.max(total or 0, 1)
        local alpha = math.clamp((current or 0) / safeTotal, 0, 1)
        if instant then
            Items["ProgressFill"].Size = UDim2.new(alpha, 0, 1, 0)
        else
            Tween(Items["ProgressFill"], { Size = UDim2.new(alpha, 0, 1, 0) })
        end
        Items["Time"].Text = FormatTime(current) .. " / " .. FormatTime(total)
    end

    local function SetControlState(data)
        local shuffleOn = data and data.Shuffle
        local repeatOn  = data and data.RepeatState and data.RepeatState ~= "off"
        Icons["Shuffle"].ImageColor3   = shuffleOn and Library.AccentColor or Library.FontColor
        Icons["Repeat"].ImageColor3    = repeatOn  and Library.AccentColor or Library.FontColor

        local playing
        if data == nil then
            playing = false
        elseif data.IsPlaying ~= LastKnownPlaying then
            playing = LastKnownPlaying
        else
            playing = data.IsPlaying == true
        end

        Icons["PlayPause"].Image = playing
            and "rbxassetid://9607545382"
            or  "rbxassetid://9622475855"
    end

    local function SetQueueDisplay(current, tracks, emptyText)
        local count = 0
        if type(tracks) == "table" then
            for _, t in ipairs(tracks) do
                if count >= #QueueRows then break end
                count = count + 1
                local row = QueueRows[count]
                row.Frame.Visible = true
                SetImage(row.Cover, t.Cover)
                row.Title.Text    = t.Title or "Unknown track"
                row.Artist.Text   = t.Artist or "Unknown artist"
                row.Track         = t
            end
        end
        for i = count + 1, #QueueRows do
            QueueRows[i].Frame.Visible = false
            QueueRows[i].Track = nil
        end
        if count == 0 then
            Items["QueueEmpty"].Visible = true
            Items["QueueEmpty"].Text = emptyText or "No upcoming tracks."
        else
            Items["QueueEmpty"].Visible = false
        end
    end

    local GetLyrics, ReadLyricsFile, SaveLyricsFile, Instrumental
    do
        local function Trim(text)
            return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
        end

        local function ParseLRC(lrcText)
            local lines = {}
            if type(lrcText) ~= "string" then return lines end
            for raw in lrcText:gmatch("[^\r\n]+") do
                local stamps, rest = {}, raw
                while true do
                    local m, sec, after = rest:match("^%s*%[(%d+):(%d+[%.:]?%d*)%](.*)$")
                    if not m then break end
                    local seconds = tonumber((sec:gsub(":", ".")))
                    if seconds then table.insert(stamps, math.floor((tonumber(m) * 60 + seconds) * 1000)) end
                    rest = after
                end
                local text = Trim((rest:gsub("<%d+:%d+[%.%d]*>", "")))
                -- skip empty lines and the credit lines some providers add
                local credit = text:find("作词") or text:find("作曲") or text:find("编曲") or text:find("制作人")
                if text ~= "" and not credit then
                    for _, ms in ipairs(stamps) do
                        table.insert(lines, { Time = ms, Text = text, Order = #lines })
                    end
                end
            end
            table.sort(lines, function(a, b)
                if a.Time == b.Time then return a.Order < b.Order end
                return a.Time < b.Time
            end)
            return lines
        end

        local function HttpJSON(url, headers)
            local ok, resp = pcall(Request, {
                Url = url,
                Method = "GET",
                Headers = headers or {
                    ["User-Agent"] = "rawr baby (https://github.com/imcomingforyou6959-gif/UR4)",
                    ["Accept"] = "application/json",
                },
            })
            if not ok or type(resp) ~= "table" then return nil, false end
            local status = tonumber(resp.StatusCode) or 0
            if status == 404 then return nil, true end
            if status ~= 200 or not resp.Body or resp.Body == "" then return nil, false end
            local dok, decoded = pcall(HttpService.JSONDecode, HttpService, resp.Body)
            if not dok or type(decoded) ~= "table" then return nil, false end
            return decoded, true
        end

        local function Encode(text)
            return (HttpService:UrlEncode(text))
        end

        local function Simplify(text)
            text = tostring(text or ""):lower()
            text = text:gsub("%b()", ""):gsub("%b[]", ""):gsub("%s%-%s.*$", "")
            text = text:gsub("%s+feat%.?%s.*$", ""):gsub("[%p%s]", "")
            return text
        end

        local function CleanTitle(title)
            local clean = title:gsub("%s*%([Ff]eat[^%)]*%)", ""):gsub("%s*%([Ww]ith [^%)]*%)", "")
            clean = clean:gsub("%s%-%s.*[Rr]emaster.*$", ""):gsub("%s%-%s.*[Vv]ersion.*$", "")
            clean = clean:gsub("%s%-%s.*[Ee]dit.*$", "")
            clean = Trim(clean)
            return clean ~= "" and clean or title
        end

        local function Overlaps(a, b)
            return a ~= "" and b ~= "" and (a:find(b, 1, true) ~= nil or b:find(a, 1, true) ~= nil)
        end

        -- guards against a provider returning a different song
        local function IsMatch(q, title, durationMs)
            local a, b = Simplify(q.Title), Simplify(title)
            local hasNames = a ~= "" and b ~= ""
            if hasNames and not Overlaps(a, b) then return false end
            if q.Duration > 0 and durationMs and durationMs > 0 then
                return math.abs(q.Duration - durationMs) <= 5000
            end
            return hasNames
        end

        local function MakeResult(synced, plain)
            synced = type(synced) == "string" and synced or ""
            plain  = type(plain)  == "string" and plain  or ""
            local parsed = synced ~= "" and ParseLRC(synced) or {}
            if #parsed == 0 and plain == "" then
                plain = Trim((synced:gsub("%[[^%]]*%]", "")))
            end
            if #parsed == 0 and plain == "" then return nil end
            return { Synced = synced, Plain = plain, Parsed = parsed, HasSynced = #parsed > 0, Instrumental = false }
        end

        function Instrumental()
            return { Instrumental = true, Synced = "", Plain = "", Parsed = {}, HasSynced = false }
        end

        local function FromLrclib(q)
            local base = "track_name=" .. Encode(q.Title) .. "&artist_name=" .. Encode(q.Artist)
            local exact = base
            if q.Album ~= "" then exact = exact .. "&album_name=" .. Encode(q.Album) end
            if q.Duration > 0 then exact = exact .. "&duration=" .. math.floor(q.Duration / 1000) end

            local data, reached = HttpJSON("https://lrclib.net/api/get?" .. exact)
            if data then
                if data.instrumental == true then return Instrumental(), true end
                local result = MakeResult(data.syncedLyrics, data.plainLyrics)
                if result and result.HasSynced then return result, true end
            end

            local list, searched = HttpJSON("https://lrclib.net/api/search?" .. base)
            local plainOnly
            for _, item in ipairs(list or {}) do
                if IsMatch(q, item.trackName, (tonumber(item.duration) or 0) * 1000) then
                    local result = MakeResult(item.syncedLyrics, item.plainLyrics)
                    if result and result.HasSynced then return result, true end
                    plainOnly = plainOnly or result
                end
            end
            return plainOnly, reached or searched
        end

        local function FromNetease(q)
            local headers = { ["Referer"] = "https://music.163.com/", ["User-Agent"] = "Mozilla/5.0" }
            local data, reached = HttpJSON("https://music.163.com/api/search/get?type=1&limit=8&s="
                .. Encode(q.Title .. " " .. q.Artist), headers)
            local songs = data and type(data.result) == "table" and data.result.songs
            for _, song in ipairs(songs or {}) do
                local artistOk = false
                for _, a in ipairs(song.artists or {}) do
                    if Overlaps(Simplify(a.name), Simplify(q.Artist)) then artistOk = true end
                end
                if artistOk and IsMatch(q, song.name, tonumber(song.duration)) then
                    local lyric = HttpJSON("https://music.163.com/api/song/lyric?lv=1&kv=1&tv=-1&id="
                        .. string.format("%.0f", song.id), headers)
                    local text = lyric and type(lyric.lrc) == "table" and lyric.lrc.lyric
                    if type(text) == "string" and not text:find("纯音乐") then
                        return MakeResult(text, ""), true
                    end
                    return nil, true
                end
            end
            return nil, reached
        end

        local function Base64Decode(data)
            local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            local out, buffer, bits = {}, 0, 0
            for char in data:gmatch("[%w%+/]") do
                buffer = buffer * 64 + (alphabet:find(char, 1, true) - 1)
                bits += 6
                if bits >= 8 then
                    bits -= 8
                    local byte = math.floor(buffer / 2 ^ bits)
                    buffer -= byte * 2 ^ bits
                    table.insert(out, string.char(byte))
                end
            end
            return table.concat(out)
        end

        local function FromKugou(q)
            local data, reached = HttpJSON("https://lyrics.kugou.com/search?ver=1&man=yes&client=pc&hash=&keyword="
                .. Encode(q.Artist .. " - " .. q.Title) .. "&duration=" .. math.floor(q.Duration))
            for _, c in ipairs(data and data.candidates or {}) do
                if IsMatch(q, c.song, tonumber(c.duration)) and Overlaps(Simplify(c.singer), Simplify(q.Artist)) then
                    local file = HttpJSON("https://lyrics.kugou.com/download?ver=1&client=pc&fmt=lrc&charset=utf8&id="
                        .. tostring(c.id) .. "&accesskey=" .. tostring(c.accesskey))
                    if file and type(file.content) == "string" then
                        local text = Base64Decode(file.content):gsub("^\239\187\191", "")
                        return MakeResult(text, ""), true
                    end
                    return nil, true
                end
            end
            return nil, reached
        end

        local function FromLyricsOvh(q)
            local artist = Encode(q.Artist):gsub("%+", "%%20")
            local title = Encode(q.Title):gsub("%+", "%%20")
            local data, reached = HttpJSON("https://api.lyrics.ovh/v1/" .. artist .. "/" .. title)
            if data and type(data.lyrics) == "string" then
                return MakeResult("", Trim((data.lyrics:gsub("\r", "")))), true
            end
            return nil, reached
        end

        -- word-by-word providers
        local function WordResult(lines)
            if #lines == 0 then return nil end
            table.sort(lines, function(a, b) return a.Time < b.Time end)
            return { Synced = "", Plain = "", Parsed = lines, HasSynced = true, HasWords = true, Instrumental = false }
        end

        local LyricsPlusHosts = {
            "https://lyricsplus.binimum.org",
            "https://lyricsplus.atomix.one",
            "https://lyricsplus.prjktla.workers.dev",
            "https://lyricsplus-seven.vercel.app",
            "https://lyrics-plus-backend.vercel.app",
        }

        local function FromLyricsPlus(q)
            local query = "/v2/lyrics/get?title=" .. Encode(q.Title) .. "&artist=" .. Encode(q.Artist)
            if q.Album ~= "" then query = query .. "&album=" .. Encode(q.Album) end
            if q.Duration > 0 then query = query .. "&duration=" .. math.floor(q.Duration / 1000) end

            for _, host in ipairs(LyricsPlusHosts) do
                local data, reached = HttpJSON(host .. query)
                if data and data.type == "Word" and type(data.lyrics) == "table" then
                    local lines = {}
                    for _, line in ipairs(data.lyrics) do
                        local words, text = {}, ""
                        for _, part in ipairs(line.syllabus or {}) do
                            if tonumber(part.time) and type(part.text) == "string" then
                                table.insert(words, { Time = tonumber(part.time), Text = part.text })
                                text = text .. part.text
                            end
                        end
                        if #words > 0 and tonumber(line.time) then
                            table.insert(lines, { Time = tonumber(line.time), Text = Trim(text), Words = words })
                        end
                    end
                    return WordResult(lines), true
                end
                -- a mirror that answered is enough, only try the next one if it was down
                if reached then return nil, true end
            end
            return nil, false
        end

        local function FromNeteaseWords(q)
            local headers = { ["Referer"] = "https://music.163.com/", ["User-Agent"] = "Mozilla/5.0" }
            local data, reached = HttpJSON("https://music.163.com/api/search/get?type=1&limit=8&s="
                .. Encode(q.Title .. " " .. q.Artist), headers)
            local songs = data and type(data.result) == "table" and data.result.songs
            for _, song in ipairs(songs or {}) do
                local artistOk = false
                for _, a in ipairs(song.artists or {}) do
                    if Overlaps(Simplify(a.name), Simplify(q.Artist)) then artistOk = true end
                end
                if artistOk and IsMatch(q, song.name, tonumber(song.duration)) then
                    local lyric = HttpJSON("https://music.163.com/api/song/lyric/v1?cp=false&lv=0&kv=0&tv=0&rv=0&yv=0&ytv=0&yrv=0&id="
                        .. string.format("%.0f", song.id), headers)
                    local yrc = lyric and type(lyric.yrc) == "table" and lyric.yrc.lyric
                    if type(yrc) ~= "string" then return nil, true end

                    local lines = {}
                    for raw in yrc:gmatch("[^\r\n]+") do
                        local start, body = raw:match("^%[(%d+),%d+%](.*)$")
                        if start then
                            local words, text = {}, ""
                            -- format: (start,duration,0)word(start,duration,0)word
                            local marked = body .. "(0,0,0)"
                            local position, time = 1, nil
                            while true do
                                local from, to, stamp = marked:find("%((%d+),%d+,%d+%)", position)
                                if not from then break end
                                if time then
                                    local word = marked:sub(position, from - 1)
                                    table.insert(words, { Time = time, Text = word })
                                    text = text .. word
                                end
                                time, position = tonumber(stamp), to + 1
                            end
                            local credit = text:find("作词") or text:find("作曲") or text:find("编曲") or text:find("制作人")
                            if #words > 0 and not credit then
                                table.insert(lines, { Time = tonumber(start), Text = Trim(text), Words = words })
                            end
                        end
                    end
                    return WordResult(lines), true
                end
            end
            return nil, reached
        end

        local function FromQQ(q)
            local headers = { ["Referer"] = "https://y.qq.com/", ["User-Agent"] = "Mozilla/5.0" }
            local data, reached = HttpJSON("https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg?format=json&key="
                .. Encode(q.Title .. " " .. q.Artist), headers)
            local songs = data and data.data and data.data.song and data.data.song.itemlist
            for _, song in ipairs(songs or {}) do
                if Overlaps(Simplify(song.name), Simplify(q.Title)) and Overlaps(Simplify(song.singer), Simplify(q.Artist)) then
                    local lyric = HttpJSON("https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg?format=json&nobase64=1&songmid="
                        .. tostring(song.mid), headers)
                    if lyric and type(lyric.lyric) == "string" and not lyric.lyric:find("纯音乐") then
                        local text = lyric.lyric:gsub("&apos;", "'"):gsub("&#39;", "'"):gsub("&amp;", "&")
                        return MakeResult(text, ""), true
                    end
                    return nil, true
                end
            end
            return nil, reached
        end

        local function FromLyrist(q)
            local artist = Encode(q.Artist):gsub("%+", "%%20")
            local title = Encode(q.Title):gsub("%+", "%%20")
            local data, reached = HttpJSON("https://lyrist.vercel.app/api/" .. title .. "/" .. artist)
            if data and type(data.lyrics) == "string" then
                return MakeResult("", Trim((data.lyrics:gsub("\r", "")))), true
            end
            return nil, reached
        end

        local Providers = { FromLyricsPlus, FromNeteaseWords, FromLrclib, FromNetease, FromKugou, FromQQ, FromLyricsOvh, FromLyrist }

        -- returns result, anyProviderAnswered. Synced lyrics beat plain ones.
        function GetLyrics(track, stillWanted)
            if not Request then return nil, false end
            if track.Title == "Unknown track" or track.Artist == "Unknown artist" then return nil, true end
            local q = {
                Title = CleanTitle(track.Title),
                Artist = Trim(track.PrimaryArtist or track.Artist:match("^([^,]+)") or track.Artist),
                Album = track.Album ~= "Unknown album" and track.Album or "",
                Duration = math.floor(track.Duration or 0),
            }
            local plainOnly, answered = nil, false
            for _, provider in ipairs(Providers) do
                if not stillWanted() then return nil, false end
                local ok, result, reached = pcall(provider, q)
                if ok then
                    answered = answered or reached == true
                    if result then
                        if result.HasSynced or result.Instrumental then return result, true end
                        plainOnly = plainOnly or result
                    end
                end
            end
            return plainOnly, answered
        end

        local function PathFor(trackId)
            return LyricsFolder .. "/" .. (tostring(trackId):gsub("[^%w_%-]", "_")) .. "_w.json"
        end

        function ReadLyricsFile(trackId)
            local ok, saved = pcall(function()
                local path = PathFor(trackId)
                if not isfile(path) then return nil end
                return HttpService:JSONDecode(readfile(path))
            end)
            if not ok or type(saved) ~= "table" then return nil end
            if saved.Instrumental then return Instrumental() end
            if type(saved.Words) == "table" and #saved.Words > 0 then
                return { Synced = "", Plain = "", Parsed = saved.Words, HasSynced = true, HasWords = true, Instrumental = false }
            end
            return MakeResult(saved.Synced, saved.Plain)
        end

        function SaveLyricsFile(trackId, result)
            pcall(function()
                writefile(PathFor(trackId), HttpService:JSONEncode({
                    Synced = result.Synced, Plain = result.Plain, Instrumental = result.Instrumental,
                    Words = result.HasWords and result.Parsed or nil,
                }))
            end)
        end
    end

    -- one label per synced line, so only two labels change per highlight
    local function ShowLyricsMessage(text)
        CurrentLyrics = {}
        CurrentLyricsSynced = false
        CurrentHighlightIndex = 0
        for _, line in ipairs(Lyr.Pool) do line.Visible = false end
        Lyr.Painted = 0
        local scroll, label = Items["LyricsScroll"], Items["LyricsText"]
        if not scroll or not label then return end
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.CanvasSize = UDim2.new()
        label.Size = UDim2.new(1, -8, 0, 0)
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.RichText = false
        label.Text = text
        label.Visible = true
        scroll.CanvasPosition = Vector2.new()
    end

    local function ShowSyncedLyrics(lines)
        ShowLyricsMessage("")
        Items["LyricsText"].Visible = false
        CurrentLyrics = lines
        CurrentLyricsSynced = true
        for i, line in ipairs(lines) do
            local label = Lyr.Pool[i]
            if not label then
                label = New("TextLabel", {
                    Name="\0", Font=Library.Font, TextSize=14, Parent=Items["LyricsScroll"],
                    BackgroundTransparency=1, BorderSizePixel=0, TextWrapped=true,
                    TextXAlignment=Enum.TextXAlignment.Left,
                    Size=UDim2.new(1,-8,0,0), AutomaticSize=Enum.AutomaticSize.Y,
                    ZIndex=2,
                })
                Lyr.Pool[i] = label
            end
            label.LayoutOrder = i
            label.RichText = false
            label.Text = line.Text
            label.TextColor3 = Library.FontColor
            label.Visible = true
        end
    end

    local function ScrollToActiveLine(index)
        local scroll, label = Items["LyricsScroll"], Lyr.Pool[index]
        if not scroll or not label or SidebarTab ~= "lyrics" then return end
        local viewport = scroll.AbsoluteSize.Y
        if viewport <= 0 then return end
        local offset = label.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y
        local maxScroll = math.max(scroll.AbsoluteCanvasSize.Y - viewport, 0)
        local target = math.clamp(offset + label.AbsoluteSize.Y / 2 - viewport * 0.35, 0, maxScroll)
        if math.abs(target - scroll.CanvasPosition.Y) < 2 then return end
        Tween(scroll, { CanvasPosition = Vector2.new(0, target) },
            TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
    end

    local function UpdateLyricsHighlight(currentMs, force)
        if not CurrentLyricsSynced or #CurrentLyrics == 0 then return end
        local low, high, index = 1, #CurrentLyrics, 1
        while low <= high do
            local mid = (low + high) // 2
            if CurrentLyrics[mid].Time <= currentMs then
                index, low = mid, mid + 1
            else
                high = mid - 1
            end
        end
        -- word by word: sung words in the accent color, the rest stay normal
        local current, label = CurrentLyrics[index], Lyr.Pool[index]
        if current.Words and label then
            local function Escape(value)
                return (value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
            end
            local accent, normal = "#" .. Library.AccentColor:ToHex(), "#" .. Library.FontColor:ToHex()
            local rich = {}
            for _, word in ipairs(current.Words) do
                table.insert(rich, '<font color="' .. (word.Time <= currentMs and accent or normal) .. '">'
                    .. Escape(word.Text) .. '</font>')
            end
            local text = table.concat(rich)
            label.RichText = true
            if label.Text ~= text then label.Text = text end
        end

        if index == CurrentHighlightIndex and not force then return end
        local previous = Lyr.Pool[Lyr.Painted]
        if previous and Lyr.Painted ~= index then
            previous.TextColor3 = Library.FontColor
            local old = CurrentLyrics[Lyr.Painted]
            if old then
                previous.RichText = false
                previous.Text = old.Text
            end
        end
        local active = Lyr.Pool[index]
        if active then active.TextColor3 = Library.AccentColor end
        Lyr.Painted = index
        CurrentHighlightIndex = index
        ScrollToActiveLine(index)
    end

    local function ShowLyrics(result, track)
        if result.Instrumental then
            ShowLyricsMessage("Instrumental track — no lyrics.")
        elseif result.HasSynced then
            ShowSyncedLyrics(result.Parsed)
            task.defer(function()
                if Destroyed or CurrentLyricsTrackId ~= track.TrackId then return end
                UpdateLyricsHighlight(CurrentTrack and CurrentTrack.Progress or 0, true)
            end)
        else
            ShowLyricsMessage(result.Plain)
        end
    end

    local function LoadLyricsForTrack(track)
        if not track or not track.TrackId or track.TrackId == "" then return end
        local id = track.TrackId
        if Lyr.LoadingFor == id then return end

        local cached = LyricsCache[id]
        if cached and cached.Missing and os.clock() >= cached.RetryAt then
            LyricsCache[id], cached = nil, nil
            Lyr.ShownFor = nil
        end
        if Lyr.ShownFor == id then return end

        LyricsRequestId = LyricsRequestId + 1
        local myId = LyricsRequestId

        cached = cached or ReadLyricsFile(id)
        if cached then
            LyricsCache[id] = cached
            Lyr.ShownFor, Lyr.LoadingFor, CurrentLyricsLoading = id, nil, false
            if cached.Missing then
                ShowLyricsMessage("No lyrics found for this track.")
            else
                ShowLyrics(cached, track)
            end
            return
        end

        Lyr.ShownFor, Lyr.LoadingFor, CurrentLyricsLoading = nil, id, true
        ShowLyricsMessage("Loading lyrics…")

        task.spawn(function()
            local function wanted() return not Destroyed and myId == LyricsRequestId end
            local ok, result, answered = pcall(GetLyrics, track, wanted)
            if not wanted() then return end
            Lyr.LoadingFor, CurrentLyricsLoading = nil, false
            if ok and result then
                LyricsCache[id] = result
                SaveLyricsFile(id, result)
                Lyr.ShownFor = id
                ShowLyrics(result, track)
            elseif ok and answered then
                LyricsCache[id] = { Missing = true, RetryAt = os.clock() + 300 }
                Lyr.ShownFor = id
                ShowLyricsMessage("No lyrics found for this track.")
            else
                LyricsCache[id] = { Missing = true, RetryAt = os.clock() + 30 }
                ShowLyricsMessage("Couldn't reach the lyrics servers. Click Lyrics to retry.")
            end
        end)
    end

    -- run on every track change so an old request never blocks a new one
    local function ResetLyrics()
        LyricsRequestId = LyricsRequestId + 1
        Lyr.ShownFor, Lyr.LoadingFor, CurrentLyricsLoading = nil, nil, false
        ShowLyricsMessage("Open the Lyrics tab to load lyrics.")
    end

    local function SetSidebarTab(name)
        SidebarTab = name
        local isQueue  = name == "queue"
        local isRecent = name == "recent"
        local isLyrics = name == "lyrics"
        Items["QueueTab"].TextColor3  = isQueue  and Library.AccentColor or ThemeInactiveText
        Items["RecentTab"].TextColor3 = isRecent and Library.AccentColor or ThemeInactiveText
        Items["LyricsTab"].TextColor3 = isLyrics and Library.AccentColor or ThemeInactiveText
        Items["QueueScroll"].Visible  = isQueue
        Items["RecentScroll"].Visible = isRecent
        Items["LyricsScroll"].Visible = isLyrics
        if Items["SettingsTab"] then
            Items["SettingsTab"].TextColor3 = name == "settings" and Library.AccentColor or ThemeInactiveText
            Items["SettingsScroll"].Visible = name == "settings"
        end

        if isRecent then
            LoadRecent()
        end

        if isQueue then
            Net.QueueAt = 0
            if RefreshSoon then RefreshSoon() end
        end

        if isLyrics and CurrentTrack then
            LoadLyricsForTrack(CurrentTrack)
            task.defer(function()
                if not Destroyed and CurrentTrack then
                    UpdateLyricsHighlight(CurrentTrack.Progress, true)
                end
            end)
        end
    end

    local function SetDisplay(data, emptyText)
        if not data then
            CurrentTrack = nil
            LastKnownPlaying = false
            CurrentLyricsTrackId = nil
            Net.QueueKey = nil
            ResetLyrics()
            Items["Title"].Text   = "Spotify"
            Items["Artist"].Text  = "No track detected"
            Items["Album"].Text   = emptyText or "Nothing is currently playing"
            SetImage(Items["Cover"], nil)
            Items["Cover"].Rotation = 0
            CoverSpin, CoverSpeed = 0, 0
            ShowLyricsMessage("Nothing is currently playing.")
            SetControlState(nil)
            SetQueueDisplay(nil, nil, "Nothing is currently playing.")
            SetProgress(0, 0, true)
            return
        end

        local trackChanged = (data.TrackId ~= CurrentLyricsTrackId)
        CurrentTrack = data
        LastKnownPlaying = data.IsPlaying == true
        Items["Title"].Text  = data.Title
        Items["Artist"].Text = data.Artist
        Items["Album"].Text  = data.Album
        if data.Volume and not VolumeDragging and tick() >= VolumeLockUntil then
            SetVolumeUI(data.Volume)
        end

        if Images.Bound[Items["Cover"]] ~= data.Cover then
            CoverSpin = 0
            Items["Cover"].Rotation = 0
        end
        SetImage(Items["Cover"], data.Cover, true)

        SetControlState(data)
        if not Seeking then
            SetProgress(data.Progress, data.Duration, true)
        end

        if trackChanged then
            CurrentLyricsTrackId = data.TrackId
            ResetLyrics()
            if SidebarTab == "lyrics" or RawrLyrics.Running then
                LoadLyricsForTrack(data)
            end
            if SidebarTab == "recent" then
                LoadRecent()
            end
        end
    end

    local function RefreshAccessToken()
        if not Request or TokenConfig.RefreshToken == "" then return false end
        if TokenConfig.ClientId == "" or TokenConfig.ClientSecret == "" then return false end
        local body = table.concat({
            "grant_type=refresh_token",
            "refresh_token=" .. HttpService:UrlEncode(TokenConfig.RefreshToken),
            "client_id=" .. HttpService:UrlEncode(TokenConfig.ClientId),
            "client_secret=" .. HttpService:UrlEncode(TokenConfig.ClientSecret),
        }, "&")
        local ok, resp = pcall(Request, {
            Url = "https://accounts.spotify.com/api/token",
            Method = "POST",
            Headers = { ["Content-Type"] = "application/x-www-form-urlencoded" },
            Body = body,
        })
        if not ok or not resp or resp.StatusCode ~= 200 or not resp.Body or resp.Body == "" then return false end
        local dok, payload = pcall(HttpService.JSONDecode, HttpService, resp.Body)
        if not dok or type(payload) ~= "table" or not payload.access_token then return false end
        TokenConfig.AccessToken = tostring(payload.access_token)
        TokenConfig.ExpiresAt   = tick() + math.max((tonumber(payload.expires_in) or 3600) - 30, 0)
        if payload.refresh_token and payload.refresh_token ~= "" then
            TokenConfig.RefreshToken = tostring(payload.refresh_token)
        end
        Token = TokenConfig.AccessToken
        WriteToken(TokenConfig)
        return true
    end

    local function EnsureAccessToken()
        if TokenConfig.RefreshToken == "" then
            Token = TokenConfig.AccessToken
            return Token ~= ""
        end
        if TokenConfig.AccessToken ~= "" and tick() < (TokenConfig.ExpiresAt or 0) then
            Token = TokenConfig.AccessToken
            return true
        end
        return RefreshAccessToken()
    end

    -- returns data (or true for empty replies), statusCode
    function MakeRequest(url, method, retryOnAuth, body)
        if Destroyed or not Request then return nil, 0 end
        if os.clock() < Net.RateUntil then return nil, 429 end
        if not EnsureAccessToken() or Token == "" then return nil, 0 end
        method = method or "GET"
        local reqBody = body
        if type(body) == "table" then
            -- an empty Lua table encodes as "[]", which is not a JSON object
            if next(body) == nil then
                reqBody = "{}"
            else
                local eok, enc = pcall(HttpService.JSONEncode, HttpService, body)
                if not eok then return nil, 0 end
                reqBody = enc
            end
        end
        local ok, resp = pcall(Request, {
            Url = "https://api.spotify.com/v1/" .. url,
            Method = method,
            Headers = {
                ["Authorization"] = "Bearer " .. Token,
                ["Content-Type"]  = "application/json",
            },
            Body = reqBody,
        })
        if not ok or type(resp) ~= "table" then return nil, 0 end
        local status = tonumber(resp.StatusCode) or 0
        if status == 401 and retryOnAuth ~= false and TokenConfig.RefreshToken ~= "" and RefreshAccessToken() then
            return MakeRequest(url, method, false, body)
        end
        if status == 429 then
            local headers = resp.Headers or {}
            local seconds = tonumber(headers["Retry-After"] or headers["retry-after"]) or 5
            Net.RateUntil = os.clock() + math.clamp(seconds, 1, 120)
        end
        if status < 200 or status >= 300 then return nil, status end
        if not resp.Body or resp.Body == "" then return true, status end
        local dok, decoded = pcall(HttpService.JSONDecode, HttpService, resp.Body)
        if dok then return decoded, status end
        if method ~= "GET" then return true, status end
        return nil, status
    end

    local function ToTrack(t, album, imageIndex)
        album = album or t.album or {}
        local artists = {}
        for _, a in ipairs(t.artists or {}) do table.insert(artists, a.name) end
        -- podcast episodes carry their art on the item or the show
        local images = album.images or t.images or (t.show and t.show.images)
        return {
            Title = t.name or "Unknown track",
            Artist = #artists > 0 and table.concat(artists, ", ")
                or (t.show and t.show.name) or "Unknown artist",
            PrimaryArtist = artists[1],
            Album = album.name or (t.show and t.show.name) or "Unknown album",
            AlbumId = album.id or "",
            Uri = t.uri or "",
            Cover = PickImage(images, imageIndex or 3),
        }
    end

    -- returns track, state ("ok" | "none" | "error"), statusCode
    local function GetCurrentTrack()
        local d, status = MakeRequest("me/player?additional_types=track,episode")
        if d == true then return nil, "none", status end
        if type(d) ~= "table" then return nil, "error", status end
        if type(d.item) ~= "table" then
            -- adverts and track changes can briefly report no item
            return nil, d.is_playing == true and "error" or "none", status
        end
        local track = ToTrack(d.item, nil, 2)
        track.TrackId = d.item.id or d.item.uri or ""
        track.Progress = tonumber(d.progress_ms) or 0
        track.Duration = tonumber(d.item.duration_ms) or 0
        track.Device = d.device and d.device.name or "none"
        track.Volume = d.device and tonumber(d.device.volume_percent)
        track.IsPlaying = d.is_playing == true
        track.Shuffle = d.shuffle_state == true
        track.RepeatState = tostring(d.repeat_state or "off")
        track.UpdatedAt = tick()
        return track, "ok", status
    end

    -- returns nil on failure so the old queue stays on screen
    local function GetQueue()
        local d = MakeRequest("me/player/queue")
        if type(d) ~= "table" or type(d.queue) ~= "table" then return nil end
        local out = {}
        for i, t in ipairs(d.queue) do
            if i > #QueueRows then break end
            table.insert(out, ToTrack(t))
        end
        return out
    end

    local RecentLoading = false
    function LoadRecent()
        if RecentLoading or Destroyed then return end
        RecentLoading = true
        task.spawn(function()
            local ok, d = pcall(MakeRequest, "me/player/recently-played?limit=20")
            RecentLoading = false
            if Destroyed then return end

            if not ok or type(d) ~= "table" or type(d.items) ~= "table" then
                SetRecentDisplay(nil, "Couldn't load recent tracks. Your token may need the user-read-recently-played scope.")
                return
            end

            local out, seen = {}, {}
            for _, entry in ipairs(d.items) do
                local t = entry.track
                if t and t.id and not seen[t.id] then
                    seen[t.id] = true
                    table.insert(out, ToTrack(t))
                    if #out >= #RecentRows then break end
                end
            end
            SetRecentDisplay(out, "No recent tracks.")
        end)
    end

    local function GetUserProfile()
        if UserProfile then return UserProfile end
        if ProfileLoading then return nil end
        ProfileLoading = true
        ProfileAttempted = true

        local ok, d = pcall(MakeRequest, "me")
        ProfileLoading = false

        if ok and type(d) == "table" then
            local displayName = d.display_name
            if not displayName or displayName == "" then
                displayName = d.id and d.id ~= "" and d.id or "Spotify User"
            end

            UserProfile = {
                DisplayName = displayName,
                Avatar = PickImage(d.images, 1),
                Id = d.id or "",
                Product = d.product or "free",
                Country = d.country or "",
            }
        end
        return UserProfile
    end

    local function ApplyProfileToUI()
        if not UserProfile then return end
        if not Items["ProfileName"] or not Items["ProfileName"].Parent then return end

        SetImage(Items["ProfileAvatar"], UserProfile.Avatar)
        Items["ProfileName"].Text    = UserProfile.DisplayName

        local isPremium = (UserProfile.Product == "premium")
        Items["ProfileSub"].Text = isPremium and "Premium" or "Free"
        Items["ProfileSub"].TextColor3 = isPremium and Library.AccentColor or ThemeInactiveText
    end

    local function LoadProfileAsync(retryCount)
        retryCount = retryCount or 0
        task.spawn(function()
            local profile = GetUserProfile()
            if Destroyed then return end
            if profile then
                ApplyProfileToUI()
            else
                if Items["ProfileName"] and Items["ProfileName"].Parent then
                    Items["ProfileName"].Text = "Unavailable"
                    Items["ProfileSub"].Text  = ""
                end
                if retryCount < 2 and IsExpanded then
                    task.wait(3)
                    if Destroyed or not IsExpanded then return end
                    LoadProfileAsync(retryCount + 1)
                end
            end
        end)
    end

    local function Search(kind, q, offset)
        local d = MakeRequest("search?type=" .. kind .. "&limit=" .. SearchPageSize
            .. "&offset=" .. (offset or 0) .. "&q=" .. HttpService:UrlEncode(q))
        local group = type(d) == "table" and d[kind .. "s"]
        return type(group) == "table" and group.items or {}
    end

    local function SearchTracks(q, offset)
        local out = {}
        for _, t in ipairs(Search("track", q, offset)) do
            if type(t) == "table" then table.insert(out, ToTrack(t)) end
        end
        return out
    end

    local function SearchAlbums(q, offset)
        local out = {}
        for _, a in ipairs(Search("album", q, offset)) do
            if type(a) == "table" then
                local entry = ToTrack(a, a)
                entry.Album = entry.Artist
                table.insert(out, entry)
            end
        end
        return out
    end

    local function SearchArtists(q, offset)
        local out = {}
        for _, a in ipairs(Search("artist", q, offset)) do
            if type(a) == "table" then
                table.insert(out, {
                    Title = a.name or "Unknown artist",
                    Album = "Artist",
                    Artist = a.name or "Unknown artist",
                    Uri = a.uri or "",
                    Cover = PickImage(a.images, 3),
                    IsArtist = true,
                })
            end
        end
        return out
    end

    local function SearchByFilter(q, offset)
        if SearchFilter == "album" then return SearchAlbums(q, offset) end
        if SearchFilter == "artist" then return SearchArtists(q, offset) end
        return SearchTracks(q, offset)
    end

    local function GetAlbumTracks(albumId)
        local out = {}
        if not albumId or albumId == "" then return out end
        local d = MakeRequest("albums/" .. albumId)
        if not d or type(d) ~= "table" or type(d.tracks) ~= "table" or type(d.tracks.items) ~= "table" then
            return out
        end
        for _, t in ipairs(d.tracks.items) do
            local entry = ToTrack(t, d)
            entry.AlbumId = albumId
            entry.IsAlbumTrack = true
            table.insert(out, entry)
            if #out >= 50 then break end
        end
        return out
    end

    local function Previous() return MakeRequest("me/player/previous", "POST", true, {}) end
    local function Next()     return MakeRequest("me/player/next",     "POST", true, {}) end
    local function SendVolume(v)
        VolumeLockUntil = tick() + 1.5
        return MakeRequest("me/player/volume?volume_percent=" .. math.clamp(math.floor((tonumber(v) or 0) + 0.5), 0, 100), "PUT", true, {})
    end

    local function Resume()
        local pos = 0
        if CurrentTrack and CurrentTrack.Progress and CurrentTrack.Duration and CurrentTrack.Duration > 0 then
            pos = math.max(math.floor(CurrentTrack.Progress), 0)
        end
        return MakeRequest("me/player/play", "PUT", true, { position_ms = pos })
    end

    local function Pause()    return MakeRequest("me/player/pause",    "PUT",  true, {}) end
    local function Shuffle(e) return MakeRequest("me/player/shuffle?state=" .. tostring(e), "PUT", true, {}) end
    local function Repeat(e)  return MakeRequest("me/player/repeat?state=" .. (e and "context" or "off"), "PUT", true, {}) end
    local function Seek(ms)   return MakeRequest("me/player/seek?position_ms=" .. math.max(math.floor(ms or 0), 0), "PUT", true, {}) end

    function PlayUri(uri)
        if not uri or uri == "" then return nil end
        if uri:find("^spotify:track:") then
            return MakeRequest("me/player/play", "PUT", true, { uris = { uri } })
        end
        return MakeRequest("me/player/play", "PUT", true, { context_uri = uri })
    end

    function AddToQueue(uri)
        if not uri or uri == "" then return nil end
        return MakeRequest(
            "me/player/queue?uri=" .. HttpService:UrlEncode(uri),
            "POST", true, {}
        )
    end

    local function UpdateResults()
        for i, btn in ResultButtons do
            local r = SearchResults[i]
            if r then
                btn.Frame.Visible     = true
                SetImage(btn.Cover, r.Cover)
                btn.Title.Text        = r.Title
                if r.IsBack then
                    btn.Album.Text = r.Album or "Return to search results"
                elseif r.IsAlbumTrack then
                    btn.Album.Text = r.Artist
                else
                    btn.Album.Text = r.Album
                end
            else
                btn.Frame.Visible = false
                SetImage(btn.Cover, nil)
                btn.Title.Text    = ""
                btn.Album.Text    = ""
            end
        end
    end

    local LastEmptyTokenNotification = 0
    local function NotifyEmptyToken()
        if Token ~= "" or TokenConfig.RefreshToken ~= "" then return end
        local now = tick()
        if now - LastEmptyTokenNotification < 1 then return end
        LastEmptyTokenNotification = now
        Library:Notify("Empty Spotify Token :(", 3)
    end

    local function ApplyVisibility()
        Items["SpotifyPlayer"].Visible = IsVisible
        if IsVisible then NotifyEmptyToken() end
    end

    local function AlignAboveKeybindList()
        local frame = Library.KeybindFrame
        if not frame then return end
        local kp = frame.AbsolutePosition
        local sh = Items["SpotifyPlayer"].AbsoluteSize.Y
        Items["SpotifyPlayer"].AnchorPoint = Vector2.new(0, 0)
        Items["SpotifyPlayer"].Position = UDim2.new(0, kp.X, 0, kp.Y - sh - 5)
    end

    local function SetExpanded(bool, instant)
        IsExpanded = bool
        local player = Items["SpotifyPlayer"]
        local info = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        local playerAreaPos = bool and UDim2.new(0, 10, 1, -78) or UDim2.new(0, 10, 0, 10)
        local searchPos     = bool and UDim2.new(0, 10, 0, 10)   or UDim2.new(0, 10, 0, -60)
        local resultsPos    = bool and UDim2.new(0, 10, 0, 42)   or UDim2.new(0, 10, 0, -220)
        local lyricsPos     = bool and UDim2.new(0, 270, 0, 42)  or UDim2.new(1, 10, 0, 10)
        local expandRot     = bool and 90 or 0

        Items["ProfileFrame"].Visible = bool
        Items["LyricsFrame"].Visible  = bool

        if bool then
            Items["SearchBackground"].Visible = true
            Items["SearchResults"].Visible    = true
        else
            if instant then
                Items["SearchBackground"].Visible = false
                Items["SearchResults"].Visible    = false
            else
                task.delay(0.3, function()
                    if Destroyed or IsExpanded then return end
                    Items["SearchBackground"].Visible = false
                    Items["SearchResults"].Visible    = false
                end)
            end
        end

        if instant then
            player.Size = bool and ExpandedSize or CollapsedSize
            Items["PlayerArea"].Position       = playerAreaPos
            Items["SearchBackground"].Position = searchPos
            Items["SearchResults"].Position    = resultsPos
            Items["LyricsFrame"].Position      = lyricsPos
            Items["ExpandButton"].Rotation     = expandRot
        else
            Tween(player,                    { Size = bool and ExpandedSize or CollapsedSize }, info)
            Tween(Items["PlayerArea"],       { Position = playerAreaPos }, info)
            Tween(Items["SearchBackground"], { Position = searchPos },     info)
            Tween(Items["SearchResults"],    { Position = resultsPos },    info)
            Tween(Items["LyricsFrame"],      { Position = lyricsPos },     info)
            Tween(Items["ExpandButton"],     { Rotation = expandRot },     info)
        end
        Spotify:Center()

        if bool then
            Net.QueueAt = 0
            RefreshSoon()
            if UserProfile then
                ApplyProfileToUI()
            else
                if Items["ProfileName"] and Items["ProfileName"].Parent then
                    Items["ProfileName"].Text = ProfileAttempted and "Unavailable" or "Loading..."
                end
                LoadProfileAsync()
            end

            if SidebarTab == "lyrics" and CurrentTrack then
                LoadLyricsForTrack(CurrentTrack)
            end
        end
    end
    
    local function RunSearch(query)
        local trimmed = (query or ""):gsub("^%s*(.-)%s*$", "%1")
        SearchAlbumBrowse = nil
        SearchGen = SearchGen + 1
        local myGen = SearchGen
        SearchOffset = 0
        SearchHasMore = false
        SearchActiveQuery = trimmed
        if trimmed == "" then
            SearchTrackResults = {}
            SearchResults = {}
            UpdateResults()
            return
        end
        Net.BrowseGen += 1
        SearchLoadingMore = false
        local ok, results = pcall(SearchByFilter, trimmed, 0)
        results = ok and results or {}
        if Destroyed or myGen ~= SearchGen then return end
        SearchTrackResults = results
        SearchResults = SearchTrackResults
        SearchOffset = SearchPageSize
        SearchHasMore = #results >= SearchPageSize
        if Items["SearchResults"] then
            Items["SearchResults"].CanvasPosition = Vector2.new()
        end
        UpdateResults()
    end

    local function LoadMoreResults()
        if SearchLoadingMore or not SearchHasMore then return end
        if SearchResults ~= SearchTrackResults then return end
        if #SearchTrackResults >= SearchMaxResults then
            SearchHasMore = false
            return
        end
        SearchLoadingMore = true
        local myGen = SearchGen
        task.spawn(function()
            local ok, more = pcall(SearchByFilter, SearchActiveQuery, SearchOffset)
            if Destroyed or myGen ~= SearchGen then return end
            SearchLoadingMore = false
            more = ok and more or {}
            for _, r in ipairs(more) do
                if #SearchTrackResults >= SearchMaxResults then break end
                table.insert(SearchTrackResults, r)
            end
            SearchOffset = SearchOffset + SearchPageSize
            SearchHasMore = #more >= SearchPageSize and #SearchTrackResults < SearchMaxResults
            if SearchResults == SearchTrackResults then
                UpdateResults()
            end
        end)
    end

    local function QueueSearch(query)
        SearchRequestId = SearchRequestId + 1
        local id = SearchRequestId
        task.delay(SearchDelay, function()
            if Destroyed then return end
            if id ~= SearchRequestId then return end
            RunSearch(query)
        end)
    end

    function RefreshSoon()
        task.delay(0.35, function()
            if Destroyed then return end
            if SkippingTo then return end
            if Library and Items["SpotifyPlayer"] and Items["SpotifyPlayer"].Parent then
                Spotify:Refresh()
            end
        end)
    end

    local function SetSeekingFromInput(input)
        if not CurrentTrack or not CurrentTrack.Duration or CurrentTrack.Duration <= 0 then return end
        local bar = Items["ProgressFrame"]
        local x = input.Position and input.Position.X or UserInputService:GetMouseLocation().X
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local pos = math.floor(CurrentTrack.Duration * alpha)
        CurrentTrack.Progress = pos
        CurrentTrack.UpdatedAt = tick()
        SetProgress(pos, CurrentTrack.Duration, true)
    end

    local function Cleanup()
        if Destroyed then return end
        Destroyed = true
        RawrLyrics.Enable(false)
        SkippingTo = false
        Images.Queue, Images.Pending = {}, {}
        Lyr.Pool = {}

        for _, conn in ipairs(Connections) do
            pcall(function() conn:Disconnect() end)
        end
        Connections = {}

        if ContextMenuFrame then
            pcall(function() ContextMenuFrame:Destroy() end)
            ContextMenuFrame = nil
        end

        if Items["SpotifyPlayer"] then
            pcall(function() Items["SpotifyPlayer"]:Destroy() end)
        end

        CurrentTrack = nil
        CurrentLyrics = {}
        CurrentLyricsSynced = false
        SearchResults = {}
        SearchTrackResults = {}
        QueueRows = {}
        RecentRows = {}
        ResultButtons = {}
        Items = {}
        Icons = {}
        UserProfile = nil
        ProfileLoading = false
    end

    function Spotify:Set3DLyrics(enabled)
        RawrLyrics.Enable(enabled)
    end

    function Spotify:SetVisibility(b) IsVisible = b ApplyVisibility() end
    function Spotify:Center()
        task.wait()
        if Destroyed or not Items["SpotifyPlayer"] then return end
        if CustomPosition then
            Items["SpotifyPlayer"].AnchorPoint = Vector2.new(0, 0)
            Items["SpotifyPlayer"].Position = CustomPosition
            return
        end
        AlignAboveKeybindList()
    end
    function Spotify:SetPosition(pos)
        CustomPosition = pos
        Items["SpotifyPlayer"].AnchorPoint = Vector2.new(0, 0)
        Items["SpotifyPlayer"].Position = pos
    end
    function Spotify:GetBounds()
        return Items["SpotifyPlayer"].AbsolutePosition, Items["SpotifyPlayer"].AbsoluteSize
    end
    function Spotify:SetToken(newToken)
        TokenConfig = DecodeTokenConfig(newToken)
        Token = TokenConfig.AccessToken
        UserProfile = nil
        ProfileAttempted = false
        Net.RateUntil, Net.QueueKey = 0, nil
        WriteToken(TokenConfig)
        Spotify:Refresh()
        if IsExpanded then LoadProfileAsync() end
    end
    function Spotify:Destroy()
        Cleanup()
    end

    local function DoRefresh()
        if not Request then SetDisplay(nil, "Executor request API unavailable") return false end
        if Token == "" and TokenConfig.RefreshToken == "" then
            SetDisplay(nil, "Add a token or refresh config to " .. TokenPath)
            return false
        end
        if TokenConfig.RefreshToken ~= "" and (TokenConfig.ClientId == "" or TokenConfig.ClientSecret == "") then
            SetDisplay(nil, "token.txt needs client_id and client_secret")
            return false
        end
        if not EnsureAccessToken() then
            if not CurrentTrack then SetDisplay(nil, "Could not refresh Spotify token") end
            return false
        end

        local track, state, status = GetCurrentTrack()
        if Destroyed then return false end

        if state == "error" then
            -- keep what is on screen through hiccups and rate limits
            if status == 401 then
                SetDisplay(nil, "Invalid token in " .. TokenPath)
            elseif not CurrentTrack then
                Items["Album"].Text = status == 429 and "Rate limited, retrying soon" or "Waiting for Spotify"
            end
            return false
        end

        if track then
            -- don't let a stale reply undo a click that was just made
            if os.clock() < Net.PlayLockUntil then track.IsPlaying = LastKnownPlaying end
            if os.clock() < Net.SeekLockUntil and CurrentTrack and CurrentTrack.TrackId == track.TrackId then
                track.Progress, track.UpdatedAt = CurrentTrack.Progress, CurrentTrack.UpdatedAt
            end
        end
        SetDisplay(track, "Nothing is currently playing")
        if not track then return false end

        -- the queue is only fetched when visible and possibly changed
        if IsExpanded and SidebarTab == "queue" then
            local key = track.TrackId .. tostring(track.Shuffle)
            if key ~= Net.QueueKey or os.clock() - Net.QueueAt > 8 then
                local queue = GetQueue()
                if queue and not Destroyed then
                    Net.QueueKey, Net.QueueAt = key, os.clock()
                    SetQueueDisplay(track, queue, "No upcoming tracks.")
                end
            end
        end
        return true
    end

    -- one refresh at a time; extra calls schedule a single follow-up
    function Spotify:Refresh()
        if Destroyed then return false end
        if Net.Refreshing then
            Net.Again = true
            return CurrentTrack ~= nil
        end
        Net.Refreshing = true
        local ok, result = pcall(DoRefresh)
        Net.Refreshing = false
        if not ok and not Destroyed then warn("[Spotify] refresh error: " .. tostring(result)) end
        if Net.Again then
            Net.Again = false
            RefreshSoon()
        end
        return ok and result or false
    end

    for i, btn in ResultButtons do
        Connect(btn.Button.MouseButton1Click, function()
            -- [TOUCH] releasing a long-press must not also trigger the click
            if Library.LongPressActive then return end
            local r = SearchResults[i]
            if not r then return end
            if r.IsBack then
                SearchAlbumBrowse = nil
                SearchResults = SearchTrackResults
                UpdateResults()
                return
            end
            if r.IsAlbumTrack then
                PlayUri(r.Uri)
                RefreshSoon()
                return
            end
            Net.BrowseGen += 1
            local browse = Net.BrowseGen
            if r.IsArtist then
                local tracks = {}
                for page = 0, 2 do
                    local chunk = SearchTracks('artist:"' .. r.Title .. '"', page * SearchPageSize)
                    if Destroyed or browse ~= Net.BrowseGen then return end
                    for _, tr in ipairs(chunk) do table.insert(tracks, tr) end
                    if #chunk < SearchPageSize then break end
                end
                if #tracks == 0 then return end
                for _, tr in ipairs(tracks) do tr.IsAlbumTrack = true end
                table.insert(tracks, 1, {
                    Title = "< Back",
                    Album = r.Title,
                    Cover = r.Cover,
                    IsBack = true,
                })
                SearchResults = tracks
                Items["SearchResults"].CanvasPosition = Vector2.new()
                UpdateResults()
                return
            end
            SearchAlbumBrowse = r.AlbumId
            local albumTracks = GetAlbumTracks(r.AlbumId)
            if Destroyed or browse ~= Net.BrowseGen then return end
            SearchResults = albumTracks
            if #SearchResults > 0 then
                table.insert(SearchResults, 1, {
                    Title = "< Back",
                    Album = r.Album or "Back to results",
                    Cover = r.Cover,
                    IsBack = true,
                })
            end
            Items["SearchResults"].CanvasPosition = Vector2.new()
            UpdateResults()
        end)

        Connect(btn.Button.MouseButton2Click, function()
            local r = SearchResults[i]
            if not r then return end
            if r.IsBack then return end
            local mouse = UserInputService:GetMouseLocation()
            ShowContextMenu(r, mouse.X, mouse.Y)
        end)

        -- [TOUCH] long press = right click
        Library:OnLongPress(btn.Button, function()
            local r = SearchResults[i]
            if not r or r.IsBack then return end
            local mouse = UserInputService:GetMouseLocation()
            ShowContextMenu(r, mouse.X, mouse.Y)
        end)
    end

    Connect(Items["SearchInput"].FocusLost, function(enter)
        if enter then
            SearchRequestId = SearchRequestId + 1
            RunSearch(Items["SearchInput"].Text)
        end
    end)
    Connect(Items["SearchInput"]:GetPropertyChangedSignal("Text"), function()
        QueueSearch(Items["SearchInput"].Text)
    end)

    Connect(Items["SearchResults"]:GetPropertyChangedSignal("CanvasPosition"), function()
        local sf = Items["SearchResults"]
        if sf.CanvasPosition.Y + sf.AbsoluteWindowSize.Y >= sf.AbsoluteCanvasSize.Y - 40 then
            LoadMoreResults()
        end
    end)

    local FilterOrder  = { "track", "artist" }
    local FilterLabels = { track = "Tracks", artist = "Artists" }
    Connect(Items["FilterButton"].MouseButton1Click, function()
        local idx = table.find(FilterOrder, SearchFilter) or 1
        SearchFilter = FilterOrder[idx % #FilterOrder + 1]
        Items["FilterButton"].Text = FilterLabels[SearchFilter]
        SearchRequestId = SearchRequestId + 1
        RunSearch(Items["SearchInput"].Text)
    end)

    Connect(Items["QueueTab"].MouseButton1Click, function()
        SetSidebarTab("queue")
    end)

    Connect(Items["RecentTab"].MouseButton1Click, function()
        SetSidebarTab("recent")
    end)

    Connect(Items["LyricsTab"].MouseButton1Click, function()
        SetSidebarTab("lyrics")
    end)

    Connect(Items["ExpandButton"].MouseButton1Click, function()
        SetExpanded(not IsExpanded)
    end)

    Connect(Items["PlayPause"].MouseButton1Click, function()
        local play = not LastKnownPlaying
        if CurrentTrack then
            if CurrentTrack.IsPlaying then
                CurrentTrack.Progress = math.min(
                    CurrentTrack.Progress + (tick() - CurrentTrack.UpdatedAt) * 1000, CurrentTrack.Duration)
            end
            CurrentTrack.UpdatedAt = tick()
            CurrentTrack.IsPlaying = play
        end
        LastKnownPlaying = play
        Net.PlayLockUntil = os.clock() + 1.5
        task.spawn(play and Resume or Pause)
        if Icons["PlayPause"] then
            Icons["PlayPause"].Image = LastKnownPlaying
                and "rbxassetid://9607545382"
                or  "rbxassetid://9622475855"
        end
        RefreshSoon()
    end)

    Connect(Items["Shuffle"].MouseButton1Click, function()
        task.spawn(Shuffle, not (CurrentTrack and CurrentTrack.Shuffle))
        RefreshSoon()
    end)

    Connect(Items["Previous"].MouseButton1Click, function()
        task.spawn(Previous)
        if Icons["Previous"] then
            Tween(Icons["Previous"], { ImageColor3 = Library.AccentColor }, TweenInfo.new(0.1))
            task.delay(0.25, function()
                if Destroyed then return end
                if Icons["Previous"] then
                    Tween(Icons["Previous"], { ImageColor3 = Library.FontColor }, TweenInfo.new(0.2))
                end
            end)
        end
        RefreshSoon()
    end)

    Connect(Items["Skip"].MouseButton1Click, function()
        task.spawn(Next)
        if Icons["Skip"] then
            Tween(Icons["Skip"], { ImageColor3 = Library.AccentColor }, TweenInfo.new(0.1))
            task.delay(0.25, function()
                if Destroyed then return end
                if Icons["Skip"] then
                    Tween(Icons["Skip"], { ImageColor3 = Library.FontColor }, TweenInfo.new(0.2))
                end
            end)
        end
        RefreshSoon()
    end)

    Connect(Items["Repeat"].MouseButton1Click, function()
        local on = CurrentTrack and CurrentTrack.RepeatState and CurrentTrack.RepeatState ~= "off"
        task.spawn(Repeat, not on)
        RefreshSoon()
    end)

    local function ApplyVolumeFromMouse()
        local bar = Items["VolumeBar"]
        local alpha = 1 - math.clamp((Mouse.Y - bar.AbsolutePosition.Y) / math.max(bar.AbsoluteSize.Y, 1), 0, 1)
        local v = math.floor(alpha * 100 + 0.5)
        SetVolumeUI(v)
        local now = tick()
        if now - LastVolumeSent > 0.2 then
            LastVolumeSent = now
            task.spawn(SendVolume, v)
        end
    end

    -- [TOUCH] volume slider: accept taps/drags from a finger too
    Connect(Items["VolumeHitbox"].InputBegan, function(input)
        if not IsClick(input) then return end
        VolumeDragging = true
        ApplyVolumeFromMouse()
    end)

    Connect(InputService.InputChanged, function(input)
        if VolumeDragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            ApplyVolumeFromMouse()
        end
    end)

    Connect(InputService.InputEnded, function(input)
        if not VolumeDragging then return end
        if not IsClick(input) then return end
        VolumeDragging = false
        task.spawn(SendVolume, Volume)
    end)

    Connect(Items["ProgressHitbox"].InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        Seeking = true
        SetSeekingFromInput(input)
    end)

    Connect(InputService.InputChanged, function(input)
        if not Seeking then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            SetSeekingFromInput(input)
        end
    end)

    Connect(InputService.InputEnded, function(input)
        if not Seeking then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        Seeking = false
        if CurrentTrack then
            Net.SeekLockUntil = os.clock() + 1.2
            task.spawn(Seek, CurrentTrack.Progress)
            RefreshSoon()
        end
    end)

    Connect(Items["SpotifyPlayer"].InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            CustomPosition = Items["SpotifyPlayer"].Position
        end
    end)

    New("UIListLayout", { Name="\0", Parent=Items["LyricsScroll"],
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2) })

    local function Alive()
        return not Destroyed and Library and Items["SpotifyPlayer"] and Items["SpotifyPlayer"].Parent
    end

    -- polling: faster while playing, slower while paused or hidden
    task.spawn(function()
        while Alive() do
            if not SkippingTo then Spotify:Refresh() end
            local started = os.clock()
            while Alive() do
                local delay = (IsVisible and LastKnownPlaying) and PollInterval or IdleInterval
                -- check again right as the current song ends
                if CurrentTrack and CurrentTrack.IsPlaying then
                    local left = (CurrentTrack.Duration - CurrentTrack.Progress) / 1000
                    if left > 0 then delay = math.clamp(left + 0.3, 0.5, delay) end
                end
                if os.clock() - started >= delay then break end
                task.wait(0.25)
            end
        end
    end)

    -- progress bar and lyric highlight
    task.spawn(function()
        while Alive() do
            local ok, err = pcall(function()
                if Seeking and CurrentTrack then
                    SetSeekingFromInput({ Position = UserInputService:GetMouseLocation() })
                end
                if IsVisible and CurrentTrack and CurrentTrack.IsPlaying and not Seeking then
                    local p = math.min(CurrentTrack.Progress + ((tick() - CurrentTrack.UpdatedAt) * 1000),
                                       CurrentTrack.Duration)
                    SetProgress(p, CurrentTrack.Duration, true)
                    if IsExpanded and SidebarTab == "lyrics" then
                        UpdateLyricsHighlight(p)
                    end
                end
            end)
            if not ok then warn("[Spotify] progress error: " .. tostring(err)) end
            task.wait(0.1)
        end
    end)

    Connect(RunService.Heartbeat, function(dt)
        if Destroyed or not IsVisible then return end
        local cover = Items["Cover"]
        if not cover or not cover.Parent then return end
        local target = (CurrentTrack and LastKnownPlaying) and 27 or 0 -- degrees per second
        CoverSpeed += (target - CoverSpeed) * math.min(dt * 2, 1)
        if target == 0 and CoverSpeed < 0.2 then CoverSpeed = 0 end
        if CoverSpeed > 0 then
            CoverSpin = (CoverSpin + CoverSpeed * dt) % 360
            cover.Rotation = CoverSpin
        end
    end)

    task.spawn(function()
        while not Destroyed and Library and Items["SpotifyPlayer"] and Items["SpotifyPlayer"].Parent do
            task.wait(1)
        end
        if not Destroyed then
            Cleanup()
        end
    end)

    if Library.ScreenGui then
        Connect(Library.ScreenGui.Destroying, Cleanup)
    end

    if typeof(game.BindToClose) == "function" then
        pcall(function() game:BindToClose(Cleanup) end)
    end

    UpdateResults()
    RawrLyrics.Setup({
        Library = Library, Items = Items, New = New, Connect = Connect,
        Folder = SpotifyFolder, Inactive = ThemeInactiveText, SelectTab = SetSidebarTab,
        Track = function() return CurrentTrack end,
        Cache = function(id) return LyricsCache[id] end,
        Load = LoadLyricsForTrack,
    })
    SetSidebarTab("queue")
    SetExpanded(false, true)
    Spotify:Center()
    return Spotify
end

Library.Directory = "spotifyforRawr"
getgenv().Library = Library
return Library


