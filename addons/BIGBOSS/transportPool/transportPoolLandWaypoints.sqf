params ["_transportGroup", "_infGroup", "_destination", "_takenSquares", "_unloadPoints", "_commanderPos", "_instantLoading"];

// Mark group as in transit / out of combat
_infGroup setVariable ["DNBT_SquadState", -2, true];

// Resolve the active objective position closest to _destination
private _objPos = _destination;
private _minObjDist = 1e9;
{
	private _candPos = _x select 1;
	private _d = _destination distance2D _candPos;
	if (_d < _minObjDist) then {
		_minObjDist = _d;
		_objPos = _candPos;
	};
} forEach (missionNamespace getVariable ["DNBT_ObjectivePoints", []]);

// Pick closest unload block, or fall back directly to the group target position
private _chosenRoute = [_destination, _unloadPoints, _objPos, true] call DNBT_fnc_getClosestUnloadPoint;

private _intermediatePos = [];

if !(_chosenRoute isEqualTo []) then 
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

private _takenPickupPos = [_transportGroup, _infGroup, _vehicle, _destination, _intermediatePos, _commanderPos, _takenSquares, _instantLoading, true] call DNBT_fnc_landTransportWaypoints;

// Append return corridor + RTB waypoints after dropoff
[_transportGroup, false] call DNBT_fnc_transportPoolRTB;

// Ensure group starts at index 0 after clearing previous waypoints
if (count (waypoints _transportGroup) > 0) then {
	_transportGroup setCurrentWaypoint [_transportGroup, 0];
};

_takenPickupPos;