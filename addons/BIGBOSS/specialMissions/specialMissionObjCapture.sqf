params [
    "_objTotalForces",
    "_objectivesZoneWeightIndex",
    "_objPos",
    "_squadInfo",
    "_objIndex",
    "_unloadPoints",
    "_phase", 
    "_commanderPos",
    "_instantLoading", 
    "_needTransport", 
    "_debug"
];

//find if a group already capturing
private _existingCaptureGroup = grpNull;
{
    private _specialMission = _x getVariable ["DNBT_SpecialMission", -1];
    if (_specialMission == 0) exitWith {_existingCaptureGroup = _x;};
}
forEach _objTotalForces;

if (!isNull _existingCaptureGroup) exitWith {
    // Ensure any previously paired transport is cleanly detached so it can deploy independently
    if (_existingCaptureGroup getVariable ["DNBT_InCombinedSquad", false]) then {
        private _oldPaired = _existingCaptureGroup getVariable ["DNBT_PairedGroup", objNull];
        _existingCaptureGroup setVariable ["DNBT_InCombinedSquad", false, true];
        _existingCaptureGroup setVariable ["DNBT_PairedGroup", objNull, true];
        if (!isNull _oldPaired) then {
            _oldPaired setVariable ["DNBT_InCombinedSquad", false, true];
            _oldPaired setVariable ["DNBT_PairedGroup", objNull, true];
        };
    };
    [_existingCaptureGroup]
};

// Fetch pre-calculated terrain weight array for Zone 0 (Objective Centre)
private _centreZoneTerrainWeights = (_objectivesZoneWeightIndex select _objIndex) select 0; // Zone 0 = Objective Centre

// Exclude squads currently awaiting pickup or riding in transport pool vehicles
private _eligibleForces = _objTotalForces select {
    ((_x getVariable ["DNBT_SquadState", -1]) != -2) && { isNull (_x getVariable ["DNBT_AssignedTransport", objNull]) }
};

// Sort base forces based on a blended weighted score
private _sortedForces = [_eligibleForces, [], {
    private _grp = _x;
    private _typeIdx = _grp getVariable ["DNBT_TypeIndex", 0];
    
    // Vehicle Category: 0 = Foot Infantry, 1 = Standalone Vehicle, 2 = Transport
    private _vehCat = (_squadInfo select 2) select _typeIdx;
    
    // Distance from group leader to capture point (meters)
    private _dist = if (isNull (leader _grp)) then { 99999 } else { (leader _grp) distance2D _objPos };
    
    // Terrain Weight Multiplier for this squad type in Zone 0
    private _terrainMultiplier = _centreZoneTerrainWeights select _typeIdx;
    
    // --- WEIGHTED FORMULA (Lower score = Better candidate) ---
    // 1. Vehicle Category Penalty: 0m for Infantry, 500m penalty for Standalone Vehicles, 750m for Transports
    private _vehPenalty = switch (_vehCat) do {
        case 0: { 0 };
        case 1: { 500 };
        case 2: { 750 };
        default { 1000 };
    };
    
    // 2. Terrain Bonus: Converts terrain multiplier to a distance discount (300m per 1.0 multiplier)
    private _terrainBonus = _terrainMultiplier * 300;

    // bonus if squad type infantry assault IAS (index 4)
    private _bonusIAS = 0;
    if (_typeIdx == 4) then {_bonusIAS = 1000};
    
    // Total Composite Score
    private _finalScore = _vehPenalty + _dist - _terrainBonus - _bonusIAS;
    
    _finalScore
}, "ASCEND"] call BIS_fnc_sortBy;

if (count _sortedForces == 0) exitWith {[]};

// 1. Select primary capture group
private _primaryCaptureGroup = _sortedForces select 0;

// primary group assigned capture mission
_primaryCaptureGroup setVariable ["DNBT_SpecialMission", 0, true];

private _captureGroups = [_primaryCaptureGroup];

// 2. Check if this group is paired with a transport/support vehicle in a combined group
private _inCombined = _primaryCaptureGroup getVariable ["DNBT_InCombinedSquad", false];
private _pairedGroup = if (_inCombined) then { _primaryCaptureGroup getVariable ["DNBT_PairedGroup", objNull] } else { objNull };

if (!isNull _pairedGroup) then 
{
    private _transVeh = vehicle (leader _pairedGroup);
    private _vehOperational = !isNull _transVeh && { alive _transVeh } && { canMove _transVeh } && { (damage _transVeh) <= 0.25 } && { behaviour _transVeh != "COMBAT" };

    if (_vehOperational && { ((leader _primaryCaptureGroup) distance2D _objPos) > 500 }) then {
        _captureGroups pushBackUnique _pairedGroup;
    } else {
        // Transport is ambushed/damaged or already at dropoff: sever combined link and dismount troops
        if (!isNull _transVeh) then {
            {
                if (alive _x && { (vehicle _x) == _transVeh }) then {
                    unassignVehicle _x;
                    doGetOut _x;
                    [_x] orderGetIn false;
                };
            } forEach (units _primaryCaptureGroup);
        };
        _primaryCaptureGroup setVariable ["DNBT_InCombinedSquad", false, true];
        _primaryCaptureGroup setVariable ["DNBT_PairedGroup", objNull, true];
        _pairedGroup setVariable ["DNBT_InCombinedSquad", false, true];
        _pairedGroup setVariable ["DNBT_PairedGroup", objNull, true];
        _pairedGroup = objNull;
    };
};


// ==================== ASSIGN CAPTURE WAYPOINTS ====================

// Clear existing waypoints on primary capture squad
while {count (waypoints _primaryCaptureGroup) > 0} do { deleteWaypoint ((waypoints _primaryCaptureGroup) select 0); };

// If paired with a transport group, set up boarding/transport route (keyed by _pairedGroup)
if (!isNull _pairedGroup) then
{
    private _dummyDeployArray = [[_pairedGroup, [_objPos]]];
    [_pairedGroup, _primaryCaptureGroup, _dummyDeployArray, _unloadPoints, _commanderPos, _objPos, _instantLoading] call DNBT_fnc_assignTransportWaypoints;
}
else
{
    // Request a Transport Pool lift if standalone infantry is more than 1km from the objective
    private _primTypeIdx = _primaryCaptureGroup getVariable ["DNBT_TypeIndex", 0];
    private _primVehCat = (_squadInfo select 2) select _primTypeIdx;
    private _distToObj = (leader _primaryCaptureGroup) distance2D _objPos;

    if (_primVehCat == 0 && { _distToObj > 1000 }) then {
        private _aliveSize = { alive _x } count (units _primaryCaptureGroup);
        _primaryCaptureGroup setVariable ["DNBT_GroupSize", _aliveSize, true];
        _needTransport pushBack [_aliveSize, _distToObj, _objPos, _primaryCaptureGroup];
    };
};

// Update group marker for debugging
if (_debug == 1) then
{
    private _marker = _primaryCaptureGroup getVariable ["DNBT_GroupMarker", ""];
    if (_marker != "") then 
    {
        _marker setMarkerAlpha 1;
        _marker setMarkerPos _objPos;
    };
};

// Assign primary objective capture waypoint (GETIN/GETOUT will insert ahead of this at index 0 if matched)
private _wp = _primaryCaptureGroup addWaypoint [_objPos, 0];

if (_phase == "ATTACK") then
{
    _wp setWaypointType "SAD";
} 
else
{
    _wp setWaypointType "MOVE";
};

_wp setWaypointStatements 
[
    "true",
    "(group this) setVariable ['DNBT_SquadState', 0, true];"
];

_captureGroups;