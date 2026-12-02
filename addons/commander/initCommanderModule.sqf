// Module initialisation runs on server/host context
if (!isServer) exitWith {};

private _logic = _this select 0;

// Extract side, flag, marker, and defend-only variables set by module attributes
private _sideRaw = _logic getVariable ["_side", "west"];
private _side = call compile _sideRaw;
private _flag = _logic getVariable "_flag";
private _showDeployTracking = _logic getVariable "_showDeployTracking";
private _showMarker = _logic getVariable "_showMarker";
private _defendOnly = _logic getVariable "_defendOnly";
if (_defendOnly isEqualType 0) then { _defendOnly = (_defendOnly == 1); };
private _pos = getPosATL _logic;

// Store parsed values on the module logic
_logic setVariable ["DNBT_CommanderSide", _side, true];
_logic setVariable ["DNBT_CommanderFlag", _flag, true];
_logic setVariable ["DNBT_CommanderDefendOnly", _defendOnly, true];
_logic setVariable ["DNBT_CommanderShowDeployTracking", _showDeployTracking, true];

// ==================== GLOBAL COMMANDER SIDES TRACKING ====================

private _currentInfo = missionNamespace getVariable ["DNBT_CommanderInfo", [[], []]];
private _moduleType = typeOf _logic;
private _cmdTag = "Cmd";

if (_moduleType == "DNBT_ModuleCommander1") then {
    _currentInfo set [0, [_side, _pos, _flag, _defendOnly, _showDeployTracking]];
    _cmdTag = "Cmd1";
};

if (_moduleType == "DNBT_ModuleCommander2") then {
    _currentInfo set [1, [_side, _pos, _flag, _defendOnly, _showDeployTracking]];
    _cmdTag = "Cmd2";
};

missionNamespace setVariable ["DNBT_CommanderInfo", _currentInfo, true];

// ==================== HQ MAP MARKER ====================

if (_showMarker) then {
    private _markerType = switch (_side) do {
        case west: { "b_hq" };
        case east: { "o_hq" };
        default    { "n_hq" };
    };

    private _markerColor = [_side, true] call BIS_fnc_sideColor;
    private _markerName = format ["DNBT_Marker_%1", _cmdTag];

    deleteMarker _markerName;
    private _marker = createMarker [_markerName, _pos];
    _marker setMarkerType _markerType;
    _marker setMarkerColor _markerColor;
    _marker setMarkerAlpha 1;

    _logic setVariable ["DNBT_CommanderMarker", _marker, true];
};

// ==================== NOTIFY SYNCED OBJECTIVES ====================

private _syncedObjectives = (synchronizedObjects _logic) select { typeOf _x == "DNBT_ModuleObjective" };

{
    private _objectiveLogic = _x;
    
    private _registeredCommanders = _objectiveLogic getVariable ["DNBT_RegisteredCommanders", []];
    _registeredCommanders pushBackUnique _logic;
    _objectiveLogic setVariable ["DNBT_RegisteredCommanders", _registeredCommanders, true];

} forEach _syncedObjectives;