params ["_transportGroup", "_infGroup", "_deployArray", "_unloadPoints", "_commanderPos", "_objPos", "_instantLoading"];

// Mark groups as in transit / out of combat
_infGroup setVariable ["DNBT_SquadState", -2, true];
_transportGroup setVariable ["DNBT_SquadState", -2, true];

// Get transport final deployment position
private _transEntryIdx = _deployArray findIf { (_x select 0) == _transportGroup };
private _transportDeployPos = ((_deployArray select _transEntryIdx) select 1) select 0;

// Pick closest unload block, or fall back directly to the transport's target position
private _chosenRoute = [_transportDeployPos, _unloadPoints, _objPos, true] call DNBT_fnc_getClosestUnloadPoint;

private _destination = _transportDeployPos;
private _intermediatePos = [];

if (!(_chosenRoute isEqualTo [])) then 
{
    _destination = _chosenRoute select 0;
    _intermediatePos = _chosenRoute select 1;
}
else
{
    _destination = [_destination, [], 500] call DNBT_fnc_findDropoffPos;
};

// Flatten Z to 0 AGL so addWaypoint never uses ASL altitude
_destination = [_destination select 0, _destination select 1, 0];
if !(_intermediatePos isEqualTo []) then {
    _intermediatePos = [_intermediatePos select 0, _intermediatePos select 1, 0];
};



// ==================== ASSIGN TRANSPORT WAYPOINTS ====================

private _vehicle = vehicle (leader _transportGroup);

_vehicle setUnloadInCombat [false, false];
_vehicle allowCrewInImmobile [true, true];

[_transportGroup, _infGroup, _vehicle, _destination, _intermediatePos, _commanderPos, [], _instantLoading, false] call DNBT_fnc_landTransportWaypoints;

// Ensure group starts at index 0 after clearing previous waypoints
if (count (waypoints _transportGroup) > 0) then {
    _transportGroup setCurrentWaypoint [_transportGroup, 0];
};
if (count (waypoints _infGroup) > 0) then {
    _infGroup setCurrentWaypoint [_infGroup, 0];
};