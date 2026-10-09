private _logic = _this select 0;

private _side = call compile (_logic getvariable "_side");
private _pos =  getposATL _logic;

// Find the FIRST synchronized Intermediate Waypoint Module (ignore any extras)
private _intermediatePoint = [];
private _syncedObjects = synchronizedObjects _logic;
private _wpIndex = _syncedObjects findIf { typeOf _x == "DNBT_ModuleIntermediateWaypoint" };

if (_wpIndex != -1) then {
    _intermediatePoint = getPosATL (_syncedObjects select _wpIndex);
};

private _unloadDataBlock = [_pos, _intermediatePoint];

// 2. Initialize the global thread-safe tracker array if it does not yet exist
if (isNil "DNBT_DynamicUnloadPoints") then {
    // Structure: [ [WEST DataBlocks], [EAST DataBlocks], [RESISTANCE DataBlocks] ]
    missionNamespace setVariable ["DNBT_DynamicUnloadPoints", [[], [], []], true];
};

// 3. Match the internal side configuration string to its array index
private _index = switch (_side) do 
{
    case west:       { 0 };
    case east:       { 1 };
    case resistance: { 2 };
    default          { 0 };
};

// Update global tracking memory safely
private _currentPoints = missionNamespace getVariable "DNBT_DynamicUnloadPoints";
(_currentPoints select _index) pushBack _unloadDataBlock;

// Broadcast updates across the network
missionNamespace setVariable ["DNBT_DynamicUnloadPoints", _currentPoints, true];



// ==================== VISUAL DEBUG MARKER GENERATION ====================

// Fetch debug setting (index 7 from Global Settings, fallback to 1 if unset)
//private _globalSettings = missionNamespace getVariable ["DNBT_Objective_GlobalSettings", []];
//private _debugMode = if (count _globalSettings > 7) then { _globalSettings select 7 } else { 1 };

private _debugMode = 1;

if (_debugMode > 0) then 
{
    private _sideColor = [_side, true] call BIS_fnc_sideColor;
    
    // Unique identifier derived from the module object's network ID
    private _uid = netId _logic;
    if (_uid == "") then { _uid = format ["%1_%2", _pos select 0, _pos select 1]; };

    // 1. Draw Circle Marker at Module Unload Point
    private _circleMarker = createMarker [format ["mrk_aor_unload_circle_%1", _uid], _pos];
    _circleMarker setMarkerShape "ELLIPSE";
    _circleMarker setMarkerSize [100, 100];
    _circleMarker setMarkerColor _sideColor;
    _circleMarker setMarkerBrush "Border";

    // 2. Draw Connecting Line Marker to Intermediate Point (if linked)
    if (count _intermediatePoint > 0) then 
    {
        private _midPoint = [
            ((_intermediatePoint select 0) + (_pos select 0)) / 2,
            ((_intermediatePoint select 1) + (_pos select 1)) / 2,
            0
        ];
        
        private _distance = _intermediatePoint distance2D _pos;
        private _dir = _intermediatePoint getDir _pos;

        private _lineMarker = createMarker [format ["mrk_aor_unload_line_%1", _uid], _midPoint];
        _lineMarker setMarkerShape "RECTANGLE";
        _lineMarker setMarkerSize [5, _distance / 2];
        _lineMarker setMarkerDir _dir;
        _lineMarker setMarkerColor _sideColor;
        _lineMarker setMarkerBrush "Solid";
    };
};