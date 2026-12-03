params ["_heliGroup", "_target", "_commanderPos", "_commanderIndex", "_approachOffset"];

// Validate target before building waypoints
private _aliveTargetUnits = if (!isNull _target) then { (units _target) select { alive _x } } else { [] };
if (isNull _target || { count _aliveTargetUnits == 0 }) exitWith {
	_heliGroup setVariable ["DNBT_AssetAvailable", true, true];
};

// Terminate any active recon scanning loop on preemption
_heliGroup setVariable ["DNBT_ReconActive", false];
private _reconHandle = _heliGroup getVariable ["DNBT_ReconLoopHandle", scriptNull];
if (!isNull _reconHandle && { !scriptDone _reconHandle }) then {
	terminate _reconHandle;
};
_heliGroup setVariable ["DNBT_ReconLoopHandle", scriptNull];

private _vehicle = vehicle (leader _heliGroup);
driver _vehicle allowFleeing 1;

// clear existing waypoints for heli group
while {count (waypoints _heliGroup) > 0} do { deleteWaypoint ((waypoints _heliGroup) select 0); };

private _tLeader = if (alive (leader _target)) then { leader _target } else { _aliveTargetUnits select 0 };
private _targetPos = (getPos _tLeader);

// ==================== GET INTERMEDIATE OFFSET ====================

private _enemyIndex = 0;
if (_commanderIndex == 0) then {_enemyIndex = 1};

private _enemyCommanderPos = _commanderPos select _enemyIndex;
private _friendlyPos = _commanderPos select _commanderIndex;



// ==================== CALCULATE STANDOFF POS ====================

// 1. Approach vector from friendly lines to the target
private _approachVec = _enemyCommanderPos vectorFromTo _friendlyPos;

// 6. Calculate the final safe standoff position 1km out on the correct flank
private _waypointPos = _targetPos vectorAdd (_approachVec vectorMultiply _approachOffset);



// ==================== STANDOFF WAYPOINT ====================

// Standoff Waypoint
private _heliWP0 = _heliGroup addWaypoint [_waypointPos, 200];
_heliWP0 setWaypointType "MOVE";
_heliWP0 setWaypointSpeed "FULL";
_heliWP0 setWaypointCompletionRadius 250;


// ==================== ATTACK WAYPOINT ====================

private _heliWPA = _heliGroup addWaypoint [_targetPos, 0];
_heliWPA setWaypointBehaviour "COMBAT";
_heliWPA setWaypointCombatMode "RED";

private _targetType = _target getVariable "DNBT_VehicleType";
private _targetVehicle = objNull;

//reveal target so heli crew dont fly around like morons getting shot
{
	_heliGroup reveal [_x, 4];
} 
forEach units _target;

if (_targetType == 0) then
{
	//Infantry target, SEEK AND DESTROY
	_heliWPA setWaypointType "SAD";
}
else
{
	//Vehicle target, DESTROY, attach to vehicle
	_targetVehicle = vehicle _tLeader;

	if (!isNull _targetVehicle && { alive _targetVehicle }) then
	{
		_heliWPA setWaypointType "DESTROY";
		_heliWPA waypointAttachVehicle _targetVehicle;

		//reveal target vehicle
		_heliGroup reveal [_targetVehicle, 4];

		{
			_x reveal [_targetVehicle, 4];
			//_x doWatch _targetVehicle;
			//_x doTarget _targetVehicle;
		}
		forEach units _heliGroup; 
	}
	else
	{
		//fallback SAD if target vehicle not found
		_heliWPA setWaypointType "SAD";
	};
};

_heliWPA setWaypointStatements
[
	"true",
	"private _vehicle = vehicle this;
	driver _vehicle disableAI 'TARGET';
	driver _vehicle disableAI 'AUTOTARGET';
	driver _vehicle disableAI 'AUTOCOMBAT';"
];



// ==================== LIVE POSITION UPDATE LOOP (FOR INFANTRY/SAD) ====================
// Dynamically updates the waypoint position every 5 seconds if tracking an infantry group

[_heliGroup, _target, _targetType, _targetVehicle] spawn {
	params ["_heliGroup", "_target", "_targetType", "_targetVehicle"];

	while {
		!isNull _heliGroup &&
		{ (units _heliGroup) findIf { alive _x } != -1 } &&
		{ (currentWaypoint _heliGroup) <= 1 } &&
		{ count (waypoints _heliGroup) >= 3 }
	} do {
		private _aliveUnits = if (!isNull _target) then { (units _target) select { alive _x } } else { [] };
		private _vehInvalid = (_targetType != 0) && { isNull _targetVehicle || !alive _targetVehicle };

		// If target is dead/invalid, skip destroy/standoff waypoints and mark available
		if (isNull _target || { count _aliveUnits == 0 } || { _vehInvalid }) exitWith {
			 
			private _curWP = currentWaypoint _heliGroup;
			// Delete in reverse index order so waypoint indices stay valid
			if (count (waypoints _heliGroup) > 1) then {
				deleteWaypoint [_heliGroup, 1];
			};
			if (_curWP == 0 && { count (waypoints _heliGroup) > 0 }) then {
				deleteWaypoint [_heliGroup, 0];
			};

			private _veh = vehicle (leader _heliGroup);
			if (!isNull _veh) then {
				driver _veh enableAI "TARGET";
				driver _veh enableAI "AUTOTARGET";
				driver _veh enableAI "AUTOCOMBAT";
			};

			_heliGroup setVariable ["DNBT_AssetAvailable", true, true];
		};

		// Once past standoff (WP 1), update moving target position & reveal
		if (currentWaypoint _heliGroup == 1) then {
			private _tLeader = if (alive (leader _target)) then { leader _target } else { _aliveUnits select 0 };
			private _revealObj = if (_targetType != 0 && { !isNull _targetVehicle }) then { _targetVehicle } else { _tLeader };

			{
				_x reveal [_revealObj, 4];
			} forEach units _heliGroup;

			if (_targetType == 0) then {
				[_heliGroup, 1] setWaypointPosition [getPos _tLeader, 0];
			};
		};

		sleep 5;
	};
};


// ==================== ROUTE BACK THROUGH STANDOFF POINT ====================

// Standoff Waypoint
private _heliWP1 = _heliGroup addWaypoint [_waypointPos, 200];
_heliWP1 setWaypointType "MOVE";
_heliWP1 setWaypointBehaviour "CARELESS";
_heliWP1 setWaypointSpeed "FULL";
_heliWP1 setWaypointStatements 
[
	"true",
	"private _vehicle = vehicle this;
	driver _vehicle enableAI 'TARGET';
	driver _vehicle enableAI 'AUTOTARGET';
	driver _vehicle enableAI 'AUTOCOMBAT';"
];



// ==================== HELI RTB ====================

//find safe LZ position in chosen area
private _rtbPos = _vehicle getVariable [
    "DNBT_RTBHeli",
    _heliGroup getVariable ["DNBT_RTBHeli", [getPos _vehicle, objNull]]
];
_rtbPos = _rtbPos select 0;

private _heliRTB = _heliGroup addWaypoint [_rtbPos, 0];
_heliRTB setWaypointType "MOVE";
_heliRTB setWaypointStatements 
[
    "true",
    "private _veh = vehicle this;
    _veh setDamage 0;
    _veh setFuel 1;
    _veh setVehicleAmmo 1;
    _veh land 'LAND';
    (group this) setVariable ['DNBT_AssetAvailable', true, true];"
];
    

