params ["_assignedGroups", "_redeployGroups", "_objInfo", "_FOBPoints", "_exhaustRatio"];

private _enemyGroups = [];

for "_commanderIndex" from 0 to 1 do
{
	private _prunedGroups = _assignedGroups select _commanderIndex;
	private _returnGroups = [];
	{
		private _newAssignedRow = [];
		private _objPos = (_objInfo select _forEachIndex) select 2;

		{
			// Clean up completely destroyed groups
			if (!isNull _x) then
			{
				// Read custom group variables safely
				private _vehicleType = _x getVariable ["DNBT_VehicleType", 0];
				
				// ==================== INFANTRY SQUADS ====================
				if (_vehicleType == 0) then
				{
					private _groupSize = _x getVariable ["DNBT_GroupSize", 1];
					private _aliveGroup = { alive _x } count (units _x);

					// Check if group is operational
					if ((_aliveGroup >= (_groupSize * _exhaustRatio)) or (_aliveGroup >= 2)) then
					{
						// Check if group in combat
						private _squadState = _x getVariable ["DNBT_SquadState", 0];
						if (_squadState >= 0) then
						{
							if ((combatBehaviour _x) == "COMBAT") then 
							{
								_x setVariable ["DNBT_SquadState", 0, true];
							}
							else
							{
								_x setVariable ["DNBT_SquadState", (_squadState + 1), true];
							};
						};

						// Retain group in objective assignment
						_newAssignedRow pushBackUnique _x;
					}
					else
					{
						// Keep exhausted squads assigned until their transport delivers them to the objective
						private _pairedTrans = _x getVariable ["DNBT_PairedGroup", objNull];
						private _inTransportTransit = !isNull (_x getVariable ["DNBT_AssignedTransport", objNull]) || {
							(_x getVariable ["DNBT_InCombinedSquad", false]) && { !isNull _pairedTrans } && {
								((_x getVariable ["DNBT_SquadState", -1]) == -2) || { ({ (vehicle _x) != _x } count (units _x)) > 0 }
							}
						};

						if (_inTransportTransit) then
						{
							_newAssignedRow pushBack _x;
						}
						else
						{
							// Unpair any combined transport before deregistering
							if (_x getVariable ["DNBT_InCombinedSquad", false]) then {
								_x setVariable ["DNBT_InCombinedSquad", false, true];
								_x setVariable ["DNBT_PairedGroup", objNull, true];
								if (!isNull _pairedTrans) then {
									_pairedTrans setVariable ["DNBT_InCombinedSquad", false, true];
									_pairedTrans setVariable ["DNBT_PairedGroup", objNull, true];
									if ((_pairedTrans getVariable ["DNBT_SquadState", -1]) == -2) then {
										_pairedTrans setVariable ["DNBT_SquadState", 1, true];
									};
								};
							};

							private _marker = _x getVariable ["DNBT_GroupMarker", ""];
							if ((_marker != "") and !(player in units _x)) then { deleteMarker _marker; };

							while {count (waypoints _x) > 0} do { deleteWaypoint ((waypoints _x) select 0); };
							private _wpMove = _x addWaypoint [_objPos, 0];
							_wpMove setWaypointType "SAD";
						};
					};
				}

				// ==================== VEHICLES & TRANSPORTS ====================
				else
				{
					// Fetch all vehicles associated with the group
					private _groupVehicles = [_x, true] call BIS_fnc_groupVehicles;

					// Check if the group still has at least one operational vehicle
					private _hasValidVehicle = { alive _x } count _groupVehicles > 0;

					if (_hasValidVehicle) then
					{
						// Check if any vehicle in the group is immobile
						private _isImmobile = false;
						{
							if (!canMove _x) exitWith { _isImmobile = true; };
						} forEach _groupVehicles;

						if (_isImmobile) then
						{
							//add support request to bring repair truck to vehicle

							private _squadPower = _x getVariable ["DNBT_SquadPower", 1];

							private _supportRequests = missionNamespace getVariable ["DNBT_NeedSupport", [[],[]]];
							_supportRequests select _commanderIndex pushBackUnique [_squadPower, _x];
							missionNamespace setVariable ["DNBT_NeedSupport", _supportRequests, true];
						};

						// Check if any vehicle in the group is damaged over 25% or out of ammo
						private _withdrawFromFight = false;
						{
							if (((damage _x) > 0.25) || _isImmobile || (!someAmmo _x)) exitWith { _withdrawFromFight = true; };
						} forEach _groupVehicles;

						if (_withdrawFromFight) then
						{
							// Sever combined squad link and dismount any embarked infantry before retreating to FOB
							if (_x getVariable ["DNBT_InCombinedSquad", false]) then {
								private _pairedInf = _x getVariable ["DNBT_PairedGroup", objNull];
								_x setVariable ["DNBT_InCombinedSquad", false, true];
								_x setVariable ["DNBT_PairedGroup", objNull, true];

								if (!isNull _pairedInf) then {
									_pairedInf setVariable ["DNBT_InCombinedSquad", false, true];
									_pairedInf setVariable ["DNBT_PairedGroup", objNull, true];

									{
										if (alive _x && { (vehicle _x) in _groupVehicles }) then {
											unassignVehicle _x;
											doGetOut _x;
											[_x] orderGetIn false;
										};
									} forEach (units _pairedInf);

									for "_w" from ((count (waypoints _pairedInf)) - 1) to 0 step -1 do {
										if ((waypointType [_pairedInf, _w]) in ["GETIN", "GETOUT"]) then {
											deleteWaypoint [_pairedInf, _w];
										};
									};
									_pairedInf setVariable ["DNBT_SquadState", 1, true];
								};
							};

							// Withdraw from fight: Do NOT push to _newAssignedRow
							(_redeployGroups select _commanderIndex) pushBackUnique _x;

							while {count (waypoints _x) > 0} do { deleteWaypoint ((waypoints _x) select 0); };
							private _wpMove = _x addWaypoint [(_FOBPoints select _commanderIndex), 0];
							_wpMove setWaypointType "MOVE";

							_wpMove setWaypointStatements 
							[
								"true",
								"(group this) setVariable ['DNBT_SquadState', -1, true];"
							];

							_x setVariable ["DNBT_SquadState", -3, true];
						}
						else
						{
							// Vehicle/Transport is intact and operational
							private _squadState = _x getVariable "DNBT_SquadState";

							if (_squadState >= 0) then
							{
								if ((combatBehaviour _x) == "COMBAT") then 
								{
									_x setVariable ["DNBT_SquadState", 0, true];
								}
								else
								{
									_x setVariable ["DNBT_SquadState", (_squadState + 1), true];
								};
							};

							// Retain vehicle/transport group in objective assignment
							_newAssignedRow pushBackUnique _x;

							private _dbgVeh = vehicle (leader _x);
							private _dbgDrv = driver _dbgVeh;
						};
					}
					else
					{
						// Vehicle lost, immobilized, or abandoned - unpair any combined infantry squad
						if (_x getVariable ["DNBT_InCombinedSquad", false]) then {
							private _pairedInf = _x getVariable ["DNBT_PairedGroup", objNull];
							_x setVariable ["DNBT_InCombinedSquad", false, true];
							_x setVariable ["DNBT_PairedGroup", objNull, true];

							if (!isNull _pairedInf) then {
								_pairedInf setVariable ["DNBT_InCombinedSquad", false, true];
								_pairedInf setVariable ["DNBT_PairedGroup", objNull, true];

								{
									if (alive _x && { (vehicle _x) != _x }) then {
										unassignVehicle _x;
										doGetOut _x;
										[_x] orderGetIn false;
									};
								} forEach (units _pairedInf);

								for "_w" from ((count (waypoints _pairedInf)) - 1) to 0 step -1 do {
									if ((waypointType [_pairedInf, _w]) in ["GETIN", "GETOUT"]) then {
										deleteWaypoint [_pairedInf, _w];
									};
								};
								_pairedInf setVariable ["DNBT_SquadState", 1, true];
							};
						};

						private _marker = _x getVariable ["DNBT_GroupMarker", ""];
						if (_marker != "") then { deleteMarker _marker; };

						{ unassignVehicle _x; } forEach (units _x);

						while {count (waypoints _x) > 0} do { deleteWaypoint ((waypoints _x) select 0); };
						private _wpMove = _x addWaypoint [_objPos, 0];
						_wpMove setWaypointType "SAD";
					};
				};
			};
		} forEach _x;

		_returnGroups pushBack _newAssignedRow;
	}
	forEach _prunedGroups;
				
	// Update the target array reference every turn
	private _enemyIndex = if (_commanderIndex == 0) then { 1 } else { 0 };
	_enemyGroups pushBack flatten (_assignedGroups select _enemyIndex);
	_assignedGroups set [_commanderIndex, _returnGroups];
};

missionNamespace setVariable ["DNBT_EnemyGroups", _enemyGroups];

[_assignedGroups, _redeployGroups];