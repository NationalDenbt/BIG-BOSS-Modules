params [
	"_sideTransportPool",
	"_objInfo",
	"_sideCommanderPos"
];

{
	private _tGrp = _x select 2;
	if (!isNull _tGrp && { !(_tGrp getVariable ["DNBT_AssetAvailable", true]) }) then {
		private _infReq = _tGrp getVariable ["DNBT_AssignedInfGroup", []];
		private _wpCount = count (waypoints _tGrp);
		private _hasNoRoute = (_wpCount == 0) || { (currentWaypoint _tGrp) >= _wpCount };

		if (!(_infReq isEqualTo []) && { _hasNoRoute }) then {
			private _infGrp = _infReq select 3;
			if (!isNull _infGrp && { ({ alive _x } count (units _infGrp)) > 0 }) then {
				private _infWPs = waypoints _infGrp;
				private _newDest = if !(_infWPs isEqualTo []) then {
					waypointPosition (_infWPs select ((count _infWPs) - 1))
				} else {
					// Embarked squad has no WPs after frontline shift: target nearest active objective
					if !(_objInfo isEqualTo []) then {
						private _bestObjPos = (_objInfo select 0) select 2;
						private _bestDist = (leader _tGrp) distance2D _bestObjPos;
						{
							private _candPos = _x select 2;
							private _d = (leader _tGrp) distance2D _candPos;
							if (_d < _bestDist) then {
								_bestDist = _d;
								_bestObjPos = _candPos;
							};
						} forEach _objInfo;
						_bestObjPos
					} else {
						_infReq select 2
					}
				};

				// Overwrite stale pre-shift destination and clear old intermediate staging position
				_infReq set [1, round ((leader _tGrp) distance2D _newDest)];
				_infReq set [2, _newDest];
				_tGrp setVariable ["DNBT_AssignedInfGroup", _infReq, true];
				_tGrp setVariable ["DNBT_CurrentIntermediatePos", [], true];

				// Ensure infantry advances onto the new objective once unloaded
				if (_infWPs isEqualTo []) then {
					private _advWP = _infGrp addWaypoint [_newDest, 0];
					_advWP setWaypointType "MOVE";
				};

				if ((_x select 0) in [0, 2]) then {
					[_tGrp, _infGrp, _newDest, [], _sideCommanderPos, false, true] call DNBT_fnc_transportPoolHeliWaypoints;
				} else {
					//reroute direct to squad deploy location by not adding unload points
					[_tGrp, _infGrp, _newDest, [], [], _sideCommanderPos, false] call DNBT_fnc_transportPoolLandWaypoints;
				};
			};
		};
	};
} forEach _sideTransportPool;