params ["_selectedPoint", "_takenSquares", "_searchRadius"];

private _minSeparation = 80;
private _closestPos = _selectedPoint;
private _fallbackPos = [];
private _foundSpot = false;

// Check all road segments within radius and pick the closest one not conflicting with _takenSquares
private _nearRoads = _selectedPoint nearRoads _searchRadius;
if !(_nearRoads isEqualTo []) then
{
    private _minRoadDist = 999999;
    private _minFallbackRoadDist = 999999;

    {
        private _roadPos = getPos _x;
        private _dist = _selectedPoint distance2D _roadPos;

        if (_dist < _minFallbackRoadDist) then {
            _minFallbackRoadDist = _dist;
            _fallbackPos = _roadPos;
        };

        private _isTaken = ({ (_roadPos distance2D _x) < _minSeparation } count _takenSquares) > 0;
        if (!_isTaken && { _dist < _minRoadDist }) then {
            _minRoadDist = _dist;
            _closestPos = _roadPos;
            _foundSpot = true;
        };
    } forEach _nearRoads;
};

if (!_foundSpot) then
{
    private _maxMapX = count DNBT_AOR_Map;
    private _maxMapY = if (_maxMapX > 0) then { count (DNBT_AOR_Map select 0) } else { 0 };

    if (_maxMapX > 0 && { _maxMapY > 0 }) then
    {
        private _DNBT_AOR_OriginX = DNBT_AOR_Origin select 0;
        private _DNBT_AOR_OriginY = DNBT_AOR_Origin select 1;

        // Convert selected point to map grid coordinates (DNBT_AOR_Origin is the center of cell [0, 0])
        private _targetMapX = round (((_selectedPoint select 0) - _DNBT_AOR_OriginX) / DNBT_ChunkSize);
        private _targetMapY = round (((_selectedPoint select 1) - _DNBT_AOR_OriginY) / DNBT_ChunkSize);

        // Only search DNBT_AOR_Map if _selectedPoint falls within grid bounds; otherwise return _selectedPoint
        if (_targetMapX >= 0 && { _targetMapX < _maxMapX } && { _targetMapY >= 0 } && { _targetMapY < _maxMapY }) then
        {
            private _minDist = 999999;
            private _minFallbackGridDist = 999999;
            private _gridSteps = ceil (_searchRadius / DNBT_ChunkSize);

            private _minX = (_targetMapX - _gridSteps) max 0;
            private _maxX = (_targetMapX + _gridSteps) min (_maxMapX - 1);

            for "_x" from _minX to _maxX do 
            {
                private _row = DNBT_AOR_Map select _x;
                private _rowMaxY = count _row;
                
                private _minY = (_targetMapY - _gridSteps) max 0;
                private _maxY = (_targetMapY + _gridSteps) min (_rowMaxY - 1);

                for "_y" from _minY to _maxY do 
                {
                    private _square     = _row select _y;
                    private _pos        = _square select 0;
                    private _terrain    = _square select 1;
                    private _isMountain = _square select 2;

                    // Check if terrain is EMPTY, not a mountain, and within radius
                    if (_terrain == "EMPTY" && { !_isMountain }) then 
                    {
                        private _dist = _selectedPoint distance2D _pos;
                        if (_dist <= _searchRadius) then 
                        {
                            if ((_fallbackPos isEqualTo []) && { _dist < _minFallbackGridDist }) then {
                                _minFallbackGridDist = _dist;
                                _fallbackPos = _pos;
                            };

                            private _isTaken = ({ (_pos distance2D _x) < _minSeparation } count _takenSquares) > 0;
                            if (!_isTaken && { _dist < _minDist }) then 
                            {
                                _minDist = _dist;
                                _closestPos = _pos;
                                _foundSpot = true;
                            };
                        };
                    };
                };
            };
        };
    };

    // If every road and EMPTY square in radius was already taken, fall back to closest valid candidate
    if (!_foundSpot && { !(_fallbackPos isEqualTo []) }) then {
        _closestPos = _fallbackPos;
    };
};

_closestPos;