-- verko. / pool v1.2-beta | by aunvek & GPT-6.2
local source = game:HttpGet("https://raw.githubusercontent.com/aunvek/verko-pool/main/verko.lua")
local run, err = loadstring(source)
if type(run) ~= "function" then error(err or "verko/pool: compilation failed") end
return run()
