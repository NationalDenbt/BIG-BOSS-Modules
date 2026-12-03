params ["_backObjSquares", "_objInfo", "_countAAMissions"];
/*
terrain square format [pos, terrain type, ismountain, isroad, ishilltop]

terrain types:
EMPTY
WATER
FOREST
DENSEFOREST
STRUCTURE
NOACCESS
*/

// Extract all objective positions from the input array and add 100m air altitude
private _objAirPositions = _objInfo apply { (ATLToASL (_x select 2)) vectorAdd [0, 0, 100] };

private _AAPoints = [];

{
    private _currentSquare = (DNBT_AOR_Map select (_x select 0)) select (_x select 1);
    private _terrainType = _currentSquare select 1;

    // Skip unusable terrain BEFORE running expensive terrainIntersectASL raycasts
    if !(_terrainType in ["WATER", "DENSEFOREST", "NOACCESS"]) then
    {
        private _squarePos = _currentSquare select 0;
        // Offset 2.5m above terrain surface (turret/radar height) so hilltops don't self-occlude
        private _sensorPosASL = _squarePos vectorAdd [0, 0, 2.5];

        private _AAScore = 0;
        private _dist = 0;
        {
            if !(terrainIntersectASL [_sensorPosASL, _x]) then 
            {
                _AAScore = _AAScore + 10;
                _dist = _dist + (_squarePos distance2D _x);
            };
        } forEach _objAirPositions;

        if (_AAScore > 0) then
        {
            // Evaluate base terrain bonuses
            if (_terrainType == "EMPTY") then { _AAScore = _AAScore + 5; };
            if (_currentSquare select 3) then { _AAScore = _AAScore + 5; }; // Road access
            if (_currentSquare select 4) then { _AAScore = _AAScore + 5; }; // Hilltop

            private _alt = _squarePos select 2;

            // Higher altitude + shorter distance produces a larger positive tie-breaker
            private _tieBreaker = (_alt + 500) / (_dist max 1);

            _AAPoints pushBack [_AAScore, _tieBreaker, _currentSquare];
        };
    };
} forEach _backObjSquares;

// Sort highest to lowest score, then highest altitude-to-distance ratio
_AAPoints sort false;

// Select only as many points as necessary
_AAPoints = _AAPoints select [0, _countAAMissions];
_AAPoints;