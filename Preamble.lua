-- dumped by @yoqaf on discord
-- [4] --
-- rawr session=2c3363c2 hwid=99965e44 ts=1797006952614
local function Preamble()
    local x, y

    if type(getgc) ~= "function" then
        pcall(getthreadidentity, 7)
        return
    end

    pcall(getthreadidentity, 2)

    local hooked = {}

    local function tryHook(fn, replacement, tag)
        if hooked[tag] then return fn end
        local ok, result = pcall(hookfunction, fn, replacement)
        if ok and result ~= nil then
            hooked[tag] = true
            return result
        end
        return nil
    end

    local ok, iter = pcall(function()
        local out = {}
        for _, v in pairs(getgc(true)) do
            out[#out + 1] = v
        end
        return out
    end)

    if not ok or type(iter) ~= "table" then
        pcall(getthreadidentity, 7)
        return
    end

    for _, v in ipairs(iter) do
        if typeof(v) == "table" then
            if not x then
                local a = rawget(v, "Detected")
                if typeof(a) == "function" then
                    x = a
                    tryHook(a, function() return true end, "detected")
                end
            end
            if not y then
                local b = rawget(v, "Kill")
                if typeof(b) == "function" and rawget(v, "Variables") then
                    y = b
                    tryHook(b, function() end, "kill")
                end
            end
        end
    end

    iter = nil

    if type(getrenv) == "function" then
        local okEnv, renv = pcall(getrenv)
        if okEnv and type(renv) == "table" and type(renv.debug) == "table" and type(renv.debug.info) == "function" then
            local o
            local okHook, result = pcall(function()
                return hookfunction(renv.debug.info, newcclosure(function(a, ...)
                    if x and a == x then
                        return coroutine.yield(coroutine.running())
                    end
                    return o(a, ...)
                end))
            end)
            if okHook then
                o = result
            end
        end
    end

    pcall(getthreadidentity, 7)

    task.wait(0.5)
end

Preamble()

local function newCacheKey()
    local counter = 0
    return function()
        counter = counter + 1
        return table.concat({
            tostring(DateTime.now().UnixTimestampMillis),
            tostring(counter),
            tostring(math.random(100000, 999999)),
        }, "-")
    end
end
local _nextCacheKey = newCacheKey()

local function bust(url)
    local sep = url:find("?") and "&" or "?"
    return url .. sep .. "cb=" .. _nextCacheKey()
end

local Success = pcall(function()
    Instance.new("Part"):InvalidMethod("a")
end)

while Success do
    task.spawn()
end

game:GetChildren(function()
    while true do
        ({})[nil] = true
    end
end)

while #game:GetChildren() <= 4 do
    buffer.writei8(buffer.fromstring("a"), 1, 2)
end

local Success, Result = pcall(function()
    return game:GetService("HttpService"):JSONDecode('[68, "getgold.cc", true, 123, false, [321, null, "goldtm"], null, ["a"]]')
end)

while not Success do
    task()
end

while Result[6][2] ~= nil do
    (true)()
end

local Success = pcall(function()
    return game.HttpService
end)

while not Success do
    local _ = (nil).Parent
end

_G.getgoldcc = "goldtm"

while getfenv().getgoldcc ~= nil do
    game()
end

_G.getgoldcc = nil

local _, Message = pcall(function()
    game()
end)

while not Message:find("attempt to call", 1, true) do
    table.create(9e9)
end

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

repeat task.wait() until Players and Players.LocalPlayer
local PL = Players.LocalPlayer
repeat task.wait() until PL and PL.Parent

local bit32_bxor = bit32.bxor
local bit32_band = bit32.band
local bit32_rshift = bit32.rshift
local bit32_lshift = bit32.lshift
local bit32_bor = bit32.bor
local str_char = string.char
local str_byte = string.byte
local str_sub = string.sub
local str_rep = string.rep
local tb_concat = table.concat
local tb_create = table.create
local tb_clear = table.clear
local math_floor = math.floor
local math_random = math.random
local math_min = math.min
local math_ceil = math.ceil

local function yieldNow()
    if coroutine.isyieldable and coroutine.isyieldable() then task.wait() end
end

local RL = "https://ur-4.vercel.app/api"

local HS = game:GetService("HttpService")

do
    local ok, body = pcall(function()
        return game:HttpGet(RL .. "/maintenance?t=" .. tostring(os.time()), true)
    end)
    if ok and type(body) == "string" and #body > 0 then
        local okJson, data = pcall(function() return HS:JSONDecode(body) end)
        if okJson and type(data) == "table" and data.maintenance == true then
            local msg = type(data.message) == "string" and data.message
                or "Currently in maintenance - join discord.gg/eMpUQzFrNG for more info or try again later!"
            if PL then pcall(function() PL:Kick(msg) end) end
            while true do task.wait(1) end
        end
    end
end

local CACHE_SESSION = "rawr_session.json"
local CACHE_HASHLIB = "rawr_hashlib.lua"

local SESSION = {
    session_id = nil,
    session_key_hex = nil,
    session_key_str = nil,
    server_pub_b64 = nil,
    expires = 0,
    hwid = nil,
    client_priv = nil,
}

local function tag(stage, detail)
    local msg = "[Rawr] " .. tostring(stage)
    if detail ~= nil and tostring(detail) ~= "" then
        msg = msg .. ": " .. tostring(detail)
    end
    warn(msg)
end

local function halt(reason, hwid)
    local msg = table.concat({
        "You have been Found in Violation of Rawr.xyz | rawrs.zapto.org/tos & rawrs.zapto.org/privacy",
        "",
        "Reason: " .. tostring(reason or "No reason provided"),
        "HWID: " .. tostring(hwid or "unknown"),
    }, "\n")
    pcall(function()
        if isfile and isfile(CACHE_SESSION) and delfile then delfile(CACHE_SESSION) end
    end)
    pcall(function() if PL then PL:Kick(msg) end end)
    while true do task.wait(1) end
end

local _requestFn = (syn and syn.request) or (http and http.request) or request

local function doHttp(method, url, headers, body, noCache)
    if not _requestFn then return nil, "no_request_fn" end
    local target = noCache and bust(url) or url
    local ok, resp = pcall(_requestFn, {
        Url = target,
        Method = method,
        Headers = headers or {},
        Body = body,
    })
    if not ok or type(resp) ~= "table" then return nil, "request_threw" end
    local code = tonumber(resp.StatusCode)
    local respBody = type(resp.Body) == "string" and resp.Body or ""
    if code ~= 200 then
        return nil, "http_" .. tostring(code), respBody
    end
    if respBody == "" then return nil, "non_string_body" end
    return respBody, nil
end

local function handleBannedResponse(statusErr, errBody)
    if tostring(statusErr) ~= "http_403" or not errBody or #errBody == 0 then return false end
    local okBan, banData = pcall(function() return HS:JSONDecode(errBody) end)
    if not okBan or type(banData) ~= "table" then return false end
    if banData.err ~= "banned" then return false end
    halt(banData.reason or "banned", SESSION.hwid)
    return true
end

local function getHW()
    if SESSION.hwid then return SESSION.hwid end
    if not PL then
        repeat task.wait() until Players.LocalPlayer
        PL = Players.LocalPlayer
    end
    local h = nil
    if gethwid then
        local ok, r = pcall(gethwid)
        if ok and type(r) == "string" and #r > 0 then h = r end
    end
    if not h and syn and syn.get_hwid then
        local ok, r = pcall(syn.get_hwid)
        if ok and type(r) == "string" and #r > 0 then h = r end
    end
    if not h then
        local ex = "unknown"
        if identifyexecutor then
            local ok, n = pcall(identifyexecutor)
            if ok and type(n) == "string" then ex = n end
        end
        local uid = (PL and PL.UserId) or 0
        h = HS:GenerateGUID(false) .. ":" .. tostring(uid) .. ":" .. ex
    end
    SESSION.hwid = h
    return h
end

local function getExecutorName()
    if identifyexecutor then
        local ok, n = pcall(identifyexecutor)
        if ok and type(n) == "string" and #n > 0 then return n end
    end
    return "unknown"
end

local function isDeltaExecutor()
    return getExecutorName():lower():find("delta", 1, true) ~= nil
end

local SHA256_K = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local function _rrot(x, n)
    return bit32_bor(bit32_rshift(x, n), bit32_lshift(x, 32 - n))
end

local function SHA256_Lua(msg)
    if type(msg) ~= "string" then return "" end
    local bitLen = #msg * 8
    msg = msg .. "\128"
    while (#msg % 64) ~= 56 do msg = msg .. "\0" end
    msg = msg .. str_char(
        bit32_band(bit32_rshift(bitLen, 56), 0xFF),
        bit32_band(bit32_rshift(bitLen, 48), 0xFF),
        bit32_band(bit32_rshift(bitLen, 40), 0xFF),
        bit32_band(bit32_rshift(bitLen, 32), 0xFF),
        bit32_band(bit32_rshift(bitLen, 24), 0xFF),
        bit32_band(bit32_rshift(bitLen, 16), 0xFF),
        bit32_band(bit32_rshift(bitLen, 8), 0xFF),
        bit32_band(bitLen, 0xFF)
    )
    local h0, h1, h2, h3 = 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    local h4, h5, h6, h7 = 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    local totalBlocks = #msg / 64
    local blocksDone = 0
    for i = 1, #msg, 64 do
        local chunk = str_sub(msg, i, i + 63)
        local w = {}
        for j = 0, 15 do
            local b = j * 4
            w[j] = bit32_bor(
                bit32_lshift(str_byte(chunk, b + 1), 24),
                bit32_lshift(str_byte(chunk, b + 2), 16),
                bit32_lshift(str_byte(chunk, b + 3), 8),
                str_byte(chunk, b + 4)
            )
        end
        for j = 16, 63 do
            local s0 = bit32_bxor(_rrot(w[j-15], 7), _rrot(w[j-15], 18), bit32_rshift(w[j-15], 3))
            local s1 = bit32_bxor(_rrot(w[j-2], 17), _rrot(w[j-2], 19), bit32_rshift(w[j-2], 10))
            w[j] = (w[j-16] + s0 + w[j-7] + s1) % 4294967296
        end
        local a, b, c, d = h0, h1, h2, h3
        local e, f, g, h = h4, h5, h6, h7
        for j = 0, 63 do
            local S1 = bit32_bxor(_rrot(e, 6), _rrot(e, 11), _rrot(e, 25))
            local ch = bit32_bxor(bit32_band(e, f), bit32_band(bit32.bnot(e), g))
            local t1 = (h + S1 + ch + SHA256_K[j+1] + w[j]) % 4294967296
            local S0 = bit32_bxor(_rrot(a, 2), _rrot(a, 13), _rrot(a, 22))
            local maj = bit32_bxor(bit32_band(a, b), bit32_band(a, c), bit32_band(b, c))
            local t2 = (S0 + maj) % 4294967296
            h = g; g = f; f = e; e = (d + t1) % 4294967296
            d = c; c = b; b = a; a = (t1 + t2) % 4294967296
        end
        h0 = (h0 + a) % 4294967296
        h1 = (h1 + b) % 4294967296
        h2 = (h2 + c) % 4294967296
        h3 = (h3 + d) % 4294967296
        h4 = (h4 + e) % 4294967296
        h5 = (h5 + f) % 4294967296
        h6 = (h6 + g) % 4294967296
        h7 = (h7 + h) % 4294967296
        blocksDone = blocksDone + 1
        if totalBlocks > 64 and blocksDone % 32 == 0 then yieldNow() end
    end
    local function toHex(x)
        return string.format("%02x%02x%02x%02x",
            bit32_band(bit32_rshift(x, 24), 0xFF),
            bit32_band(bit32_rshift(x, 16), 0xFF),
            bit32_band(bit32_rshift(x, 8), 0xFF),
            bit32_band(x, 0xFF))
    end
    return toHex(h0)..toHex(h1)..toHex(h2)..toHex(h3)..toHex(h4)..toHex(h5)..toHex(h6)..toHex(h7)
end

local function hexToBin(hex)
    if type(hex) ~= "string" then return "" end
    local n = #hex
    local out = tb_create(n // 2)
    local k = 0
    for i = 1, n, 2 do
        local b = tonumber(str_sub(hex, i, i + 1), 16)
        if not b then return "" end
        k = k + 1
        out[k] = str_char(b)
    end
    return tb_concat(out)
end

local BASE64_MAP = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local BASE64_LOOKUP = {}
for i = 1, #BASE64_MAP do
    BASE64_LOOKUP[str_sub(BASE64_MAP, i, i)] = i - 1
end

local function base64ToBin(str)
    if type(str) ~= "string" then return "" end
    local n = #str
    local out = tb_create(n * 3 // 4)
    local k = 0
    local buf, bits = 0, 0
    for i = 1, n do
        if i % 16384 == 0 then yieldNow() end
        local c = str_sub(str, i, i)
        if c == "=" then break end
        local v = BASE64_LOOKUP[c]
        if v then
            buf = buf * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                k = k + 1
                out[k] = str_char(math_floor(buf / (2 ^ bits)) % 256)
                buf = buf % (2 ^ bits)
            end
        end
    end
    return tb_concat(out, "", 1, k)
end

local function binToBase64(s)
    if type(s) ~= "string" then return "" end
    local n = #s
    local out = tb_create(((n + 2) // 3) * 4)
    local k = 0
    local i = 1
    while i <= n do
        local a = str_byte(s, i) or 0
        local b = str_byte(s, i + 1) or 0
        local c = str_byte(s, i + 2) or 0
        local rem = n - i + 1
        local c1 = math_floor(a / 4)
        local c2 = (a % 4) * 16 + math_floor(b / 16)
        local c3 = rem >= 2 and ((b % 16) * 4 + math_floor(c / 64)) or -1
        local c4 = rem >= 3 and (c % 64) or -1
        k = k + 1; out[k] = str_sub(BASE64_MAP, c1 + 1, c1 + 1)
        k = k + 1; out[k] = str_sub(BASE64_MAP, c2 + 1, c2 + 1)
        k = k + 1; out[k] = c3 >= 0 and str_sub(BASE64_MAP, c3 + 1, c3 + 1) or "="
        k = k + 1; out[k] = c4 >= 0 and str_sub(BASE64_MAP, c4 + 1, c4 + 1) or "="
        i = i + 3
    end
    return tb_concat(out, "", 1, k)
end

local function HMAC_SHA256_inline(keyStr, msg)
    if type(keyStr) ~= "string" or type(msg) ~= "string" then return "" end
    local blockSize = 64
    if #keyStr > blockSize then keyStr = hexToBin(SHA256_Lua(keyStr)) end
    if #keyStr < blockSize then keyStr = keyStr .. str_rep("\0", blockSize - #keyStr) end
    local ipad, opad = {}, {}
    for i = 1, blockSize do
        ipad[i] = str_char(bit32_bxor(str_byte(keyStr, i), 0x36))
        opad[i] = str_char(bit32_bxor(str_byte(keyStr, i), 0x5c))
    end
    local inner = hexToBin(SHA256_Lua(tb_concat(ipad) .. msg))
    local outer = SHA256_Lua(tb_concat(opad) .. inner)
    return outer
end

local function hmacBin(keyStr, msg)
    return hexToBin(HMAC_SHA256_inline(keyStr, msg))
end

local function hkdfSha256(ikm, salt, info, length)
    local prk = hmacBin(salt, ikm)
    local hashLen = 32
    local n = math_ceil(length / hashLen)
    local okm = {}
    local prev = ""
    for i = 1, n do
        prev = hmacBin(prk, prev .. info .. str_char(i))
        okm[#okm + 1] = prev
    end
    return str_sub(tb_concat(okm), 1, length)
end

local H = {
    sha256 = SHA256_Lua,
    hmac = HMAC_SHA256_inline,
    hex_to_bin = hexToBin,
    base64_to_bin = base64ToBin,
    bin_to_base64 = binToBase64,
    backend = "inline",
}

local _hmacCache = { keyStr = nil, ipad = nil, opad = nil }

local function _hmacCached(keyStr, msg)
    if type(keyStr) ~= "string" or type(msg) ~= "string" then return "" end
    if _hmacCache.keyStr ~= keyStr then
        local blockSize = 64
        local k = keyStr
        if #k > blockSize then k = hexToBin(SHA256_Lua(k)) end
        if #k < blockSize then k = k .. str_rep("\0", blockSize - #k) end
        local ipad, opad = {}, {}
        for i = 1, blockSize do
            ipad[i] = str_char(bit32_bxor(str_byte(k, i), 0x36))
            opad[i] = str_char(bit32_bxor(str_byte(k, i), 0x5c))
        end
        _hmacCache.keyStr = keyStr
        _hmacCache.ipad = tb_concat(ipad)
        _hmacCache.opad = tb_concat(opad)
    end
    local inner = hexToBin(SHA256_Lua(_hmacCache.ipad .. msg))
    return SHA256_Lua(_hmacCache.opad .. inner)
end

H.hmac_cached = _hmacCached

local _flr = math_floor
local _sbyte = str_byte
local _schar = str_char

local function fe_new()
    return {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0}
end

local function fe_copy(a)
    local o = {}
    for i = 1, 16 do o[i] = a[i] end
    return o
end

local function fe_carry(o)
    for i = 1, 16 do
        local v = o[i] + 65536
        local c = _flr(v / 65536)
        if i < 16 then
            o[i + 1] = o[i + 1] + c - 1
        else
            o[1] = o[1] + 38 * (c - 1)
        end
        o[i] = v - c * 65536
    end
end

local function fe_add(o, a, b)
    for i = 1, 16 do o[i] = a[i] + b[i] end
end

local function fe_sub(o, a, b)
    for i = 1, 16 do o[i] = a[i] - b[i] end
end

local function fe_cswap(p, q, b)
    if b == 1 then
        for i = 1, 16 do
            p[i], q[i] = q[i], p[i]
        end
    end
end

local function fe_mul(o, a, b)
    local t = {}
    for i = 1, 31 do t[i] = 0 end
    for i = 1, 16 do
        local ai = a[i]
        for j = 1, 16 do
            t[i + j - 1] = t[i + j - 1] + ai * b[j]
        end
    end
    for i = 1, 15 do
        t[i] = t[i] + 38 * t[i + 16]
    end
    for i = 1, 16 do o[i] = t[i] end
    fe_carry(o)
    fe_carry(o)
end

local function fe_sq(o, a)
    fe_mul(o, a, a)
end

local function fe_inv(o, i)
    local c = fe_copy(i)
    for a = 253, 0, -1 do
        if a % 16 == 0 then yieldNow() end
        fe_sq(c, c)
        if a ~= 2 and a ~= 4 then
            fe_mul(c, c, i)
        end
    end
    for k = 1, 16 do o[k] = c[k] end
end

local function fe_pack(n)
    local t = fe_copy(n)
    fe_carry(t); fe_carry(t); fe_carry(t)
    local m = fe_new()
    for _ = 1, 2 do
        m[1] = t[1] - 0xffed
        for i = 2, 15 do
            m[i] = t[i] - 0xffff - ((m[i - 1] < 0) and 1 or 0)
            m[i - 1] = m[i - 1] % 65536
        end
        m[16] = t[16] - 0x7fff - ((m[15] < 0) and 1 or 0)
        local b = (m[16] < 0) and 1 or 0
        m[15] = m[15] % 65536
        fe_cswap(t, m, 1 - b)
    end
    local out = {}
    for i = 1, 16 do
        out[2 * i - 1] = t[i] % 256
        out[2 * i]     = _flr(t[i] / 256)
    end
    return out
end

local function fe_unpack(bytes)
    local o = fe_new()
    for i = 1, 16 do
        o[i] = bytes[2 * i - 1] + bytes[2 * i] * 256
    end
    o[16] = o[16] % 32768
    return o
end

local C121665 = {0xDB41, 1, 0,0,0,0,0,0,0,0,0,0,0,0,0,0}

local function str_to_bytes(s)
    assert(type(s) == "string" and #s == 32, "expected a 32-byte string")
    local t = {}
    for i = 1, 32 do t[i] = _sbyte(s, i) end
    return t
end

local function bytes_to_str(t)
    local parts = {}
    for i = 1, 32 do parts[i] = _schar(t[i]) end
    return tb_concat(parts)
end

local function scalarmult(kBytes, uBytes)
    local z = {}
    for i = 1, 32 do z[i] = kBytes[i] end
    z[1]  = z[1] - (z[1] % 8)
    z[32] = z[32] % 128
    if z[32] < 64 then z[32] = z[32] + 64 end

    local x = fe_unpack(uBytes)
    local a, b, c, d = fe_new(), fe_copy(x), fe_new(), fe_new()
    local e, f = fe_new(), fe_new()
    a[1] = 1; d[1] = 1

    for i = 254, 0, -1 do
        if i % 8 == 0 then yieldNow() end
        local byte = z[_flr(i / 8) + 1]
        local r = _flr(byte / 2 ^ (i % 8)) % 2
        fe_cswap(a, b, r)
        fe_cswap(c, d, r)
        fe_add(e, a, c)
        fe_sub(a, a, c)
        fe_add(c, b, d)
        fe_sub(b, b, d)
        fe_sq(d, e)
        fe_sq(f, a)
        fe_mul(a, c, a)
        fe_mul(c, b, e)
        fe_add(e, a, c)
        fe_sub(a, a, c)
        fe_sq(b, a)
        fe_sub(c, d, f)
        fe_mul(a, c, C121665)
        fe_add(a, a, d)
        fe_mul(c, c, a)
        fe_mul(a, d, f)
        fe_mul(d, b, x)
        fe_sq(b, e)
        fe_cswap(a, b, r)
        fe_cswap(c, d, r)
    end

    fe_inv(c, c)
    fe_mul(a, a, c)
    return fe_pack(a)
end

local X25519_BASE = "\9" .. str_rep("\0", 31)

local function x25519(priv, pub)
    return bytes_to_str(scalarmult(str_to_bytes(priv), str_to_bytes(pub)))
end

local function x25519_publicKey(priv)
    return x25519(priv, X25519_BASE)
end

local function x25519_randomPrivateKey()
    local bytes = nil
    if syn and syn.crypt and syn.crypt.random then
        local ok, r = pcall(syn.crypt.random, 32)
        if ok and type(r) == "string" and #r == 32 then bytes = r end
    end
    if not bytes and crypt and crypt.random then
        local ok, r = pcall(crypt.random, 32)
        if ok and type(r) == "string" and #r == 32 then bytes = r end
    end
    if not bytes and isDeltaExecutor() then
        math.randomseed(os.time() + _flr(os.clock() * 1e6) + (game.PlaceId or 0))
        local seed = tb_concat({
            tostring(os.time()),
            tostring(os.clock()),
            tostring(game.JobId or ""),
            tostring((PL and PL.UserId) or 0),
            tostring(math_random(1, 2147483647)),
        }, "|")
        bytes = hexToBin(SHA256_Lua(seed):sub(1, 64))
    end
    if not bytes then
        halt("no secure RNG", SESSION.hwid)
    end
    return bytes
end

local DER_SPKI_HDR = str_char(
    0x30, 0x2a, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x6e, 0x03, 0x21, 0x00
)

local function wrapDerSpki(rawPub)
    return DER_SPKI_HDR .. rawPub
end

local function unwrapDerSpki(derBin)
    if #derBin == 32 then return derBin end
    if #derBin == 44 and str_sub(derBin, 1, 12) == DER_SPKI_HDR then
        return str_sub(derBin, 13)
    end
    return nil
end

local function tryNativeHash()
    local fn = (syn and syn.crypt and syn.crypt.hash) or (crypt and crypt.hash)
    if not fn then return false end
    local ok, r = pcall(fn, "abc")
    if not ok or type(r) ~= "string" or #r < 64 then return false end
    H.sha256 = function(s)
        local ok2, r2 = pcall(fn, s)
        if ok2 and type(r2) == "string" and #r2 >= 64 then return r2 end
        return SHA256_Lua(s)
    end
    H.backend = "native"
    return true
end

local function tryHashLib(mod)
    if type(mod) ~= "table" or type(mod.aes_ctr_decrypt) ~= "function" then return false end
    H.hashlib = mod
    H.backend = "hashlib"
    return true
end

local function signRequest(method, path, bodyObj)
    if not SESSION.session_id or not SESSION.session_key_str then
        return nil, "no_session"
    end
    local nonce = HS:GenerateGUID(false):gsub("%-", ""):sub(1, 32)
    local ts = tostring(_flr(DateTime.now().UnixTimestampMillis))

    local bodyStr
    if type(bodyObj) == "string" then
        bodyStr = bodyObj
    elseif bodyObj then
        bodyStr = HS:JSONEncode(bodyObj)
    else
        bodyStr = "{}"
    end
    local bodyHash = H.hmac_cached("", bodyStr)
    if type(bodyHash) ~= "string" or #bodyHash ~= 64 then
        return nil, "body_hash_failed"
    end

    local pathname, search = path:match("^([^?]*)(.*)$")
    search = search or ""
    local msg = method .. "|" .. pathname .. search .. "|" .. nonce .. "|" .. ts .. "|" .. bodyHash
    local sig = H.hmac_cached(SESSION.session_key_str, msg)
    if type(sig) ~= "string" or #sig ~= 64 then
        return nil, "hmac_failed"
    end

    return {
        ["x-session"] = SESSION.session_id,
        ["x-nonce"] = nonce,
        ["x-timestamp"] = ts,
        ["x-signature"] = sig,
        ["x-hwid"] = SESSION.hwid,
        ["x-body-hash"] = bodyHash,
    }
end

local function saveSessionCache()
    if not writefile or not SESSION.session_id or not SESSION.session_key_hex then return end
    pcall(function()
        writefile(CACHE_SESSION, HS:JSONEncode({
            session_id = SESSION.session_id,
            session_key_hex = SESSION.session_key_hex,
            hwid = SESSION.hwid,
            expires = SESSION.expires,
        }))
    end)
end

local function loadSessionCache()
    if not isfile or not isfile(CACHE_SESSION) then return false end
    local okR, src = pcall(readfile, CACHE_SESSION)
    if not okR or type(src) ~= "string" or #src < 10 then return false end
    local okP, data = pcall(function() return HS:JSONDecode(src) end)
    if not okP or type(data) ~= "table" then return false end
    if not data.session_id or not data.session_key_hex or not data.expires then return false end
    if tonumber(data.expires) <= os.time() + 5 then
        pcall(function() if delfile then delfile(CACHE_SESSION) end end)
        return false
    end
    local raw = hexToBin(tostring(data.session_key_hex))
    if type(raw) ~= "string" or #raw ~= 32 then return false end

    SESSION.session_id = tostring(data.session_id)
    SESSION.session_key_hex = tostring(data.session_key_hex)
    SESSION.session_key_str = raw
    SESSION.expires = tonumber(data.expires)
    SESSION.hwid = data.hwid or getHW()

    _hmacCache.keyStr = nil
    getgenv().__RAWR_SESSION = SESSION
    return true
end

local _ensureSessionInFlight = false

local function ensureSession()
    if _ensureSessionInFlight then return false, "in_flight" end

    if SESSION.session_id and SESSION.session_key_str and os.time() < SESSION.expires - 5 then
        getgenv().__RAWR_SESSION = SESSION
        return true
    end

    local lockedGame = getgenv().__RAWR_LOCK_GAME
    if not lockedGame or lockedGame == "main" then
        if not SESSION.session_id and loadSessionCache() then
            return true
        end
    else
        pcall(function() if delfile and isfile(CACHE_SESSION) then delfile(CACHE_SESSION) end end)
    end

    _ensureSessionInFlight = true

    local hwid = getHW()
    local clientPriv = x25519_randomPrivateKey()
    local clientPubRaw = x25519_publicKey(clientPriv)
    if not clientPriv or not clientPubRaw or #clientPubRaw ~= 32 then
        _ensureSessionInFlight = false
        return false, "keygen_failed"
    end

    local clientPubB64 = binToBase64(wrapDerSpki(clientPubRaw))

    local requestedNeeds = {"base", "render", "support", "addons", "sounds", "game:ttk", "game:tubbies", "game:arc"}
    if lockedGame and lockedGame ~= "main" then
        requestedNeeds = {"base", lockedGame}
    end

    local reqBody = {
        hwid = hwid,
        executor = getExecutorName(),
        placeId = game.PlaceId,
        jobId = game.JobId,
        userId = (PL and PL.UserId) or 0,
        userName = tostring((PL and PL.Name) or "?"),
        client_pub_b64 = clientPubB64,
        needs = requestedNeeds,
    }

    local body, err, errBody = doHttp("POST", RL .. "/session/init",
        { ["Content-Type"] = "application/json" },
        HS:JSONEncode(reqBody), false)

    if not body then
        if handleBannedResponse(err, errBody) then return false, "banned" end
        _ensureSessionInFlight = false
        return false, err
    end

    local ok, data = pcall(function() return HS:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then
        _ensureSessionInFlight = false
        return false, "bad_json"
    end
    if not data.session_id or #tostring(data.session_id) < 16 then
        _ensureSessionInFlight = false
        return false, "bad_session_id"
    end
    if not data.server_pub_b64 or type(data.server_pub_b64) ~= "string" then
        _ensureSessionInFlight = false
        return false, "no_server_pub"
    end

    local serverPubRaw = unwrapDerSpki(base64ToBin(data.server_pub_b64))
    if not serverPubRaw or #serverPubRaw ~= 32 then
        _ensureSessionInFlight = false
        return false, "bad_server_pub"
    end

    local shared = x25519(clientPriv, serverPubRaw)
    if type(shared) ~= "string" or #shared ~= 32 then
        _ensureSessionInFlight = false
        return false, "dh_failed"
    end

    local derivedKey = hkdfSha256(shared, hexToBin(data.session_id), "rawr-session-v3", 32)
    if type(derivedKey) ~= "string" or #derivedKey ~= 32 then
        _ensureSessionInFlight = false
        return false, "kdf_failed"
    end

    local hexParts = tb_create(#derivedKey)
    for i = 1, #derivedKey do
        hexParts[i] = string.format("%02x", str_byte(derivedKey, i))
    end

    SESSION.session_id = data.session_id
    SESSION.session_key_hex = tb_concat(hexParts)
    SESSION.session_key_str = derivedKey
    SESSION.server_pub_b64 = data.server_pub_b64
    SESSION.expires = os.time() + _flr(((data.expires_at or 0) - DateTime.now().UnixTimestampMillis) / 1000)
    if SESSION.expires <= os.time() then SESSION.expires = os.time() + 300 end
    SESSION.hwid = hwid
    SESSION.client_priv = clientPriv

    _hmacCache.keyStr = nil
    saveSessionCache()
    getgenv().__RAWR_SESSION = SESSION

    _ensureSessionInFlight = false
    return true
end

local function ctrDecrypt(dec, ctB64, keyB64, ivB64, validate)
    local noPad = function(s) return (s:gsub("=+$", "")) end
    local variants = {
        { ctB64, keyB64, ivB64, "CTR" },
        { ctB64, keyB64, ivB64, "ctr" },
        { noPad(ctB64), noPad(keyB64), noPad(ivB64), "CTR" },
        { noPad(ctB64), noPad(keyB64), noPad(ivB64), "ctr" },
        { ctB64, keyB64, ivB64 },
        { noPad(ctB64), noPad(keyB64), noPad(ivB64) },
    }
    for _, args in ipairs(variants) do
        local ok, r = pcall(dec, args[1], args[2], args[3], args[4])
        if ok and type(r) == "string" and #r > 0 and (not validate or validate(r)) then
            return r
        end
    end
    return nil
end

local function _loadHashLibFromSrc(src, label)
    if type(src) ~= "string" or #src < 100 then return nil, label .. "_short" end
    local chunk, lerr = loadstring(src, "=hashlib")
    if not chunk then return nil, label .. "_load: " .. tostring(lerr) end
    local okC, mod = pcall(chunk)
    if not okC or type(mod) ~= "table" or type(mod.aes_ctr_decrypt) ~= "function" then
        return nil, label .. "_exec"
    end
    return mod, nil
end

local loadHashLibForDelta

loadHashLibForDelta = function()
    if not SESSION.session_id or not SESSION.session_key_str then
        return nil, "no_session"
    end

    local cached = getgenv().__RAWR_HASHLIB
    if cached and type(cached.aes_ctr_decrypt) == "function" then return cached end

    local forcedSrc = getgenv().__RAWR_FORCE_HASHLIB_SRC
    if type(forcedSrc) == "string" and #forcedSrc > 100 then
        local mod = _loadHashLibFromSrc(forcedSrc, "forced")
        if mod then
            getgenv().__RAWR_HASHLIB = mod
            if writefile then pcall(writefile, CACHE_HASHLIB, forcedSrc) end
            return mod
        end
    end

    local pathname = "/api/f/private/librarys/hash.lua"
    local signedSearch = "?s=" .. SESSION.session_id
    local sendSearch = "?s=" .. SESSION.session_id .. "&__route=script_proxy&__path=private/librarys/hash.lua"

    local lastErr = "download_failed"
    for attempt = 1, 3 do
        local headers, signErr = signRequest("GET", pathname .. signedSearch, nil)
        if not headers then
            lastErr = "sign_" .. tostring(signErr)
            break
        end
        local body, fetchErr, fetchErrBody = doHttp("GET", RL .. "/f/private/librarys/hash.lua" .. sendSearch, headers, nil, false)
        if body then
            local mod, merr = _loadHashLibFromSrc(body, "fetch")
            if mod then
                if writefile then pcall(writefile, CACHE_HASHLIB, body) end
                getgenv().__RAWR_HASHLIB = mod
                return mod
            end
            lastErr = tostring(merr)
            break
        end
        if handleBannedResponse(fetchErr, fetchErrBody) then return nil, "banned" end
        lastErr = "fetch_" .. tostring(fetchErr)
        if attempt < 3 then task.wait(0.4 * attempt) end
    end

    if isfile and isfile(CACHE_HASHLIB) then
        local okR, src = pcall(readfile, CACHE_HASHLIB)
        if okR and type(src) == "string" and #src > 100 then
            local mod = _loadHashLibFromSrc(src, "cache")
            if mod then
                getgenv().__RAWR_HASHLIB = mod
                tag("hashlib", "download failed (" .. lastErr .. "), using cached copy")
                return mod
            else
                pcall(function() if delfile then delfile(CACHE_HASHLIB) end end)
            end
        end
    end

    return nil, lastErr
end

local function ctrAddBlocks(iv, nblocks)
    local bytes = { str_byte(iv, 1, 16) }
    local carry = nblocks
    for i = 16, 1, -1 do
        if carry == 0 then break end
        local v = bytes[i] + (carry % 256)
        carry = math_floor(carry / 256)
        if v >= 256 then
            v = v - 256
            carry = carry + 1
        end
        bytes[i] = v
    end
    return str_char(table.unpack(bytes))
end

local function luaDecryptChunked(lib, key, iv, ct)
    local out, pos, block, n = {}, 1, 0, #ct
    while pos <= n do
        local counter = ctrAddBlocks(iv, block)
        local lowByte = str_byte(counter, 16)
        local maxBlocks = math_min(256 - lowByte, 128)
        local take = math_min(maxBlocks * 16, n - pos + 1)
        local piece = str_sub(ct, pos, pos + take - 1)
        local okD, plain = pcall(lib.aes_ctr_decrypt, key, counter, piece)
        if not okD then return nil, "chunk threw at block " .. block .. ": " .. tostring(plain) end
        if type(plain) ~= "string" or #plain ~= #piece then
            return nil, "bad chunk output at block " .. block
        end
        out[#out + 1] = plain
        pos = pos + take
        block = block + math_ceil(take / 16)
        yieldNow()
    end
    return tb_concat(out)
end

local function runDecryptMethod(name, keyStr, iv, ct, data, validate)
    if name == "native" then
        local dec = (syn and syn.crypt and syn.crypt.decrypt) or (crypt and crypt.decrypt)
        if not dec then return nil, "unavailable" end
        local src = ctrDecrypt(dec, data.ciphertext_b64, binToBase64(keyStr), data.iv_b64, validate)
        if not src then return nil, "no valid output" end
        return src
    end

    local HashLib, hlErr = loadHashLibForDelta()
    if not HashLib then return nil, "hashlib unavailable (" .. tostring(hlErr) .. ")" end

    local src, why
    if name == "lua-chunked" then
        src, why = luaDecryptChunked(HashLib, keyStr, iv, ct)
    else
        local okD, r = pcall(HashLib.aes_ctr_decrypt, keyStr, iv, ct)
        if okD then src = r else why = tostring(r) end
    end
    if type(src) ~= "string" or #src == 0 then return nil, why or "empty output" end
    if validate and not validate(src) then return nil, "output did not validate" end
    return src
end

local function decryptWith(data, validate, accept)
    if type(data) ~= "table" or not data.iv_b64 or not data.tag_hex or not data.ciphertext_b64 then
        return nil, "missing_fields"
    end
    local keyStr = SESSION.session_key_str
    if type(keyStr) ~= "string" or #keyStr ~= 32 then return nil, "bad_key" end

    local iv = H.base64_to_bin(data.iv_b64)
    local ct = H.base64_to_bin(data.ciphertext_b64)
    if type(iv) ~= "string" or #iv ~= 16 then return nil, "bad_iv" end
    if type(ct) ~= "string" or #ct == 0 then return nil, "bad_ct" end
    yieldNow()
    if H.hmac_cached(keyStr, iv .. ct) ~= data.tag_hex then return nil, "hmac_mismatch" end

    local order
    if isDeltaExecutor() and not getgenv().RAWR_FORCE_NATIVE then
        order = { "lua-chunked", "lua", "native" }
    else
        order = { "native", "lua-chunked", "lua" }
    end

    local log = {}
    for _, name in ipairs(order) do
        yieldNow()
        local src, why = runDecryptMethod(name, keyStr, iv, ct, data, validate)
        if src then
            local res, err = accept(src, name)
            if res ~= nil then return res, nil, name end
            log[#log + 1] = name .. ": " .. tostring(err)
        else
            log[#log + 1] = name .. ": " .. tostring(why)
        end
    end

    return nil, table.concat(log, " | ")
end

local function bootstrapCrypto()
    local nativeHash = tryNativeHash()
    local mod, hlErr = loadHashLibForDelta()
    if mod then
        if not nativeHash or isDeltaExecutor() then tryHashLib(mod) end
    else
        tag("hashlib", tostring(hlErr))
    end

    local nativeAES = (syn and syn.crypt and syn.crypt.decrypt) or (crypt and crypt.decrypt)
    if not nativeAES and not mod and not isDeltaExecutor() then
        halt("executor lacks crypt.decrypt", SESSION.hwid)
    end
end

local _preloaded = getgenv().__RAWR_SESSION
if _preloaded and _preloaded.session_id and _preloaded.session_key_str then
    SESSION.session_id = _preloaded.session_id
    SESSION.session_key_hex = _preloaded.session_key_hex
    SESSION.session_key_str = _preloaded.session_key_str
    SESSION.server_pub_b64 = _preloaded.server_pub_b64
    SESSION.expires = _preloaded.expires
    SESSION.hwid = _preloaded.hwid or getHW()
    getgenv().__RAWR_SESSION = SESSION
else
    SESSION.hwid = getHW()
    local ok, err = ensureSession()
    if not ok then
        if err ~= "banned" then
            tag("session_failed", tostring(err))
            pcall(function() if PL then PL:Kick("Rawr.xyz | session failed: " .. tostring(err)) end end)
        end
        return
    end
end
bootstrapCrypto()

local isTeleporting = false
local _teleportConn = nil
local _heartbeatStop = false
local _heartbeatThread = nil
local _blacklistThread = nil
local _blacklistStop = false

pcall(function()
    _teleportConn = PL.OnTeleport:Connect(function(state)
        if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress then
            isTeleporting = true
        else
            isTeleporting = false
        end
    end)
end)

local function checkBlacklist()
    local hwid = SESSION.hwid or getHW()
    if type(hwid) ~= "string" or #hwid < 8 then return nil end

    local url = RL .. "/blacklist/list?hwid=" .. HS:UrlEncode(hwid)
        .. "&uid=" .. tostring((PL and PL.UserId) or 0)
    local body = doHttp("GET", url, nil, nil, true)
    if not body then return nil end

    local ok, data = pcall(function() return HS:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return nil end

    local bans = data.banned_hwids
    if type(bans) ~= "table" then return nil end

    local entry = bans[hwid]
    if entry then
        return true, (type(entry) == "table" and entry.reason) or "banned"
    end
    return false
end

local function enforceBlacklist()
    local banned, reason = checkBlacklist()
    if banned == true then
        tag("blacklist", reason)
        halt(reason, SESSION.hwid)
    end
end

getgenv().__RAWR_HASH = H
getgenv().__RAWR_SESSION = SESSION
getgenv().__RAWR_ensureSession = ensureSession
getgenv().__RAWR_SIGN = signRequest
getgenv().__RAWR_DOHTTP = doHttp
getgenv().__RAWR_RL = RL

enforceBlacklist()

_heartbeatThread = task.spawn(function()
    task.wait(15)
    while not _heartbeatStop do
        task.wait(45 + math_random(-10, 10))
        if _heartbeatStop then break end
        if isTeleporting then continue end
        pcall(function()
            if not game:IsLoaded() then return end
            if not Players.LocalPlayer then return end
            if not ensureSession() then return end

            local body = {
                hwid = SESSION.hwid,
                username = tostring((PL and PL.Name) or "?"),
                displayName = tostring((PL and PL.DisplayName) or "?"),
                userId = (PL and PL.UserId) or 0,
                executor = getExecutorName(),
                gameName = game.Name,
                placeId = game.PlaceId,
                jobId = game.JobId,
            }
            local bodyStr = HS:JSONEncode(body)
            local headers = signRequest("POST", "/api/clients", bodyStr)
            if not headers then return end
            headers["Content-Type"] = "application/json"
            doHttp("POST", RL .. "/clients", headers, bodyStr, false)
        end)
    end
end)

_blacklistThread = task.spawn(function()
    task.wait(5)
    while not _blacklistStop do
        task.wait(30)
        if _blacklistStop then break end
        if isTeleporting then continue end
        pcall(function()
            if not game:IsLoaded() or not Players.LocalPlayer then return end
            enforceBlacklist()
        end)
    end
end)

repeat task.wait() until Players.LocalPlayer
local LocalPlayer = Players.LocalPlayer

if getgenv().RawrLoader and getgenv().RawrLoader.Destroy then
    pcall(getgenv().RawrLoader.Destroy)
end
getgenv().RawrLoader = nil

local executor = (identifyexecutor and identifyexecutor()) or "Unknown"
if executor:lower():find("xeno") then
    LocalPlayer:Kick("ur executor is not good enough to use rawr.xyz :(")
    return
end

local function LoadPayload()
    local ok, success, errMsg = pcall(function()
        if isTeleporting then return false, "teleporting" end
        if not ensureSession() then return false, "no_session" end

        enforceBlacklist()

        getgenv().__RAWR_SESSION = SESSION

        local lockedGame = getgenv().__RAWR_LOCK_GAME
        local payloadPath
        local fetchUrl

        if lockedGame and lockedGame ~= "main" then
            local gameName = lockedGame:gsub("game:", "")
            payloadPath = "/api/game.enc?name=" .. gameName
            fetchUrl = RL .. "/game.enc?name=" .. gameName
        else
            payloadPath = "/api/payload.enc?s=" .. SESSION.session_id
            fetchUrl = RL .. "/payload.enc?s=" .. SESSION.session_id
        end

        local sid = SESSION.session_id
        local headers = signRequest("GET", payloadPath, nil)
        if not headers then return false, "sign_failed" end

        local bodyStr, err, errBody = doHttp("GET", fetchUrl, headers, nil, false)
        if not bodyStr or #bodyStr == 0 then
            if handleBannedResponse(err, errBody) then return false, "banned" end
            return false, "fetch_" .. tostring(err)
        end

        local okParse, data = pcall(function() return HS:JSONDecode(bodyStr) end)
        if not okParse or type(data) ~= "table" then
            return false, "not_json"
        end

        local watermark = "-- rawr session=" .. sid:sub(1, 8)
        local function validate(s)
            return str_sub(s, 1, #watermark) == watermark
        end

        local chunk, why, method = decryptWith(data, validate, function(src, how)
            local c, cerr = loadstring(src, "=payload")
            if c then return c end
            return nil, string.format("compile failed (%d bytes): %s", #src, tostring(cerr))
        end)
        if not chunk then
            return false, "payload decrypt/compile failed: " .. tostring(why)
        end
        tag("Loader", "payload decrypted via " .. tostring(method))

        task.wait(0.1)

        local okRun, runErr = xpcall(chunk, function(e)
            if debug and debug.traceback then return debug.traceback(tostring(e), 2) end
            return tostring(e)
        end)
        if not okRun then
            warn("[Rawr] Payload execution warning: " .. tostring(runErr))
        end
        return true, nil
    end)

    if not ok then
        tag("Loader", "error: " .. tostring(success))
        return false
    end
    if not success then
        if errMsg ~= "banned" then
            tag("Loader", tostring(errMsg))
        end
        return false
    end
    tag("Loader", "ok")
    return true
end

local function fetchScript(path)
    if not path then return nil end
    if not SESSION.session_id or not SESSION.session_key_str or not SESSION.hwid then
        return nil, "no_session"
    end
    
    local pathname = "/api/f/" .. tostring(path)
    local signedSearch = "?s=" .. SESSION.session_id
    local headers, signErr = signRequest("GET", pathname .. signedSearch, nil)
    if not headers then
        return nil, "sign_" .. tostring(signErr)
    end

    local url = RL .. "/f/" .. tostring(path)
        .. "?s=" .. SESSION.session_id
        .. "&__route=script_proxy&__path=" .. tostring(path)

    local body, err, errBody = doHttp("GET", url, headers, nil, false)
    if not body then
        if handleBannedResponse(err, errBody) then return nil, "banned" end
        tag("fetchScript", tostring(path) .. ": " .. tostring(err))
        return nil, err
    end

    if body:sub(1, 1) ~= "{" then
        return body
    end

    local ok, data = pcall(function() return HS:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then
        return nil, "not_json"
    end

    local isAsset = tostring(path):sub(1, 7) == "assets/"
    local validate = nil
    if not isAsset then
        local watermark = "-- rawr session=" .. SESSION.session_id:sub(1, 8)
        validate = function(s) return str_sub(s, 1, #watermark) == watermark end
    end

    local plaintext, why = decryptWith(data, validate, function(src) return src end)
    if not plaintext then
        tag("fetchScript", tostring(path) .. ": " .. tostring(why))
        return nil, why
    end
    return plaintext
end

getgenv().fetchScript = fetchScript
getgenv().__RAWR_FETCH_SCRIPT = fetchScript

local function BuildUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "main"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    if syn and syn.protect_gui then pcall(syn.protect_gui, ScreenGui) end
    local guiParent
    pcall(function()
        guiParent = (gethui and gethui()) or game:GetService("CoreGui")
    end)
    ScreenGui.Parent = guiParent or LocalPlayer:WaitForChild("PlayerGui")

    local Outer = Instance.new("Frame")
    Outer.Size = UDim2.new(0, 320, 0, 240)
    Outer.Position = UDim2.new(0.5, -160, 0.5, -120)
    Outer.BackgroundColor3 = Color3.new(0, 0, 0)
    Outer.BorderColor3 = Color3.fromRGB(50, 50, 50)
    Outer.BorderSizePixel = 1
    Outer.Parent = ScreenGui

    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(1, -2, 1, -2)
    Main.Position = UDim2.new(0, 1, 0, 1)
    Main.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    Main.BorderColor3 = Color3.fromRGB(50, 50, 50)
    Main.BorderMode = Enum.BorderMode.Inset
    Main.Parent = Outer

    local TopBar = Instance.new("Frame")
    TopBar.Size = UDim2.new(1, 0, 0, 30)
    TopBar.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    TopBar.BorderSizePixel = 0
    TopBar.Parent = Main

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -12, 1, 0)
    Title.Position = UDim2.new(0, 10, 0, 0)
    Title.BackgroundTransparency = 1
    Title.Text = "Rawr.xyz"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.Font = Enum.Font.Code
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = TopBar

    local uiConns = {}

    local dragging = false
    local dragStart = nil
    local startPos = nil

    table.insert(uiConns, TopBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = Outer.Position
        end
    end))

    table.insert(uiConns, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            Outer.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))

    table.insert(uiConns, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    local Content = Instance.new("Frame")
    Content.Size = UDim2.new(1, -16, 1, -40)
    Content.Position = UDim2.new(0, 8, 0, 34)
    Content.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    Content.BorderSizePixel = 0
    Content.ClipsDescendants = true
    Content.Parent = Main

    local ContentList = Instance.new("UIListLayout")
    ContentList.Padding = UDim.new(0, 8)
    ContentList.FillDirection = Enum.FillDirection.Vertical
    ContentList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    ContentList.SortOrder = Enum.SortOrder.LayoutOrder
    ContentList.Parent = Content

    local function CreateGroupBox(name, height)
        local groupOuter = Instance.new("Frame")
        groupOuter.Size = UDim2.new(1, -8, 0, height)
        groupOuter.BackgroundColor3 = Color3.new(0, 0, 0)
        groupOuter.BorderColor3 = Color3.fromRGB(50, 50, 50)
        groupOuter.BorderSizePixel = 1
        groupOuter.BorderMode = Enum.BorderMode.Inset
        groupOuter.Parent = Content

        local groupInner = Instance.new("Frame")
        groupInner.Size = UDim2.new(1, -2, 1, -2)
        groupInner.Position = UDim2.new(0, 1, 0, 1)
        groupInner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        groupInner.BorderColor3 = Color3.fromRGB(50, 50, 50)
        groupInner.BorderMode = Enum.BorderMode.Inset
        groupInner.Parent = groupOuter

        local accent = Instance.new("Frame")
        accent.Size = UDim2.new(1, 0, 0, 2)
        accent.BackgroundColor3 = Color3.fromRGB(255, 105, 180)
        accent.BackgroundTransparency = 0.5
        accent.BorderSizePixel = 0
        accent.Parent = groupInner

        local header = Instance.new("TextLabel")
        header.Size = UDim2.new(1, -8, 0, 18)
        header.Position = UDim2.new(0, 4, 0, 2)
        header.BackgroundTransparency = 1
        header.Text = name
        header.TextColor3 = Color3.fromRGB(255, 255, 255)
        header.Font = Enum.Font.Code
        header.TextSize = 14
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.Parent = groupInner

        local contentFrame = Instance.new("Frame")
        contentFrame.Size = UDim2.new(1, -8, 1, -24)
        contentFrame.Position = UDim2.new(0, 4, 0, 22)
        contentFrame.BackgroundTransparency = 1
        contentFrame.Parent = groupInner

        return groupOuter, contentFrame
    end

    local infoOuter, infoContent = CreateGroupBox("Info", 128)
    infoOuter.LayoutOrder = 1

    local headshot = Instance.new("ImageLabel")
    headshot.Size = UDim2.new(0, 80, 0, 80)
    headshot.Position = UDim2.new(0, 8, 0, 8)
    headshot.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    headshot.BorderColor3 = Color3.fromRGB(50, 50, 50)
    headshot.BorderSizePixel = 1
    headshot.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId)
    headshot.Parent = infoContent

    local gameName = game.Name
    local statusText = "Working"

    local infoText = Instance.new("TextLabel")
    infoText.Size = UDim2.new(1, -104, 1, -16)
    infoText.Position = UDim2.new(0, 96, 0, 8)
    infoText.BackgroundTransparency = 1
    infoText.TextColor3 = Color3.fromRGB(255, 255, 255)
    infoText.Font = Enum.Font.Code
    infoText.TextSize = 12
    infoText.TextXAlignment = Enum.TextXAlignment.Left
    infoText.TextYAlignment = Enum.TextYAlignment.Center
    infoText.LineHeight = 1.25
    infoText.Parent = infoContent

    local function RefreshInfo()
        infoText.Text = string.format("Welcome, %s!\nGame: %s\nVer: idk\nUpdated: 2026\nStatus: %s", LocalPlayer.Name, gameName, statusText)
    end
    RefreshInfo()

    local optionsOuter, optionsContent = CreateGroupBox("Options", 60)
    optionsOuter.LayoutOrder = 2

    local function CreateButton(name, text, xOffset)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.Size = UDim2.new(0.5, -8, 0, 24)
        btn.Position = UDim2.new(xOffset, xOffset == 0 and 4 or 8, 0, 2)
        btn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        btn.BorderColor3 = Color3.fromRGB(50, 50, 50)
        btn.BorderSizePixel = 1
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.Code
        btn.TextSize = 14
        btn.AutoButtonColor = false
        btn.Parent = optionsContent
        return btn
    end

    local LoadBtn = CreateButton("Load", "Load", 0)
    local ExitBtn = CreateButton("Exit", "Exit", 0.5)

    local function DestroyUI()
        for _, c in ipairs(uiConns) do
            pcall(function() c:Disconnect() end)
        end
        tb_clear(uiConns)
        if ScreenGui then
            pcall(function() ScreenGui:Destroy() end)
            ScreenGui = nil
        end
    end

    local function Cleanup()
        _heartbeatStop = true
        _blacklistStop = true
        if _heartbeatThread then
            pcall(function() task.cancel(_heartbeatThread) end)
            _heartbeatThread = nil
        end
        if _blacklistThread then
            pcall(function() task.cancel(_blacklistThread) end)
            _blacklistThread = nil
        end
        if _teleportConn then
            pcall(function() _teleportConn:Disconnect() end)
            _teleportConn = nil
        end
        DestroyUI()
        pcall(function()
            if CleanupSounds then CleanupSounds() end
        end)
    end

    getgenv().RawrLoader = { Destroy = function() Cleanup() end }

    task.spawn(function()
        local ok, name = pcall(function()
            return MarketplaceService:GetProductInfo(game.PlaceId).Name
        end)
        if ok and name and infoText.Parent then
            gameName = name
            RefreshInfo()
        end
    end)

    getgenv().Action = "Rejoin"

    task.spawn(function()
        local files = {
            { path = "woodie/assets/images/kitagawa.webp", asset = "kitagawa" },
            { path = "woodie/assets/images/tung.png",      asset = "tung" },
        }

        for _, folder in ipairs({ "woodie", "woodie/assets", "woodie/assets/images" }) do
            pcall(function()
                if not isfolder(folder) then
                    makefolder(folder)
                end
            end)
        end

        for _, entry in ipairs(files) do
            local exists = false
            pcall(function()
                exists = isfile(entry.path) and #readfile(entry.path) > 0
            end)

            if not exists then
                if not ensureSession() then return end
                local assetPath = "/api/asset/" .. entry.asset .. "?s=" .. SESSION.session_id
                local headers = signRequest("GET", assetPath, nil)
                if not headers then return end
                local body, err, errBody = doHttp("GET", RL .. "/asset/" .. entry.asset .. "?s=" .. SESSION.session_id, headers, nil, false)
                if body then
                    pcall(function() writefile(entry.path, body) end)
                elseif handleBannedResponse(err, errBody) then
                    return
                end
            end
        end
    end)

    local loading = false

    table.insert(uiConns, LoadBtn.MouseButton1Click:Connect(function()
        if loading then return end
        loading = true
        LoadBtn.Text = "Loading.. <3"

        task.spawn(function()
            local ok = LoadPayload()
            if ok then
                Cleanup()
            else
                statusText = "Failed (check F9 console)"
                RefreshInfo()
                LoadBtn.Text = "Load"
                loading = false
            end
        end)
    end))

    table.insert(uiConns, ExitBtn.MouseButton1Click:Connect(function()
        Cleanup()
    end))

    Outer.Size = UDim2.new(0, 0, 0, 0)
    Outer.Position = UDim2.new(0.5, 0, 0.5, 0)
    Outer.BackgroundTransparency = 1
    task.wait(0.05)

    TweenService:Create(Outer, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.2), {
        Size = UDim2.new(0, 320, 0, 240),
        Position = UDim2.new(0.5, -160, 0.5, -120),
        BackgroundTransparency = 0
    }):Play()

    return ScreenGui
end

local ScreenGui = BuildUI()

return ScreenGui


