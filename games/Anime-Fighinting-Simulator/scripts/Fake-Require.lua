--!nonstrict
-- HE_SpoofedRequire — executor. O require efetivo roda em thread de jogo.
-- Retorna a API:
--   local ok, mod = Require.require(moduloOuCaminhoOuAssetId)
--   local ok, a, b = Require.call(mod.AlgumaFuncao, arg1, arg2)
--
-- Pipeline: hook __namecall -> thread do jogo entra no hook -> coroutine.wrap
-- criado ali (herda identidade 2) -> xpcall(require) -> resultado por upvalue.

local CONFIG = {
	HOOK_METAMETHOD = "__namecall", -- ponto de entrada de threads do jogo
	GAME_IDENTITY   = 2,            -- identidade de Script/LocalScript do jogo
	CALLER_SCRIPT   = nil,          -- ModuleScript real a personificar; nil = auto
	TIMEOUT         = 5,            -- segundos esperando uma thread do jogo
	POLL            = 0.004,        -- intervalo do poll de resultado (4 ms)
	DEBUG           = true,
}

-- ---------------------------------------------------------------------------
-- Detecção de APIs de executor (não existem no Roblox puro; nomes variam)
-- ---------------------------------------------------------------------------

local setIdentity = setthreadidentity or setthreadcontext
local getIdentity = getthreadidentity or getthreadcontext
local hasCheckcaller = type(checkcaller) == "function"
local hasHook = type(hookmetamethod) == "function"
local hasRenv = type(getrenv) == "function"
local hasLoaded = type(getloadedmodules) == "function"
local hasCClosure = type(newcclosure) == "function"

local function log(fmt, ...)
	if CONFIG.DEBUG then
		print(("[HE-Spoof] " .. fmt):format(...))
	end
end

local function fail(msg)
	log("ERRO: %s", msg)
	return false, msg
end

if not hasHook then
	error("[HE-Spoof] hookmetamethod ausente neste executor — sem ponto de entrada em thread de jogo, não há como falsificar o chamador. confira o suporte UNC do seu executor.")
end
if not hasCheckcaller and type(getIdentity) ~= "function" then
	error("[HE-Spoof] precisa de checkcaller ou getthreadidentity para distinguir thread de jogo de thread do executor.")
end
if not hasRenv then
	error("[HE-Spoof] getrenv ausente — sem env limpo do Roblox o chamador fica com globals de executor visíveis.")
end
if not hasCClosure then
	log("AVISO: newcclosure ausente; seus frames aparecem com source de executor na stack")
end

-- ---------------------------------------------------------------------------
-- Env do chamador: globals reais do Roblox + script de um ModuleScript real
-- ---------------------------------------------------------------------------

local function pickCallerScript(): ModuleScript?
	if typeof(CONFIG.CALLER_SCRIPT) == "Instance" and CONFIG.CALLER_SCRIPT:IsA("ModuleScript") then
		return CONFIG.CALLER_SCRIPT
	end
	if hasLoaded then
		local loaded = getloadedmodules() -- já em cache: require neles não re-executa body
		if #loaded > 0 then
			return loaded[1]
		end
	end
	return game:GetService("ReplicatedStorage"):FindFirstChildWhichIsA("ModuleScript", true)
end

local callerScript = pickCallerScript()
if callerScript then
	log("personificando caller: %s", callerScript:GetFullName())
else
	log("AVISO: nenhum ModuleScript real disponível; env do chamador fica sem `script`")
end

local callerEnv = setmetatable({ script = callerScript }, { __index = getrenv() })

local function wrapClean(fn)
	setfenv(fn, callerEnv)
	if hasCClosure then
		return newcclosure(fn) -- frame aparece como [C], sem chunk de executor
	end
	return fn
end

-- ---------------------------------------------------------------------------
-- Fila de jobs + hook. Só drena em thread de jogo (checkcaller == false).
-- ---------------------------------------------------------------------------

local queue = {}

local function isGameThread(): boolean
	if hasCheckcaller then
		return not checkcaller()
	end
	return getIdentity() == CONFIG.GAME_IDENTITY
end

local function drain()
	while #queue > 0 do
		local job = table.remove(queue, 1)
		if not job.cancelled then
			-- coroutine criada AQUI, na thread do jogo: herda identidade/contexto dela.
			-- se o módulo der yield, a thread do jogo não fica presa.
			local runner = coroutine.wrap(job.run)
			runner()
		end
	end
end

local oldNamecall
oldNamecall = hookmetamethod(game, CONFIG.HOOK_METAMETHOD, wrapClean(function(self, ...)
	if #queue > 0 and isGameThread() then
		pcall(drain) -- job nunca pode derrubar o passthrough
	end
	return oldNamecall(self, ...) -- tail call exato: todo namecall do jogo passa intacto
end))

log("hook instalado em %s; aguardando tráfego do jogo", CONFIG.HOOK_METAMETHOD)

-- ---------------------------------------------------------------------------
-- Jobs
-- ---------------------------------------------------------------------------

local function resolveTarget(target)
	local t = typeof(target)
	if t == "Instance" and target:IsA("ModuleScript") then
		return target
	elseif t == "number" then
		return target -- asset id: sujeito à restrição de dono, erro vai pro xpcall
	elseif t == "string" then
		local node: Instance? = game
		for segment in target:gmatch("[^%.]+") do
			if segment ~= "game" then
				if node == nil then return nil end
				node = node:FindFirstChild(segment)
			end
		end
		if node and node:IsA("ModuleScript") then
			return node
		end
		return nil
	end
	return nil
end

local function submit(kind, target, args, timeout): (boolean, ...any)
	local job = { done = false, cancelled = false, ok = false, results = nil, identity = nil }

	job.run = wrapClean(function()
		if getIdentity then
			job.identity = getIdentity()
		end
		local res = table.pack(xpcall(function()
			if kind == "require" then
				return require(target)
			end
			return target(table.unpack(args, 1, args.n))
		end, function(err)
			return debug.traceback(tostring(err), 2)
		end))
		job.results = res
		job.ok = res[1]
		job.done = true
	end)

	queue[#queue + 1] = job
	log("job enfileirado: %s %s", kind, tostring(target))

	local deadline = os.clock() + (timeout or CONFIG.TIMEOUT)
	while not job.done and os.clock() < deadline do
		task.wait(CONFIG.POLL)
	end

	if not job.done then
		job.cancelled = true
		return fail("timeout: nenhuma thread de jogo entrou no hook (jogo pausado ou sem namecalls?)")
	end

	log("job rodou em identidade %s (2 = script de jogo)", tostring(job.identity))

	if not job.ok then
		return fail(("falha no contexto do jogo:\n%s"):format(tostring(job.results[2])))
	end
	return true, table.unpack(job.results, 2, job.results.n)
end

-- ---------------------------------------------------------------------------
-- API
-- ---------------------------------------------------------------------------

local Require = {}

function Require.require(target, timeout: number?)
	local resolved = resolveTarget(target)
	if resolved == nil then
		return fail("alvo inválido: passe ModuleScript, caminho 'game.X.Y' ou asset id — não achei: " .. tostring(target))
	end
	return submit("require", resolved, nil, timeout)
end

function Require.call(fn, ...)
	if type(fn) ~= "function" then
		return fail("Require.call espera uma function")
	end
	return submit("call", fn, table.pack(...), nil)
end

return Require
