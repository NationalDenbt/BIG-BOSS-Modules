params [
	"_inputObjectives",
	"_commanderSides",
	"_objectiveZoneSettings",
	"_allTerrainWeights",
	"_wTerrainArray",
	"_objInfo",
	"_commanderPos",
	"_unloadPos",
	"_minDist",
	"_maxDist",
	"_debug"
];



// ==================== TERRAIN PROCESSING ====================

// Draw objectives and calculate terrain weighting for each objective
private _objectiveOverallWeights = [];
private _objectivesZoneWeightIndex = [];
private _objectivesWeightArrays = [];

{
	private _objPos = _x select 1;
	private _zonesWeightArrays = [];
	private _zonesWeightIndex = [];
	
	// Draw objective
	// Format: [_arrayObjectiveCentre, _arrayCentre1, _arrayFlankL1, _arrayFlankR1, _arrayCentre2, _arrayFlankL2, _arrayFlankR2]
	private _currObjectiveMap = [_x, _forEachIndex, _commanderSides, _objectiveZoneSettings] call DNBT_fnc_createObjectiveZones;

	// Terrain weight index: get all squares in objective
	private _allSquares = (_currObjectiveMap select 0) + (_currObjectiveMap select 1) + (_currObjectiveMap select 2) + (_currObjectiveMap select 3) + (_currObjectiveMap select 4) + (_currObjectiveMap select 5) + (_currObjectiveMap select 6);
	
	private _weightIndex = [_allSquares, _allTerrainWeights, _objPos, 0] call DNBT_fnc_getWeightIndex;
	_objectiveOverallWeights pushBack _weightIndex;

	// Get array of terrain weight indexes for each zone and individual weights for each square
	{
		// _zoneType: 0 = whole objective, 1 = centre, 2 = flank, 3 = objective centre
		private _zoneType = 0;
		switch _forEachIndex do
		{
			case 0: {_zoneType = 3};
			case 1: {_zoneType = 1};
			case 2;
			case 3: {_zoneType = 2};
			case 4: {_zoneType = 1};
			case 5;
			case 6: {_zoneType = 2};
		};

		// Use all weights for weight index
		private _currZoneWeightIndex = [_x, _allTerrainWeights, _objPos, _zoneType] call DNBT_fnc_getWeightIndex;
		_zonesWeightIndex pushBack _currZoneWeightIndex;

		// Just use base squad weights for weight array - mechanised and motorised squads will separate for final deployment
		private _currZoneWeightArray = [_x, _wTerrainArray, _objPos, 0] call DNBT_fnc_getWeightArray;
		_zonesWeightArrays pushBack _currZoneWeightArray;
	}
	forEach _currObjectiveMap;

	// Pushback full objective arrays
	_objectivesZoneWeightIndex pushBack _zonesWeightIndex;
	_objectivesWeightArrays pushBack _zonesWeightArrays;
}
forEach _inputObjectives;



// ==================== OFF OBJECTIVE POINTS ====================

private _reconPoints = [];
private _AAPoints = [];
private _FOBPoints = [];

{
	// Get all off-obj squares ahead and behind objectives
	private _returnZones = [_objInfo, _commanderPos, _forEachIndex, _minDist, _maxDist, false] call DNBT_fnc_getOffObjZones;

	// Get recon points ahead of objectives for scouting missions
	_reconPoints pushBack ([(_returnZones select 0), _objInfo, _unloadPos, _forEachIndex, _maxDist, false] call DNBT_fnc_getReconPoints);

	// Get AA points for AA vehicle deployment
	_AAPoints pushBack ([(_returnZones select 1), _objInfo, 1] call DNBT_fnc_getAAPoints);

	// Get FOB point for repair/rearm base
	_FOBPoints pushBack ([(_returnZones select 1), _objInfo, _x, (_commanderPos select _forEachIndex), true, 1] call DNBT_fnc_getFOBPoint);
}
forEach _commanderSides;

[
	_objectiveOverallWeights,
	_objectivesZoneWeightIndex,
	_objectivesWeightArrays,
	_reconPoints,
	_AAPoints,
	_FOBPoints
]