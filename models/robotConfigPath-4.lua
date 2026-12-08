local sim = require 'sim-2'

local robotConfigPath = {}

function robotConfigPath.create(pathMtx, parent, jointGroup)
    local pathScript = sim.scene:createObject{
        type = 'scriptObject',
        ['scriptObject.type'] = 'customization',
        code = [[require 'models.robotConfigPath_customization-2']],
        name = 'Path',
        modelBase = true,
        parent = parent,
        layer = 0,
        ['mov.optionsFlags'] = 0,
        collapsed = true,
        pose = {0, 0, 0, 0, 0, 0, 1},
        ['customData.path'] = pathMtx:totable(),
    }
    pathScript.refs.jointGroup = {jointGroup}

    local stateScript = sim.scene:createObject{
        type = 'scriptObject',
        ['scriptObject.type'] = 'customization',
        code = [[sim = require 'sim-2'
model = sim.self:getObject '::'
color = {1, 1, 0}
ik = false
require 'models.robotConfig_customization-4'
]],
        name = 'State',
        parent = pathScript,
        pose = {0, 0, 0, 0, 0, 0, 1},
        layer = 0,
        ['mov.optionsFlags'] = 0,
        collapsed = true,
    }
    stateScript.refs.jointGroup = {jointGroup}
end

return robotConfigPath
