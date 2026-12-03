params ["_forwardObjSquares", "_objInfo", "_unloadPos", "_commanderIndex", "_maxDist", "_debug"];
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

// Extract all objective positions from the input array
private _objPositions = _objInfo apply { ATLToASL (_x select 2) };

// get unload points
private _enemyIndex = 0;
if (_commanderIndex == 0) then { _enemyIndex = 1; };

private _rawEnemyUnloadData = _unloadPos select _enemyIndex;

private _enemyUnloadPos = [];
{
    private _unloadPosCoord = _x select 0;
    private _intermediatePointCoord = _x select 1;
    
    // Add main unload position if valid
    if (!isNil "_unloadPosCoord" && {count _unloadPosCoord > 0}) then
    {
        _enemyUnloadPos pushBack (ATLToASL _unloadPosCoord);
    };
    
    // Add intermediate waypoint position if synchronized and valid
    if (!isNil "_intermediatePointCoord" && {count _intermediatePointCoord > 0}) then
    {
        _enemyUnloadPos pushBack (ATLToASL _intermediatePointCoord);
    };
} 
forEach _rawEnemyUnloadData;

private _reconPoints = [];

{
    private _currentSquare = (DNBT_AOR_Map select (_x select 0)) select (_x select 1);

    private _reconScore = 0;

    private _squarePos = _currentSquare select 0;
    private _terrainType = _currentSquare select 1;

    if !((_terrainType == "WATER") or (_terrainType == "DENSEFOREST")) then
    {
        // CHECK VISIBLE OBJECTIVES AND ENEMY UNLOAD POINTS
        {
            if ((_squarePos distance2D _x) < _maxDist) then
            {
                private _visible = [_squarePos, _x] call DNBT_fnc_checkVisibility;
                if (_visible) then {_reconScore = _reconScore + 5};
            };
        }
        forEach _objPositions;

        {
            if ((_squarePos distance2D _x) < _maxDist) then
            {
                private _visible = [_squarePos, _x] call DNBT_fnc_checkVisibility;
                if (_visible) then {_reconScore = _reconScore + 2};
            };
        }
        forEach _enemyUnloadPos;


        // CHECK TERRAIN TYPES

        //evaluate for base terrain type
        switch (_terrainType) do
        {
            case "EMPTY":     {};
            case "FOREST":    {_reconScore = _reconScore + 2};
            case "STRUCTURE": {_reconScore = _reconScore + 2};
            case "NOACCESS":  {_reconScore = _reconScore + 2};
        };

        private _isRoad = _currentSquare select 3;
        if (_isRoad) then { _reconScore = _reconScore - 5};

        private _isHilltop = _currentSquare select 4;
        if (_isHilltop) then { _reconScore = _reconScore + 3};
        
        if (_reconScore > 5) then
        {
            // -----------------------------------------------------------------
            // CHECK FOR ROAD ACCESS WITHIN 500M
            // -----------------------------------------------------------------
            private _gridSteps = ceil (500 / DNBT_ChunkSize);
            private _roadAccess = false;
            private _emptyAccess = false;

            private _minNx = ((_x select 0) - _gridSteps) max 0;
            private _maxNx = ((_x select 0) + _gridSteps) min ((count DNBT_AOR_Map) - 1);

            for "_nx" from _minNx to _maxNx do 
            {
                private _row = DNBT_AOR_Map select _nx;
                private _minNy = ((_x select 1) - _gridSteps) max 0;
                private _maxNy = ((_x select 1) + _gridSteps) min ((count _row) - 1);

                for "_ny" from _minNy to _maxNy do 
                {
                    private _neighborSquare = _row select _ny;
                    private _nPos = _neighborSquare select 0;

                    if ((_squarePos distance2D _nPos) <= 500) then 
                    {
                        private _nIsRoad = _neighborSquare select 3;
                        private _nTerrain = _neighborSquare select 1;

                        if _nIsRoad then 
                        {
                            _roadAccess = true;
                        };

                        if (_nTerrain == "EMPTY") then
                        {
                            _emptyAccess = true;
                        };
                    };
                };
            };

            private _access = 0;
            if _emptyAccess then {_access = 1};
            if _roadAccess then {_access = 2};

            _reconPoints pushBack [_access, _reconScore, (_squarePos select 2), _currentSquare];

            // --- PLOT MISSION POINT WITH COLOR REPRESENTING SCORE ---
            if _debug then
            {
                private _markerColor = "ColorRed";

                if (_reconScore >= 8) then
                {
                    _markerColor = "ColorOrange";
                };
                if (_reconScore >= 10) then
                {
                    _markerColor = "ColorGreen";
                };

                private _markerName = format ["recon_score_marker_%1_%2", floor (_squarePos select 0), floor (_squarePos select 1)];
                private _marker = createMarker [_markerName, _squarePos];
                _marker setMarkerShape "Rectangle";
                _marker setMarkerSize [DNBT_ChunkSize / 2, DNBT_ChunkSize / 2];
                _marker setMarkerBrush "Solid";
                _marker setMarkerColor _markerColor;
            };
        };
    };
}
forEach _forwardObjSquares;

//sort highest to lowest score, altitude as tie breaker
_reconPoints sort false;
_reconPoints;