if (!isServer) exitWith {};

private _logic = _this select 0;
private _syncedUnits = synchronizedObjects _logic;

// ==================== 1. LOCATE COMMANDERS & CHECK ANCHOR SYNCS ====================

private _c1List = entities "DNBT_ModuleCommander1";
private _c2List = entities "DNBT_ModuleCommander2";

if (_c1List isEqualTo [] || _c2List isEqualTo []) exitWith {
    diag_log format ["[DNBT Objective] Mission missing DNBT_ModuleCommander1 or DNBT_ModuleCommander2. Aborting objective at %1.", getPosATL _logic];
};

private _c1Module = _c1List select 0;
private _c2Module = _c2List select 0;

// Check if this specific objective is directly synced to Commander 1 or Commander 2 (graph endpoints)
private _isC1Anchor = _c1Module in _syncedUnits;
private _isC2Anchor = _c2Module in _syncedUnits;

private _c1Side = call compile (_c1Module getVariable ["_side", "west"]);
private _c1Flag = _c1Module getVariable ["_flag", ""];

private _c2Side = call compile (_c2Module getVariable ["_side", "east"]);
private _c2Flag = _c2Module getVariable ["_flag", ""];

_logic setVariable ["DNBT_CommanderFlags", [
    [_c1Side, _c1Flag],
    [_c2Side, _c2Flag]
], true];

// ==================== 2. INITIALIZE OBJECTIVE PROPERTIES ====================

private _side = call compile (_logic getVariable ["_side", "civilian"]);
private _pos = getPosATL _logic;

if (isNil "DNBT_Objective_GlobalSettings") then {
    missionNamespace setVariable [
        "DNBT_Objective_GlobalSettings",
        [100, 5, 7, 4, 4, 4, 1, 2, 120, 5, "ALL"],
        true
    ];
};

private _globalSettings = missionNamespace getVariable ["DNBT_Objective_GlobalSettings", [100, 7, 9, 4, 6, 4, 2, 2, 60, 2, "ANY"]];
private _radius = _globalSettings select 0;
private _debug  = _globalSettings select 7;

private _autoDir   = _logic getVariable ["_autoDir", true];
private _direction = _logic getVariable ["_direction", 0];

if (_autoDir isEqualType 0) then { _autoDir = (_autoDir == 1); };
if (_direction isEqualType "") then { _direction = parseNumber _direction; };

// Initial fallback direction until buildObjectiveGraph resolves connected upstream/downstream nodes
if (_autoDir) then {
    _direction = (getPos _c1Module) getDir (getPos _c2Module);
};

_logic setVariable ["DNBT_obj_initialSide", _side, true];
_logic setVariable ["DNBT_obj_control", _side, true];
_logic setVariable ["DNBT_obj_pos", _pos, true];
_logic setVariable ["DNBT_obj_autoDir", _autoDir, true];
_logic setVariable ["DNBT_obj_dir", _direction, true];
_logic setVariable ["DNBT_obj_isC1Anchor", _isC1Anchor, true];
_logic setVariable ["DNBT_obj_isC2Anchor", _isC2Anchor, true];
_logic setVariable ["DNBT_obj_active", false, true];
_logic setVariable ["DNBT_obj_holdTurns", 0, true];
_logic setVariable ["DNBT_obj_securedSide", civilian, true];
_logic setVariable ["DNBT_obj_awaitingAssault", false, true];

// ==================== 3. SPAWN PORTABLE FLAGPOLE ====================

private _flagPole = createVehicle ["PortableFlagPole_01_F", _pos, [], 0, "CAN_COLLIDE"];
_flagPole setDir _direction;

private _flagTexture = "";
{
    if ((_x select 0) == _side) exitWith { _flagTexture = _x select 1; };
} forEach [[_c1Side, _c1Flag], [_c2Side, _c2Flag]];

if (_flagTexture != "" && _side != civilian) then {
    _flagPole setFlagTexture _flagTexture;
} else {
    _flagPole setFlagTexture "";
};

[_flagPole] spawn {
    params ["_pole"];
    sleep 0.1;
    _pole animateSource ["Flag_source", 1, true];
};

_logic setVariable ["DNBT_obj_flagpole", _flagPole, true];

// ==================== 4. OBJECTIVE MARKER GENERATION ====================

private _uid = netId _logic;
if (_uid == "") then { _uid = format ["%1_%2", round (_pos select 0), round (_pos select 1)]; };
private _markerName = format ["mrk_obj_point_%1", _uid];

private _markerObjectivePoint = createMarker [_markerName, _pos];
_markerObjectivePoint setMarkerShape "ELLIPSE";
_markerObjectivePoint setMarkerSize [_radius, _radius];

if (_debug in [1, 2, 4]) then {
    private _centreColor = "ColorGrey";
    if (_side != civilian) then { _centreColor = [_side, true] call BIS_fnc_sideColor; };
    _markerObjectivePoint setMarkerAlpha 0.35;
    _markerObjectivePoint setMarkerColor _centreColor;
    _markerObjectivePoint setMarkerBrush "Border";
} else {
    _markerObjectivePoint setMarkerAlpha 0;
};

_logic setVariable ["DNBT_obj_marker", _markerName, true];

// ==================== 5. CAPTURE TRIGGER GENERATION (INITIALLY LOCKED) ====================

private _trg = createTrigger ["EmptyDetector", _pos, false];
_trg setTriggerArea [_radius, _radius, 0, false, 50];
_trg setTriggerActivation ["ANY", "PRESENT", true];
_trg enableSimulation false;

_trg setVariable ["DNBT_objModule", _logic];
_trg setVariable ["DNBT_objPos", _pos];

_trg setTriggerStatements [
    "[thisTrigger, thisList] call DNBT_fnc_objectiveConditions;",
    "[thisTrigger, thisList] call DNBT_fnc_objectiveActivation;",
    ""
];

_logic setVariable ["DNBT_obj_trigger", _trg, true];

// ==================== 6. REGISTER MODULE FOR GRAPH COMPILATION ====================

private _registeredModules = missionNamespace getVariable ["DNBT_ObjectiveModules", []];
_registeredModules pushBackUnique _logic;
missionNamespace setVariable ["DNBT_ObjectiveModules", _registeredModules, true];