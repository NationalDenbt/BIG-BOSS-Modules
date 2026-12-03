params ["_reconPoints", "_redeployGroups", "_commanderPos"];

private _allReconMissions = missionNamespace getVariable ["DNBT_ReconMissions", [[], []]];
private _matchRadius = DNBT_ChunkSize;

for "_cIdx" from 0 to 1 do
{
	private _takenPos = _allReconMissions select _cIdx;
	private _validReconPoints = _reconPoints select _cIdx;
	private _cmdPos = _commanderPos select _cIdx;
	private _validTakenPos = [];

	{
		private _deployPos = _x select 0;
		private _reconGroup = _x select 1;

		// Only evaluate living recon squads; dead/null groups are pruned automatically
		if (!isNull _reconGroup && { ({ alive _x } count (units _reconGroup)) > 0 }) then
		{
			// Check if assigned recon square still exists in the newly generated recon points
			private _isStillValid = (_validReconPoints findIf {
				(_deployPos distance2D ((_x select 3) select 0)) <= _matchRadius
			}) != -1;

			if (_isStillValid) then
			{
				// Still on a valid recon point: keep mission active and do nothing
				_validTakenPos pushBack _x;
			}
			else
			{
				// Recon point invalidated by objective change: cancel transport if en route and redeploy
				private _assignedTransport = _reconGroup getVariable ["DNBT_AssignedTransport", objNull];
				if (!isNull _assignedTransport) then
				{
					_reconGroup setVariable ["DNBT_AssignedTransport", objNull, true];
					_assignedTransport setVariable ["DNBT_AssignedInfGroup", [], true];

					while { count (waypoints _assignedTransport) > 0 } do {
						deleteWaypoint ((waypoints _assignedTransport) select 0);
					};

					private _veh = vehicle (leader _assignedTransport);
					private _rtbData = _veh getVariable ["DNBT_RTBHeli", []];

					// Disembark if on the ground, or land first if airborne before RTB
					if (!(_rtbData isEqualTo []) && { (getPosATL _veh select 2) > 5 }) then
					{
						[_assignedTransport, _reconGroup, _veh, _rtbData select 0] spawn {
							params ["_tGrp", "_iGrp", "_heli", "_rtbPos"];
							_heli land "LAND";
							waitUntil { sleep 1; isNull _heli || { !alive _heli } || { isTouchingGround _heli } || { (getPosATL _heli select 2) <= 3 } };
							if (!isNull _iGrp) then {
								{
									if (vehicle _x == _heli) then {
										unassignVehicle _x;
										moveOut _x;
									};
								} forEach (units _iGrp);
							};
							if (!isNull _tGrp && { alive _heli }) then {
								if ((damage _heli) <= 0.1) then {
									_tGrp setVariable ["DNBT_AssetAvailable", true, true];
								};
								private _wpRTB = _tGrp addWaypoint [_rtbPos, 0];
								_wpRTB setWaypointType "MOVE";
								_wpRTB setWaypointStatements [
									"true",
									"private _v = vehicle this; _v setDamage 0; _v setFuel 1; _v setVehicleAmmo 1; _v land 'LAND'; (group this) setVariable ['DNBT_AssetAvailable', true, true];"
								];
							};
						};
					}
					else
					{
						{
							if (vehicle _x != _x) then {
								unassignVehicle _x;
								moveOut _x;
							};
						} forEach (units _reconGroup);

						if ((damage _veh) <= 0.1 && { canMove _veh }) then {
							_assignedTransport setVariable ["DNBT_AssetAvailable", true, true];
						};

						private _rtbTarget = if !(_rtbData isEqualTo []) then { _rtbData select 0 } else { _cmdPos };
						private _wpRTB = _assignedTransport addWaypoint [_rtbTarget, 0];
						_wpRTB setWaypointType "MOVE";
						if !(_rtbData isEqualTo []) then {
							_wpRTB setWaypointStatements [
								"true",
								"private _v = vehicle this; _v setDamage 0; _v setFuel 1; _v setVehicleAmmo 1; _v land 'LAND'; (group this) setVariable ['DNBT_AssetAvailable', true, true];"
							];
						};
					};
				};

				// Reset squad state and waypoints so it redeploys this turn
				while { count (waypoints _reconGroup) > 0 } do {
					deleteWaypoint ((waypoints _reconGroup) select 0);
				};

				_reconGroup setVariable ["DNBT_SquadState", -1, true];
				_reconGroup setVariable ["DNBT_CurrentZoneIndex", -1, true];
				_reconGroup setVariable ["DNBT_SpecialMission", -1, true];

				(_redeployGroups select _cIdx) pushBackUnique _reconGroup;
			};
		};
	} forEach _takenPos;

	_allReconMissions set [_cIdx, _validTakenPos];
};

missionNamespace setVariable ["DNBT_ReconMissions", _allReconMissions, true];

_redeployGroups