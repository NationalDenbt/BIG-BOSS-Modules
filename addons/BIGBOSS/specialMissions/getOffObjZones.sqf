/*
    Description: Calculates off-objective recon zones for ALL objectives simultaneously 
                 by building a unified global bounding box and executing a single-pass 
                 grid scan against all objective markers.
*/
params ["_objInfo", "_commanderPos", "_commanderIndex", "_minDist", "_maxDist", "_debug"];

// Defensive normalization: Ensure _commanderIndex is treated as a scalar number even if passed as an array
if (_commanderIndex isEqualType []) then {
    _commanderIndex = _commanderIndex select 0;
};

private _forwardObjSquares = [];
private _rearObjSquares = [];

private _enemyIndex = if (_commanderIndex == 0) then { 1 } else { 0 };
private _enemyCommanderPos = _commanderPos select _enemyIndex;
private _friendlyCommanderPos = _commanderPos select _commanderIndex;

// Global conflict axis vector between commanders
private _vecCommanders = _enemyCommanderPos vectorDiff _friendlyCommanderPos;
private _normCommanders = vectorNormalized [-(_vecCommanders select 1), _vecCommanders select 0, 0];

// Pre-calculate origin and map dimensions for fast grid index calculation
private _DNBT_AOR_OriginX = DNBT_AOR_Origin select 0;
private _DNBT_AOR_OriginY = DNBT_AOR_Origin select 1;
private _maxMapX = count DNBT_AOR_Map;

// Arrays to track all dynamic markers globally
private _maxCircleMarkers = [];
private _minCircleMarkers = [];
private _rectMarkers = [];

// Initialize global bounding box boundaries with extreme values
private _globalMinX = 999999;
private _globalMinY = 999999;
private _globalMaxX = -999999;
private _globalMaxY = -999999;

// -----------------------------------------------------------------------------
// 1. PASS 1: CONSTRUCT MARKERS FOR ALL OBJECTIVES & COMPUTE GLOBAL BOUNDS
// -----------------------------------------------------------------------------
{
    private _objPos = _x select 2;

/*
    // Vector from objective to enemy commander and its perpendicular normal
    private _vecObjEnemy = _enemyCommanderPos vectorDiff _objPos;
    private _norm2 = vectorNormalized [-(_vecObjEnemy select 1), _vecObjEnemy select 0, 0];

    private _norm1 = +_normCommanders;
    if ((_vecObjEnemy vectorDotProduct _norm1) < 0) then 
    {
        _norm1 = _norm1 vectorMultiply -1;
    };

    // Calculate midpoint/bisector vector between norm1 and norm2 (facing enemy sector)
    private _bisector = vectorNormalized (_norm1 vectorAdd _norm2);
    private _bisectorDir = (_bisector select 0) atan2 (_bisector select 1);
    if (_bisectorDir < 0) then { _bisectorDir = _bisectorDir + 360; };

    // Max distance circle marker
    private _maxCircleName = format ["temp_max_circle_%1_%2", _forEachIndex, _commanderIndex];
    private _markerMaxCircle = createMarker [_maxCircleName, _objPos];
    _markerMaxCircle setMarkerShape "Ellipse";
    _markerMaxCircle setMarkerSize [_maxDist, _maxDist];
    _markerMaxCircle setMarkerAlpha 0.2;
    _maxCircleMarkers pushBack _markerMaxCircle;

    // Min distance circle marker (to exclude inner core)
    private _minCircleName = format ["temp_min_circle_%1_%2", _forEachIndex, _commanderIndex];
    private _markerMinCircle = createMarker [_minCircleName, _objPos];
    _markerMinCircle setMarkerShape "Ellipse";
    _markerMinCircle setMarkerSize [_minDist, _minDist];
    _markerMinCircle setMarkerAlpha 0.2;
    _minCircleMarkers pushBack _markerMinCircle;

    // Purple sector rectangle marker
    private _rectCenterOffset = _maxDist / 2;
    private _rectCenter = [
        (_objPos select 0) + ((_bisector select 0) * _rectCenterOffset),
        (_objPos select 1) + ((_bisector select 1) * _rectCenterOffset)
    ];

    private _rectName = format ["temp_sector_rect_%1_%2", _forEachIndex, _commanderIndex];
    private _markerRect = createMarker [_rectName, _rectCenter];
    _markerRect setMarkerShape "Rectangle";
    _markerRect setMarkerSize [_maxDist, _maxDist / 2];
    _markerRect setMarkerDir _bisectorDir;
    _markerRect setMarkerAlpha 0.2;
    _rectMarkers pushBack _markerRect;

    // Calculate local bounds for this objective
    private _localMinX = ((round (((_objPos select 0) - _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMinY = ((round (((_objPos select 1) - _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMaxX = ((round (((_objPos select 0) + _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMaxY = ((round (((_objPos select 1) + _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);

    // Expand the global bounding box to encompass this objective's range
    _globalMinX = _globalMinX min _localMinX;
    _globalMinY = _globalMinY min _localMinY;
    _globalMaxX = _globalMaxX max _localMaxX;
    _globalMaxY = _globalMaxY max _localMaxY;
*/
    // Max distance circle marker
    private _maxCircleName = format ["temp_max_circle_%1_%2", _forEachIndex, _commanderIndex];
    private _markerMaxCircle = createMarker [_maxCircleName, _objPos];
    _markerMaxCircle setMarkerShape "Ellipse";
    _markerMaxCircle setMarkerSize [_maxDist, _maxDist];
    _markerMaxCircle setMarkerAlpha 0.2;
    _maxCircleMarkers pushBack _markerMaxCircle;

    // Min distance circle marker (to exclude inner core)
    private _minCircleName = format ["temp_min_circle_%1_%2", _forEachIndex, _commanderIndex];
    private _markerMinCircle = createMarker [_minCircleName, _objPos];
    _markerMinCircle setMarkerShape "Ellipse";
    _markerMinCircle setMarkerSize [_minDist, _minDist];
    _markerMinCircle setMarkerAlpha 0.2;
    _minCircleMarkers pushBack _markerMinCircle;

    // forward obj zone rectangle marker

    //dimensions
    private _rectWidth = _maxDist;
    private _rectDepth = (_maxDist + _minDist) / 2; 
    private _rectCenterOffset = _rectDepth / 2;

    //rotation
    private _dirEnemyCommander = _objPos vectorFromTo  _enemyCommanderPos;
    private _dirCombatAxis = _friendlyCommanderPos vectorFromTo  _enemyCommanderPos;

    private _dirObjZones = [(_dirEnemyCommander select 0) + (_dirCombatAxis select 0), (_dirEnemyCommander select 1) + (_dirCombatAxis select 1)];
    _dirObjZones = vectorNormalized [_dirObjZones select 0, _dirObjZones select 1];

    private _rectCenter = [
        (_objPos select 0) + ((_dirObjZones select 0) * _rectCenterOffset),
        (_objPos select 1) + ((_dirObjZones select 1) * _rectCenterOffset)
    ];

    // Convert the averaged vector back into a 0-360 bearing
    private _dirObjZones = (_dirObjZones select 0) atan2 (_dirObjZones select 1);
    if (_dirObjZones < 0) then { _dirObjZones = _dirObjZones + 360 };

    //objective forward zone marker
    private _rectName = format ["temp_sector_rect_%1_%2", _forEachIndex, _commanderIndex];
    private _markerRect = createMarker [_rectName, _rectCenter];
    _markerRect setMarkerShape "Rectangle";
    _markerRect setMarkerSize [_rectWidth, _rectDepth];
    _markerRect setMarkerDir _dirObjZones;
    _markerRect setMarkerAlpha 0.2;
    _rectMarkers pushBack _markerRect;

    // Calculate local bounds for this objective
    private _localMinX = ((round (((_objPos select 0) - _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMinY = ((round (((_objPos select 1) - _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMaxX = ((round (((_objPos select 0) + _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
    private _localMaxY = ((round (((_objPos select 1) + _maxDist - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);

    // Expand the global bounding box to encompass this objective's range
    _globalMinX = _globalMinX min _localMinX;
    _globalMinY = _globalMinY min _localMinY;
    _globalMaxX = _globalMaxX max _localMaxX;
    _globalMaxY = _globalMaxY max _localMaxY;
} 
forEach _objInfo;

// -----------------------------------------------------------------------------
// 2. PASS 2: SINGLE UNIFIED GRID SCAN ACROSS THE GLOBAL BOUNDING BOX
// -----------------------------------------------------------------------------
for "_xCoord" from _globalMinX to _globalMaxX step DNBT_ChunkSize do 
{
    private _mapX = floor ((_xCoord - _DNBT_AOR_OriginX) / DNBT_ChunkSize);

    if (_mapX >= 0 && _mapX < _maxMapX) then 
    {
        private _row = DNBT_AOR_Map select _mapX;
        private _maxMapY = count _row;

        for "_yCoord" from _globalMinY to _globalMaxY step DNBT_ChunkSize do 
        {
            private _mapY = floor ((_yCoord - _DNBT_AOR_OriginY) / DNBT_ChunkSize);

            if (_mapY >= 0 && _mapY < _maxMapY) then 
            {
                private _point = [_xCoord, _yCoord];

                // Rule 1: Must NOT be inside ANY of the min-distance circles (Absolute Exclusion)
                private _inAnyMinCircle = false;
                {
                    if (_point inArea _x) exitWith { _inAnyMinCircle = true; };
                } forEach _minCircleMarkers;

                // Only proceed if it is strictly outside all min-distance circles
                if (!_inAnyMinCircle) then 
                {
                    // Rule 2: Must be inside AT LEAST ONE max-distance circle
                    private _inAnyMaxCircle = false;
                    {
                        if (_point inArea _x) exitWith { _inAnyMaxCircle = true; };
                    } forEach _maxCircleMarkers;

                    if (_inAnyMaxCircle) then 
                    {
                        // Rule 3: Check if it falls within any sector rectangle to classify forward vs rear
                        private _inAnyRect = false;
                        {
                            if (_point inArea _x) exitWith { _inAnyRect = true; };
                        } forEach _rectMarkers;

                        private _gridRef = [_mapX, _mapY];
                        if (_inAnyRect) then 
                        {
                            _forwardObjSquares pushBackUnique _gridRef;
                        } 
                        else 
                        {
                            _rearObjSquares pushBackUnique _gridRef;
                        };
                    };
                };
            };
        };
    };
};

// -----------------------------------------------------------------------------
// 3. CLEANUP TEMPORARY EVALUATION MARKERS
// -----------------------------------------------------------------------------
if !_debug then
{
    { deleteMarker _x; } forEach _maxCircleMarkers;
    { deleteMarker _x; } forEach _minCircleMarkers;
    { deleteMarker _x; } forEach _rectMarkers;
};

[_forwardObjSquares, _rearObjSquares];