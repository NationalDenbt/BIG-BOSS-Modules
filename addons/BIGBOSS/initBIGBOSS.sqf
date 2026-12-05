if (!isServer) exitWith {};

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated) exitWith {};

// Guard against accidentally placing multiple AOR Controller modules
if (missionNamespace getVariable ["DNBT_AOR_Running", false]) exitWith {
    diag_log "[DNBT AOR] Warning: Multiple DNBT_ModuleAOR instances detected; ignoring duplicate.";
};
missionNamespace setVariable ["DNBT_AOR_Running", true, true];

// Parse module attributes with safe defaults
private _mapDebug         = call compile (_logic getVariable "_mapDebug");
private _hudMode          = call compile (_logic getVariable "_hudMode");
private _unloadDebug      = _logic getVariable "_unloadDebug";
private _turnTime         = (_logic getVariable "_turnTime") max 5;
private _idleRedeploy     = (_logic getVariable "_idleRedeploy") max 0;
private _exhaustThreshold = ((_logic getVariable "_exhaustThreshold") max 0) min 1;
private _startupDelay     = (_logic getVariable "_startupDelay") max 1;

missionNamespace setVariable ["DNBT_UnloadDebug", _unloadDebug, true];
missionNamespace setVariable ["DNBT_TurnTime", _turnTime, true];

private _settings = [
    _mapDebug,
    _hudMode,
    _turnTime,
    _idleRedeploy,
    _exhaustThreshold,
    _startupDelay
];

// Spawn into scheduled environment so sleep/waitUntil inside AOR.sqf work properly
[_settings] execVM "\BIGBOSS\BIGBOSS.sqf";