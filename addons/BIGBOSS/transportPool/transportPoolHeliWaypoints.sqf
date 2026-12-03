params ["_transportGroup", "_infGroup", "_destination", "_takenHeliSquares", "_commanderPos", "_instantLoading", "_enableFX"];

//clear active heli recon loop
_transportGroup setVariable ["DNBT_ReconActive", false];
private _reconHandle = _transportGroup getVariable ["DNBT_ReconLoopHandle", scriptNull];
if (!isNull _reconHandle && { !scriptDone _reconHandle }) then {
	terminate _reconHandle;
};
_transportGroup setVariable ["DNBT_ReconLoopHandle", scriptNull];

private _takenSquares = [];

// Get heli size
private _heliSize = (_transportGroup getVariable ["DNBT_HeliData", [true, 15]]) select 1;

// Get best LZ pos and flatten Z to 0 AGL
private _lzPos = [_destination, 500, _takenHeliSquares, _commanderPos, _heliSize] call DNBT_fnc_findLZPos;
private _lzdir = _lzPos select 2;
_takenSquares pushBack (_lzPos select 1);
_lzPos = [(_lzPos select 0) select 0, (_lzPos select 0) select 1, 0];

// Create invisible helipad to help AI land
private _lzPad = "Land_HelipadEmpty_F" createVehicle _lzPos;
_lzPad setDir _lzdir;

// Mark group as in transit / out of combat
_infGroup setVariable ["DNBT_SquadState", -2, true];



// ==================== ASSIGN TRANSPORT WAYPOINTS ====================

private _vehicle = vehicle (leader _transportGroup);

driver _vehicle allowFleeing 0;
driver _vehicle disableAI "TARGET";

// Heli RTB pos flattened to 0 AGL
private _rtbData = _vehicle getVariable ["DNBT_RTBHeli", [_commanderPos, objNull]];
private _rawRtbPos = _rtbData select 0;
private _rtbPos = [_rawRtbPos select 0, _rawRtbPos select 1, 0];

// Helipad garbage collection
private _currPads = _vehicle getVariable ["DNBT_CurrentHeliPads", []];
{
	deleteVehicle _x;
} forEach _currPads;

_currPads = [_lzPad];

// Clear existing waypoints for transport group
while {count (waypoints _transportGroup) > 0} do { deleteWaypoint ((waypoints _transportGroup) select 0); };

// Remove any stale GETIN/GETOUT waypoints on infantry before inserting updated ones
for "_w" from ((count (waypoints _infGroup)) - 1) to 0 step -1 do {
	if ((waypointType [_infGroup, _w]) in ["GETIN", "GETOUT"]) then {
		deleteWaypoint [_infGroup, _w];
	};
};

private _wpInsertIdx = 0;

if (_instantLoading) then 
{
	// Teleport infantry into vehicle (only units not already inside)
	{
		if (vehicle _x != _vehicle) then {
			_x moveInCargo _vehicle;
		};
	} forEach units _infGroup;
} 
else 
{
	private _alreadyEmbarked = ({ (vehicle _x) == _vehicle } count (units _infGroup)) > 0;
	if (!_alreadyEmbarked) then {
		// Purge stale combat memory (>15s old) and request soft AWARE (self-reversing if shot at)
		{
			private _grp = _x;
			{ _grp forgetTarget _x; } forEach (_grp targets [true, 0, [], 15]);
			_grp setBehaviour "AWARE";
		} forEach [_infGroup, _transportGroup];

		private _pickupPos = _rtbPos;

		if ((getPos (leader _infGroup) distance2D _rtbPos) > 1000) then
		{
			// Get best pickup pos
			private _newPickupPos = [getPos (leader _infGroup), 500, _takenHeliSquares, _commanderPos, _heliSize] call DNBT_fnc_findLZPos;
			private _pickupDir = _newPickupPos select 2;
			_takenSquares pushBack (_newPickupPos select 1);
			_pickupPos = [(_newPickupPos select 0) select 0, (_newPickupPos select 0) select 1, 0];

			private _meetPad = "Land_HelipadEmpty_F" createVehicle _pickupPos;
			_meetPad setDir _pickupDir;

			_currPads pushBack _meetPad;
		};

		// Infantry board vehicle
		private _infPos = [_pickupPos, (_heliSize + 10), (_heliSize + 20), 2, 0, -1, 0, [], [_pickupPos, _pickupPos]] call BIS_fnc_findSafePos;
		_infPos = [_infPos select 0, _infPos select 1, 0];
		private _infWP0 = _infGroup addWaypoint [_infPos, 0, _wpInsertIdx];
		_infWP0 setWaypointType "GETIN";
		_wpInsertIdx = _wpInsertIdx + 1;
		

		private _transWP0 = _transportGroup addWaypoint [_pickupPos, 0];
		_transWP0 setWaypointType "MOVE";
		_transWP0 setWaypointStatements 
		[
			"true",
			"vehicle this land 'GET IN';"
		];

		private _transWP1 = _transportGroup addWaypoint [_pickupPos, 0];
		_transWP1 setWaypointType "LOAD";

		// Synchronise
		_infWP0 synchronizeWaypoint [_transWP1];
	};
};

// Vehicle unload waypoint
private _transWP2 = _transportGroup addWaypoint [_lzPos, 0];
_transWP2 setWaypointType "TR UNLOAD";
_transWP2 setWaypointStatements 
[
	"true",
	"private _veh = vehicle this;
	private _grp = group this;
	private _infReq = _grp getVariable ['DNBT_AssignedInfGroup', []];
	if !(_infReq isEqualTo []) then {
		private _infGrp = _infReq select 3;
		if (!isNull _infGrp) then { _infGrp setVariable ['DNBT_AssignedTransport', objNull, true]; };
	};
	_grp setVariable ['DNBT_AssignedInfGroup', [], true];
	if ((damage _veh) <= 0.1) then {
		_grp setVariable ['DNBT_AssetAvailable', true, true];
	};
	{
		unassignVehicle _x;
		[_x] orderGetIn false;
	} forEach (assignedCargo _veh);
	driver _veh enableAI 'TARGET';"
];

// Infantry unload waypoint (inserted right after GETIN if added, or at index 0 if already embarked)
private _infWP1 = _infGroup addWaypoint [_lzPos, 20, _wpInsertIdx];
_infWP1 setWaypointType "GETOUT";
_infWP1 setWaypointStatements
[
	"true",
	"private _grp = group this;
	_grp setVariable ['DNBT_SquadState', 1, true];
	_grp setVariable ['DNBT_AssignedTransport', objNull, true];
	{ unassignVehicle _x; [_x] orderGetIn false; } forEach (units _grp);"
];



// ==================== HELI RTB ====================

private _transRTB = _transportGroup addWaypoint [_rtbPos, 1];
_transRTB setWaypointType "MOVE";
_transRTB setWaypointStatements 
[
	"true",
	"private _veh = vehicle this;
	_veh setDamage 0;
	_veh setFuel 1;
	_veh setVehicleAmmo 1;
	_veh land 'LAND';
	(group this) setVariable ['DNBT_AssetAvailable', true, true];"
];



// Update helipads for garbage collector
_vehicle setVariable ["DNBT_CurrentHeliPads", _currPads, true];

if (_enableFX) then 
{
	private _smoketrig = createTrigger ["EmptyDetector", _lzPos, false];  
	_smoketrig setTriggerArea [70, 70, 0, false];  
	_smoketrig setTriggerActivation ["ANY", "PRESENT", false];  
	
	_smoketrig setVariable ["targetVehicle", _vehicle];
	_smoketrig setVariable ["lzPosition", _lzPos];

	_smoketrig setTriggerStatements [
		"(thisTrigger getVariable ['targetVehicle', objNull]) in thisList",   
		"[thisTrigger] spawn {  
			params ['_trg'];
			private _lzPos = _trg getVariable ['lzPosition', [0,0,0]];
			
			sleep 4;  
			
			for '_i' from 0 to (random 3) do {  
				private _smoke = 'G_40mm_Smoke' createVehicle ([[[_lzPos, 25]], []] call BIS_fnc_randomPos);  
				sleep (random 6);
			};   
			
			deleteVehicle _trg;
		}",  
		""
	];
};

_takenSquares;