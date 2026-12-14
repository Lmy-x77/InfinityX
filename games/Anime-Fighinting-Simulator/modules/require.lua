--   local Require = loadstring(source)()
--   local ok, mod = Require.require(game:GetService("ReplicatedStorage"):WaitForChild("MeuModulo"))
--   local ok, mod = Require.require("game.ReplicatedStorage.MeuModulo")
--   local ok, mod = Require.require(123456789)    -- asset id (restrição de dono)
--   if ok then mod.ExempleFunction() else warn(mod) end

local ReplicatedStorage = cloneref( game:GetService("ReplicatedStorage") );

local CONFIG = {
	BRIDGE_NAME           = "HE_RequireBridge_v1",
	REGISTRY_KEY          = "HE_RequireBridge_Results_v1",
	BRIDGE_WAIT           = 5,
	DEBUG                 = true,
	ALLOW_DIRECT_FALLBACK = false,
	FALLBACK_IDENTITY     = 2,
}

local function log(fmt, ...)
	if CONFIG.DEBUG then
		print(("[HE-Require] " .. fmt):format(...))
	end
end

local function fail(msg)
	log("ERRO: %s", msg)
	return false, msg
end

local function buildSpec(target)
	local t = typeof(target)
	if t == "Instance" then
		if not target:IsA("ModuleScript") then
			return nil, "Instance if not ModuleScript: " .. target:GetFullName()
		end
		return { Kind = "Instance", Value = target }
	elseif t == "number" then
		return { Kind = "AssetId", Value = target }
	elseif t == "string" then
		return { Kind = "Path", Value = target }
	end
	return nil, "Target type not supportedf: " .. t
end

local setIdentity = setthreadidentity or setthreadcontext or (syn and syn.set_thread_identity)
local getIdentity = getthreadidentity or getthreadcontext or (syn and syn.get_thread_identity)

local function directRequire(spec)
	if spec.Kind == "Path" then
		return fail("fallback not resolve Path; use Instance/AssetId or install the bridge")
	end

	local spoofOk = false
	local oldIdentity
	if type(setIdentity) == "function" and type(getIdentity) == "function" then
		local gotOk, got = pcall(getIdentity)
		if gotOk then
			oldIdentity = got
			spoofOk = pcall(setIdentity, CONFIG.FALLBACK_IDENTITY)
			if spoofOk then
				log("fallback: indentity %s -> %d", tostring(oldIdentity), CONFIG.FALLBACK_IDENTITY)
			end
		end
	end
	if not spoofOk then
		log("fallback: no trade indendity; require run in indentity of executor")
	end

	local ok, valueOrTrace = xpcall(require, function(err)
		return debug.traceback(tostring(err), 2)
	end, spec.Value)

	if spoofOk then
		pcall(setIdentity, oldIdentity)
	end

	if not ok then
		return fail("require failed:\n" .. tostring(valueOrTrace))
	end
	log("fallback: require ok (%s)", tostring(spec.Value))
	return true, valueOrTrace
end

local Require = {}

function Require.require(target)
	local spec, specErr = buildSpec(target)
	if not spec then
		return fail(specErr)
	end

	local bridge = ReplicatedStorage:FindFirstChild(CONFIG.BRIDGE_NAME)
		or ReplicatedStorage:WaitForChild(CONFIG.BRIDGE_NAME, CONFIG.BRIDGE_WAIT)

	if not bridge or not bridge:IsA("BindableFunction") then
		if CONFIG.ALLOW_DIRECT_FALLBACK then
			log("bridge not founded; fallback actived")
			return directRequire(spec)
		end
		return fail("bridge not founded: the LocalScript HE_RequireBridge need run on client. Source of the Script is blocked runtime — not possible create this on executor.")
	end

	local ok, response = pcall(function()
		return bridge:Invoke(spec)
	end)
	if not ok then
		return fail("Invoke failed: " .. tostring(response))
	end
	if type(response) ~= "table" then
		return fail("fail: " .. typeof(response))
	end
	if not response.Ok then
		return fail("require fialed:\n" .. tostring(response.Error))
	end

	local registry = shared[CONFIG.REGISTRY_KEY]
	local entry = type(registry) == "table" and registry[response.Token] or nil
	if not entry then
		return fail("resultado not registed: TTL expired, or executor and bridge not in client")
	end
	registry[response.Token] = nil

	log("ok bridge: %s", tostring(target))
	return true, entry.Value
end

return Require
