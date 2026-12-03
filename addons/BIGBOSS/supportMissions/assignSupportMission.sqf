params ["_supportPool", "_FOBPoints", "_commanderIndex"];

private _fobPos = _FOBPoints param [_commanderIndex, []];

// Format per request: [power, group]
private _allSupportRequests = missionNamespace getVariable ["DNBT_NeedSupport", [[], []]];
private _supportRequests = _allSupportRequests param [_commanderIndex, []];

// Prune support requests from dead or vehicle-less groups
private _prunedSupportRequests = [];
{
	private _group = _x param [1, grpNull];
	
	// Check if group exists, has living units, and has existing/undestroyed vehicles
	if (!isNull _group) then
	{
		private _hasUnitsAlive = ((units _group) findIf { alive _x }) != -1;
		private _groupVehicles = [_group, true] call BIS_fnc_groupVehicles;
		private _hasVehicleAlive = (_groupVehicles findIf { alive _x }) != -1;

		if (_hasUnitsAlive && _hasVehicleAlive) then
		{
			_prunedSupportRequests pushBack _x;
		};
	};
} forEach _supportRequests;

// Persist pruned requests so dead/destroyed entries don't accumulate in DNBT_NeedSupport
_allSupportRequests set [_commanderIndex, +_prunedSupportRequests];
missionNamespace setVariable ["DNBT_NeedSupport", _allSupportRequests, true];

private _sideSupportPool = _supportPool param [_commanderIndex, []];
private _prunedSupportPool = [];
{
	// Prune requests already in progress or cancel obsolete ones
	private _currentRequest = _x getVariable ["DNBT_SupportMission", []];

	if !(_currentRequest isEqualTo []) then
	{
		private _supportIndex = _prunedSupportRequests find _currentRequest;
		if (_supportIndex == -1) then
		{
			// Support no longer required: clear mission state & stale waypoints so truck can retask
			_x setVariable ["DNBT_SupportMission", [], true];
			while { count (waypoints _x) > 0 } do {
				deleteWaypoint ((waypoints _x) select 0);
			};
			_prunedSupportPool pushBack _x;
		}
		else
		{
			// Request already being serviced by this support truck
			_prunedSupportRequests deleteAt _supportIndex;
		};
	}
	else
	{
		_prunedSupportPool pushBack _x;
	};
} forEach _sideSupportPool;

// Sort ascending by power (index 0) so highest-power squads at the end are assigned first
_prunedSupportRequests = [_prunedSupportRequests, [], { _x select 0 }, "ASCEND"] call BIS_fnc_sortBy;

private _countSupportMissions = (count _prunedSupportRequests) min (count _prunedSupportPool);

for "_i" from (_countSupportMissions - 1) to 0 step -1 do
{
	private _requestData = _prunedSupportRequests select _i;
	private _requestGroup = _requestData select 1;

	private _reqVehs = ([_requestGroup, true] call BIS_fnc_groupVehicles) select { alive _x };
	private _initialTargetVeh = if !(_reqVehs isEqualTo []) then { _reqVehs select 0 } else { vehicle (leader _requestGroup) };
	private _supportPos = if (!isNull _initialTargetVeh) then { getPos _initialTargetVeh } else { getPos (leader _requestGroup) };

	private _supportGroup = _prunedSupportPool select _i;

	// Clear any queued RTB/old waypoints before issuing the new support route
	while { count (waypoints _supportGroup) > 0 } do {
		deleteWaypoint ((waypoints _supportGroup) select 0);
	};

	// Assign mission
	_supportGroup setVariable ["DNBT_SupportMission", _requestData, true];

	private _wpSupport = _supportGroup addWaypoint [_supportPos, 0];
	_wpSupport setWaypointType "MOVE";

	// Repair/rearm/refuel all vehicles & heal all units in _targetGroup on arrival, then clear request
	_wpSupport setWaypointStatements 
	[
		"true",
		"private _supportGroup = group this;
		private _requestData = _supportGroup getVariable ['DNBT_SupportMission', []];
		if !(_requestData isEqualTo []) then {
			private _targetGroup = _requestData select 1;
			if (!isNull _targetGroup) then {
				private _targetVehs = [_targetGroup, true] call BIS_fnc_groupVehicles;
				private _leaderVeh = vehicle (leader _targetGroup);
				if (!isNull _leaderVeh && { _leaderVeh != (leader _targetGroup) }) then {
					_targetVehs pushBackUnique _leaderVeh;
				};
				{
					if (alive _x) then {
						_x setDamage 0;
						_x setFuel 1;
						_x setVehicleAmmo 1;
					};
				} forEach _targetVehs;
				{
					if (alive _x) then { _x setDamage 0; };
				} forEach (units _targetGroup);
			};
			
			private _allRequests = missionNamespace getVariable ['DNBT_NeedSupport', [[],[]]];
			{
				private _index = _x find _requestData;
				if (_index != -1) then {
					_x deleteAt _index;
				};
			} forEach _allRequests;
			missionNamespace setVariable ['DNBT_NeedSupport', _allRequests, true];
		};
		_supportGroup setVariable ['DNBT_SupportMission', [], true];"
	];

	// Dynamic updater loop to track moving target vehicles and halt them once within 500m
	[_supportGroup, _wpSupport, _initialTargetVeh, _requestData] spawn {
		params ["_supportGroup", "_wpSupport", "_targetVeh", "_requestData"];
		
		private _targetGroup = _requestData select 1;
		private _waypointsCleared = false;

		while { 
			!isNull _supportGroup 
			&& { !isNull _targetGroup }
			&& { (_supportGroup getVariable ["DNBT_SupportMission", []]) isEqualTo _requestData }
		} do {
			if (isNull _targetVeh || { !alive _targetVeh }) then {
				private _aliveVehs = ([_targetGroup, true] call BIS_fnc_groupVehicles) select { alive _x };
				_targetVeh = if !(_aliveVehs isEqualTo []) then { _aliveVehs select 0 } else { objNull };
			};

			if (isNull _targetVeh || { (leader _supportGroup) distance2D _targetVeh <= 15 }) exitWith {};

			// Clear target group's waypoints once support group is within 500m
			if (!_waypointsCleared && { (leader _supportGroup) distance2D _targetVeh <= 500 }) then {
				while { count (waypoints _targetGroup) > 0 } do { 
					deleteWaypoint ((waypoints _targetGroup) select 0); 
				};
				_waypointsCleared = true;
			};

			_wpSupport setWaypointPosition [getPos _targetVeh, 0];
			sleep 10;
		}; 
	};

	// RTB waypoint after servicing target
	if !(_fobPos isEqualTo []) then {
		private _wpRTB = _supportGroup addWaypoint [_fobPos, 0];
		_wpRTB setWaypointType "MOVE";
	};

	// Remove from pruned pool so idle RTB logic only runs on unassigned trucks
	_prunedSupportPool deleteAt _i;
};

// Issue a single RTB waypoint to idle support trucks away from the FOB that have no active route
if !(_fobPos isEqualTo []) then {
	{
		private _wpCount = count (waypoints _x);
		if ((_wpCount == 0 || { (currentWaypoint _x) >= _wpCount }) && { ((leader _x) distance2D _fobPos) > 150 }) then {
			private _wpRTB = _x addWaypoint [_fobPos, 0];
			_wpRTB setWaypointType "MOVE";
		};
	} forEach _prunedSupportPool;
};