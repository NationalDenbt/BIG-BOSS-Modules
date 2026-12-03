params ["_currentTransportPool", "_needTransport", "_exhaustRatio"];

/*
transportPool format: [type index, group size, transport group]
types:
	0	Transport helicopter
	1	Transport land
	2	Special transport helicopter
	3	Special transport land 

needTransport format: [group size, distance, destination, group]
*/

private _newTransportPool = [];
private _newNeedTransport = [];

for "_commanderIndex" from 0 to 1 do
{



	// ==================== UPDATE TRANSPORT POOL ====================

	private _cleanedTransportPool = [];

	{
		private _typeIndex = _x select 0;
		private _groupSize = _x select 1;
		private _transportGroup = _x select 2;

		// Cache transport group units once for this iteration
		private _tUnits = if (!isNull _transportGroup) then { units _transportGroup } else { [] };
		private _aliveTUnits = _tUnits select { alive _x };

		// Locate an operational vehicle with a living driver from this transport group
		private _veh = objNull;
		{
			private _candVeh = objectParent _x;
			if (!isNull _candVeh && { alive _candVeh } && { alive (driver _candVeh) } && { (driver _candVeh) in _aliveTUnits }) exitWith {
				_veh = _candVeh;
			};
		} forEach _aliveTUnits;

		if (!isNull _veh && { (leader _transportGroup) != (driver _veh) }) then {
			_transportGroup selectLeader (driver _veh);
		};

		private _leader = if (!isNull _transportGroup) then { leader _transportGroup } else { objNull };

		// Check if group is null, all crew are dead, or vehicle is destroyed/immobilized
		private _isDestroyed = isNull _transportGroup ||
			{ _aliveTUnits isEqualTo [] } ||
			{ isNull _veh } ||
			{ _veh == _leader } ||
			{ !alive _veh } ||
			{ damage _veh >= 0.9 } ||
			{ !canMove _veh };

		if (_isDestroyed) then {

			// Dismount surviving crew if allowCrewInImmobile kept them inside an immobilized hull
			{
				if (vehicle _x != _x) then {
					unassignVehicle _x;
					moveOut _x;
				};
			} forEach _aliveTUnits;

			// Release and dismount any infantry squad waiting on or riding inside this transport
			private _infRequest = if (!isNull _transportGroup) then { _transportGroup getVariable ["DNBT_AssignedInfGroup", []] } else { [] };
			if !(_infRequest isEqualTo []) then 
			{
				private _infGroup = _infRequest param [3, grpNull];
				if (!isNull _infGroup) then {
					private _aliveInfUnits = (units _infGroup) select { alive _x };
					private _aliveInf = count _aliveInfUnits;

					if (_aliveInf > 0) then {
						// Eject passengers trapped inside an immobilized transport
						{
							unassignVehicle _x;
							[_x] orderGetIn false;
							if (vehicle _x != _x) then {
								moveOut _x;
							};
						} forEach _aliveInfUnits;

						while { count (waypoints _infGroup) > 0 } do { deleteWaypoint ((waypoints _infGroup) select 0); };
						_infGroup setVariable ["DNBT_SquadState", -1, true];
						_infGroup setVariable ["DNBT_AssignedTransport", objNull, true];
						_infGroup setBehaviourStrong "AWARE";
						_infGroup setSpeedMode "NORMAL";

						private _destPos = _infRequest param [2, []];
						_infGroup setVariable ["DNBT_GroupSize", _aliveInf, true];

						if !(_destPos isEqualTo []) then {
							private _wpFallback = _infGroup addWaypoint [_destPos, 20];
							_wpFallback setWaypointType "MOVE";
							_wpFallback setWaypointStatements ["true", "(group this) setVariable ['DNBT_SquadState', 1, true];"];
						};

						(_needTransport select _commanderIndex) pushBack [_aliveInf, _infRequest select 1, _destPos, _infGroup];
					};
				};
			};

			// Clean up any remaining helipads
			if (!isNull _veh) then {
				private _rtbData = _veh getVariable ["DNBT_RTBHeli", []];
				if !(_rtbData isEqualTo []) then { deleteVehicle (_rtbData select 1); };
				{ deleteVehicle _x; } forEach (_veh getVariable ["DNBT_CurrentHeliPads", []]);
			};
		} 
		else 
		{
			// Recall intact busy transport if its assigned infantry squad was unlinked, wiped out, or reassigned
			if (!(_transportGroup getVariable ["DNBT_AssetAvailable", true])) then {
				
				private _curWP = currentWaypoint _transportGroup;
				private _wpTotal = count (waypoints _transportGroup);
				private _curWPType = if (_curWP < _wpTotal) then { waypointType [_transportGroup, _curWP] } else { "NONE" };

				private _infRequest = _transportGroup getVariable ["DNBT_AssignedInfGroup", []];
				if (_infRequest isEqualTo []) then {
					private _savedInt = _transportGroup getVariable ["DNBT_CurrentIntermediatePos", []];
					if (!(_savedInt isEqualTo []) && { _curWP == (_wpTotal - 1) } && { (_veh distance2D _savedInt) > 150 }) then {
						[_transportGroup, true] call DNBT_fnc_transportPoolRTB;
					};
				} else {
					private _infGroup = _infRequest param [3, grpNull];
					private _infUnits = if (!isNull _infGroup) then { units _infGroup } else { [] };
					private _anyAboard = (_infUnits findIf { alive _x && { vehicle _x == _veh } }) != -1;
					private _anyInfAlive = (_infUnits findIf { alive _x }) != -1;

					// Check whether the infantry group still has an active GETIN waypoint
					private _hasGetInWP = false;
					if (_anyInfAlive) then {
						private _infWPs = waypoints _infGroup;
						for "_w" from (currentWaypoint _infGroup) to ((count _infWPs) - 1) do {
							if ((waypointType [_infGroup, _w]) == "GETIN") exitWith {
								_hasGetInWP = true;
							};
						};
					};

					private _assignedTrans = if (!isNull _infGroup) then { _infGroup getVariable ["DNBT_AssignedTransport", objNull] } else { objNull };
					private _stillLinked = (_assignedTrans isEqualTo _transportGroup) || { _anyAboard } || { _hasGetInWP };

					private _isOrphaned = isNull _infGroup ||
						{ !_anyInfAlive } ||
						{ _infGroup getVariable ["DNBT_InCombinedSquad", false] } ||
						{ !_stillLinked };

					if (!_isOrphaned && { !(_assignedTrans isEqualTo _transportGroup) }) then {
						// Frontline shift cleared DNBT_AssignedTransport while squad was still boarding/aboard — restore the link
						_infGroup setVariable ["DNBT_AssignedTransport", _transportGroup, true];
					};	

					if (_isOrphaned) then {
						if (!isNull _infGroup) then {
							if ((_infGroup getVariable ["DNBT_AssignedTransport", grpNull]) isEqualTo _transportGroup) then {
								_infGroup setVariable ["DNBT_AssignedTransport", objNull, true];
							};

							_infGroup setBehaviourStrong "AWARE";

							{
								if (alive _x) then {
									unassignVehicle _x;
									[_x] orderGetIn false;
									if (vehicle _x == _veh) then {
										moveOut _x;
									};
								};
							} forEach _infUnits;

							for "_w" from ((count (waypoints _infGroup)) - 1) to (currentWaypoint _infGroup) step -1 do {
								if ((waypointType [_infGroup, _w]) in ["GETIN", "GETOUT"]) then {
									deleteWaypoint [_infGroup, _w];
								};
							};
						};
						
						if (!_anyAboard) then {
							_transportGroup setVariable ["DNBT_CurrentIntermediatePos", [], true];
						};
						_transportGroup setVariable ["DNBT_AssignedInfGroup", [], true];
						[_transportGroup, true] call DNBT_fnc_transportPoolRTB;
					};
				};
			};
			
			// Keep active transport in the pool
			_cleanedTransportPool pushBack _x;
		};
	} forEach (_currentTransportPool select _commanderIndex);

	_newTransportPool pushBack _cleanedTransportPool;



	// ==================== UPDATE NEED TRANSPORT ====================
	
	// Only keep groups if they exist, are not already assigned a transport, still have >1km to travel, and are not exhausted
	private _cleanedNeedTransport = [];
	private _seenGroups = [];
	{
		private _group = _x select 3;

		if (!isNull _group && { !(_group in _seenGroups) }) then
		{
			private _assignedTrans = _group getVariable ["DNBT_AssignedTransport", objNull];
			if (!isNull _assignedTrans) then {
				private _tLeader = leader _assignedTrans;
				private _tVeh = if (!isNull _tLeader) then { vehicle _tLeader } else { objNull };
				private _transOperational = !isNull _tLeader &&
					{ ((units _assignedTrans) findIf { alive _x }) != -1 } &&
					{ !isNull _tVeh } &&
					{ _tVeh != _tLeader } &&
					{ alive _tVeh } &&
					{ canMove _tVeh };
				private _stillPaired = _transOperational && { (((_assignedTrans getVariable ["DNBT_AssignedInfGroup", []]) param [3, objNull]) isEqualTo _group) };
				if (!_stillPaired) then {
					_group setVariable ["DNBT_AssignedTransport", objNull, true];
					_assignedTrans = objNull;
				};
			};

			if (isNull _assignedTrans) then
			{
				private _dist = (position leader _group) distance2D (_x select 2);

				// If distance is less than 1km they can walk
				if (_dist > 1000) then
				{
					private _aliveGroup = { alive _x } count (units _group);
					if ((_aliveGroup >= ((_x select 0) * _exhaustRatio)) || { _aliveGroup >= 2 }) then
					{
						// Refresh group size so casualty-reduced squads fit smaller transports at HQ
						_group setVariable ["DNBT_GroupSize", _aliveGroup, true];
						_seenGroups pushBack _group;
						_cleanedNeedTransport pushBack [_aliveGroup, _dist, _x select 2, _group];
					};
				};
			};
		};
	} forEach (_needTransport select _commanderIndex);

	_newNeedTransport pushBack _cleanedNeedTransport;
};

[_newTransportPool, _newNeedTransport];