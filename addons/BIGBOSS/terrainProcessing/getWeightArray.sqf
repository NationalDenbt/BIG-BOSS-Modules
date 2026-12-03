params ["_squaresArray", "_wTerrainArray", "_objectivePos", "_debug"];

//weights array format [[WEIGHTS],[MULTIPLIERS]]
//set terrain weights [SMALL, INF, TANK]
private _wTerrainEMPTY       = (_wTerrainArray select 0) select 0;
private _wTerrainWATER       = (_wTerrainArray select 0) select 1;
private _wTerrainFOREST      = (_wTerrainArray select 0) select 2;
private _wTerrainDENSEFOREST = (_wTerrainArray select 0) select 3;
private _wTerrainSTRUCTURE   = (_wTerrainArray select 0) select 4;
private _wTerrainNOACCESS    = (_wTerrainArray select 0) select 5;

//set terrain multipliers [SMALL, INF, TANK]
private _mTerrainMOUNTAIN   = (_wTerrainArray select 1) select 0;
private _mTerrainROAD       = (_wTerrainArray select 1) select 1;
private _mTerrainHILLTOP    = (_wTerrainArray select 1) select 2;
private _mTerrainVISIBILITY = (_wTerrainArray select 1) select 3;

//deploy multipliers
private _dmTerrainROAD		= (_wTerrainArray select 3) select 0;
private _dmTerrainHILLTOP	= (_wTerrainArray select 3) select 1;
private _dmTerrainALT		= (_wTerrainArray select 3) select 2;
private _dmTerrainDIST      = (_wTerrainArray select 3) select 3;

//altitude weighting - units prefer high ground

//get height at objective
private _targetHeight = getTerrainHeight _objectivePos;

//get altitude of each square
private _altWeights = _squaresArray apply
{
    //get altitude from DNBT_AOR_Map square
    ((DNBT_AOR_Map select (_x select 0)) select (_x select 1)) select 0 select 2;
};

// Soft slope multiplier for points below target (e.g., 10% chance degradation)
private _alpha = 0.1;

// 1. Transform raw altitudes into target-biased scores BEFORE normalisation
_altWeights = _altWeights apply {
    private _delta = _x - _targetHeight;
    private _hingedScore = 0;

    if (_delta >= 0) then {
        _hingedScore = _delta;          // Linear scaling above target
    } else {
        _hingedScore = _alpha * _delta; // Attenuated, soft linear chance below target
    };

    _hingedScore
};

//normalise altitudes to range 0 - 1 then scale by ALT multiplier
private _minAlt = selectMin _altWeights;
private _rangeAlt = (selectMax _altWeights) - _minAlt;

if (_rangeAlt > 0) then {
    _altWeights = _altWeights apply 
	{ 
        private _currAltNorm = (_x - _minAlt) / _rangeAlt;
        
        // Map over multipliers and return the calculated array
        _dmTerrainALT apply 
        { 
            _x * _currAltNorm 
        };
	};
} 
else 
{
    // If all altitudes are identical, create a flat array populated with 1s (neutral multiplier)
    private _neutralArray = [];
    _neutralArray resize [(count _dmTerrainALT), 1]; 

    _altWeights = _altWeights apply { +_neutralArray }; 
};

//distance weighting - units prefer to be closer to objective
//get distance to obj at each square
private _distWeights = _squaresArray apply
{
    //get pos of point
    private _squarePos = ((DNBT_AOR_Map select (_x select 0)) select (_x select 1)) select 0;
    _squarePos distance _objectivePos; 
};

private _minDis = selectMin _distWeights;
private _rangeDis = (selectMax _distWeights) - _minDis;

//normalise distance weighting
if (_rangeDis > 0) then 
{
    _distWeights = _distWeights apply 
    { 
        private _currDistNorm = 1 - ((_x - _minDis) / _rangeDis);
        
        // Map over multipliers and return the calculated array
        _dmTerrainDIST apply 
        { 
            _x * _currDistNorm 
        };
    };
}
else
{
    // If all altitudes are identical, create a flat array populated with 1s (neutral multiplier)
    private _neutralArray = [];
    _neutralArray resize [(count _dmTerrainDIST), 1]; 

    _distWeights = _distWeights apply { +_neutralArray }; 
};

private _weightsArray = [];

{
	private _currentSquare = (DNBT_AOR_Map select (_x select 0)) select (_x select 1);
    private _terrainWeight = [];

	//get base weight
    switch (_currentSquare select 1) do 
    { 
        case "EMPTY":       {_terrainWeight = +_wTerrainEMPTY}; 
        case "WATER":       {_terrainWeight = +_wTerrainWATER}; 
        case "FOREST":      {_terrainWeight = +_wTerrainFOREST}; 
        case "DENSEFOREST": {_terrainWeight = +_wTerrainDENSEFOREST}; 
        case "STRUCTURE":   {_terrainWeight = +_wTerrainSTRUCTURE}; 
        case "NOACCESS":    {_terrainWeight = +_wTerrainNOACCESS}; 
    };

    //get binary vector to zero NO ACCESS and water elements after modifiers are added
    private _binaryVector = _terrainWeight apply 
    { 
        ceil (abs _x) 
    }; 

    //add ALT weight
	_terrainWeight = _terrainWeight vectorAdd (_altWeights select _forEachIndex);

    //add DIST weight
	_terrainWeight = _terrainWeight vectorAdd (_distWeights select _forEachIndex);

    //modify if MOUNTAIN
    if (_currentSquare select 2) then
    {
        _terrainWeight = _terrainWeight vectorAdd _mTerrainMOUNTAIN;
    };

    //modify if ROAD
    if (_currentSquare select 3) then
    {
        _terrainWeight = (_terrainWeight vectorAdd _mTerrainROAD) vectorAdd _dmTerrainROAD;
    };

    //modify if HILLTOP
    if (_currentSquare select 4) then
    {
        _terrainWeight = (_terrainWeight vectorAdd _mTerrainHILLTOP) vectorAdd _dmTerrainHILLTOP;
    };

    //modify if VISIBILITY
    private _squarePos = _currentSquare select 0;
    private _watchPos = ATLToASL _objectivePos;
    
    private _visible = [_squarePos, _watchPos] call DNBT_fnc_checkVisibility;

    if (_visible) then
    {
        //if no terrain between square and objective
        _terrainWeight = _terrainWeight vectorAdd _mTerrainVISIBILITY;

        if (_debug == 1) then
        {
            private _markerName = format ["vis_marker_%1_%2", _x select 0, _x select 1];
            private _marker = createMarker [_markerName, _squarePos];
            _marker setMarkerShape "Rectangle";
            _marker setMarkerSize [DNBT_ChunkSize / 2, DNBT_ChunkSize / 2];
            _marker setMarkerBrush "Solid";
            _marker setMarkerColor "ColorGreen";
            _marker setMarkerAlpha 1;
        };
    };

    _terrainWeight = _terrainWeight vectorMultiply _binaryVector;

    _terrainWeight pushBack _x;

    _weightsArray pushback _terrainWeight;
} 
forEach _squaresArray;
_weightsArray;