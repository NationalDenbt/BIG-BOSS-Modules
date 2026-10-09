// Exit immediately on Dedicated Server/Clients where logic shouldn't run independently
if (!isServer) exitWith {};

// ==================== 1. VALIDATE SYNCHRONISED COMMANDER MODULES ====================

private _logic = _this select 0;
private _syncedUnits = synchronizedObjects _logic;

private _c1Module = objNull;
private _c2Module = objNull;

{
    private _type = typeOf _x;
    if (_type == "DNBT_ModuleCommander1") then { _c1Module = _x; };
    if (_type == "DNBT_ModuleCommander2") then { _c2Module = _x; };
} forEach _syncedUnits;

if (isNull _c1Module || isNull _c2Module) exitWith {
    diag_log format ["[DNBT Objective] Objective at %1 missing synchronized Commander 1 or Commander 2 module. Aborting objective creation.", getPosATL _logic];
};

private _c1Side = call compile (_c1Module getVariable "_side");
private _c1Flag = _c1Module getVariable "_flag";

private _c2Side = call compile (_c2Module getVariable "_side");
private _c2Flag = _c2Module getVariable "_flag";

_logic setVariable ["DNBT_CommanderFlags", [
    [_c1Side, _c1Flag],
    [_c2Side, _c2Flag]
], true];

// ==================== 2. INITIALIZE OBJECTIVE PROPERTIES ====================

private _side = call compile (_logic getVariable ["_side", "civilian"]);
private _pos = getPosATL _logic;

private _globalSettings = missionNamespace getVariable "DNBT_Objective_GlobalSettings";
private _radius = _globalSettings select 0;
private _debug = _globalSettings select 7;

private _autoDir = _logic getVariable "_autoDir";
private _direction = _logic getVariable ["_direction", 0];

//set direction automatically if requested
if (_autoDir) then
{
    _direction = (getPos _c1Module) getDir (getPos _c2Module);
};

if (isNil "DNBT_ObjectivePoints") then {
    missionNamespace setVariable ["DNBT_ObjectivePoints", [], true];
};

private _objectiveDataBlock = [_side, _pos, _direction];
private _currentObjectives = missionNamespace getVariable ["DNBT_ObjectivePoints", []];
_currentObjectives pushBack _objectiveDataBlock;
missionNamespace setVariable ["DNBT_ObjectivePoints", _currentObjectives, true];

_logic setVariable ["DNBT_obj_control", _side, true];

// ==================== 3. SPAWN PORTABLE FLAGPOLE ====================

private _flagPole = createVehicle ["PortableFlagPole_01_F", _pos, [], 0, "CAN_COLLIDE"];
_flagPole setDir _direction;

private _fnc_updateFlag = {
    params ["_flagPoleObj", "_logicObj", "_ownerSide"];
    
    private _flagMap = _logicObj getVariable ["DNBT_CommanderFlags", []];
    private _flagTexture = "";
    
    {
        if ((_x select 0) == _ownerSide) exitWith { _flagTexture = _x select 1; };
    } forEach _flagMap;

    if (_flagTexture != "" && _ownerSide != civilian) then {
        _flagPoleObj setFlagTexture _flagTexture;
    } else {
        _flagPoleObj setFlagTexture "";
    };
};

[_flagPole, _logic, _side] call _fnc_updateFlag;

// Instantly force flag to the top of the pole at start
[_flagPole] spawn {
    params ["_pole"];
    sleep 0.1;
    _pole animateSource ["Flag_source", 1, true];
};

_logic setVariable ["DNBT_obj_flagpole", _flagPole, true];

// ==================== 4. OBJECTIVE MARKER GENERATION ====================

private _uid = netId _logic;
if (_uid == "") then { _uid = format ["%1_%2", _pos select 0, _pos select 1]; };
private _markerName = format ["mrk_obj_point_%1", _uid];

private _markerObjectivePoint = createMarker [_markerName, _pos]; 
_markerObjectivePoint setMarkerShape "ELLIPSE"; 
_markerObjectivePoint setMarkerSize [_radius, _radius]; 

if (_debug in [1, 2, 4]) then {
    private _centreColor = "ColorGrey";
    if (_side != civilian) then { _centreColor = [_side, true] call BIS_fnc_sideColor; };
    _markerObjectivePoint setMarkerAlpha 1;
    _markerObjectivePoint setMarkerColor _centreColor;
    _markerObjectivePoint setMarkerBrush "Solid";
} else {
    _markerObjectivePoint setMarkerAlpha 0;
};

_logic setVariable ["DNBT_obj_marker", _markerName, true];

// ==================== 5. CAPTURE TRIGGER GENERATION ====================

private _trg = createTrigger ["EmptyDetector", _pos, false];
_trg setTriggerArea [_radius, _radius, 0, false];
_trg setTriggerActivation ["ANY", "PRESENT", true];

_trg setVariable ["DNBT_objModule", _logic];
_trg setVariable ["DNBT_objPos", _pos];

_trg setTriggerStatements [
    "[thisTrigger, thisList] call DNBT_fnc_objectiveConditions;",
    "[thisTrigger, thisList] call DNBT_fnc_objectiveActivation;",
    ""
];