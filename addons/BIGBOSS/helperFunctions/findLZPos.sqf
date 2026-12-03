params ["_targetPos", "_radius", "_alreadyTaken", "_commanderPos", "_heliSize"];

private _targetX = _targetPos select 0;
private _targetY = _targetPos select 1;

private _originX = DNBT_AOR_Origin select 0;
private _originY = DNBT_AOR_Origin select 1;

// Calculate index boundaries based on radius using DNBT_ChunkSize (100m)
private _minXIndex = floor (((_targetX - _radius) - _originX) / DNBT_ChunkSize);
private _maxXIndex = ceil (((_targetX + _radius) - _originX) / DNBT_ChunkSize);
private _minYIndex = floor (((_targetY - _radius) - _originY) / DNBT_ChunkSize);
private _maxYIndex = ceil (((_targetY + _radius) - _originY) / DNBT_ChunkSize);

// Clamp indices to DNBT_AOR_Map boundaries
_minXIndex = (_minXIndex max 0) min (count DNBT_AOR_Map - 1);
_maxXIndex = (_maxXIndex max 0) min (count DNBT_AOR_Map - 1);
private _maxRowY = (count (DNBT_AOR_Map select 0) - 1);
_minYIndex = (_minYIndex max 0) min _maxRowY;
_maxYIndex = (_maxYIndex max 0) min _maxRowY;

private _candidatePositions = [];
private _commanderDist = _targetPos distance2D _commanderPos;

// Scan the sub-grid
for "_x" from _minXIndex to _maxXIndex do {
    private _row = DNBT_AOR_Map select _x;
    for "_y" from _minYIndex to _maxYIndex do {
        private _squareData = _row select _y;
        private _posData = _squareData select 0;
        private _terrainType = _squareData select 1;
        private _isMountain = _squareData select 2;
        private _isHilltop = _squareData select 4;

        // Criteria for a safe landing zone:
        // Must be EMPTY, not marked NOACCESS (from your flood fill pass), and not a mountain
        if !((_terrainType == "WATER") or (_terrainType == "DENSEFOREST")) then 
		{
            private _squarePos = [_posData select 0, _posData select 1];
            private _distance = _squarePos distance2D _targetPos;

            if (_distance <= _radius) then 
			{
                //get score for square
				private _score = _distance;
				
				//adjust for friendly territory;
				private _commanderDist2 = _squarePos distance2D _commanderPos;
				_score = _score - ((_commanderDist - _commanderDist2) * 0.5);

				//adjust for terrain type
				switch (_terrainType) do
				{
					case "EMPTY": 		{_score = _score - 200};
					case "NOACCESS": 	{_score = _score - 400};
					case "STRUCTURE":	{_score = _score + 100};
					case "FOREST": 		{_score = _score + 400};
				};

				if (_isHilltop) then 
				{
					_score = _score - 500
				}
				else
				{
					if (_isMountain) then {_score = _score + 500};
				};

				_candidatePositions pushBack [_score, _squarePos];	
            };
        };
    };
};

//pick best candidate
_candidatePositions sort true;
private _lzPos = _targetPos;
private _takenPos = [];
{
	//find exact safe LZ position in chosen square
	private _testlzPos = _targetPos;

	_testlzPos = [(_x select 1), 0, 150, _heliSize, 0, 0.4, 0, []] call BIS_fnc_findSafePos;

	//next square if pos alreaday taken or no good landing spot found  
	if ((_alreadyTaken find (_x select 1) == -1) and (count (_testlzPos) == 2)) exitWith
	{
		_takenPos = (_x select 1);
		_lzPos = _testlzPos;
	};
} 
forEach _candidatePositions;

// ==================== SLOPE ALIGNMENT HEADING (surfaceNormal) ====================

private _normal = surfaceNormal _lzPos;
private _bestDir = 0;
private _bestDirScore = 1e9;

for "_candDir" from 0 to 315 step 45 do {
	private _sinD = sin _candDir;
	private _cosD = cos _candDir;

	// surfaceNormal points downhill; negative dot product means nose faces uphill
	private _uphillDot  = ((_normal select 0) * _sinD) + ((_normal select 1) * _cosD);
	// Perpendicular component measures cross-slope roll
	private _crossSlope = abs (((_normal select 0) * _cosD) - ((_normal select 1) * _sinD));

	private _dirScore = (_crossSlope * 300) + (_uphillDot * 150);

	if (_dirScore < _bestDirScore) then {
		_bestDirScore = _dirScore;
		_bestDir = _candDir;
	};
};

// Return LZ pos, claimed grid square, and slope-aligned helipad direction
[_lzPos, _takenPos, _bestDir];