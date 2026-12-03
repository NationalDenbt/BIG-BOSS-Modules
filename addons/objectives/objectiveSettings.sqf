if (!isServer) exitWith {};

private _logic = _this select 0;

private _captureTime    = _logic getVariable ["_CaptureTime", 60];
private _holdTurns      = _logic getVariable ["_HoldTurns", 3];
private _activationMode = _logic getVariable ["_ActivationMode", "ANY"];

if (_captureTime isEqualType "") then { _captureTime = parseNumber _captureTime; };
if (_holdTurns isEqualType "")   then { _holdTurns = parseNumber _holdTurns; };

private _globalSettingsBlock = +(missionNamespace getVariable ["DNBT_Objective_GlobalSettings", [100, 5, 7, 4, 4, 4, 1, 2, 120, 5, "ALL"]]);

_globalSettingsBlock set [8, _captureTime];
_globalSettingsBlock set [9, _holdTurns];
_globalSettingsBlock set [10, _activationMode];

missionNamespace setVariable ["DNBT_Objective_GlobalSettings", _globalSettingsBlock, true];