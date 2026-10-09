// Module initialisation runs on server/host context
if (!isServer) exitWith {};

private _logic = _this select 0;

// Extract side and flag variables set by module attributes
private _sideRaw = _logic getVariable ["_side", "west"];
private _side = call compile _sideRaw;
private _flag = _logic getVariable "_flag";

// Store parsed values on the module logic
_logic setVariable ["DNBT_CommanderSide", _side, true];
_logic setVariable ["DNBT_CommanderFlag", _flag, true];

// ==================== GLOBAL COMMANDER SIDES TRACKING ====================

private _currentSides = missionNamespace getVariable ["DNBT_CommanderSides", [sideUnknown, sideUnknown]];
private _moduleType = typeOf _logic;

if (_moduleType == "DNBT_ModuleCommander1") then {
    _currentSides set [0, _side];
};

if (_moduleType == "DNBT_ModuleCommander2") then {
    _currentSides set [1, _side];
};

missionNamespace setVariable ["DNBT_CommanderSides", _currentSides, true];

// ==================== NOTIFY SYNCED OBJECTIVES ====================

private _syncedObjectives = (synchronizedObjects _logic) select { typeOf _x == "DNBT_ModuleObjective" };

{
    private _objectiveLogic = _x;
    
    private _registeredCommanders = _objectiveLogic getVariable ["DNBT_RegisteredCommanders", []];
    _registeredCommanders pushBackUnique _logic;
    _objectiveLogic setVariable ["DNBT_RegisteredCommanders", _registeredCommanders, true];

} forEach _syncedObjectives;

diag_log format ["[DNBT Commander] Initialized %1 (Side: %2 | Flag: %3). Global Sides: %4", _moduleType, _side, _flag, _currentSides];