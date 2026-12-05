params [
	["_moduleSettings", [], [[]]]
];

// ==================== INIT ====================

private _mapDebug         = _moduleSettings select 0;
private _hudMode          = _moduleSettings select 1;
private _turnTime         = _moduleSettings select 2;
private _idleRedeploy     = _moduleSettings select 3;
private _exhaustThreshold = _moduleSettings select 4;
private _startupDelay     = _moduleSettings select 5;

private _turnNumber = 0;



// ==================== GET MODULE INPUTS ====================



//startup delay to ensure variables are filled
sleep _startupDelay;

//get commander sides from commander settings module
if (isNil "DNBT_CommanderInfo") then 
{
    waitUntil { !isNil "DNBT_CommanderInfo" };
};
private _commanderInfo = missionNamespace getVariable "DNBT_CommanderInfo";
private _commanderSides = [];
private _commanderPos = [];
private _commanderDeployTracking = [];
   {
   	_commanderSides pushBack (_x select 0);
   	_commanderPos pushBack (_x select 1);
   	_commanderDeployTracking pushBack (_x select 4);
}
forEach _commanderInfo;

private _playerSideIndex = _commanderSides find (side player);

//get objective settings from global settings variable
if (isNil "DNBT_Objective_GlobalSettings") then 
{
    waitUntil { !isNil "DNBT_Objective_GlobalSettings" };
};
private _objectiveZoneSettings = missionNamespace getVariable "DNBT_Objective_GlobalSettings";

// Fetch the array of objectives
if (isNil "DNBT_ObjectivePoints") then 
{
    waitUntil { !isNil "DNBT_ObjectivePoints" };
};
//format: SIDE, POS, DIRECTION
private _inputObjectives = missionNamespace getVariable ["DNBT_ObjectivePoints", []];

//clean any incorrect factions
{
	if (_commanderSides find (_x select 0) == -1) then
	{
		_x set [0, civilian]; 
	};
}
forEach _inputObjectives;
private _objectiveCount = count _inputObjectives;

//init base terrain weights
private _wTerrainArray = call DNBT_fnc_terrainWeightsMultipliers;
//random modifier, add fuzziness
private _mTerrainRANDOM	= 0.1; //random weight between 0 and val added to each weight

//get threat weights
private _threatMatrix = call DNBT_fnc_threatWeights;

//init info about each squad type
private _squadInfo = call DNBT_fnc_typeInfo;
//count base number of squad types (no combines squads)
private _baseCount = count (_squadInfo select 0);

// Get unload waypoints and intermediate waypoints filtered to initially active objectives
private _allUnloadPoints = missionNamespace getVariable ["DNBT_DynamicUnloadPoints", [[], [], []]];
private _unloadPos = [_allUnloadPoints, _commanderSides, _inputObjectives] call DNBT_fnc_getActiveUnloadPoints;

//Threat multipliers for responsive deployment (eg. AT deploys to zones with detected tanks)
//wForceArray = call DNBT_fnc_forceWeightMultipliers;



//off obj sizing
private _minDist = 800;
private _maxDist = 1500;

//init forces available to commander
private _registeredGroups = [[],[]]; //list of all groups registered to commander
private _assignedGroups = [[],[]]; //list of arrays of groups assigned to each objective
private _redeployGroups = [[],[]]; //groups to be redeployed at new missions or objectives next turn
private _delayedRedeployGroups = [[],[]]; //format per side: [[grp, turnsRemaining], ...]
private _capturerHoldTurns = [0, 0]; //1-turn advance pause so withdrawing defenders get a head start

private _transportPool = [[],[]]; //pool of dedicated transport vehicles
private _needTransport = [[],[]]; //pool of groups requesting transport

private _supportPool = [[],[]]; //repair/rearm trucks

missionNamespace setVariable ["DNBT_ReconMissions", [[],[]], true];
missionNamespace setVariable ["DNBT_AAMissions", [[],[]], true];

missionNamespace setVariable ["DNBT_NeedSupport", [[],[]], true];

//private _phases = [[],[]]; //array of current phases for each objective
//private _formations = [[],[]]; //array of current formation for each objective

//FORMAT: [ SIDE, CHANGED, POS, MARKER ]
private _objInfo = []; //information about each objective
//FORMAT: [ PHASE, PHASE CHANGED?, FORMATION, FORMATION CHANGED?, ASSIGNED FRIENDLY POWER, AVAILABLE FRIENDLY POWER, KNOWN ENEMY POWER, MOMENTUM, IDLE TURNS ]
private _objStates = [[],[]]; //Commander state at each objective



// ==================== INIT CURRENT POWER FOR RESPAWN MODULE CALCULATIONS ====================

missionNamespace setVariable ["DNBT_SideCurrentPower", [[(_commanderSides select 0), -1],[(_commanderSides select 1), -1]], true];



// ==================== INIT COMBINED SQUADS ====================

//combine _squadInfo properties for possible combined infantry/transport squads
private _allSquadInfo = [_wTerrainArray, _squadInfo] call DNBT_fnc_combineSquadInfo;
private _allTerrainWeights = _allSquadInfo select 0;
private _combinedNums = _allSquadInfo select 2;
_allSquadInfo = _allSquadInfo select 1;



// ==================== GENERATE FULL AOR & TERRAIN MAP ====================

// Build DNBT_AOR_Map once at mission start across all objectives in the campaign graph
private _graph = missionNamespace getVariable ["DNBT_ObjectiveGraph", []];
private _allMapObjectives = if !(_graph isEqualTo []) then {
	_graph apply { [_x select 2, _x select 3, _x select 4] }
} else {
	_inputObjectives
};

private _AORRef = [_allMapObjectives, _objectiveZoneSettings, _maxDist, _mapDebug] call DNBT_fnc_createAORMarker;
[_AORRef, _mapDebug] call DNBT_fnc_createMap;



// ==================== INIT OBJECTIVE DATA ====================

private _initFrontline = [
	_inputObjectives,
	_commanderSides,
	_objectiveZoneSettings,
	_allTerrainWeights,
	_wTerrainArray,
	_commanderPos,
	_unloadPos,
	[],
	[[], []],
	[[], []],
	_redeployGroups,
	[[], []],
	_minDist,
	_maxDist
] call DNBT_fnc_rebuildFrontlineData;

_objInfo        = _initFrontline select 0;
_objStates      = _initFrontline select 1;
_assignedGroups = _initFrontline select 2;
_redeployGroups = _initFrontline select 3;
private _terrainData = _initFrontline select 4;

private _objectiveOverallWeights   = _terrainData select 0;
private _objectivesZoneWeightIndex = _terrainData select 1;
private _objectivesWeightArrays    = _terrainData select 2;
private _reconPoints               = _terrainData select 3;
private _AAPoints                  = _terrainData select 4;
private _FOBPoints                 = _terrainData select 5;

// Trigger any objective-synced spawners for objectives that started active before Turn 0 force collection
if (!isNil "DNBT_fnc_triggerObjectiveSpawns") then {
	{
		[_x select 1] call DNBT_fnc_triggerObjectiveSpawns;
	} forEach _graph;
};



// ==================== MAIN LOOP ====================

while {true} do
{
	//instant load troops on first turn only to avoid chaos at spawn
	private _instantLoading = (_turnNumber == 0);



	// ==================== TICK DOWN 1-TURN WITHDRAWAL HEAD-START TIMERS ====================

	for "_cIdx" from 0 to 1 do {
		private _holdTurns = _capturerHoldTurns select _cIdx;
		if (_holdTurns > 0) then {
			_capturerHoldTurns set [_cIdx, _holdTurns - 1];
		};

		private _stillDelayed = [];
		{
			private _grp = _x select 0;
			private _turnsLeft = (_x select 1) - 1;
			if (!isNull _grp && { (units _grp findIf { alive _x }) != -1 }) then {
				if (_turnsLeft <= 0) then {
					_grp setVariable ["DNBT_SquadState", -1, true];
					(_redeployGroups select _cIdx) pushBackUnique _grp;
				} else {
					_stillDelayed pushBack [_grp, _turnsLeft];
				};
			};
		} forEach (_delayedRedeployGroups select _cIdx);
		_delayedRedeployGroups set [_cIdx, _stillDelayed];
	};



	// ==================== UPDATE STATUS OF CURRENT GROUPS & POOLS ====================

	_assignedGroups = [_assignedGroups, _redeployGroups, _objInfo, _FOBPoints, _exhaustThreshold] call DNBT_fnc_updateAssignedGroups;
	_redeployGroups = _assignedGroups select 1;
	_assignedGroups = _assignedGroups select 0;

	_transportPool = [_transportPool, _needTransport, _exhaustThreshold] call DNBT_fnc_updateTransportPool;
	_needTransport = _transportPool select 1;
	_transportPool = _transportPool select 0;

	// Delete markers for any wiped-out groups (e.g., killed mid-withdrawal) and prune null group references
	for "_cIdx" from 0 to 1 do {
		private _aliveRegistered = [];
		{
			if (!isNull _x) then {
				if (({ alive _x } count (units _x)) == 0) then {
					private _mrk = _x getVariable ["DNBT_GroupMarker", ""];
					if (_mrk != "" && { !(player in units _x) }) then {
						deleteMarker _mrk;
						_x setVariable ["DNBT_GroupMarker", "", true];
					};
				} else {
					_aliveRegistered pushBack _x;
				};
			};
		} forEach (_registeredGroups select _cIdx);
		_registeredGroups set [_cIdx, _aliveRegistered];
	};

	_supportPool = [_supportPool] call DNBT_fnc_updateSupportPool;



	// ==================== STEP FRONTLINE GRAPH & UPDATE OBJ INFO ====================

	private _frontlineChanged = [_objectiveZoneSettings, _commanderSides] call DNBT_fnc_stepObjectiveFrontline;

	if (_frontlineChanged) then
	{
		_inputObjectives = missionNamespace getVariable ["DNBT_ObjectivePoints", []];

		// Clean any non-combatant factions
		{
			if (_commanderSides find (_x select 0) == -1) then {
				_x set [0, civilian];
			};
		} forEach _inputObjectives;

		_objectiveCount = count _inputObjectives;

		// Refresh active unload positions for the new frontline objectives
		_allUnloadPoints = missionNamespace getVariable ["DNBT_DynamicUnloadPoints", [[], [], []]];
		_unloadPos = [_allUnloadPoints, _commanderSides, _inputObjectives] call DNBT_fnc_getActiveUnloadPoints;

		private _rebuilt = [
			_inputObjectives,
			_commanderSides,
			_objectiveZoneSettings,
			_allTerrainWeights,
			_wTerrainArray,
			_commanderPos,
			_unloadPos,
			_objInfo,
			_objStates,
			_assignedGroups,
			_redeployGroups,
			_delayedRedeployGroups,
			_minDist,
			_maxDist
		] call DNBT_fnc_rebuildFrontlineData;

		_objInfo               = _rebuilt select 0;
		_objStates             = _rebuilt select 1;
		_assignedGroups        = _rebuilt select 2;
		_redeployGroups        = _rebuilt select 3;
		_terrainData           = _rebuilt select 4;
		_delayedRedeployGroups = _rebuilt select 5;
		private _holdSides     = _rebuilt select 6;

		for "_cIdx" from 0 to 1 do {
			if (_holdSides select _cIdx) then {
				_capturerHoldTurns set [_cIdx, 1];
			};
		};

		_objectiveOverallWeights   = _terrainData select 0;
		_objectivesZoneWeightIndex = _terrainData select 1;
		_objectivesWeightArrays    = _terrainData select 2;
		_reconPoints               = _terrainData select 3;
		_AAPoints                  = _terrainData select 4;
		_FOBPoints                 = _terrainData select 5;

		// Validate active recon missions against the new frontline recon points
		_redeployGroups = [_reconPoints, _redeployGroups, _commanderPos] call DNBT_fnc_validateReconMissions;

		// Cancel pending transport requests to old objectives for reclaimed or held squads
		for "_cIdx" from 0 to 1 do {
			private _redeployed = _redeployGroups select _cIdx;
			private _delayed = (_delayedRedeployGroups select _cIdx) apply { _x select 0 };
			private _filteredRequests = (_needTransport select _cIdx) select {
				private _reqGrp = _x select 3;
				!(_reqGrp in _redeployed) && { !(_reqGrp in _delayed) }
			};
			_needTransport set [_cIdx, _filteredRequests];
		};
	}
	else
	{


		
		// ==================== UPDATE OBJ INFO ====================

		// Frontline did not shift: check for side ownership changes on currently active objectives
		_inputObjectives = missionNamespace getVariable ["DNBT_ObjectivePoints", []];
		{
			if (_forEachIndex < count _objInfo) then {
				if (((_objInfo select _forEachIndex) select 0) != (_x select 0)) then
				{
					// FORMAT: [ SIDE, CHANGED, POS, MARKER, NODE_INDEX ]
					(_objInfo select _forEachIndex) set [0, _x select 0];
					(_objInfo select _forEachIndex) set [1, true];

					// Redraw objective marker for capturing side
					private _marker = ((_objInfo select _forEachIndex) select 3);
					private _centreColor = "ColorGrey";

					if ((_x select 0 != civilian) and ((_commanderSides find (_x select 0)) != -1)) then
					{
						_centreColor = [(_x select 0), true] call BIS_fnc_sideColor;
						_marker setMarkerColor _centreColor;
					};
				}
				else
				{
					(_objInfo select _forEachIndex) set [1, false];
				};
			};
		} forEach _inputObjectives;
	};


	//for each commander side
	{
		private _commanderIndex = _forEachIndex;
		private _showSideDeploy = if (_commanderDeployTracking select _commanderIndex) then { 1 } else { 0 };


		// ==================== RESPAWN PLAYER GROUPS ====================

		
		if (_commanderIndex == _playerSideIndex) then
		{
			private _respawnDemand = missionNamespace getVariable ["DNBT_respawnPlayer", 0];
			if (_respawnDemand == 2) then
			{
				missionNamespace setVariable ["DNBT_respawnPlayer", 3, true];
				// Wait until spawn handler creates the new group and teleports player (resets state to 0)
				waitUntil { (missionNamespace getVariable ["DNBT_respawnPlayer", 0]) == 0 };
			};
		};



		// ==================== GET NEW SPAWNED FORCES ====================

		//get new spawned forces
		private _inputForces = [_registeredGroups, _commanderIndex, _x, _squadInfo, _turnNumber] call DNBT_fnc_getInputForces;
		_registeredGroups set [_commanderIndex, (_inputForces select 0)];
		(_transportPool select _commanderIndex) append (_inputForces select 2);
		(_supportPool select _commanderIndex) append (_inputForces select 3);
		_inputForces = _inputForces select 1;

		// Auto-assign newly spawned squads already within 1000m of an active objective directly to that objective
		_inputForces = [_inputForces, _assignedGroups, _objInfo, _commanderIndex, 1000] call DNBT_fnc_assignProximityGroups;
		if (isNil "_inputForces") then { _inputForces = []; };

		// If this commander is pausing 1 turn for withdrawing defenders, hold newly spawned forces until next turn too
		if ((_capturerHoldTurns select _commanderIndex) > 0 && { !(_inputForces isEqualTo []) }) then {
			{
				_x setVariable ["DNBT_SquadState", -2, true];
				(_delayedRedeployGroups select _commanderIndex) pushBack [_x, 1];
			} forEach _inputForces;
			_inputForces = [];
		};

		_inputForces append (_redeployGroups select _commanderIndex);

		// CLEAR redeploy groups for this commander after processing so they don't persist indefinitely
		_redeployGroups set [_commanderIndex, []];

		// Hold retreating vehicles (-3) in _redeployGroups until their FOB waypoint resets state to -1
		private _stillRetreating = [];
		_inputForces = _inputForces select {
			if (
				!isNull _x &&
				{ (_x getVariable ["DNBT_SquadState", -1]) == -3 } &&
				{ (_x getVariable ["DNBT_VehicleType", 0]) != 0 }
			) then {
				if ((units _x findIf { alive _x }) != -1) then {
					_stillRetreating pushBackUnique _x;
				};
				false
			} else {
				true
			};
		};
		(_redeployGroups select _commanderIndex) append _stillRetreating;



	// ==================== ASSIGN SPECIAL MISSIONS & COMBINE SQUADS ====================

		private _virtualCombinedGroups = [];

		if !(_inputForces isEqualTo []) then
		{
			private _standaloneForces = [];
			private _combinableReserved = [];
			private _withdrawingForces = [];

			{
				private _state = _x getVariable ["DNBT_SquadState", -1];
				if (_state == -3) then {
					_withdrawingForces pushBack _x;
				} else {
					if (
						(_x getVariable ["DNBT_InCombinedSquad", false]) ||
						{ !isNull (_x getVariable ["DNBT_AssignedTransport", objNull]) }
					) then {
						_combinableReserved pushBack _x;
					} else {
						_standaloneForces pushBack _x;
					};
				};
			} forEach _inputForces;

			// Recon & AA only evaluate unreserved standalone forces
			_standaloneForces = [_reconPoints, _standaloneForces, _transportPool, _objInfo, _commanderPos, _commanderIndex, _instantLoading, _showSideDeploy] call DNBT_fnc_assignReconMission;
			_standaloneForces = [_AAPoints, _standaloneForces, _commanderIndex, _showSideDeploy] call DNBT_fnc_assignAAMission;

			// Combine infantry and transport squads (already excludes -3 withdrawing squads)
			private _combinableForces = _standaloneForces + _combinableReserved;
			_virtualCombinedGroups = [_squadInfo, _combinableForces] call DNBT_fnc_combineSquads;

			// Re-merge for objective distribution (omit '+ _withdrawingForces' if retreating squads shouldn't be reassigned)
			_inputForces = _combinableForces + _withdrawingForces;
		};

		// support
		[_supportPool, _FOBPoints, _commanderIndex] call DNBT_fnc_assignSupportMission;



		// ==================== UPDATE OBJ STATES AND PHASES ====================		

		private _activeFriendlyGroups = [];
		private _knownEnemyGroups = [];
	
		{
			//calculate known enemy threat at objective and commander assessed combat momentum
			private _newState = [_commanderSides, _commanderIndex, _forEachIndex, _objStates, _assignedGroups] call DNBT_fnc_updateObjectiveState;
			_activeFriendlyGroups pushBack (_newState select 1); 
			_knownEnemyGroups pushBack (_newState select 2); 
			_newState = _newState select 0;

			//determine objective phase
			_newState = [_commanderSides, _commanderIndex, _x, _newState] call DNBT_fnc_updateObjectivePhase;

			//update states array
			(_objStates select _commanderIndex) set [_forEachIndex, _newState];		
		}
		forEach _objInfo;



		// ==================== MACRO FORCE DISTRIBUTION TO OBJECTIVES ====================

		private _objDistrib = [];
		if !(_inputForces isEqualTo []) then
		{
			private _modifiedObjectiveWeights = [_objectiveOverallWeights, (_objStates select _commanderIndex), _inputForces, _commanderIndex] call DNBT_fnc_modifyObjectiveWeights;
			private _forcesPool = [_inputForces, _virtualCombinedGroups];
			_objDistrib = [_modifiedObjectiveWeights, _forcesPool, _allSquadInfo, _baseCount, _mTerrainRANDOM, false, false] call DNBT_fnc_distributeSquads;
		}
		else
		{
			// Empty distribution bucket per objective so stationed/idle/capture logic still runs
			for "_o" from 0 to (_objectiveCount - 1) do {
				_objDistrib pushBack [[], []];
			};
		};

		//init transport pool request array for this turn
		private _needTransportSide = _needTransport select _commanderIndex;

		{
			private _objIndex = _forEachIndex;

			//get new reinforcement groups and groups already assigned to objective
			private _objTotalForces = +((_assignedGroups select _commanderIndex) select _objIndex);
			private _objStationedForces = +_objTotalForces;
			_objTotalForces insert [-1, (_x select 0), true]; 

			//save all troops assigned to objective
			(_assignedGroups select _commanderIndex) set [_objIndex, _objTotalForces];



			// ==================== FSM TO DETERMINE OBJECTIVE FORMATIONS ====================

			//get objective state and available squads for formation calculation
			private _objState = (_objStates select _commanderIndex) select _objIndex;

			//choose current formation with FSM and get objective zones
			_objState = [_objState, _objTotalForces ] call DNBT_fnc_selectFormationFSM;
			private _formationZones = [_commanderIndex, (_objState select 2)] call DNBT_fnc_objectiveFormations;

			//update objstates with change
			(_objStates select _commanderIndex) set [_objIndex, _objState];	

			// if formation or phase has changed redeploy all available troops (excluding squads currently assigned a transport pool lift)
			private _poolToDistribute = +_x; // Use + to create a local copy and avoid mutating _x directly

			if ((_objState select 1) or (_objState select 3)) then
			{
				private _validStationed = _objTotalForces select { 
					isNull (_x getVariable ["DNBT_AssignedTransport", objNull])
				};

				_poolToDistribute set [0, _validStationed];
			}
			else
			{
				// add idle groups to redeploy (excluding squads already assigned a transport)
				{
					if (isNull (_x getVariable ["DNBT_AssignedTransport", objNull])) then {
						private _idleTurns = _x getVariable ["DNBT_SquadState", -1];
						if (_idleTurns == -1 || _idleTurns > _idleRedeploy) then
						{
							(_poolToDistribute select 0) pushBackUnique _x;
						};
					};
				} forEach _objStationedForces;
			};



			// ==================== SPECIAL MISSION: OBJECTIVE CAPTURE ====================

			private _currPhase = _objState select 0;
			private _captureGroups = [];

			if (_currPhase in ["ATTACK", "DEFEND"]) then
			{
				private _objPos = (_objInfo select _objIndex) select 2;
				_captureGroups = [_objTotalForces, _objectivesZoneWeightIndex, _objPos, _squadInfo, _objIndex, (_unloadPos select _commanderIndex), _currPhase, (_commanderPos select _commanderIndex), _instantLoading, _needTransportSide, _showSideDeploy] call DNBT_fnc_specialMissionObjCapture;			
			}
			else
			{
				// Reset capture mission tags when objective drops back to STAGE so squads redeploy normally
				{
					if ((_x getVariable ["DNBT_SpecialMission", -1]) == 0) then {
						_x setVariable ["DNBT_SpecialMission", -1, true];
					};
				} forEach _objTotalForces;
			};

			// Virtual stationed forces list to include groups assigned to Zone 0
			private _effectiveStationedForces = +(_activeFriendlyGroups select _objIndex);

			if (count _captureGroups > 0) then
			{
				{
					private _captureGroup = _x;

					// Register in Zone 0 for threat calculation
					_captureGroup setVariable ["DNBT_CurrentZoneIndex", 0];
					_effectiveStationedForces pushBackUnique _captureGroup;

					// Remove capture groups from pool to distribute so micro distribution doesn't send them elsewhere
					private _foundIdx = (_poolToDistribute select 0) find _captureGroup;
					if (_foundIdx != -1) then 
					{	
						(_poolToDistribute select 0) deleteAt _foundIdx	
					};

					// Remove the single paired virtual group from pool 1 (if it exists)
        			private _virtIdx = (_poolToDistribute select 1) findIf { (_x select 1) == _captureGroup || (_x select 2) == _captureGroup };
       				if (_virtIdx != -1) then 
					{ 
						(_poolToDistribute select 1) deleteAt _virtIdx; 
					};
				} forEach _captureGroups;
			};

			

			// ==================== ROCK-PAPER-SCISSORS WEIGHTING ====================

			// Generate dynamic Threat Vector for this turn
       		private _threatVector = [_threatMatrix, (_knownEnemyGroups select _objIndex), _effectiveStationedForces, _allSquadInfo, _baseCount] call DNBT_fnc_getThreatWeights;

			//multiply terrain matrix by threat vector			
			private _threatScaledWeightIndexes = _formationZones apply 
			{
				// Get pre-computed terrain weight line for this zone
				private _baseZoneWeights = (_objectivesZoneWeightIndex select _objIndex) select _x;
				
				// Element-wise multiplication: TerrainWeight * ThreatWeight
				_baseZoneWeights vectorMultiply _threatVector
			};



			// ==================== MICRO FORCE DISTRIBUTION BETWEEN OBJECTIVE ZONES ====================

			//get weights of formation zone squares and already stationed forces for each zone
			private _formationSquaresWeights = []; 
			{ 
				_formationSquaresWeights pushBack ((_objectivesWeightArrays select _objIndex) select _x);
			}
			forEach _formationZones;		

			//distribute around objective (greedy distribution with zone blacklist)
			private _zoneDistrib = [_threatScaledWeightIndexes, _poolToDistribute, _allSquadInfo, _baseCount, _mTerrainRANDOM, true, true] call DNBT_fnc_distributeSquads;

			//insert transport paired with capture group back into array for seperate deployment
			if (count _captureGroups > 1) then
			{
    			(_zoneDistrib select 0) select 0 pushBack (_captureGroups select 1);
			};

			{



				// ==================== CHOOSE FINAL DEPLOYMENT LOCATIONS IN ZONE AND RELAY ORDERS ====================

				private _squaresWeightData = _formationSquaresWeights select _forEachIndex;

				if (count (_x select 0) > 0) then 
				{
					private _zoneGroups = _x select 0;

					// 1. Get the individual target grid locations to deploy each squad independently
					private _deployArray = [_squaresWeightData, _zoneGroups, _squadInfo, false] call DNBT_fnc_deployForces;
					
					// 2. Assign deploy waypoints natively using the pre-extracted parameters
					private _objPos = (_objInfo select _objIndex) select 2;
					private _zoneTransport = [_deployArray, _squadInfo, (_x select 1), (_unloadPos select _commanderIndex), _objPos, (_commanderSides select _commanderIndex), (_objState select 0), (_commanderPos select _commanderIndex), _instantLoading, _showSideDeploy] call DNBT_fnc_assignDeployWaypoints;
					_needTransportSide append _zoneTransport;
				};

			} forEach _zoneDistrib;
		}
		forEach _objDistrib;



		// ==================== ASSIGN TRANSPORTS FROM POOL ====================

		private _stillNeedTransport = [];
		
		if ((count _needTransportSide) > 0) then
		{
			private _newStillNeedTransport = [(_transportPool select _commanderIndex), _needTransportSide, (_unloadPos select _commanderIndex), (_commanderPos select _commanderIndex), _instantLoading] call DNBT_fnc_assignTransportPool;
			_stillNeedTransport append _newStillNeedTransport;
		};
		
		_needTransport set [_commanderIndex, _stillNeedTransport];

		// Reroute any transport still carrying an embarked squad whose waypoints were cleared by a frontline shift
		[(_transportPool select _commanderIndex), _objInfo, (_commanderPos select _commanderIndex)] call DNBT_fnc_rerouteEmbarkedTransports;



		// ==================== ASSIGN HELICOPTER STRIKE AND RECON MISSIONS ====================
		
		[(_transportPool select _commanderIndex), (_objStates select _commanderIndex), _objInfo, _commanderPos, _commanderIndex, _knownEnemyGroups, _squadInfo] call DNBT_fnc_assignHeliMissions;

		//split commander workloads between frames
		sleep 0.1;
	}
	forEach _commanderSides;



	// ==================== DEBUG & HUD NOTIFICATIONS ====================

	[
		_hudMode,
		_turnNumber,
		_objectiveZoneSettings,
		_commanderSides,
		_registeredGroups,
		_transportPool,
		_needTransport,
		_supportPool,
		_objInfo,
		_objStates
	] call DNBT_fnc_updateDebugHUD;

	// Increment turn counter
	_turnNumber = _turnNumber + 1;

	sleep _turnTime;
};