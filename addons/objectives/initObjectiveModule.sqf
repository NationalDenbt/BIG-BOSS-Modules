private _logic = _this select 0;

private _side = call compile (_logic getvariable "_side");
private _direction = _logic getVariable ["_direction", 0];
private _pos =  getpos _logic;

// 1. Fetch radius setting from global settings array (Index 0 = _RadiusObjectivePoint)
private _globalSettings = missionNamespace getVariable "DNBT_Objective_GlobalSettings";
private _radius = _globalSettings select 0;

// 2. Format this module's data into a structured block
// Structure: [ModuleObject, Position, Radius, CurrentSide]
private _objectiveDataBlock = [_side, _pos, _direction];

// 3. Initialize the global tracking array if it does not yet exist
if (isNil "DNBT_ObjectivePoints") then {
    // Stores all active objective data blocks globally across the network
    missionNamespace setVariable ["DNBT_ObjectivePoints", [], true];
};

// 4. Safely update the global tracking array
private _currentObjectives = missionNamespace getVariable "DNBT_ObjectivePoints";
_currentObjectives pushBack _objectiveDataBlock;

// 5. Broadcast the updated array so all scripts can see it
missionNamespace setVariable ["DNBT_ObjectivePoints", _currentObjectives, true];

// 6. Optional: Save the side directly onto the module object for easy tracking updates later
//_logic setVariable ["DNBT_obj_control", _side, true];



// ==================== OBJECTIVE MARKER GENERATION ====================

private _uid = netId _logic;
if (_uid == "") then { _uid = format ["%1_%2", _pos select 0, _pos select 1]; };
private _markerName = format ["mrk_obj_point_%1", _uid];

private _markerObjectivePoint = createMarker [_markerName, _pos]; 
_markerObjectivePoint setMarkerShape "ELLIPSE"; 
_markerObjectivePoint setMarkerSize [_radius, _radius]; 

// Apply initial marker state for debug modes 1, 2, or 4
if (_debug in [1, 2, 4]) then 
{
    private _centreColor = "ColorGrey";
    if (_side != civilian) then {
        _centreColor = [_side, true] call BIS_fnc_sideColor;
    };
    _markerObjectivePoint setMarkerAlpha 1;
    _markerObjectivePoint setMarkerColor _centreColor;
    _markerObjectivePoint setMarkerBrush "Solid";
} 
else 
{
    _markerObjectivePoint setMarkerAlpha 0;
};

// Store marker name on logic for instant trigger updates
_logic setVariable ["DNBT_obj_marker", _markerName, true];



// ==================== CAPTURE TRIGGER GENERATION ====================

private _trg = createTrigger ["EmptyDetector", _pos, false];
_trg setTriggerArea [_radius, _radius, 0, false];
_trg setTriggerActivation ["ANY", "PRESENT", true];

// Set 60-second timer (interruptable = true resets timer if area control is lost)
_trg setTriggerTimeout [60, 60, 60, true];

// Attach module context to trigger object
_trg setVariable ["DNBT_objModule", _logic];
_trg setVariable ["DNBT_objPos", _pos];

// TRIGGER CONDITION: Checked every tick while units are present
_trg setTriggerStatements [
    "this && {
        private _trg = thisTrigger;
        private _logic = _trg getVariable ['DNBT_objModule', objNull];
        private _currentOwner = _logic getVariable ['DNBT_obj_control', civilian];
        
        private _westCount = { side _x == west && alive _x } count thisList;
        private _eastCount = { side _x == east && alive _x } count thisList;
        private _indCount  = { side _x == independent && alive _x } count thisList;

        private _presentSides = [];
        if (_westCount > 0) then { _presentSides pushBack west; };
        if (_eastCount > 0) then { _presentSides pushBack east; };
        if (_indCount > 0)  then { _presentSides pushBack independent; };

        (count _presentSides == 1) && { (_presentSides select 0) != _currentOwner }
    }",
    
    // TRIGGER ACTIVATION: Triggers after 60 continuous seconds of exclusive control
    "
        private _trg = thisTrigger;
        private _logic = _trg getVariable ['DNBT_objModule', objNull];
        private _pos = _trg getVariable ['DNBT_objPos', [0,0,0]];

        private _westCount = { side _x == west && alive _x } count thisList;
        private _eastCount = { side _x == east && alive _x } count thisList;
        private _indCount  = { side _x == independent && alive _x } count thisList;

        private _newOwner = civilian;
        if (_westCount > 0) then { _newOwner = west; };
        if (_eastCount > 0) then { _newOwner = east; };
        if (_indCount > 0)  then { _newOwner = independent; };

        if (_newOwner != civilian) then {

            _logic setVariable ['DNBT_obj_control', _newOwner, true];

            private _mrk = _logic getVariable ['DNBT_obj_marker', ''];
            if (_mrk != '') then {
                private _newColor = [_newOwner, true] call BIS_fnc_sideColor;
                _mrk setMarkerColor _newColor;
            };

            private _objs = missionNamespace getVariable ['DNBT_ObjectivePoints', []];
            private _idx = _objs findIf { (_x select 1) distance2D _pos < 1 };
            
            if (_idx != -1) then {
                (_objs select _idx) set [0, _newOwner];
                missionNamespace setVariable ['DNBT_ObjectivePoints', _objs, true];
            };

            systemChat format ['[AOR] Objective at grid %1 captured by %2!', mapGridPosition _pos, _newOwner];
        };
    ",
    
    // DEACTIVATION
    ""
];