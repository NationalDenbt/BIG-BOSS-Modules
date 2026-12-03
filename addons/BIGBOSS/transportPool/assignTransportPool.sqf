params ["_transportPool", "_needTransport", "_unloadPoints", "_commanderPos", "_instantLoading"];

/*
transportPool format: [type index, group size, transport group]
types:
	0	Transport helicopter
	1	Transport land
	2	Special transport helicopter
	3	Special transport land 

needTransport format: [group size, distance, destination, group]
*/

// Deduplicate requests by infantry group (keep most recent request)
private _dedupedNeedTransport = [];
private _seenGroups = [];
for "_i" from ((count _needTransport) - 1) to 0 step -1 do {
	private _req = _needTransport select _i;
	private _grp = _req select 3;
	if (!isNull _grp && { !(_grp in _seenGroups) }) then {
		_seenGroups pushBack _grp;
		_dedupedNeedTransport pushBack _req;
	};
};

// Reserve transports already carrying a requesting squad so DNBT_fnc_assignTransport cannot double-book them
private _reservedTransports = [];
{
	private _grp = _x select 3;
	private _existingTrans = _grp getVariable ["DNBT_AssignedTransport", objNull];
	if (!isNull _existingTrans) then {
		private _eVeh = vehicle (leader _existingTrans);
		if (!isNull _eVeh && { ({ (vehicle _x) == _eVeh } count (units _grp)) > 0 }) then {
			_reservedTransports pushBackUnique _existingTrans;
		};
	};
} forEach _dedupedNeedTransport;

_transportPool = _transportPool select { !((_x select 2) in _reservedTransports) };

// Sort requests by group size first and distance second
_dedupedNeedTransport = [_dedupedNeedTransport, [], { [(_x select 0), (_x select 1)] }, "DESCEND"] call BIS_fnc_sortBy;

private _transportPairs = [];
private _leftoverGroups = [];



// ==================== ASSIGN SPECIAL MISSION TRANSPORTS ====================

private _needSpecialMission = _dedupedNeedTransport select 
{
	// Exclude groups -1 (no special mission) or 0 (capture objective special mission)
	(_x select 3) getVariable ["DNBT_SpecialMission", -1] > 0;
};

// Order of indexes for special mission transport priority
private _specialTransportOrder = [2, 3, 0, 1];
_transportPool = [_transportPool, [], { _specialTransportOrder select (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;

// Assign transport for special missions
private _specialResult = [_needSpecialMission, _transportPool, _transportPairs, _leftoverGroups] call DNBT_fnc_assignTransport;
_transportPairs = _specialResult select 0;
_leftoverGroups = _specialResult select 1;



// ==================== ASSIGN REGULAR TRANSPORTS ====================

private _needMissionTransport = _dedupedNeedTransport select 
{
	// Only groups -1 (no special mission) or 0 (capture objective special mission)
	(_x select 3) getVariable ["DNBT_SpecialMission", -1] <= 0;
};

// Order of indexes for regular mission transport priority
private _missionTransportOrder = [0, 1, 3, 2];
_transportPool = [_transportPool, [], { _missionTransportOrder select (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;

// Assign transport for regular missions
private _regularResult = [_needMissionTransport, _transportPool, _transportPairs, _leftoverGroups] call DNBT_fnc_assignTransport;
_transportPairs = _regularResult select 0;
_leftoverGroups = _regularResult select 1;


// ==================== ASSIGN WAYPOINTS ====================

private _takenHeliSquares = [];
private _takenLandSquares = [];
{
	// Format: [group, transport group, isheli, destination]
	if (_x select 2) then
	{
		// Helicopter
		private _takenSquares = [(_x select 1), (_x select 0), (_x select 3), _takenHeliSquares, _commanderPos, _instantLoading, true] call DNBT_fnc_transportPoolHeliWaypoints;
		_takenHeliSquares pushBack _takenSquares;
	}
	else
	{
		// Land
		private _takenSquares = [(_x select 1), (_x select 0), (_x select 3), _takenLandSquares, _unloadPoints, _commanderPos, _instantLoading, true] call DNBT_fnc_transportPoolLandWaypoints;
		_takenLandSquares pushBack _takenSquares;
	};
} forEach _transportPairs;

_leftoverGroups;