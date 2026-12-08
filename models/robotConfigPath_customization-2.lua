local sim = require 'sim-2'
require 'configUi'

function sysCall_init()
    self = sim.self:getObject '.'
    states = self.customData.path
    stateObj = self:getObject './State'
    state = stateObj.script:getFunctions()
    configUi = ConfigUI(
        'robotConfigPath',
        {
            showState = {
                name = 'Show state',
                type = 'bool',
                ui = {order = 10, col = 1}
            },
            stateIndex = {
                name = 'State index',
                type = 'int',
                minimum = 1,
                maximum = #states,
                ui = {order = 12, col = 2},
            },
            showTipPath = {
                name = 'Show tip path (cartesian)',
                type = 'bool',
                ui = {order = 20, col = 1, group = 2},
            },
        },
        function(config)
            if config.showState and not state:hasModelClone() then
                state:createModelClone()
            elseif not config.showState and state:hasModelClone() then
                state:removeModelClone()
            end
            if state:hasModelClone() then state:setConfig(states[config.stateIndex]) end

            local tipPathMarker = self:getObject('./tipPath', {noError = true})
            if config.showTipPath and not tipPathMarker then
                local del = not state:hasModelClone()
                tipPathMarker = sim.scene:createObject{
                    type = 'marker',
                    ['marker.type'] = 'lines',
                    name = 'tipPath',
                    itemCnt = 999999,
                    itemColor = {0, 1, 1},
                    parent = self,
                    hideFromModelBB = true,
                }
                local origCfg = nil
                if del then
                    state:createModelClone()
                else
                    origCfg = state:getConfig()
                end
                local tip = nil
                for _, obj in ipairs(self.tree) do
                    if obj.customData.ikTip then
                        tip = obj
                        break
                    end
                end
                local lastp = nil
                for i = 1, #states do
                    state:setConfig(states[i])
                    local p = tip.worldPosition
                    if lastp then
                        tipPathMarker:addItems(lastp:vertcat(p))
                    end
                    lastp = p
                end
                if del then
                    state:removeModelClone()
                else
                    state:setConfig(origCfg)
                end
            elseif not config.showTipPath and tipPathMarker then
                tipPathMarker:remove()
            end
        end
    )
end

function getPath()
    return states
end

-- for some reason, this is required to make configUi function normally:
function sysCall_nonSimulation()
end
