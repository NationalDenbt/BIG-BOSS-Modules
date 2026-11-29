private _logic = _this select 0;

private _radius      = _logic getVariable ["_RadiusObjectivePoint", 100];
private _widthObjCtr = _logic getVariable ["_WidthObjectiveCentre", 7];
private _widthCtr    = _logic getVariable ["_WidthCentre", 9];
private _depthCtr    = _logic getVariable ["_DepthCentre", 4];
private _widthFlank  = _logic getVariable ["_WidthFlank", 6];
private _depthFlank  = _logic getVariable ["_DepthFlank", 4];
private _offsetFlank = _logic getVariable ["_OffsetFlank", 2];
private _debugRaw    = _logic getVariable ["_debug", "2"];

if (_radius isEqualType "")      then { _radius = parseNumber _radius; };
if (_widthObjCtr isEqualType "") then { _widthObjCtr = parseNumber _widthObjCtr; };
if (_widthCtr isEqualType "")    then { _widthCtr = parseNumber _widthCtr; };
if (_depthCtr isEqualType "")    then { _depthCtr = parseNumber _depthCtr; };
if (_widthFlank isEqualType "")  then { _widthFlank = parseNumber _widthFlank; };
if (_depthFlank isEqualType "")  then { _depthFlank = parseNumber _depthFlank; };
if (_offsetFlank isEqualType "") then { _offsetFlank = parseNumber _offsetFlank; };

private _debugMode = if (_debugRaw isEqualType "") then { call compile _debugRaw } else { _debugRaw };

private _globalSettingsBlock = +(missionNamespace getVariable ["DNBT_Objective_GlobalSettings", [100, 7, 9, 4, 6, 4, 2, 2, 60, 3, "ANY"]]);

_globalSettingsBlock set [0, _radius];
_globalSettingsBlock set [1, _widthObjCtr];
_globalSettingsBlock set [2, _widthCtr];
_globalSettingsBlock set [3, _depthCtr];
_globalSettingsBlock set [4, _widthFlank];
_globalSettingsBlock set [5, _depthFlank];
_globalSettingsBlock set [6, _offsetFlank];
_globalSettingsBlock set [7, _debugMode];

missionNamespace setVariable ["DNBT_Objective_GlobalSettings", _globalSettingsBlock, true];