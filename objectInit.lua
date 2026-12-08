local sim = require 'sim-2'
local sim1 = require 'sim-1'
local checkargs = require('checkargs-2')

local objInit = {}

local knownCustomClasses = {
    console = 'sim.Console',
    textEditor = 'sim.TextEditor',
    test = 'sim.Test',
}

function objInit.extractValueOrDefault(key, default, map)
    map = map or objInit.p
    local v = default
    if map[key] ~= nil then
        v = map[key]
        map[key] = nil
    end
    return v
end

local function v(intValue, booleanValue)
    if booleanValue then return intValue else return 0 end
end

function objInit.init(target, methodName, initialProperties)
    local retVal = nil
    local saved = objInit.p
    objInit.p = table.clone(initialProperties or {})
    checkargs.checkfields({funcName = methodName}, {
        {name = 'type', type = 'string'},
    }, objInit.p)
    local _type = objInit.extractValueOrDefault('type')
    if _type then
        if objInit[_type] then
            retVal = objInit[_type](methodName)
        else
            -- try custom class...
            local modName = knownCustomClasses[_type]
            if modName then require(modName) end

            local cls = nil
            for i, clsi in ipairs(sim.app.customClasses) do
                if clsi.type == _type then
                    cls = clsi
                    break
                end
            end
            assert(cls ~= nil, 'unknown type: ' .. _type)
            local targetHandle = sim.Object:tohandle(target)
            assert(targetHandle == sim.handle.app or targetHandle == sim.handle.scene, 'target can only be app or scene')
            retVal = sim.Object(cls:makeObject{appScope = (targetHandle == sim.handle.app)})
            retVal:setProperties(objInit.p)
            if retVal:getPropertyInfo('init', {noError = true}) == sim.propertytype_method then
                retVal:getMethodProperty('init')(retVal)
            end
        end
    end
    objInit.p = saved
    return retVal
end

function objInit.collection(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'override', type = 'bool', default = false},
    }, objInit.p)
    local opts = 0
    if objInit.extractValueOrDefault('override') then
        opts = 1
    end
    local retVal = sim.Object(sim1.createCollectionEx(opts))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.script(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'script.type', enum = sim.scriptType, default = 'addon'},
        {name = 'code', type = 'string', default = [[local sim = require 'sim-2'
function sysCall_init()
    print('Hello from sysCall_init')
end]]},
        {name = 'language', type = 'string', default = 'lua'},
    }, objInit.p)
    local scriptType = objInit.extractValueOrDefault('script.type')
    local code = objInit.extractValueOrDefault('code')
    local lang = objInit.extractValueOrDefault('language')
    assert(scriptType == sim.scriptType.addon, 'invalid script type.')
    local retVal = sim.Object(sim1.createNakedScript(scriptType, code, lang))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.drawingObject(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'itemType', type = 'int', default = sim1.drawing_spherepts},
        {name = 'cyclic', type = 'bool', nullable = true},
        {name = 'local', type = 'bool', nullable = true},
        {name = 'paint', type = 'bool', nullable = true},
        {name = 'overlay', type = 'bool', nullable = true},
        {name = 'itemSize', type = 'float', default = 0.005},
        {name = 'duplicateTolerance', type = 'float', default = 0.0},
        {name = 'parentObject', type = 'handle', nullable = true},
        {name = 'itemCnt', type = 'int', default = 0},
        {name = 'color', type = 'color', default = sim.Color:rgb(1.0, 1.0, 0.0)},
    }, objInit.p)
    local itemType = objInit.extractValueOrDefault('itemType')
    if objInit.extractValueOrDefault('cyclic') then
        itemType = itemType | sim1.drawing_cyclic
    end
    if objInit.extractValueOrDefault('local') then
        itemType = itemType | sim1.drawing_local
    end
    if objInit.extractValueOrDefault('paint') then
        itemType = itemType | sim1.drawing_painttag
    end
    if objInit.extractValueOrDefault('overlay') then
        itemType = itemType | sim1.drawing_overlay
    end
    local size = objInit.extractValueOrDefault('itemSize')
    local duplicateTol = objInit.extractValueOrDefault('duplicateTolerance')
    local parentObject = objInit.extractValueOrDefault('parentObject', -1)
    if parentObject ~= -1 then
        parentObject = parentObject.handle
    end
    local cnt = objInit.extractValueOrDefault('itemCnt')
    local col = objInit.extractValueOrDefault('color')
    local retVal = sim.Object(sim1.createDrawingObject(itemType, size, duplicateTol, parentObject, cnt, col:data()))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.marker(methodName)
    local simEigen = require 'simEigen'
    checkargs.checkfields({funcName = methodName}, {
        {name = 'marker.type', type = 'string', default = 'spheres'},
        {name = 'cyclic', type = 'bool', nullable = true},
        {name = 'local', type = 'bool', nullable = true},
        {name = 'overlay', type = 'bool', nullable = true},
        {name = 'notShaded', type = 'bool', nullable = true},
        {name = 'itemSize', type = 'vector3', default = simEigen.Vector({0.005, 0.005, 0.005})},
        {name = 'itemColor', type = 'color', default = sim.Color:rgb(1.0, 1.0, 0.0)},
        {name = 'duplicateTolerance', type = 'float', default = 0.0},
        {name = 'itemCnt', type = 'int', default = 0},
    }, objInit.p)
    local itemType = objInit.extractValueOrDefault('marker.type')
    local options = 0
    if objInit.extractValueOrDefault('cyclic') then
        options = options | sim.markerOptions.cyclic
    end
    if objInit.extractValueOrDefault('local') then
        options = options | sim.markerOptions['local']
    end
    if objInit.extractValueOrDefault('overlay') then
        options = options | sim.markerOptions.overlay
    end
    local notShaded = objInit.extractValueOrDefault('notShaded')
    local size = objInit.extractValueOrDefault('itemSize')
    local col = objInit.extractValueOrDefault('itemColor')
    local duplicateTol = objInit.extractValueOrDefault('duplicateTolerance')
    local cnt = objInit.extractValueOrDefault('itemCnt')
    local vertices, indices, normals
    if itemType == 'tubes' then
        itemType = 'cylinders'
        options = options | sim.markerOptions.tube
    elseif itemType == 'axes' then
        itemType = 'lines'
        options = options | sim.markerOptions.axis
        if cnt ~= 0 then
            cnt = cnt * 3
        end
    end
    itemType = sim.markerType[itemType]
    if notShaded == nil then
        if itemType == sim.markerType.points or itemType == sim.markerType.lines or itemType == sim.markerType.triangles then
            options = options | sim.markerOptions.notShaded
        end
    end
    assert(itemType ~= nil, 'invalid marker type.')
    if itemType == sim.markerType.custom then
        local mesh = objInit.extractValueOrDefault('mesh')
        if type(mesh) ~= 'table' then
            mesh = {}
        else
            mesh = {vertices = mesh.vertices, indices = mesh.indices, normals = mesh.normals} -- meshe could be a mesh object too!
        end
        if simEigen.Matrix:ismatrix(mesh.vertices) and mesh.vertices:rows() == 3 then
            mesh.vertices = mesh.vertices:data(simEigen.dataOrder.columnMajor)
        end
        if type(mesh.vertices) ~= 'table' or type(mesh.indices) ~= 'table' then
            mesh.vertices = nil
            mesh.indices = nil
            mesh.normals = nil
        else
            if simEigen.Matrix:ismatrix(mesh.normals) and mesh.normals:rows() == 3 then
                mesh.normals = mesh.normals:data(simEigen.dataOrder.columnMajor)
            end
            if type(mesh.normals) ~= 'table' then
                mesh.normals = nil
            end
        end
        vertices = mesh.vertices
        indices = mesh.indices
        normals = mesh.normals
    end
    objInit.p.mesh = nil
    local retVal = sim.Object(sim1.createMarker(itemType, col:data(), size:data(), cnt, options, duplicateTol, vertices, indices, normals))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.dummy(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'size', type = 'float', default = 0.01},
    }, objInit.p)
    local retVal = sim.Object(sim1.createDummy(objInit.extractValueOrDefault('size')))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.customSceneObject(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'size', type = 'float', default = 0.04},
    }, objInit.p)
    local retVal = sim.Object(callMethod(sim.scene, 'createCustomSceneObject'))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.forceSensor(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'size', type = 'float', default = 0.01},
        {name = 'dynamics.filter', type = 'int', default = 0},
        {name = 'dynamics.filterSampleSize', type = 'int', default = 1},
        {name = 'dynamics.consecutiveViolationsToTrigger', type = 'int', default = 1},
        {name = 'dynamics.forceThreshold', type = 'float', default = 5.0},
        {name = 'dynamics.torqueThreshold', type = 'float', default = 5.0},
    }, objInit.p)
    local options = 0
    if objInit.p.forceThreshold then options = options + 1 end
    if objInit.p.torqueThreshold then options = options + 2 end
    local intParams = table.rep(0, 5)
    intParams[1] = objInit.extractValueOrDefault('dynamics.filter')
    intParams[2] = objInit.extractValueOrDefault('dynamics.filterSampleSize')
    intParams[3] = objInit.extractValueOrDefault('dynamics.consecutiveViolationsToTrigger')
    local floatParams = table.rep(0., 5)
    floatParams[1] = objInit.extractValueOrDefault('size')
    floatParams[2] = objInit.extractValueOrDefault('dynamics.forceThreshold')
    floatParams[3] = objInit.extractValueOrDefault('dynamics.torqueThreshold')
    local retVal = sim.Object(sim1.createForceSensor(options, intParams, floatParams))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.joint(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'joint.type', enum = sim.jointType, default = 'revolute'},
        {name = 'mode', type = 'int', default = sim.jointMode.dynamic},
        {name = 'length', type = 'float', default = 0.15},
        {name = 'diameter', type = 'float', default = 0.02},
        {name = 'bounds', type = 'table', item_type = 'float', size = "0..2", nullable = true},
        {name = 'screwLead', type = 'float', nullable = true},
        {name = 'dynamics.ctrlMode', type = 'int', nullable = true},
    }, objInit.p)
    local jointType = objInit.extractValueOrDefault('joint.type')
    local jointMode = objInit.extractValueOrDefault('mode')
    local jointSize = {
        objInit.extractValueOrDefault('length'),
        objInit.extractValueOrDefault('diameter'),
    }
    local retVal = sim.Object(sim1.createJoint(jointType, jointMode, 0, jointSize))
    local bounds = objInit.extractValueOrDefault('bounds')
    if bounds then
        retVal.bounds = bounds
    end
    local screwLead = objInit.extractValueOrDefault('screwLead')
    if screwLead then
        retVal.screwLead = screwLead
    end
    local dynCtrlMode = objInit.extractValueOrDefault('dynamics.ctrlMode')
    if dynCtrlMode then
        retVal.dynamics.ctrlMode = dynCtrlMode
    end
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.ocTree(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'voxelSize', type = 'float', default = 0.01},
        {name = 'pointSize', type = 'int', default = 1},
        {name = 'showPoints', type = 'bool', default = false},
    }, objInit.p)
    local voxelSize = objInit.extractValueOrDefault('voxelSize')
    local pointSize = objInit.extractValueOrDefault('pointSize')
    local options = 0
        + v(1, objInit.extractValueOrDefault('showPoints'))
    local retVal = sim.Object(sim1.createOctree(voxelSize, options, pointSize))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.path(methodName)
    local simEigen = require 'simEigen'
    checkargs.checkfields({funcName = methodName}, {
        {name = 'ctrlPts', type = 'matrix', rows = 7, default = simEigen.Matrix(2, 7, {-0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0}).T},
        {name = 'hiddenDuringSim', type = 'bool', default = false},
        {name = 'closed', type = 'bool', default = false},
        {name = 'orientationMetric', type = 'float', default = 0.5},
        {name = 'forwardAndUpAxes', type = 'string', default = 'xz'},
        {name = 'upVector', type = 'vector', size = 3, nullable = true},
    }, objInit.p)

    local ctrlPts = objInit.extractValueOrDefault('ctrlPts')

    objInit.p.ctrlPoints = objInit.p.ctrlPoints or {}
    checkargs.checkfields({funcName = methodName}, {
        {name = 'pointType', enum = {none = 0, sphere = 1, cube = 2}, default = 0},
        {name = 'lineType', enum = {none = 0, line = 1, tube = 2}, default = 1},
        {name = 'lineColor', type = 'color', default = sim.Color'#00ffa0'},
        {name = 'showAxes', type = 'bool', default = false},
        {name = 'duplicateThreshold', type = 'float', default = 0.01},
        {name = 'linearityTolerance', type = 'float', default = 0.01},
    }, objInit.p.ctrlPoints)

    objInit.p.pathPoints = objInit.p.pathPoints or {}
    checkargs.checkfields({funcName = methodName}, {
        {name = 'pointType', enum = {none = 0, sphere = 1, cube = 2}, default = 0},
        {name = 'lineType', enum = {none = 0, line = 1, tube = 2}, default = 1},
        {name = 'lineColor', type = 'color', default = sim.Color'#00dd00'},
        {name = 'showAxes', type = 'bool', default = false},
        {name = 'type', enum = {linear = 0, quadraticBezier = 1}, default = 1},
        {name = 'bezierSmoothing', type = 'float', default = 1.0},
        {name = 'samplingDistance', type = 'float', default = 0.05},
    }, objInit.p.pathPoints)

    objInit.p.extrusion = objInit.p.extrusion or {}
    checkargs.checkfields({funcName = methodName}, {
        {name = 'section', type = 'matrix', rows = 2, nullable = true},
        {name = 'color', type = 'color', default = sim.Color'#ffffff'},
        {name = 'selectable', type = 'bool', default = false},
        {name = 'axis', type = 'int', default = 0},
        {name = 'upVector', type = 'vector', size = 3, default = simEigen.Vector({0.0, 0.0, 1.0})},
    }, objInit.p.extrusion)

    objInit.p.dummy = objInit.p.dummy or {}
    checkargs.checkfields({funcName = methodName}, {
        {name = 'size', type = 'float', default = 0.01},
        {name = 'color', type = 'color', default = sim.Color'#00ccff'},
        {name = 'visible', type = 'bool', default = true},
    }, objInit.p.dummy)


    local code = [[pathModel = require'models/path-2'

function sysCall_init()
    local sim = require'sim-2'
    local opt = {}
    opt.closed = false
    opt.hiddenDuringSim = false
    opt.orientationMetric = 0.5
    opt.forwardAndUpAxes = 'xz'
    opt.upVector = nil -- {0.0, 0.0, 1.0}
    opt.ctrlPoints = {}
    opt.ctrlPoints.pointType = 'none'
    opt.ctrlPoints.lineType = 'line'
    opt.ctrlPoints.lineColor = sim.Color'#00ffa0'
    opt.ctrlPoints.showAxes = false
    opt.ctrlPoints.duplicateThreshold = 0.01
    opt.ctrlPoints.linearityTolerance = 0.01
    opt.pathPoints = {}
    opt.pathPoints.pointType = 'none'
    opt.pathPoints.lineType = 'line'
    opt.pathPoints.lineColor = sim.Color'#00dd00'
    opt.pathPoints.showAxes = false
    opt.pathPoints.type = 'quadraticBezier'
    opt.pathPoints.bezierSmoothing = 1.0
    opt.pathPoints.samplingDistance = 0.05
    opt.extrusion = {}
    opt.extrusion.section = nil --{0.02,-0.02,0.02,0.02,-0.02,0.02,-0.02,-0.02,0.02,-0.02}
    opt.extrusion.color = sim.Color'#ffffff'
    opt.extrusion.selectable = false
    opt.extrusion.upVector = nil
    opt.dummy = {}
    opt.dummy.size = 0.01
    opt.dummy.color = sim.Color'#00ccff'
    opt.dummy.visible = true
    -- pathModel.update(opt)
end]]

    setYieldAllowed(false)
    local retVal = objInit.init(sim.handle.scene, methodName, {type = 'scriptObject', ['scriptObject.type'] = 'customization', code = code})
    retVal.name = 'path'
    retVal.size = 0.025
    retVal.color.diffuse = sim.Color'#00ffff'
    retVal.layer = 4
    for i = 1, ctrlPts:cols() do
        local dummy = objInit.init(sim.handle.scene, methodName, {type = 'dummy'})
        dummy.name = 'ctrlPt'
        dummy.customData.ctrlPtInfo = sim.app:pack({index = i})
        dummy:setParent(retVal)
        dummy.pose = ctrlPts:block(1, i, -1, 1):data()
    end
    retVal.model.propertyFlags = (retVal.model.propertyFlags | sim1.modelproperty_not_model) - sim1.modelproperty_not_model
    retVal.objectPropertyFlags = retVal.objectPropertyFlags | sim1.objectproperty_collapsed
    retVal.customData.pathCreationInfo = sim.app:pack(objInit.p)
    retVal.script:init()
    setYieldAllowed(true)
    --retVal:setProperties(objInit.p)
    return retVal
end

function objInit.scriptObject(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'scriptObject.type', enum = sim.scriptType, default = 'simulation'},
        {name = 'code', type = 'string', default = ''},
        {name = 'language', type = 'string', default = 'lua'},
        {name = 'scriptDisabled', type = 'bool', default = false},
    }, objInit.p)
    local scriptType = objInit.extractValueOrDefault('scriptObject.type')
    assert(scriptType == sim.scriptType.simulation or scriptType == sim.scriptType.customization, 'invalid script type.')
    local scriptText = objInit.extractValueOrDefault('code')
    local options = 0
        + v(1, objInit.extractValueOrDefault('scriptDisabled'))
    local lang = objInit.extractValueOrDefault('language')
    local retVal = sim.Object(sim1.createScript(scriptType, scriptText, options, lang))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.pointCloud(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'cellSize', type = 'float', default = 0.02},
        {name = 'maxPointsInCell', type = 'int', default = 20},
        {name = 'pointSize', type = 'int', default = 2},
    }, objInit.p)
    local maxVoxelSize = objInit.extractValueOrDefault('cellSize')
    local maxPtCntPerVoxel = objInit.extractValueOrDefault('maxPointsInCell')
    local options = 0
    local pointSize = objInit.extractValueOrDefault('pointSize')
    local retVal = sim.Object(sim1.createPointCloud(maxVoxelSize, maxPtCntPerVoxel, options, pointSize))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.proximitySensor(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'proximitySensor.type', enum = sim.proximitySensorType, default = 'cone'},
        {name = 'explicitHandling', type = 'bool', default = false},
        {name = 'showVolume', type = 'bool', default = true},
        {name = 'frontFaceDetection', type = 'bool', default = true},
        {name = 'backFaceDetection', type = 'bool', default = true},
        {name = 'exactMode', type = 'bool', default = true},
        {name = 'randomizedDetection', type = 'bool', default = false},
        {name = 'volume.faces', type = 'table', item_type = 'int', size = 2, default = {32, 1}},
        {name = 'volume.subdivisions', type = 'table', item_type = 'int', size = 2, default = {1, 16}},
        {name = 'volume.offset', type = 'float', default = 0.0},
        {name = 'volume.range', type = 'float', default = 0.2},
        {name = 'volume.angle', type = 'float', default = 90.0 * math.pi / 180.0},
        {name = 'pointSize', type = 'float', default = 0.005},
        {name = 'angleThreshold', type = 'float', nullable = true},
        {name = 'closeThreshold', type = 'float', nullable = true},
        {name = 'volume.xSize', type = 'table', item_type = 'float', size = 2, default = {0.2, 0.4}},
        {name = 'volume.ySize', type = 'table', item_type = 'float', size = 2, default = {0.1, 0.2}},
        {name = 'volume.radius', type = 'table', item_type = 'float', size = 2, default = {0.1, 0.2}},
    }, objInit.p)
    local sensorType = objInit.extractValueOrDefault('proximitySensor.type')
    local options = 0
        + v(1, objInit.extractValueOrDefault('explicitHandling'))
        + v(2, false) -- deprecated, set to 0
        + v(4, not objInit.extractValueOrDefault('showVolume'))
        + v(8, not objInit.extractValueOrDefault('frontFaceDetection'))
        + v(16, not objInit.extractValueOrDefault('backFaceDetection'))
        + v(32, not objInit.extractValueOrDefault('exactMode'))
        + v(512, objInit.extractValueOrDefault('randomizedDetection'))
    local intParams = table.rep(0, 8)
    local volume_faces = objInit.extractValueOrDefault('volume.faces')
    intParams[1] = volume_faces[1]
    intParams[2] = volume_faces[2]
    local volume_subdivisions = objInit.extractValueOrDefault('volume.subdivisions')
    intParams[3] = volume_subdivisions[1]
    intParams[4] = volume_subdivisions[2]
    intParams[5] = 1
    intParams[6] = 1
    local floatParams = table.rep(0., 15)
    floatParams[1] = objInit.extractValueOrDefault('volume.offset')
    floatParams[2] = objInit.extractValueOrDefault('volume.range')
    local xSize = objInit.extractValueOrDefault('volume.xSize')
    local ySize = objInit.extractValueOrDefault('volume.ySize')
    floatParams[3] =  xSize[1]
    floatParams[4] =  ySize[1]
    floatParams[5] =  xSize[2]
    floatParams[6] =  ySize[2]
    local radius = objInit.extractValueOrDefault('volume.radius')
    floatParams[8] = radius[1]
    floatParams[9] = radius[2]
    floatParams[10] = objInit.extractValueOrDefault('volume.angle')
    floatParams[11] = objInit.extractValueOrDefault('angleThreshold', nil)
    if floatParams[11] then
        options = options + 64
    else
        floatParams[11] = 0.0
    end
    floatParams[12] = objInit.extractValueOrDefault('closeThreshold', nil)
    if floatParams[12] then
        options = options + 256
    else
        floatParams[12] = 0.0
    end
    floatParams[13] = objInit.extractValueOrDefault('pointSize')
    local retVal = sim.Object(sim1.createProximitySensor(sensorType, 16, options, intParams, floatParams))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.visionSensor(methodName)
    checkargs.checkfields({funcName = methodName}, {
        {name = 'explicitHandling', type = 'bool', default = false},
        {name = 'showFrustum', type = 'bool', default = false},
        {name = 'useExtImage', type = 'bool', default = false},
        {name = 'resolution', type = 'table', item_type = 'int', size = 2, default = {256, 256}},
        {name = 'clippingPlanes', type = 'table', item_type = 'float', size = 2, default = {0.01, 10.0}},
        {name = 'size', type = 'float', default = 0.01},
        {name = 'viewAngle', type = 'float', nullable = true},
        {name = 'viewSize', type = 'float', nullable = true},
        {name = 'backgroundColor', type = 'color', nullable = true},
    }, objInit.p)
    local viewAngle = objInit.extractValueOrDefault('viewAngle')
    local viewSize = objInit.extractValueOrDefault('viewSize')
    local perspective = true
    if viewAngle or viewSize == nil then
        if viewAngle == nil then
            viewAngle = 60.0 * math.pi / 180.0
        end
    else
        perspective = false;
    end
    local bgCol = objInit.extractValueOrDefault('backgroundColor')
    local options = 0
        + v(1, objInit.extractValueOrDefault('explicitHandling'))
        + v(2, perspective)
        + v(4, objInit.extractValueOrDefault('showFrustum'))
        -- bit 3 set (8): reserved. Set to 0
        + v(16, objInit.extractValueOrDefault('useExtImage'))
        + v(128, bgCol)
    local intParams = table.rep(0, 4)
    local res = objInit.extractValueOrDefault('resolution')
    intParams[1] = res[1]
    intParams[2] = res[2]
    local clipPlanes = objInit.extractValueOrDefault('clippingPlanes')
    local floatParams = table.rep(0., 11)
    floatParams[1] = clipPlanes[1]
    floatParams[2] = clipPlanes[2]
    if (options & 2) > 0 then
        floatParams[3] = viewAngle
    else
        floatParams[3] = viewSize
    end
    floatParams[4] = objInit.extractValueOrDefault('size')
    if bgCol then
        bgCol = bgCol:data()
        floatParams[7] = bgCol[1]
        floatParams[8] = bgCol[2]
        floatParams[9] = bgCol[3]
    end
    local retVal = sim.Object(sim1.createVisionSensor(options, intParams, floatParams))
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.camera(methodName)
    local retVal = callMethod(sim.scene, 'createCamera', objInit.p)
    objInit.p.clippingPlanes = nil
    objInit.p.viewAngle = nil
    objInit.p.viewSize = nil
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.light(methodName)
    local retVal = callMethod(sim.scene, 'createLight', objInit.p)
    objInit.p['light.type'] = nil
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.graph(methodName)
    local retVal = callMethod(sim.scene, 'createGraph', objInit.p)
    objInit.p.backgroundColor = nil
    objInit.p.foregroundColor = nil
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

function objInit.shape(methodName)
    local simEigen = require 'simEigen'
    local retVal = nil
    local hasShadingAngle = objInit.p.shadingAngle
    local hasCulling = objInit.p.culling
    local hasShowEdges = objInit.p.showEdges
    local hasColorDiffuse = objInit.p['color.diffuse']
    local hasColorSpecular = objInit.p['color.specular']
    local hasColorEmission = objInit.p['color.emission']

    checkargs.checkfields({funcName = methodName}, {
        {name = 'mesh', type = 'table', nullable = true},
        {name = 'heightField', type = 'table', nullable = true},
        {name = 'plane', type = 'table', nullable = true},
        {name = 'disc', type = 'table', nullable = true},
        {name = 'cuboid', type = 'table', nullable = true},
        {name = 'spheroid', type = 'table', nullable = true},
        {name = 'cylinder', type = 'table', nullable = true},
        {name = 'cone', type = 'table', nullable = true},
        {name = 'capsule', type = 'table', nullable = true},
        {name = 'text', type = 'table', nullable = true},
        {name = 'dynamics.dynamic', type = 'bool', default = false},
        {name = 'shadingAngle', type = 'float', default = 0.0},
        {name = 'culling', type = 'bool', default = false},
        {name = 'showEdges', type = 'bool', default = false},
        {name = 'color.diffuse', type = 'color', default = sim.Color:rgb(1.0, 1.0, 1.0)},
        {name = 'color.specular', type = 'color', default = sim.Color:rgb(0.2, 0.2, 0.2)},
        {name = 'color.emission', type = 'color', default = sim.Color:rgb(0.0, 0.0, 0.0)},
    }, objInit.p)
    local diffuse = objInit.extractValueOrDefault('color.diffuse', {}, objInit.p)
    local specular = objInit.extractValueOrDefault('color.specular', {}, objInit.p)
    local emission = objInit.extractValueOrDefault('color.emission', {}, objInit.p)
    local shadingAngle = objInit.extractValueOrDefault('shadingAngle', 0.0, objInit.p)
    local culling = objInit.extractValueOrDefault('culling', false, objInit.p)
    local showEdges = objInit.extractValueOrDefault('showEdges', false, objInit.p)
    if objInit.p.mesh then
        if objInit.p.mesh.handle then
            -- We have a mesh object
            local m = {}
            m.vertices = objInit.p.mesh.vertices
            m.indices = objInit.p.mesh.indices
            m.normals = objInit.p.mesh.normals
            m.shadingAngle = objInit.p.mesh.shadingAngle
            m.culling = objInit.p.mesh.culling
            m.showEdges = objInit.p.mesh.showEdges
            m['color.diffuse'] = objInit.p.mesh['color.diffuse']
            m['color.specular'] = objInit.p.mesh['color.specular']
            m['color.emission'] = objInit.p.mesh['color.emission']
            if objInit.p.mesh.texture and objInit.p.mesh.texture.textureData and #objInit.p.mesh.texture.textureData.image > 0 then
                m.texture = {}
                m.texture.image = objInit.p.mesh.texture.textureData.image
                m.texture.resolution = objInit.p.mesh.texture.textureData.resolution
                m.texture.coordinates = objInit.p.mesh.textureCoordinates
                m.texture.interpolate = objInit.p.mesh.texture.interpolate
                m.texture.repeatU = objInit.p.mesh.texture.repeatU
                m.texture.repeatV = objInit.p.mesh.texture.repeatV
            end
            objInit.p.mesh = m
        end
        checkargs.checkfields({funcName = methodName .. ' (mesh field)'}, {
            {name = 'vertices', type = 'matrix', rows = 3, default = simEigen.Matrix(3, 3, {0.0, 0.0, 0.005, 0.1, 0.0, 0.005, 0.2, 0.1, 0.005}).T},
            {name = 'indices', type = 'table', item_type = 'int', size = '3..*', default = {0, 1, 2}},
            {name = 'boundingBoxQuaternion', type = 'quaternion', nullable = true},
            {name = 'frameOrigin', type = 'pose', nullable = true},
            {name = 'shadingAngle', type = 'float', default = 0.0}, -- possibly shadowed with value further up in the data struct
            {name = 'culling', type = 'bool', default = false}, -- possibly shadowed with value further up in the data struct
            {name = 'showEdges', type = 'bool', default = false}, -- possibly shadowed with value further up in the data struct
            {name = 'color.diffuse', type = 'color', default = sim.Color:rgb(1.0, 1.0, 1.0)}, -- possibly shadowed with value further up in the data struct
            {name = 'color.specular', type = 'color', default = sim.Color:rgb(0.2, 0.2, 0.2)}, -- possibly shadowed with value further up in the data struct
            {name = 'color.emission', type = 'color', default = sim.Color:rgb(0.0, 0.0, 0.0)}, -- possibly shadowed with value further up in the data struct
        }, objInit.p.mesh)
        checkargs.checkfields({funcName = methodName .. ' (mesh field)'}, {
            {name = 'normals', type = 'matrix', rows = 3, cols = objInit.p.mesh.vertices:cols(), nullable = true},
        }, objInit.p.mesh)
        local texture_interpolate = true
        local texture_decal = false
        local texture_horizFlip = false
        local texture_vertFlip = false
        local texture_repeatU = false
        local texture_repeatV = false
        local texture_scalingUV = nil
        local texture_res = nil
        local texture_coord = nil
        local texture_img = nil
        if type(objInit.p.mesh.texture) == 'table' then
            checkargs.checkfields({funcName = methodName .. ' (mesh.texture field)'}, {
                {name = 'interpolate', type = 'bool', default = true},
                {name = 'decal', type = 'bool', default = false},
                {name = 'flipH', type = 'bool', default = false},
                {name = 'flipV', type = 'bool', default = false},
                {name = 'repeatU', type = 'bool', default = false},
                {name = 'repeatV', type = 'bool', default = false},
                {name = 'scalingUV', type = 'table', item_type = 'float', default = {1.0, 1.0}},
                {name = 'resolution', type = 'table', item_type = 'int', size = 2},
                {name = 'image', type = 'buffer', nullable = true},
                {name = 'coordinates', type = 'matrix', rows = 2, cols = objInit.p.mesh.vertices:cols(), nullable = true},
            }, objInit.p.mesh.texture)

            texture_interpolate = objInit.extractValueOrDefault('interpolate', true, objInit.p.mesh.texture)
            texture_decal = objInit.extractValueOrDefault('decal', false, objInit.p.mesh.texture)
            texture_horizFlip = objInit.extractValueOrDefault('flipH', false, objInit.p.mesh.texture)
            texture_vertFlip = objInit.extractValueOrDefault('flipV', false, objInit.p.mesh.texture)
            texture_repeatU = objInit.extractValueOrDefault('repeatU', false, objInit.p.mesh.texture)
            texture_repeatV = objInit.extractValueOrDefault('repeatV', false, objInit.p.mesh.texture)
            texture_scalingUV = objInit.extractValueOrDefault('scalingUV', nil, objInit.p.mesh.texture)
            texture_res = objInit.extractValueOrDefault('resolution', nil, objInit.p.mesh.texture)
            texture_coord = objInit.extractValueOrDefault('coordinates', nil, objInit.p.mesh.texture)
            texture_img = objInit.extractValueOrDefault('image', nil, objInit.p.mesh.texture)
        end
        local vertices = objInit.extractValueOrDefault('vertices', nil, objInit.p.mesh)
        local indices = objInit.extractValueOrDefault('indices', nil, objInit.p.mesh)
        local normals = objInit.extractValueOrDefault('normals', nil, objInit.p.mesh)
        local options = 0
        if not hasCulling then
            culling = objInit.extractValueOrDefault('culling', false, objInit.p.mesh)
        end
        if culling then
            options = options + 1
        end
        if not hasShowEdges then
            showEdges = objInit.extractValueOrDefault('showEdges', false, objInit.p.mesh)
        end
        if showEdges then
            options = options + 2
        end
        if texture_coord then
            options = options | 128 -- do not simplify/modify vertices/indices
        end
        if not hasShadingAngle then
            shadingAngle = objInit.extractValueOrDefault('shadingAngle', 0.0, objInit.p.mesh)
        end
        if not hasColorDiffuse then
            diffuse = objInit.extractValueOrDefault('color.diffuse', {}, objInit.p.mesh)
            print(diffuse)
        end
        if not hasColorSpecular then
            specular = objInit.extractValueOrDefault('color.specular', {}, objInit.p.mesh)
        end
        if not hasColorEmission then
            emission = objInit.extractValueOrDefault('color.emission', {}, objInit.p.mesh)
        end
        if normals then
            normals = normals:data(simEigen.dataOrder.columnMajor)
        end
        if texture_coord then
            texture_coord = texture_coord:data(simEigen.dataOrder.columnMajor)
        end
        retVal = sim.Object(sim1.createShape(options + 256, shadingAngle, vertices:data(simEigen.dataOrder.columnMajor), indices, normals)) -- 256: mesh data is per-vertex!
        if texture_img then
            retVal.meshes[1]:setTexture(texture_img, texture_res, {coordinates = texture_coord, interpolate = texture_interpolate, decal = texture_decal, flipH = texture_horizFlip, flipV = texture_vertFlip, repeatU = texture_repeatU, repeatV = texture_repeatV, scalingUV = texture_scalingUV})
        end
        local bbQuat = objInit.extractValueOrDefault('boundingBoxQuaternion', nil, objInit.p.mesh)
        if bbQuat then
            retVal:alignBoundingBox(bbQuat)
        else
            retVal:alignBoundingBox({0.0, 0.0, 0.0, 0.0}) -- to encompass shape closest
        end
        local frameOrigin = objInit.extractValueOrDefault('frameOrigin', nil, objInit.p.mesh)
        if frameOrigin then
            retVal:relocateFrame(frameOrigin)
        else
            retVal:relocateFrame({0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0}) -- to center of shape's BB
        end
        objInit.p.mesh = nil
    elseif objInit.p.heightField then
        checkargs.checkfields({funcName = methodName .. ' (heightField field)'}, {
            {name = 'heights', type = 'matrix', default = simEigen.Matrix(3, 3, {0.0, 0.05, 0.025, 0.03, 0.06, 0.08, 0.01, 0.01, 0.01})},
            {name = 'cellSize', type = 'float', default = 0.5},
            {name = 'rawMesh', type = 'bool', default = false},
        }, objInit.p.heightField)
        local options = v(4, objInit.extractValueOrDefault('rawMesh', false, objInit.p.heightField))
        if culling then
            options = options + 1
        end
        if showEdges then
            options = options + 2
        end
        local heights = objInit.extractValueOrDefault('heights', nil, objInit.p.heightField)
        local cellSize = objInit.extractValueOrDefault('cellSize', nil, objInit.p.heightField)
        retVal = sim.Object(sim1.createHeightfieldShape(options, shadingAngle, heights:cols(), heights:rows(), cellSize * (heights:cols() - 1), heights:data()))
        objInit.p.heightField = nil
    elseif objInit.p.string then
        checkargs.checkfields({funcName = methodName .. ' (text field)'}, {
            {name = 'text', type = 'string', default = 'hello'},
            {name = 'height', type = 'float', default = 0.5},
            {name = 'center', type = 'bool', default = true},
        }, objInit.p.string)
        local text = objInit.extractValueOrDefault('text', nil, objInit.p.string)
        local height = objInit.extractValueOrDefault('height', nil, objInit.p.string)
        local center = objInit.extractValueOrDefault('center', nil, objInit.p.string)
        local textUtils = require('textUtils')
        retVal = sim.Object(textUtils.generateTextShape(text, nil, height, center, nil, nil, true))
        retVal.applyCulling = culling
        objInit.p.string = nil
    else
        local pt, size, open
        local ff
        if objInit.p.plane then
            ff = objInit.p.plane
            objInit.p.plane = nil
            checkargs.checkfields({funcName = methodName .. ' (plane field)'}, {
                {name = 'size', type = 'table', item_type = 'float', size = 2, default = {0.1, 0.1}},
            }, ff)
            pt = sim1.primitiveshape_plane
            local s = objInit.extractValueOrDefault('size', nil, ff)
            size = {s[1], s[2], 0.0}
        elseif objInit.p.disc then
            ff = objInit.p.disc
            objInit.p.disc = nil
            checkargs.checkfields({funcName = methodName .. ' (disc field)'}, {
                {name = 'radius', type = 'float', default = 0.05},
            }, ff)
            pt = sim1.primitiveshape_disc
            local r = objInit.extractValueOrDefault('radius', nil, ff)
            size = {r * 2.0, r * 2.0, 0.0}
        elseif objInit.p.sphere then
            ff = objInit.p.sphere
            objInit.p.sphere = nil
            checkargs.checkfields({funcName = methodName .. ' (sphere field)'}, {
                {name = 'radius', type = 'float', default = 0.05},
            }, ff)
            pt = sim1.primitiveshape_spheroid
            local r = objInit.extractValueOrDefault('radius', nil, ff)
            size = {r * 2.0, r * 2.0, r * 2.0}
        elseif objInit.p.cylinder then
            ff = objInit.p.cylinder
            objInit.p.cylinder = nil
            checkargs.checkfields({funcName = methodName .. ' (cylinder field)'}, {
                {name = 'radius', type = 'float', default = 0.05},
                {name = 'length', type = 'float', default = 0.1},
                {name = 'open', type = 'bool', default = false},
            }, ff)
            pt = sim1.primitiveshape_cylinder
            local r = objInit.extractValueOrDefault('radius', nil, ff)
            local l = objInit.extractValueOrDefault('length', nil, ff)
            size = {r * 2.0, r * 2.0, l}
            open = objInit.extractValueOrDefault('open', nil, ff)
        elseif objInit.p.cone then
            ff = objInit.p.cone
            objInit.p.cone = nil
            checkargs.checkfields({funcName = methodName .. ' (cone field)'}, {
                {name = 'radius', type = 'float', default = 0.05},
                {name = 'height', type = 'float', default = 0.1},
                {name = 'open', type = 'bool', default = false},
            }, ff)
            pt = sim1.primitiveshape_cone
            local r = objInit.extractValueOrDefault('radius', nil, ff)
            local l = objInit.extractValueOrDefault('height', nil, ff)
            size = {r * 2.0, r * 2.0, l}
            open = objInit.extractValueOrDefault('open', nil, ff)
        elseif objInit.p.capsule then
            ff = objInit.p.capsule
            objInit.p.capsule = nil
            checkargs.checkfields({funcName = methodName .. ' (capsule field)'}, {
                {name = 'radius', type = 'float', default = 0.05},
                {name = 'length', type = 'float', default = 0.2},
            }, ff)
            pt = sim1.primitiveshape_capsule
            local r = objInit.extractValueOrDefault('radius', nil, ff)
            local l = objInit.extractValueOrDefault('length', nil, ff)
            size = {r * 2.0, r * 2.0, math.max(l, r * 2.0)}
        else
            if objInit.p.cube == nil then
                objInit.p.cube = {}
            end
            ff = objInit.p.cube
            objInit.p.cube = nil
            checkargs.checkfields({funcName = methodName .. ' (cube field)'}, {
                {name = 'size', type = 'table', item_type = 'float', size = 3, default = {0.1, 0.1, 0.1}},
            }, ff)
            pt = sim1.primitiveshape_cuboid
            size = objInit.extractValueOrDefault('size', nil, ff)
        end
        local options = 2
            + v(4, open)
            + v(8, objInit.extractValueOrDefault('rawMesh', false, ff))
        if culling then
            options = options + 1
        end
        retVal = sim.Object(sim1.createPrimitiveShape(pt, size, options))
        retVal.applyShadingAngle = shadingAngle
    end
    if retVal.dynamics == nil then
        retVal.dynamics = {}
    end
    retVal.dynamics.dynamic = objInit.extractValueOrDefault('dynamics.dynamic', false)
    retVal.applyShowEdges = showEdges
    retVal.applyColor.diffuse = diffuse
    retVal.applyColor.specular = specular
    retVal.applyColor.emission = emission
    local ok, err = pcall(retVal.setProperties, retVal, objInit.p)
    if not ok then
        sim.app:logWarn(tostring(err))
    end
    return retVal
end

return objInit
