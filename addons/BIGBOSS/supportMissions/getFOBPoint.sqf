params ["_backObjSquares", "_objInfo", "_side", "_commanderPos", "_FOBCheat", "_debug"];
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

private _FOBPoints = [];

{
    private _currentSquare = (DNBT_AOR_Map select (_x select 0)) select (_x select 1);

    private _squarePos = _currentSquare select 0;
    private _terrainType = _currentSquare select 1;

    private _FOBScore = 0;
    private _dist = 0;
    {
        _dist = _dist + (_squarePos distance2D _x);
    }
    forEach _objPositions;

    if (!((_terrainType == "WATER") or (_terrainType == "NOACCESS"))) then
    {
        // CHECK TERRAIN TYPES

        //evaluate for base terrain type
        switch (_terrainType) do
        {
            case "EMPTY":     		{};
            case "FOREST":    		{_FOBScore = _FOBScore + 2};
            case "DENSEFOREST":    	{_FOBScore = _FOBScore + 1};
            case "STRUCTURE": 		{_FOBScore = _FOBScore + 1};
        };

        private _isMountain = _currentSquare select 2;
        if (_isMountain) then { _FOBScore = _FOBScore -2 };

        private _isRoad = _currentSquare select 3;
        if (_isRoad) then { _FOBScore = _FOBScore + 5 };

        private _isHilltop = _currentSquare select 4;
        if (_isHilltop) then { _FOBScore = _FOBScore -2 };

        private _alt = _squarePos select 2;

        //distance/alt as tie break (should be low down to hide from air)
        _FOBPoints pushBack [_FOBScore, (_dist / ((_alt + 500) max 1)), _currentSquare];
    };
}
forEach _backObjSquares;

private _FOBPos = _commanderPos;
if !(_FOBPoints isEqualTo []) then 
{
    //sort highest to lowest score, altitude as tie breaker
    _FOBPoints sort false;
    //select only best location
    private _FOBPoint = _FOBPoints select 0;
    _FOBPos = ((_FOBPoint select 2) select 0);
};

//find empty pos
_FOBPos = [_FOBPos, 0, 150, 20, 0, 0.2, 0, [], [_FOBPos, _FOBPos]] call BIS_fnc_findSafePos;

// Delete existing depot for this side if one already exists
private _depotVar = format ["DNBT_FOBDepot_%1", _side];
private _existingDepot = missionNamespace getVariable [_depotVar, objNull];
if (!isNull _existingDepot) then {
    deleteVehicle _existingDepot;
};

if _FOBCheat then 
{
    private _base = "Land_RepairDepot_01_green_F" createVehicle _FOBPos;
    missionNamespace setVariable [_depotVar, _base];

    // background loop to repair, rearm, heal nearby until depot is deleted/destroyed
    [_base, _FOBPos] spawn {
        params ["_depot", "_fobPos"];
        
        while { !isNull _depot && { alive _depot } } do 
        {
            {
                // Heal / repair everyone in range instantly
                _x setDamage 0;
                
                // If it's a vehicle, refuel and rearm it too
                if (_x isKindOf "AllVehicles") then {
                    _x setFuel 1;
                    _x setVehicleAmmo 1;
                };
            } forEach (_fobPos nearEntities [["AllVehicles", "CAManBase"], 100]);
            
            sleep 3;
        };
    };
};

//draw marker if debug
if (_debug == 1) then
{
    private _markerType = "n_service";
    switch _side do
    {
        case west: {_markerType = "b_service"};
        case east: {_markerType = "o_service"};
        case resistance: {_markerType = "n_service"};
    };

    deleteMarker _markerType;
    private _marker = createMarker [_markerType, _FOBPos];
    _marker setMarkerType _markerType;
    _marker setMarkerAlpha 1;
};

_FOBPos;