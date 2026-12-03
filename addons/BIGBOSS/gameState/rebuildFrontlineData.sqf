params [
	"_objectives", 
	"_commanderSides", 
	"_objectiveZoneSettings",
	"_allTerrainWeights", 
	"_wTerrainArray", 
	"_commanderPos", 
	"_unloadPos",
	"_prevObjInfo", 
	"_prevObjStates", 
	"_prevAssignedGroups", 
	"_prevRedeployGroups",
	"_prevDelayedRedeploy",
	"_minDist",
	"_maxDist"
];

// Clean up previous objective zone markers if rebuilding after a frontline shift
if !(_prevObjInfo isEqualTo []) then {
	private _debug = _objectiveZoneSettings param [7, 0];

	for "_m" from 0 to ((count _prevObjInfo) - 1) do {
		private _oldBase = format ["OBJ%1", _m];

		// Hide old terrain square debug markers covered by the previous zones before deleting them
		if (_debug in [3, 4]) then {
			{
				private _zoneMrk = _oldBase + _x;
				if (getMarkerColor _zoneMrk != "") then {
					{
						private _sqPos = ((DNBT_AOR_Map select (_x select 0)) select (_x select 1)) select 0;
						{
							(format ["%1%2", _sqPos, _x]) setMarkerAlpha 0;
						} forEach ["marker", "mountain", "road", "hilltop"];
					} forEach ([_zoneMrk] call DNBT_fnc_coveredElements);
				};
			} forEach ["ObjectiveCentre", "Centre1", "Centre2", "FlankL1", "FlankL2", "FlankR1", "FlankR2"];
		};

		{
			deleteMarker (_oldBase + _x);
		} forEach ["ObjectivePoint", "ObjectiveCentre", "Centre1", "Centre2", "FlankL1", "FlankL2", "FlankR1", "FlankR2"];
	};
};

private _newObjInfo = [];
private _newObjStates = [[], []];
private _newAssignedGroups = [[], []];
private _newRedeployGroups = [+(_prevRedeployGroups select 0), +(_prevRedeployGroups select 1)];
private _newDelayedRedeploy = [+(_prevDelayedRedeploy select 0), +(_prevDelayedRedeploy select 1)];
private _triggeredHoldSides = [false, false];

// Track which old objective indices survived into the new frontline
private _preservedOldIndices = [];

{
	private _newSide = _x select 0;
	private _newPos  = _x select 1;
	private _newNodeIdx = if (count _x > 3) then { _x select 3 } else { -1 };

	// Check if this objective was already active in the previous turn
	private _oldIdx = _prevObjInfo findIf {
		private _oldNodeIdx = if (count _x > 4) then { _x select 4 } else { -1 };
		(_newNodeIdx != -1 && { _oldNodeIdx == _newNodeIdx }) || { ((_x select 2) distance2D _newPos) < 5 }
	};

	private _objMarker = "OBJ" + (str _forEachIndex) + "ObjectivePoint";
	private _markerPos = _newPos;

	// FORMAT: [ SIDE, CHANGED, POS, MARKER, GRAPH_NODE_INDEX ]
	_newObjInfo pushBack [_newSide, false, _markerPos, _objMarker, _newNodeIdx];

	if (_oldIdx != -1) then {
		// Objective remained active (e.g., parallel lane): preserve states and assigned squads
		_preservedOldIndices pushBack _oldIdx;
		(_newObjStates select 0) pushBack (+((_prevObjStates select 0) select _oldIdx));
		(_newObjStates select 1) pushBack (+((_prevObjStates select 1) select _oldIdx));
		(_newAssignedGroups select 0) pushBack (+((_prevAssignedGroups select 0) select _oldIdx));
		(_newAssignedGroups select 1) pushBack (+((_prevAssignedGroups select 1) select _oldIdx));
	} else {
		// Newly activated frontline objective: initialize fresh states and empty group lists
		(_newObjStates select 0) pushBack ["STAGE", true, "DEFEND-MINIMUM", true, 0, 0, 0, 0, 0];
		(_newObjStates select 1) pushBack ["STAGE", true, "DEFEND-MINIMUM", true, 0, 0, 0, 0, 0];
		(_newAssignedGroups select 0) pushBack [];
		(_newAssignedGroups select 1) pushBack [];
	};
} forEach _objectives;

// Helper: hide old objective marker, break combat, optionally dismount infantry, and reset waypoints
private _DNBT_fnc_resetGroupForWithdrawal = {
	params ["_grp", ["_dismount", true]];
	{ _grp forgetTarget _x; } forEach (_grp targets [true, 0]);
	_grp setBehaviourStrong "AWARE";
	_grp setVariable ["DNBT_CurrentZoneIndex", -1, true];
	_grp setVariable ["DNBT_SpecialMission", -1, true];

	private _mrk = _grp getVariable ["DNBT_GroupMarker", ""];
	if (_mrk != "") then {
		_mrk setMarkerAlpha 0;
	};

	if (_dismount && { (_grp getVariable ["DNBT_VehicleType", 0]) == 0 }) then {
		{
			if (alive _x) then {
				if (vehicle _x != _x) then {
					moveOut _x;
				};
				unassignVehicle _x;
				[_x] orderGetIn false;
			};
		} forEach (units _grp);
	};

	while { count (waypoints _grp) > 0 } do {
		deleteWaypoint ((waypoints _grp) select 0);
	};
};

// Reclaim groups from objectives that deactivated
for "_oldIdx" from 0 to ((count _prevObjInfo) - 1) do {
	if !(_oldIdx in _preservedOldIndices) then {
		private _capturedBySide = (_prevObjInfo select _oldIdx) select 0;
		private _capturerIdx = _commanderSides find _capturedBySide;

		// Only delay the capturer if the losing side actually has surviving defenders withdrawing
		private _hasWithdrawingDefenders = false;
		if (_capturerIdx != -1) then {
			private _defenderIdx = if (_capturerIdx == 0) then { 1 } else { 0 };
			private _defenderGroups = (_prevAssignedGroups select _defenderIdx) select _oldIdx;
			_hasWithdrawingDefenders = ({ !isNull _x && { ({ alive _x } count (units _x)) > 0 } } count _defenderGroups) > 0;
		};

		for "_cIdx" from 0 to 1 do {
			private _isWithdrawingSide = (_capturerIdx != -1) && { _cIdx != _capturerIdx };
			private _holdCapturerThisObj = (_cIdx == _capturerIdx) && { _hasWithdrawingDefenders };
			if (_holdCapturerThisObj) then {
				_triggeredHoldSides set [_cIdx, true];
			};

			private _orphanedGroups = (_prevAssignedGroups select _cIdx) select _oldIdx;
			private _handledGroups = [];

			{
				private _grp = _x;
				if (!isNull _grp && { !(_grp in _handledGroups) } && { ({ alive _x } count (units _grp)) > 0 }) then {
					_handledGroups pushBackUnique _grp;

					private _isCombined = _grp getVariable ["DNBT_InCombinedSquad", false];
					private _pairedGrp = _grp getVariable ["DNBT_PairedGroup", objNull];

					// Case 1: Combined Infantry + Transport Pair
					if (_isCombined && { !isNull _pairedGrp } && { ({ alive _x } count (units _pairedGrp)) > 0 }) then {
						_handledGroups pushBackUnique _pairedGrp;

						// Strip _pairedGrp from any surviving objective so it isn't registered in two places
						{
							private _idx = _x find _pairedGrp;
							if (_idx != -1) then { _x deleteAt _idx; };
						} forEach (_newAssignedGroups select _cIdx);

						private _infMember = if ((_grp getVariable ["DNBT_VehicleType", 0]) == 0) then { _grp } else { _pairedGrp };
						private _infEmbarked = ({ vehicle _x != _x } count (units _infMember)) > 0;

						if (_isWithdrawingSide && { !_infEmbarked }) then {
							// Split unboarded withdrawing infantry from their transport so they walk out immediately
							{
								_x setVariable ["DNBT_InCombinedSquad", false, true];
								_x setVariable ["DNBT_PairedGroup", objNull, true];
								[_x] call _DNBT_fnc_resetGroupForWithdrawal;

								private _nextState = if ((_x getVariable ["DNBT_VehicleType", 0]) == 0) then { -3 } else { -1 };
								_x setVariable ["DNBT_SquadState", _nextState, true];
								(_newRedeployGroups select _cIdx) pushBackUnique _x;
							} forEach [_grp, _pairedGrp];
						} else {
							// Keep pair together (capturer hold or withdrawing infantry already aboard)
							{
								[_x, false] call _DNBT_fnc_resetGroupForWithdrawal;

								if (_holdCapturerThisObj) then {
									_x setVariable ["DNBT_SquadState", -2, true];
									private _holdWP = _x addWaypoint [getPos (leader _x), 0];
									_holdWP setWaypointType "HOLD";
									(_newDelayedRedeploy select _cIdx) pushBack [_x, 1];
								} else {
									_x setVariable ["DNBT_SquadState", -1, true];
									(_newRedeployGroups select _cIdx) pushBackUnique _x;
								};
							} forEach [_grp, _pairedGrp];
						};
					} else {
						// Case 2: Standalone Squad or Transport-Pool Passenger
						_grp setVariable ["DNBT_InCombinedSquad", false, true];
						_grp setVariable ["DNBT_PairedGroup", objNull, true];

						private _assignedTransport = _grp getVariable ["DNBT_AssignedTransport", objNull];
						private _keepEmbarked = false;

						if (!isNull _assignedTransport) then {
							private _tVeh = vehicle (leader _assignedTransport);
							private _embarkedCount = { (vehicle _x) == _tVeh } count (units _grp);

							if (_embarkedCount > 0) then {
								// Squad is already aboard: hold transport until AOR reroutes it
								_keepEmbarked = true;
								while { count (waypoints _assignedTransport) > 0 } do {
									deleteWaypoint ((waypoints _assignedTransport) select 0);
								};
								[_grp, false] call _DNBT_fnc_resetGroupForWithdrawal;
							} else {
								// Squad is still walking to the LOAD point: keep transport assigned if not withdrawing on foot
								if (!_isWithdrawingSide) then {
									_keepEmbarked = true; // Prevents _DNBT_fnc_resetGroupForWithdrawal from deleting their GETIN waypoint
								} else {
									// Withdrawing under fire: unlink so infantry walks out immediately and truck recalls
									_grp setVariable ["DNBT_AssignedTransport", objNull, true];
								};
							};
						};

						if (!_keepEmbarked) then {
							[_grp] call _DNBT_fnc_resetGroupForWithdrawal;

							if (_holdCapturerThisObj) then {
								_grp setVariable ["DNBT_SquadState", -2, true];
								private _holdWP = _grp addWaypoint [getPos (leader _grp), 0];
								_holdWP setWaypointType "HOLD";
								(_newDelayedRedeploy select _cIdx) pushBack [_grp, 1];
							} else {
								private _nextState = if (_isWithdrawingSide && { (_grp getVariable ["DNBT_VehicleType", 0]) == 0 }) then { -3 } else { -1 };
								_grp setVariable ["DNBT_SquadState", _nextState, true];
								(_newRedeployGroups select _cIdx) pushBackUnique _grp;
							};
						};
					};
				};
			} forEach _orphanedGroups;
		};
	};
};

// Rebuild terrain map, zone weights, and off-objective points strictly for active frontline objectives
private _terrainData = [
	_objectives,
	_commanderSides,
	_objectiveZoneSettings,
	_allTerrainWeights,
	_wTerrainArray,
	_newObjInfo,
	_commanderPos,
	_unloadPos,
	_minDist,
	_maxDist,
	0
] call DNBT_fnc_buildTerrain;

[
	_newObjInfo,
	_newObjStates,
	_newAssignedGroups,
	_newRedeployGroups,
	_terrainData,
	_newDelayedRedeploy,
	_triggeredHoldSides
]