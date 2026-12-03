private _logic = _this select 0;

private _side = call compile (_logic getVariable "_side");
private _pos = getPosATL _logic;

private _syncedObjects = synchronizedObjects _logic;

// Find the FIRST synchronized Intermediate Waypoint Module (ignore any extras)
private _intermediatePoint = [];
private _wpIndex = _syncedObjects findIf { typeOf _x == "DNBT_ModuleIntermediateWaypoint" };
if (_wpIndex != -1) then {
    _intermediatePoint = getPosATL (_syncedObjects select _wpIndex);
};

// Find synchronized Objective module
private _linkedObjPos = [];
private _objIndex = _syncedObjects findIf { typeOf _x == "DNBT_ModuleObjective" };
if (_objIndex != -1) then {
    _linkedObjPos = getPosATL (_syncedObjects select _objIndex);
};

// Unique identifier derived from the module object's network ID
private _uid = netId _logic;
if (_uid == "") then { _uid = format ["%1_%2", _pos select 0, _pos select 1]; };

private _unloadDataBlock = [_pos, _intermediatePoint, _linkedObjPos, _uid];

// Initialize the global thread-safe tracker array if it does not yet exist
if (isNil "DNBT_DynamicUnloadPoints") then {
    // Structure: [ [WEST DataBlocks], [EAST DataBlocks], [RESISTANCE DataBlocks] ]
    missionNamespace setVariable ["DNBT_DynamicUnloadPoints", [[], [], []], true];
};

// Match the internal side configuration string to its array index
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

[_pos, _intermediatePoint, _linkedObjPos, _uid, _side] spawn {
    params ["_pos", "_intermediatePoint", "_linkedObjPos", "_uid", "_side"];

    // Wait until BIG BOSS initializes and publishes DNBT_UnloadDebug
    waitUntil {
        sleep 0.1;
        !isNil { missionNamespace getVariable "DNBT_UnloadDebug" }
    };

    if (missionNamespace getVariable ["DNBT_UnloadDebug", false]) then 
    {
        private _sideColor = [_side, true] call BIS_fnc_sideColor;

        // 1. Draw Connecting Line Marker from Unload Point to Synchronized Objective (if linked)
        if (count _linkedObjPos > 0) then 
        {
            private _objMidPoint = [
                ((_pos select 0) + (_linkedObjPos select 0)) / 2,
                ((_pos select 1) + (_linkedObjPos select 1)) / 2,
                0
            ];

            private _objDistance = _pos distance2D _linkedObjPos;
            private _objDir = _pos getDir _linkedObjPos;

            private _objLineMarker = createMarker [format ["mrk_aor_unload_objline_%1", _uid], _objMidPoint];
            _objLineMarker setMarkerShape "RECTANGLE";
            _objLineMarker setMarkerSize [5, _objDistance / 2];
            _objLineMarker setMarkerDir _objDir;
            _objLineMarker setMarkerColor _sideColor;
            _objLineMarker setMarkerBrush "Solid";
        }
        else
        {
            // Fallback dot if unload point is not synced to any objective
            private _dotMarker = createMarker [format ["mrk_aor_unload_dot_%1", _uid], _pos];
            _dotMarker setMarkerType "mil_dot";
            _dotMarker setMarkerColor _sideColor;
        };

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
};