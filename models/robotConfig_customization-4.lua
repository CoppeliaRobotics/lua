local sim = require 'sim-2'

function sysCall_init()
    self = sim.self:getObject '.'
    model = model or self:getObject ':'
    color = color or {1, 0, 0}
    transparency = transparency or 0.5
    ik = ik == nil and true or ik
    removeModelClone()
    if create then createModelClone() end
end

function sysCall_cleanup()
    removeModelClone(true)
end

function sysCall_userConfig()
    if clonedModel then
        removeModelClone()
    else
        createModelClone()
    end
end

function hasModelClone()
    return not not clonedModel
end

function removeModelClone(delayedRemoval)
    saveConfig()
    saveIkTarget()
    if self.refs.clone then
        sim.scene:removeObjects(self.refs.clone.handle, {delayed = delayedRemoval})
    end
    clonedModel = nil
end

function createModelClone()
    if clonedModel then removeModelClone() end
    local objects = {}
    local jointGroup = self.refs.jointGroup[1]
    local jointGroupIndex = -1
    for i, obj in ipairs(model.tree) do
        if obj.parent == model and obj.name == 'MotionPlanning' then
            -- skip MotionPlanning object
        elseif obj.parent == model and obj.name == 'Path' then
            -- skip Path object
        elseif obj.parent == model and not ik and obj.name == 'IK' then
            -- skip IK object
        else
            if obj == jointGroup then jointGroupIndex = i end
            table.insert(objects, obj)
        end
    end
    local clonedObjects = sim.scene:duplicateObjects(objects, {noTextures = true, noDna = true})
    clonedModel = clonedObjects[1]
    clonedModel.refs.jointGroup = {clonedObjects[jointGroupIndex]}
    self.refs.clone = clonedObjects
    local scriptsToInit = {}
    for _, obj in ipairs(clonedObjects) do
        if obj.type == 'scriptObject' then
            if obj.parent == clonedModel and obj.name == 'IK' then
                table.insert(scriptsToInit, obj)
            else
                if obj.parent == clonedModel and obj.customData.__jointGroup__ then
                    table.insert(scriptsToInit, obj)
                else
                    obj:remove()
                end
            end
        elseif obj.type == 'shape' then
            obj.selectInvisible = true
            obj.applyCulling = true
            obj.applyColor.diffuse = color
            obj.applyColor.transparency = transparency
        end
    end
    clonedModel:setParent(self, {keepAbsolutePose = true})
    clonedModel.modelBase = true
    clonedModel.model.notCollidable = true
    clonedModel.model.notMeasurable = true
    clonedModel.model.notDetectable = true
    clonedModel.model.notDynamic = true
    clonedModel.model.notRespondable = true
    clonedModel.collapsed = true
    for _, script in ipairs(scriptsToInit) do script.script:init() end
    restoreConfig()
    restoreIkTarget()
    local ikObj = clonedModel:getObject('./IK', {noError = true})
    if ikObj then
        local target = ikObj.script:callFunction 'getTarget'
        sim.scene.selection = {target}
    end
end

function getConfig()
    if clonedModel then
        return clonedModel.refs.jointGroup[1].script:callFunction 'getConfig'
    else
        return self.customData.config
    end
end

function setConfig(cfg)
    if clonedModel then
        return clonedModel.refs.jointGroup[1].script:callFunction('setConfig', cfg)
    end
end

function saveConfig()
    if clonedModel then
        local cfg = getConfig()
        self.customData.config = cfg
    end
end

function restoreConfig()
    if clonedModel then
        local cfg = self.customData.config
        if cfg then
            setConfig(cfg)
        end
    end
end

function saveIkTarget()
    if clonedModel then
        local ikObj = clonedModel:getObject('./IK', {noError = true})
        if ikObj then
            local target = ikObj.script:callFunction 'getTarget'
            local pose = target:getPose{relativeToObject = clonedModel}
            self.customData.ikTargetPose = pose
        end
    end
end

function restoreIkTarget(pose)
    if clonedModel then
        local ikObj = clonedModel:getObject('./IK', {noError = true})
        if ikObj then
            local target = ikObj.script:callFunction 'getTarget'
            local pose = self.customData.ikTargetPose
            if pose then
                target:setPose(pose, {relativeToObject = clonedModel})
            end
        end
    end
end

function reset()
    self.customData.config = nil
    self.customData.ikTargetPose = nil
end
