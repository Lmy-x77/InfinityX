-- [N]
-- script de acesso ao ZAP sem require
-- usando _G.__ZAP que é onde o módulo se registra globalmente

local function getZAP()
    if _G.__ZAP and _G.__ZAP.ZAP then
        return _G.__ZAP.ZAP
    end
    return nil
end

local zap = getZAP()

if not zap then
    warn("ZAP não encontrado em _G.__ZAP")
    return
end

-- ============================================
-- FUNÇÕES DE EQUIPAMENTO
-- ============================================

-- equipStat - equipa stats do personagem
local function equipStat(statType, state)
    if zap.equipStat and zap.equipStat.fire then
        zap.equipStat.fire({
            statType = statType,
            state = state or false
        })
    end
end

-- equipSword - equipa espada
local function equipSword(swordId)
    if zap.equipSword and zap.equipSword.fire then
        zap.equipSword.fire(swordId)
    end
end

-- equipTitle - equipa título
local function equipTitle(titleId)
    if zap.equipTitle and zap.equipTitle.fire then
        zap.equipTitle.fire(titleId)
    end
end

-- equipSpecial - equipa special
local function equipSpecial(slotIndex)
    if zap.equipSpecial and zap.equipSpecial.fire then
        zap.equipSpecial.fire(slotIndex)
    end
end

-- equipMount - equipa mount
local function equipMount(mountId)
    if zap.equipMount and zap.equipMount.fire then
        zap.equipMount.fire(mountId)
    end
end

-- equipAccessory - equipa acessório
local function equipAccessory(slotIndex)
    if zap.equipAccessory and zap.equipAccessory.fire then
        zap.equipAccessory.fire(slotIndex)
    end
end

-- equipLoadout - equipa loadout
local function equipLoadout(loadoutIndex)
    if zap.equipLoadout and zap.equipLoadout.fire then
        zap.equipLoadout.fire(loadoutIndex)
    end
end

-- ============================================
-- CALLBACKS - PUXAR DADOS DO SERVIDOR
-- ============================================

-- clientSync - sincronização inicial do cliente
local function onClientSync(callback)
    if zap.clientSync and zap.clientSync.setCallback then
        return zap.clientSync.setCallback(callback)
    end
end

-- statGained - quando ganha stat
local function onStatGained(callback)
    if zap.statGained and zap.statGained.setCallback then
        return zap.statGained.setCallback(callback)
    end
end

-- championStatGained - quando champion ganha stat
local function onChampionStatGained(callback)
    if zap.championStatGained and zap.championStatGained.setCallback then
        return zap.championStatGained.setCallback(callback)
    end
end

-- replicateEntities - replica entidades
local function onReplicateEntities(callback)
    if zap.replicateEntities and zap.replicateEntities.setCallback then
        return zap.replicateEntities.setCallback(callback)
    end
end

-- replicateEntityHealths - replica vida das entidades
local function onReplicateEntityHealths(callback)
    if zap.replicateEntityHealths and zap.replicateEntityHealths.setCallback then
        return zap.replicateEntityHealths.setCallback(callback)
    end
end

-- replicateEntityMaxHealths - replica vida máxima
local function onReplicateEntityMaxHealths(callback)
    if zap.replicateEntityMaxHealths and zap.replicateEntityMaxHealths.setCallback then
        return zap.replicateEntityMaxHealths.setCallback(callback)
    end
end

-- spawnEntities - quando entidades spawnam
local function onSpawnEntities(callback)
    if zap.spawnEntities and zap.spawnEntities.setCallback then
        return zap.spawnEntities.setCallback(callback)
    end
end

-- despawnEntities - quando entidades despawnam
local function onDespawnEntities(callback)
    if zap.despawnEntities and zap.despawnEntities.setCallback then
        return zap.despawnEntities.setCallback(callback)
    end
end

-- playEffect - quando efeito é tocado
local function onPlayEffect(callback)
    if zap.playEffect and zap.playEffect.setCallback then
        return zap.playEffect.setCallback(callback)
    end
end

-- damageDealt - quando dano é causado
local function onDamageDealt(callback)
    if zap.damageDealt and zap.damageDealt.setCallback then
        return zap.damageDealt.setCallback(callback)
    end
end

-- playerDamaged - quando jogador é danificado
local function onPlayerDamaged(callback)
    if zap.playerDamaged and zap.playerDamaged.setCallback then
        return zap.playerDamaged.setCallback(callback)
    end
end

-- ============================================
-- FUNÇÕES DE AÇÃO
-- ============================================

-- requestChampionRoll - pede roll de champion
local function requestChampionRoll()
    if zap.requestChampionRoll and zap.requestChampionRoll.fire then
        zap.requestChampionRoll.fire()
    end
end

-- requestDailyWheelSpin - pede spin diário
local function requestDailyWheelSpin()
    if zap.requestDailyWheelSpin and zap.requestDailyWheelSpin.fire then
        zap.requestDailyWheelSpin.fire()
    end
end

-- claimDailyReward - claim daily reward
local function claimDailyReward()
    if zap.claimDailyReward and zap.claimDailyReward.call then
        return zap.claimDailyReward.call()
    end
end

-- claimLoginBonus - claim login bonus
local function claimLoginBonus()
    if zap.claimLoginBonus and zap.claimLoginBonus.call then
        return zap.claimLoginBonus.call()
    end
end

-- ============================================
-- EXEMPLO DE USO
-- ============================================

--[[
-- Registrar callbacks
onClientSync(function(data)
    print("ClientSync recebido:", data)
end)

onStatGained(function(statData)
    print("Stat gained:", statData.statType, statData.amount)
end)

onReplicateEntities(function(entityData)
    print("Entidades replicadas:", entityData)
end)

-- Usar funções
equipStat("Strength", true)
equipSword("sword_001")
equipTitle("title_legendary")
equipSpecial(1)

requestChampionRoll()
claimDailyReward()
]]

-- ============================================
-- EXPORTAR FUNÇÕES
-- ============================================

return {
    -- Equipment
    equipStat = equipStat,
    equipSword = equipSword,
    equipTitle = equipTitle,
    equipSpecial = equipSpecial,
    equipMount = equipMount,
    equipAccessory = equipAccessory,
    equipLoadout = equipLoadout,
    
    -- Callbacks
    onClientSync = onClientSync,
    onStatGained = onStatGained,
    onChampionStatGained = onChampionStatGained,
    onReplicateEntities = onReplicateEntities,
    onReplicateEntityHealths = onReplicateEntityHealths,
    onReplicateEntityMaxHealths = onReplicateEntityMaxHealths,
    onSpawnEntities = onSpawnEntities,
    onDespawnEntities = onDespawnEntities,
    onPlayEffect = onPlayEffect,
    onDamageDealt = onDamageDealt,
    onPlayerDamaged = onPlayerDamaged,
    
    -- Actions
    requestChampionRoll = requestChampionRoll,
    requestDailyWheelSpin = requestDailyWheelSpin,
    claimDailyReward = claimDailyReward,
    claimLoginBonus = claimLoginBonus,
    
    -- Direct access
    zap = zap
}
