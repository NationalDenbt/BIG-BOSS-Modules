params [
	"_transportGroup",
	["_clearExisting", true]
];

if (isNull _transportGroup) exitWith {};

private _veh = vehicle (leader _transportGroup);
private _rtbPos = _transportGroup getVariable "DNBT_RTBLand";

if (_clearExisting) then {
	while { count (waypoints _transportGroup) > 0 } do {
		deleteWaypoint ((waypoints _transportGroup) select 0);
	};
};

private _savedInt = _transportGroup getVariable ["DNBT_CurrentIntermediatePos", []];

if (!(_savedInt isEqualTo [])) then {
	private _intWP = _transportGroup addWaypoint [_savedInt, 0];
	_intWP setWaypointType "MOVE";
	_intWP setWaypointCompletionRadius 100;
	_intWP setWaypointStatements [
		"true",
		"private _veh = vehicle this;
		private _grp = group this;
		private _intPos = _grp getVariable ['DNBT_CurrentIntermediatePos', []];

		if (!(_intPos isEqualTo []) && { (_veh distance2D _intPos) <= 300 }) then {
		
			_grp setVariable ['DNBT_CurrentIntermediatePos', [], true];
		};"
	];
};

// Final return-to-base waypoint (also serves as fallback availability check)
private _rtbWP = _transportGroup addWaypoint [_rtbPos, 0];
_rtbWP setWaypointType "MOVE";
_rtbWP setWaypointCompletionRadius 100;
_rtbWP setWaypointStatements [
	"true",
	"private _veh = vehicle this;
	private _grp = group this;
	_grp setVariable ['DNBT_CurrentIntermediatePos', [], true];
	if ((!isNull _veh) && (_veh != this) && (alive _veh)) then {
		_veh setDamage 0;
		_veh setVehicleAmmo 1;
		_veh setFuel 1;
		_grp setVariable ['DNBT_AssetAvailable', true, true];
	};"
];

//start at waypoint 0
if (_clearExisting && { count (waypoints _transportGroup) > 0 }) then {
	_transportGroup setCurrentWaypoint [_transportGroup, 0];
};