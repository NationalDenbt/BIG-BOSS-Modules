params ["_reconPoints", "_forcesPool", "_transportPool", "_objInfo", "_commanderPos", "_commanderIndex", "_instantLoading", "_debug"];

/*
reconpoints format: [access (0 = none, 1 = empty terrain, 2 = road), score, alt, pos]

transportPool format: [type index, group size, transport group]
types:
	0	Transport helicopter
	1	Transport land
	2	Special transport helicopter
	3	Special transport land 

needTransport format: [group size, distance, destination, group]
*/

_reconPoints = _reconPoints select _commanderIndex;
_transportPool = _transportPool select _commanderIndex;
_commanderPos = _commanderPos select _commanderIndex;

private _transportPairs = [];
private _allTakenPos = missionNamespace getVariable ["DNBT_ReconMissions", [[], []]];
private _takenPos = _allTakenPos select _commanderIndex;



// ==================== PRUNE DEAD OR EXHAUSTED RECON SQUADS ====================

private _activeTakenPos = [];
{
	private _deployPos = _x select 0;
	private _reconGrp = _x select 1;

	if (!isNull _reconGrp) then {
		private _aliveCount = { alive _x } count (units _reconGrp);
		private _origSize = _reconGrp getVariable ["DNBT_GroupSize", 1];
		private _inTransit = !isNull (_reconGrp getVariable ["DNBT_AssignedTransport", objNull]);

		if ((_aliveCount >= (_origSize * 0.25)) || { _aliveCount >= 2 } || { (_aliveCount > 0) && _inTransit }) then {
			_activeTakenPos pushBack [_deployPos, _reconGrp];
		} else {
			private _mrk = _reconGrp getVariable ["DNBT_GroupMarker", ""];
			if (_mrk != "" && { !(player in units _reconGrp) }) then {
				deleteMarker _mrk;
				_reconGrp setVariable ["DNBT_GroupMarker", "", true];
			};
			_reconGrp setVariable ["DNBT_SpecialMission", -1, true];
		};
	};
} forEach _takenPos;

_takenPos = _activeTakenPos;
_allTakenPos set [_commanderIndex, _takenPos];
missionNamespace setVariable ["DNBT_ReconMissions", _allTakenPos, true];



// ==================== GATHER AVAILABLE RECON SQUADS ====================

private _reconPool = [];
{
	private _typeIndex = _x getVariable ["DNBT_TypeIndex", -1];
	
	//if IRC recon inf
	if (_typeIndex == 3) then
	{
		private _squadSize = _x getVariable ["DNBT_GroupSize", 0];
		private _squadState = _x getVariable ["DNBT_SquadState", -1];

		if (_squadState == -1 && { _squadSize > 0 }) then 
		{
			_reconPool pushBack [_squadSize, _x];
		};
	};
} 
forEach _forcesPool;

//smallest squads first
_reconPool sort true;

// 1 recon squad per objective as long as there are enough recon groups 
private _openReconSlots = ((count _objInfo) - (count _takenPos)) max 0;
private _countReconMissions = _openReconSlots min (count _reconPool);



// ==================== ASSIGN SPECIAL MISSION TRANSPORTS ====================

//order of indexes for special mission transport priority
private _specialTransportOrder = [2, 3, 0, 1];
_transportPool = [_transportPool, [], { _specialTransportOrder select (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;

private _matchedCandidates = []; // Format: [_reconEntry, _transportEntry]
private _reservedTransports = [];

{
	if ((count _matchedCandidates) >= _countReconMissions) exitWith {};

	private _reconEntry = _x;
	private _reqSize = _reconEntry select 0;
	private _matchedTransport = [];

	{
		//assign if transport is available, not already reserved this pass, enabled, and large enough
		private _currTransport = _x select 2;
		private _transportAvailable = _currTransport getVariable ["DNBT_AssetAvailable", false];
		private _heliData = _currTransport getVariable ["DNBT_HeliData", [true]];
		
		if (!(_currTransport in _reservedTransports) && { ((_x select 1) >= _reqSize) && _transportAvailable && (_heliData select 0) }) exitWith
		{
			_reservedTransports pushBack _currTransport;
			_matchedTransport = _x;
		};
	} forEach _transportPool;

	// Only keep squads that successfully reserved a large-enough transport
	if !(_matchedTransport isEqualTo []) then {
		_matchedCandidates pushBack [_reconEntry, _matchedTransport];
	};
} forEach _reconPool;

// Order of indexes for transport assignment priority (assign ground transports first so helis don't take accessible spots)
private _assignTransportOrder = [3, 1, 2, 0];
_matchedCandidates = [_matchedCandidates, [], { _assignTransportOrder select ((_x select 1) select 0) }, "ASCEND"] call BIS_fnc_sortBy;

{
	private _reconEntry = _x select 0;
	private _transEntry = _x select 1;

	private _reconGroup = _reconEntry select 1;
	private _currTransport = _transEntry select 2;
	private _isHeli = (((_transEntry select 0) == 0) or ((_transEntry select 0) == 2));
	
	if !(_isHeli) then
	{
		// FIND DEPLOY POS FOR LAND VEHICLES FIRST
		{
			private _access = _x select 0;
			private _deploySquare = _x select 3;
			private _deployPos = _deploySquare select 0;

			// Check can be accessed by land vehicle
			private _accessible = (_access > 0);

			// Check position is not within 500m of already taken position
			private _available = (_takenPos findIf { (_deployPos distance2D (_x select 0)) <= 500 }) == -1;

			if (_accessible and _available) exitWith
			{
				_takenPos pushBack [_deployPos, _reconGroup];

				// Format [group, transport group, isheli, destination]
				_transportPairs pushBack [_reconGroup, _currTransport, _isHeli, _deploySquare];
				
				// Build transport request
				private _distance = (position leader _reconGroup) distance2D (_deployPos);
				private _squadSize = _reconGroup getVariable ["DNBT_GroupSize", _reconEntry select 0];
				
				// Set mission tag, availability and bidirectional references
				_reconGroup setVariable ["DNBT_SpecialMission", 1, true];
				_currTransport setVariable ["DNBT_AssetAvailable", false, true];
				_currTransport setVariable ["DNBT_AssignedInfGroup", [_squadSize, _distance, _deployPos, _reconGroup], true];
				_reconGroup setVariable ["DNBT_AssignedTransport", _currTransport, true];

				// Delete recon group from forces pool
				private _findIndex = _forcesPool find _reconGroup;
				if (_findIndex != -1) then { _forcesPool deleteAt _findIndex; };
			};
		} 
		forEach _reconPoints;
	}
	else
	{
		// FIND HELI DEPLOY POS (Helis ignore road access requirements, using index 3 directly for position)
		{
			private _deploySquare = _x select 3;
			private _deployPos = _deploySquare select 0;

			// Check position is not within 500m of already taken position
			private _available = (_takenPos findIf { (_deployPos distance2D (_x select 0)) <= 500 }) == -1;

			if (_available) exitWith
			{
				_takenPos pushBack [_deployPos, _reconGroup];

				// Format [group, transport group, isheli, destination]
				_transportPairs pushBack [_reconGroup, _currTransport, _isHeli, _deploySquare];

				// Build transport request
				private _distance = (position leader _reconGroup) distance2D _deployPos;
				private _squadSize = _reconGroup getVariable ["DNBT_GroupSize", _reconEntry select 0];
				
				// Set mission tag, availability and bidirectional references
				_reconGroup setVariable ["DNBT_SpecialMission", 1, true];
				_currTransport setVariable ["DNBT_AssetAvailable", false, true];
				_currTransport setVariable ["DNBT_AssignedInfGroup", [_squadSize, _distance, _deployPos, _reconGroup], true];
				_reconGroup setVariable ["DNBT_AssignedTransport", _currTransport, true];

				// Delete recon group from forces pool
				private _findIndex = _forcesPool find _reconGroup;
				if (_findIndex != -1) then { _forcesPool deleteAt _findIndex; };
			};
		} 
		forEach _reconPoints;
	};
} 
forEach _matchedCandidates;

_allTakenPos set [_commanderIndex, _takenPos];
missionNamespace setVariable ["DNBT_ReconMissions", _allTakenPos, true];



// ==================== ASSIGN WAYPOINTS ====================

{
	private _deploySquare = _x select 3;
	private _deployPos = _deploySquare select 0;

	private _bestLocalPos = [_deploySquare, 120, 3, false] call DNBT_fnc_getDeployPos;

	private _group = _x select 0;

	//draw marker if debug
	if (_debug == 1) then
	{
		private _marker = _group getVariable ["DNBT_GroupMarker", ""];
		if (_marker != "") then {
			_marker setMarkerAlpha 1;
			_marker setMarkerPos _bestLocalPos;
		};
	};

	while {count (waypoints _group) > 0} do { deleteWaypoint ((waypoints _group) select 0); };

	// Final deployment waypoint
	private _wpMove = _group addWaypoint [_bestLocalPos, 0];

	_wpMove setWaypointType "MOVE";

	_wpMove setWaypointStatements 
	[
		"true",
		"(group this) setVariable ['DNBT_SquadState', 1, true];"
	];

	//transport to square

	//format [group, transport group, isheli, destination]
	if (_x select 2) then
	{
		//helicopter
		[(_x select 1), _group, _deployPos, [], _commanderPos, false, true] call DNBT_fnc_transportPoolHeliWaypoints;
	}
	else
	{
		//land
		[(_x select 1), _group, _deployPos, [], _commanderPos, _instantLoading, true] call DNBT_fnc_transportPoolLandWaypoints;
	};
} 
forEach _transportPairs;

_forcesPool;