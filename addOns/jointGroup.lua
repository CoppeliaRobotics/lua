local sim = require 'sim-2'

local jointGroup = {}

function jointGroup.create(model, name, joints)
    local jointGroupScript = sim.scene:createObject{
        type = 'scriptObject',
        ['scriptObject.type'] = 'customization',
        language = 'lua',
        code = "require 'models.jointGroup_customization-3'",
        name = name,
        parent = model,
        pose = {0, 0, 0, 0, 0, 0, 1},
        layer = 0,
        ['mov.optionsFlags'] = 0,
        ['customData.__jointGroup__'] = 1,
    }
    jointGroupScript.refs.joints = joints
    return jointGroupScript
end

function jointGroup.getJointGroups(model)
    local ret = {}
    for i, obj in ipairs(model.tree) do
        if obj.customData.__jointGroup__ then
            table.insert(ret, obj)
        end
    end
    return ret
end

return jointGroup
