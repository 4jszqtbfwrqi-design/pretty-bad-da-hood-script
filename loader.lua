-- dumped by @yoqaf on discord
-- rawr.xyz github build -- entry point.
-- Users run:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/4jszqtbfwrqi-design/pretty-bad-da-hood-script/main/loader.lua"))()
-- Every module is fetched from this repo at runtime (see fetchScript in main.lua).
-- To point at a fork/branch, set getgenv().RAWR_GITHUB_BASE before executing, e.g.:
--   getgenv().RAWR_GITHUB_BASE = "https://raw.githubusercontent.com/<owner>/<repo>/<branch>"

getgenv().RAWR_GITHUB_BASE = getgenv().RAWR_GITHUB_BASE
    or "https://raw.githubusercontent.com/4jszqtbfwrqi-design/pretty-bad-da-hood-script/main"

local base = getgenv().RAWR_GITHUB_BASE:gsub("/+$", "")

local function fetchMain()
    local ok, src = pcall(function()
        return game:HttpGet(base .. "/main.lua")
    end)
    if ok and type(src) == "string" and #src > 0 and src:sub(1, 13) ~= "404: Not Found" then
        return src
    end
    -- executor request fallback (HttpGet is rate-limited in some executors)
    local req = (syn and syn.request) or (http and http.request) or request
    if req then
        local ok2, resp = pcall(req, { Url = base .. "/main.lua", Method = "GET" })
        if ok2 and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 0 then
            local code = tonumber(resp.StatusCode) or 0
            if code == 200 or code == 0 then
                return resp.Body
            end
        end
    end
    return nil
end

local src = fetchMain()
if not src then
    warn("[rawr/github] could not fetch main.lua from " .. base)
    return
end

local chunk, err = loadstring(src, "rawr-main")
if not chunk then
    warn("[rawr/github] main.lua compile failed: " .. tostring(err))
    return
end

local okRun, runErr = pcall(chunk)
if not okRun then
    warn("[rawr/github] main.lua runtime failed: " .. tostring(runErr))
end
