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

private _recursiveCalls = 0;
private _visited = [];

//Flood fill algorithm to find forest clearings
DNBT_fnc_noAccess =
{
	params["_x", "_y"];

    //return 1 if no access, 0 if boundary, -1 if disqualified
    private _return = 1;

    _visited pushBack [_x, _y];

    //check if recursive calls limit or position out of bounds
    if ((_recursiveCalls > 20) or (_x < 0) or (_x > DNBT_AOR_X) or (_y < 0) or (_y > DNBT_AOR_Y)) then
    {
        _return = -1;
    }
    else
    {
        private _currMountain = (((DNBT_AOR_Map select _x) select _y) select 2);
        private _currTerrain = (((DNBT_AOR_Map select _x) select _y) select 1);
        private _currRoad = (((DNBT_AOR_Map select _x) select _y) select 3);

        //check if position accessible by road
        if _currRoad then
        {
            _return = -1;
        }
        else
        {
            if ((_currTerrain == "WATER") or (_currTerrain == "DENSEFOREST") or (_currTerrain == "FOREST") or (_currTerrain == "STRUCTURE") or _currMountain) then
            {
                _return = 0;
            }
            else
            {
                _recursiveCalls = _recursiveCalls + 1;

                //current square is empty and not accessible by road, check adjacent squares if not already visited
                private _check0 = 0;
                private _check1 = 0;
                private _check2 = 0;
                private _check3 = 0;

                //check up
                if (_visited find [_x, _y + 1] == -1) then
                {
                    _check0 = [_x, _y + 1] call DNBT_fnc_noAccess;
                };

                //check down
                if (_visited find [_x, _y - 1] == -1) then
                {
                    _check1 = [_x, _y - 1] call DNBT_fnc_noAccess;
                };

                if (_visited find [_x - 1, _y] == -1) then
                {
                    _check2 = [_x - 1, _y] call DNBT_fnc_noAccess;
                };

                //check right
                if (_visited find [_x + 1, _y] == -1) then
                {
                    _check3 = [_x + 1, _y] call DNBT_fnc_noAccess;
                };

                if ((_check0 == -1) or (_check1 == -1) or (_check2 == -1) or (_check3 == -1)) then
                {
                    _return = -1;
                };
            };
        };
    };

    _return;
};

DNBT_fnc_isMountain =
{
    params["_lon", "_lat"];

    //return true if mountain, false if no.
    private _return = false;

    //get height range of 4 points in square
    private _heightNE = getTerrainHeight ([_lon + (DNBT_ChunkSize/2), _lat + (DNBT_ChunkSize/2)]);
    private _heightNW = getTerrainHeight ([_lon - (DNBT_ChunkSize/2), _lat + (DNBT_ChunkSize/2)]);
    private _heightSE = getTerrainHeight ([_lon + (DNBT_ChunkSize/2), _lat - (DNBT_ChunkSize/2)]);
    private _heightSW = getTerrainHeight ([_lon - (DNBT_ChunkSize/2), _lat - (DNBT_ChunkSize/2)]);
    private _heightRange = (selectMax [_heightNE, _heightNW, _heightSE, _heightSW]) - (selectMin [_heightNE, _heightNW, _heightSE, _heightSW]);

    //mountain if height difference over 40% of chunk size
    if (_heightRange >= DNBT_ChunkSize*0.4) then
    {
       _return = true;
    }
    else
    {
       _return = false;
    };
    
    _return;
};

DNBT_fnc_isHilltop =
{
    params["_lon", "_lat", "_alt"];

    //return true if hilltop, false if no.
    private _return = false;

    //hilltop if point higher than all 4 adjacent points
    private _heightN = getTerrainHeight ([_lon, _lat + DNBT_ChunkSize]);
    private _heightE = getTerrainHeight ([_lon + DNBT_ChunkSize, _lat]);
    private _heightS = getTerrainHeight ([_lon, _lat - DNBT_ChunkSize]);
    private _heightW = getTerrainHeight ([_lon - DNBT_ChunkSize, _lat]);

    //check small height range between points to stop hilltops being placed on flat areas
    private _heightRange = (selectMax [_heightN, _heightE, _heightS, _heightW, _alt]) - (selectMin [_heightN, _heightE, _heightS, _heightW, _alt]);

    if ((_alt >= _heightN) and (_alt >= _heightE) and (_alt >= _heightS) and (_alt >= _heightW) and (_heightRange >=5)) then
    {
        _return = true;
    };
    
    _return;
};

/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
params ["_AORRef","_debug"];

DNBT_ChunkSize = 100;
DNBT_ChunkSize = (round (DNBT_ChunkSize / 100)) * 100;

//adjust AOR so grid squares match map
private _AOR_Centre = getMarkerPos _AORRef;
_AOR_Centre =  [(round (((_AOR_Centre select 0) - 50) / 100)) * 100, (round (((_AOR_Centre select 1) - 50) / 100)) * 100];
_AOR_Centre =  [(_AOR_Centre select 0) + 50, (_AOR_Centre select 1) + 50];

private _AOR_Size = getMarkerSize _AORRef; 
_AOR_Size =  [(round ((_AOR_Size select 0) / 100)) * 100, (round ((_AOR_Size select 1) / 100)) * 100];

DNBT_AOR_Origin = [(_AOR_Centre select 0) - (_AOR_Size select 0), (_AOR_Centre select 1) - (_AOR_Size select 1)];

DNBT_AOR_Map = []; 

//Generate AOR map: Forest, Road, Structure, Empty
//loop array x 
for "_x" from ((_AOR_Centre select 0) - (_AOR_Size select 0)) to ((_AOR_Centre select 0) + (_AOR_Size select 0)) step DNBT_ChunkSize do  
{  
    private _AORRow = [];

    //loop array y
    for "_y" from ((_AOR_Centre select 1) - (_AOR_Size select 1)) to ((_AOR_Centre select 1) + (_AOR_Size select 1)) step DNBT_ChunkSize do  
    { 
        //get point altitude
        private _posAlt = getTerrainHeight [_x, _y];

        //find basic terrain type at point, EMPTY, WATER, FOREST or STRUCTURE
        private _currTerrain = "EMPTY"; 
        if (surfaceIsWater [_x, _y]) then 
        { 
           _currTerrain = "WATER"; 
        }  
        else  
        { 
            private _nearestTrees = count (nearestTerrainObjects [[_x, _y], ["TREE", "SMALL TREE"], DNBT_ChunkSize/2]); 
 
            if (_nearestTrees >= 30) then 
            { 
               _currTerrain = "DENSEFOREST"; 
            }
            else
            {
                if (_nearestTrees >= 20) then
                {
                    _currTerrain = "FOREST"; 
                };
            };
            private _nearestBuildings = count (nearestTerrainObjects [[_x, _y], ["BUILDING", "HOUSE"], DNBT_ChunkSize/2]); 
 
            if (_nearestBuildings >= 2) then 
            { 
               _currTerrain = "STRUCTURE"; 
            }; 
        }; 

        private _isRoad = false;
        private _isMountain = false;
        private _isHilltop = false;

        //do not perform extra checks for water
        if (_currTerrain != "WATER") then
        {
            //check if square is mountainous
            _isMountain = [_x, _y] call DNBT_fnc_isMountain;
            if _isMountain then
            {
                private _MmarkerName = format ["%1mountain", [_x, _y, _posAlt]]; 
                private _Mmarker = createMarker [_MmarkerName, [_x, _y]]; 
                _Mmarker setMarkerColor "ColorRed";

                if (_debug >= 2) then 
                {
                   _Mmarker setMarkerType "mil_triangle";
                };
            };

            //check if square is road accessible            
            private _nearestRoad = [[_x, _y], DNBT_ChunkSize/2] call BIS_fnc_nearestRoad;
            if (not isNull _nearestRoad) then
            {
                _isRoad = true;
                private _RmarkerName = format ["%1road", [_x, _y, _posAlt]];
                private _Rmarker = createMarker [_RmarkerName, [_x, _y]]; 

                if (_debug >= 2) then 
                {
                   _Rmarker setMarkerType "mil_dot";
                }; 
            };

            //check if square is hilltop
            _isHilltop = [_x, _y, _posAlt] call DNBT_fnc_isHilltop;
            if _isHilltop then
            {
                private _HmarkerName = format ["%1hilltop", [_x, _y, _posAlt]]; 
                private _Hmarker = createMarker [_HmarkerName, [_x, _y]];  
                _Hmarker setMarkerColor "ColorBlue";

                if (_debug >= 2) then 
                {
                   _Hmarker setMarkerType "mil_triangle"; 
                };
            };
        };
        
        _AORRow pushback [[_x, _y, _posAlt], _currTerrain, _isMountain, _isRoad, _isHilltop]; 

        private _markerName = format ["%1marker", [_x, _y, _posAlt]]; 
        private _marker = createMarker [_markerName, [_x, _y]]; 
        _marker setMarkerSize [50, 50]; 

        switch _currTerrain do 
        { 
            case "EMPTY": {_marker setMarkerColor "ColorGrey"}; 
            case "WATER": {_marker setMarkerColor "ColorBlue"}; 
            case "FOREST": {_marker setMarkerColor "ColorGreen"}; 
            case "DENSEFOREST": {_marker setMarkerColor "ColorGUER"}; 
            case "STRUCTURE": {_marker setMarkerColor "ColorYellow"}; 
        };

        if (_debug >= 2) then
        {
            _marker setMarkerShape "Rectangle";    
        }
    };

    DNBT_AOR_Map pushback _AORRow;  
};

//flood fill algorithm to find spaces inaccessible to ground vehicles

DNBT_AOR_X = count DNBT_AOR_Map -1;
DNBT_AOR_Y = count (DNBT_AOR_Map select 0) -1;

//loop array x
for "_x" from 0 to DNBT_AOR_X do
{
    //loop array y
    for "_y" from 0 to DNBT_AOR_Y do
    {
        _recursiveCalls = 0;
        _visited = [];

        _currTerrain = ((DNBT_AOR_Map select _x) select _y) select 1;
        if (_currTerrain == "EMPTY") then
        {
            private _noAccess = [_x, _y] call DNBT_fnc_noAccess;
            if (_noAccess == 1) then
            {
                ((DNBT_AOR_Map select _x) select _y) set [1, "NOACCESS"];

                private _marker = format ["%1marker",((DNBT_AOR_Map select _x) select _y) select 0];
                _marker setMarkerColor "ColorRed";
            };

            _isMountain = ((DNBT_AOR_Map select _x) select _y) select 2;
            if _isMountain then
            {
                _isRoad = ((DNBT_AOR_Map select _x) select _y) select 3;
                if !_isRoad then
                {
                    ((DNBT_AOR_Map select _x) select _y) set [1, "NOACCESS"];

                    private _marker = format ["%1marker",((DNBT_AOR_Map select _x) select _y) select 0];
                    _marker setMarkerColor "ColorRed";
                };            
            };
        }; 
    };
};