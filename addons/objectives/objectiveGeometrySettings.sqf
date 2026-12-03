private _logic = _this select 0;

private _radius      = _logic getVariable "_RadiusObjectivePoint";
private _widthObjCtr = _logic getVariable "_WidthObjectiveCentre";
private _widthCtr    = _logic getVariable "_WidthCentre";
private _depthCtr    = _logic getVariable "_DepthCentre";
private _widthFlank  = _logic getVariable "_WidthFlank";
private _depthFlank  = _logic getVariable "_DepthFlank";
private _offsetFlank = _logic getVariable "_OffsetFlank";
private _debugRaw    = _logic getVariable "_debug";

if (_radius isEqualType "")      then { _radius = parseNumber _radius; };
if (_widthObjCtr isEqualType "") then { _widthObjCtr = parseNumber _widthObjCtr; };
if (_widthCtr isEqualType "")    then { _widthCtr = parseNumber _widthCtr; };
if (_depthCtr isEqualType "")    then { _depthCtr = parseNumber _depthCtr; };
if (_widthFlank isEqualType "")  then { _widthFlank = parseNumber _widthFlank; };
if (_depthFlank isEqualType "")  then { _depthFlank = parseNumber _depthFlank; };
if (_offsetFlank isEqualType "") then { _offsetFlank = parseNumber _offsetFlank; };

private _debugMode = if (_debugRaw isEqualType "") then { call compile _debugRaw } else { _debugRaw };

private _globalSettingsBlock = +(missionNamespace getVariable ["DNBT_Objective_GlobalSettings", [100, 5, 7, 4, 4, 4, 1, 2, 120, 5, "ALL"]]);

_globalSettingsBlock set [0, _radius];
_globalSettingsBlock set [1, _widthObjCtr];
_globalSettingsBlock set [2, _widthCtr];
_globalSettingsBlock set [3, _depthCtr];
_globalSettingsBlock set [4, _widthFlank];
_globalSettingsBlock set [5, _depthFlank];
_globalSettingsBlock set [6, _offsetFlank];
_globalSettingsBlock set [7, _debugMode];

missionNamespace setVariable ["DNBT_Objective_GlobalSettings", _globalSettingsBlock, true];