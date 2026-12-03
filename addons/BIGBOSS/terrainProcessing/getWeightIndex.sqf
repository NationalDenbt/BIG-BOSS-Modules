params ["_squaresArray", "_wTerrainArray", "_objectivePos", "_zoneType"];

private _areaSize = count _squaresArray;

//weights array format [[WEIGHTS],[MULTIPLIERS]]
//set terrain weights [SMALL, INF, TANK]
private _wTerrainEMPTY       = (_wTerrainArray select 0) select 0;
private _wTerrainWATER       = (_wTerrainArray select 0) select 1;
private _wTerrainFOREST      = (_wTerrainArray select 0) select 2;
private _wTerrainDENSEFOREST = (_wTerrainArray select 0) select 3;
private _wTerrainSTRUCTURE   = (_wTerrainArray select 0) select 4;
private _wTerrainNOACCESS    = (_wTerrainArray select 0) select 5;

//set terrain modifiers [SMALL, INF, TANK]
private _mTerrainMOUNTAIN   = (_wTerrainArray select 1) select 0;
private _mTerrainROAD       = (_wTerrainArray select 1) select 1;
private _mTerrainHILLTOP    = (_wTerrainArray select 1) select 2;
private _mTerrainVISIBILITY = (_wTerrainArray select 1) select 3;

//set zone modifiers [SMALL, INF, TANK]
private _zmFLANK            = (_wTerrainArray select 2) select 0;
private _zmCENTRE           = (_wTerrainArray select 2) select 1;
private _zmOBJECTIVE        = (_wTerrainArray select 2) select 2;

//initialise suitability for [SMALL, INF, TANK]
private _suitability = [];
_suitability resize [(count _wTerrainEMPTY), 0];

private _watchPos = ATLToASL _objectivePos;

//get suitability of each square in zone
for "_i" from 0 to (_areaSize - 1) do 
{
    private _currentSquare = DNBT_AOR_Map select ((_squaresArray select _i) select 0) select ((_squaresArray select _i) select 1);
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

    //modify if MOUNTAIN
    if (_currentSquare select 2) then
    {
        _terrainWeight = _terrainWeight vectorAdd _mTerrainMOUNTAIN;
    };

    //modify if ROAD
    if (_currentSquare select 3) then
    {
        _terrainWeight = _terrainWeight vectorAdd _mTerrainROAD;
    };

    //modify if HILLTOP
    if (_currentSquare select 4) then
    {
        _terrainWeight = _terrainWeight vectorAdd _mTerrainHILLTOP;
    };

    //modify if VISIBILITY (only add for zone weighting, pointless for whole obj)
    private _squarePos = _currentSquare select 0;
    
    private _visible = [_squarePos, _watchPos] call DNBT_fnc_checkVisibility;

    if ((_visible) and (_zoneType != 0)) then
    {
        //if no terrain between square and objective
        _terrainWeight = _terrainWeight vectorAdd _mTerrainVISIBILITY;
    };

    _terrainWeight = _terrainWeight vectorMultiply _binaryVector;

    _suitability = _suitability vectorAdd _terrainWeight;
};

//find average suitability
_suitability = _suitability apply 
{
    _x  / _areaSize;
};

//modify suitability for zone weights
//_zoneType: 0 = whole objective, 1 = centre, 2 = flank, 3 - objective centre
switch _zoneType do
{
    case 1: {_suitability = _suitability vectorAdd _zmCENTRE;};
    case 2: {_suitability = _suitability vectorAdd _zmFLANK};
    case 3: {_suitability = _suitability vectorAdd _zmOBJECTIVE};
};

_suitability;