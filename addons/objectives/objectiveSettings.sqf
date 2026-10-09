private _logic = _this select 0;

// Fetch values safely with default fallbacks
private _radius        = _logic getVariable ["_RadiusObjectivePoint", 100];
private _captureTime   = _logic getVariable ["_CaptureTime", 60];
private _widthObjCtr   = _logic getVariable ["_WidthObjectiveCentre", 7];
private _widthCtr      = _logic getVariable ["_WidthCentre", 9];
private _depthCtr      = _logic getVariable ["_DepthCentre", 4];
private _widthFlank    = _logic getVariable ["_WidthFlank", 6];
private _depthFlank    = _logic getVariable ["_DepthFlank", 4];
private _offsetFlank   = _logic getVariable ["_OffsetFlank", 2];
private _debugRaw      = _logic getVariable ["_debug", "2"];

// Ensure all string values read from 'Edit' UI elements parse into numerical values
if (_radius isEqualType "")      then { _radius = parseNumber _radius; };
if (_widthObjCtr isEqualType "") then { _widthObjCtr = parseNumber _widthObjCtr; };
if (_widthCtr isEqualType "")    then { _widthCtr = parseNumber _widthCtr; };
if (_depthCtr isEqualType "")    then { _depthCtr = parseNumber _depthCtr; };
if (_widthFlank isEqualType "")  then { _widthFlank = parseNumber _widthFlank; };
if (_depthFlank isEqualType "")  then { _depthFlank = parseNumber _depthFlank; };
if (_offsetFlank isEqualType "") then { _offsetFlank = parseNumber _offsetFlank; };

// Safely parse out combo-box choices
private _debugMode = call compile _debugRaw;

// Bundle settings into global array
private _globalSettingsBlock = [
    _radius, 
    _widthObjCtr, 
    _widthCtr, 
    _depthCtr, 
    _widthFlank, 
    _depthFlank, 
    _offsetFlank, 
    _debugMode, 
    _captureTime
];

missionNamespace setVariable ["DNBT_Objective_GlobalSettings", _globalSettingsBlock, true];