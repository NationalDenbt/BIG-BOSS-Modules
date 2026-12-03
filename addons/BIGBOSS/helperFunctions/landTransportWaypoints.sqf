params ["_transportGroup", "_infGroup", "_vehicle", "_destination", "_intermediatePos", "_commanderPos", "_takenSquares", "_instantLoading", "_isTransportPool"];

private _alreadyEmbarked = ({ alive _x && { (vehicle _x) == _vehicle } } count (units _infGroup)) > 0;
private _existingLoadIdx = if (_isTransportPool && { !_instantLoading } && { !_alreadyEmbarked }) then {
	(waypoints _transportGroup) findIf { (waypointType _x) == "LOAD" }
} else {
	-1
};
private _existingGetInIdx = if (_existingLoadIdx >= (currentWaypoint _transportGroup)) then {
	(waypoints _infGroup) findIf { (waypointType _x) == "GETIN" }
} else {
	-1
};
private _reuseActivePickup = (_existingLoadIdx >= (currentWaypoint _transportGroup)) && { _existingGetInIdx >= (currentWaypoint _infGroup) };
private _wpIndex = 1;
private _takenPickupPos = [];

if (_reuseActivePickup) then {
	// Keep the in-progress MOVE + LOAD pickup leg intact and replace only post-LOAD dropoff waypoints
	private _existingLoadPos = waypointPosition [_transportGroup, _existingLoadIdx];
	_takenPickupPos = [_existingLoadPos select 0, _existingLoadPos select 1];

	for "_w" from ((count (waypoints _transportGroup)) - 1) to (_existingLoadIdx + 1) step -1 do {
		deleteWaypoint [_transportGroup, _w];
	};
	for "_w" from ((count (waypoints _infGroup)) - 1) to (_existingGetInIdx + 1) step -1 do {
		deleteWaypoint [_infGroup, _w];
	};
	_wpIndex = _existingGetInIdx + 1;
} else {
	// Clear existing waypoints for transport group
	while {count (waypoints _transportGroup) > 0} do { deleteWaypoint ((waypoints _transportGroup) select 0); };

	if (_instantLoading || _alreadyEmbarked) then 
	{
		{
			if (alive _x && { (vehicle _x) != _vehicle }) then {
				_x moveInCargo _vehicle;
			};
		} forEach units _infGroup;
		_wpIndex = 0;
	}
	else 
	{
		// Board at the vehicle's current position if within 200m, otherwise pick up at the troops' location
		private _loadPos = if (((leader _infGroup) distance2D _vehicle) <= 200 ) then {
			private _vehPos = getPos _vehicle;
			[_vehPos select 0, _vehPos select 1, 0]
		} else {
			[getPos (leader _infGroup), _takenSquares, 500] call DNBT_fnc_findDropoffPos
		};
		_takenPickupPos = [_loadPos select 0, _loadPos select 1];

		// Switch infantry to CARELESS once the transport arrives so they ignore fire and board
		private _transWP_Arrive = _transportGroup addWaypoint [_loadPos, 0];
		_transWP_Arrive setWaypointType "MOVE";
		_transWP_Arrive setWaypointCompletionRadius 50;
		_transWP_Arrive setWaypointStatements [
			"true",
			format [
				"private _veh = vehicle this;
				private _grp = group this;
				private _isPool = %1;
				private _infGrp = if (_isPool) then {
					private _infReq = _grp getVariable ['DNBT_AssignedInfGroup', []];
					_infReq param [3, grpNull]
				} else {
					_grp getVariable ['DNBT_PairedGroup', grpNull]
				};

				if (isNull _infGrp) exitWith {};

				if ((count (waypoints _infGrp)) > 0 && { (waypointType [_infGrp, 0]) == 'GETIN' } && { (currentWaypoint _infGrp) != 0 }) then {
					_infGrp setCurrentWaypoint [_infGrp, 0];
				};

				{ _infGrp forgetTarget _x; } forEach (_infGrp targets [true, 0]);
				_infGrp setBehaviourStrong 'CARELESS';
				{
					_x assignAsCargo _veh;
					[_x] orderGetIn true;
				} 
				forEach (units _infGrp);

				[_veh, _grp, _infGrp, _isPool] spawn {
					params ['_veh', '_tGrp', '_iGrp', '_isPool'];
					waitUntil {
						sleep 5;
						isNull _iGrp ||
						{ ({ alive _x } count (units _iGrp)) == 0 } ||
						{ (behaviour (leader _iGrp)) != 'CARELESS' } ||
						{ isNull _veh } ||
						{ !alive _veh } ||
						{ !canMove _veh } ||
						{ damage _veh >= 0.9 } ||
						{ isNull _tGrp } ||
						{ ({ alive _x } count (units _tGrp)) == 0 } ||
						{
							if (_isPool) then {
								(_iGrp getVariable ['DNBT_AssignedTransport', objNull]) isNotEqualTo _tGrp
							} else {
								(_iGrp getVariable ['DNBT_PairedGroup', grpNull]) isNotEqualTo _tGrp
							}
						}
					};

					if (!isNull _iGrp && { ({ alive _x } count (units _iGrp)) > 0 } && { (behaviour (leader _iGrp)) == 'CARELESS' }) then {
						_iGrp setBehaviourStrong 'AWARE';
						{
							if (alive _x) then {
								unassignVehicle _x;
								[_x] orderGetIn false;
							};
						} forEach (units _iGrp);

						if ((waypointType [_iGrp, currentWaypoint _iGrp]) == 'GETIN') then {
							deleteWaypoint [_iGrp, currentWaypoint _iGrp];
							if ((waypointType [_iGrp, currentWaypoint _iGrp]) == 'GETOUT') then {
								deleteWaypoint [_iGrp, currentWaypoint _iGrp];
							};
						};
					};
				};",
				_isTransportPool
			]
		];

		// Infantry board vehicle restores AWARE once all living members have embarked
		private _infWP0 = _infGroup addWaypoint [_loadPos, 0, 0];
		_infWP0 setWaypointType "GETIN";
		_infWP0 setWaypointStatements [
			"true",
			"private _grp = group this;
			_grp setBehaviourStrong 'AWARE';"
		];

		// Vehicle wait for infantry to load at same point
		private _transWP0 = _transportGroup addWaypoint [_loadPos, 0];
		_transWP0 setWaypointType "LOAD";
		
		// Synchronise pickup
		_infWP0 synchronizeWaypoint [_transWP0];
		_wpIndex = 1;
	};
};

if (_isTransportPool) then {
	// Always persist the corridor intermediate point for the return leg, even if skipped outbound
	_transportGroup setVariable ["DNBT_CurrentIntermediatePos", _intermediatePos, true];
};

// Outbound intermediate staging route (only add if vehicle is still behind the intermediate point)
if ((count _intermediatePos > 0) && { (_vehicle distance2D _commanderPos) <= ((_intermediatePos distance2D _commanderPos) + 200) }) then
{
	private _transWP_Int = _transportGroup addWaypoint [_intermediatePos, 0];
	_transWP_Int setWaypointType "MOVE";
	_transWP_Int setWaypointCompletionRadius 100;
};

// Vehicle unload waypoint
private _transWP1 = _transportGroup addWaypoint [_destination, 0];
private _transUnloadStmt = if (_isTransportPool) then {
	"private _veh = vehicle this;
	private _grp = group this;
	private _infReq = _grp getVariable ['DNBT_AssignedInfGroup', []];
	(_infReq select 3) setVariable ['DNBT_AssignedTransport', objNull, true];
	_grp setVariable ['DNBT_AssignedInfGroup', [], true];
	{
		unassignVehicle _x;
		[_x] orderGetIn false;
	} forEach (assignedCargo _veh);"
} else {
	"private _veh = vehicle this;
	private _grp = group this;
	_grp setVariable ['DNBT_InCombinedSquad', false, true];
	_grp setVariable ['DNBT_PairedGroup', objNull, true];
	{
		unassignVehicle _x;
		[_x] orderGetIn false;
	} forEach (assignedCargo _veh);"
};
_transWP1 setWaypointType "TR UNLOAD";
_transWP1 setWaypointCompletionRadius 10;
_transWP1 setWaypointStatements ["true", _transUnloadStmt];

// Infantry unload waypoint (inserted right after GETIN at index 1, or at index 0 if already embarked)
private _infWP1 = _infGroup addWaypoint [_destination, 0, _wpIndex];
private _infUnloadStmt = if (_isTransportPool) then {
	"private _grp = group this;
	_grp setBehaviourStrong 'AWARE';
	_grp setVariable ['DNBT_AssignedTransport', objNull, true];
	_grp setVariable ['DNBT_SquadState', 1, true];"
} else {
	"private _grp = group this;
	_grp setBehaviourStrong 'AWARE';
	_grp setVariable ['DNBT_InCombinedSquad', false, true];
	_grp setVariable ['DNBT_PairedGroup', objNull, true];
	{ unassignVehicle _x; [_x] orderGetIn false; } forEach (units _grp);
	if ((waypointType [_grp, (count (waypoints _grp)) - 1]) == 'GETOUT') then {
		_grp setVariable ['DNBT_SquadState', 1, true];
	};"
};
_infWP1 setWaypointType "GETOUT";
_infWP1 setWaypointStatements ["true", _infUnloadStmt];

if (!_reuseActivePickup && { count (waypoints _infGroup) > 0 }) then {
	_infGroup setCurrentWaypoint [_infGroup, 0];
};

// Hold vehicle stationary for 15 seconds while dismounted troops move clear
private _transHoldWP = _transportGroup addWaypoint [_destination, 0];
_transHoldWP setWaypointType "MOVE";
_transHoldWP setWaypointCompletionRadius 100;
_transHoldWP setWaypointTimeout [15, 15, 15];

_takenPickupPos;