
params ["_weightsArray", "_forcesPool", "_squadInfo", "_sort"];

//sort false: most powerful units assigned first
//sort true: least powerful units assigned first 

// Combine 1D forces with their custom power and index to sort them
private _sortedForces = [];
{
    private _group = _x;
    
    // Fetch variables directly from the group object
    private _squadPower = _group getVariable ["DNBT_SquadPower", 0];
    private _currentIndex = _group getVariable ["DNBT_TypeIndex", 0];

    // Storing [SquadPower, CurrentIndex, GroupRef]
    _sortedForces pushBack [_squadPower, _currentIndex, _group];
} 
forEach _forcesPool;

// Sort deployable forces by power (false = highest power first, true = lowest power first)
_sortedForces sort _sort;

private _deployArray = [];

{
    private _squadPower = _x select 0;
    private _currentIndex = _x select 1;
    private _groupInfo = _x select 2;
    
    if (count _weightsArray > 0) then 
    {
        // Sort weighted array of squares by best first based on this specific unit type index
        _weightsArray = [_weightsArray, [], {_x select _currentIndex}, "ASCEND"] call BIS_fnc_sortBy;

        // Get position of square from map ref stored in weights array
        private _deploySquare = ((DNBT_AOR_Map select (((_weightsArray select -1) select -1) select 0)) select ((((_weightsArray select -1) select -1) select 1)));

        // Fill deploy array with a flat structural pair tracking [GroupRef, TargetPosition]
        _deployArray pushBack [_groupInfo, _deploySquare];

        // Delete used position from weights array
        _weightsArray deleteAt (count _weightsArray - 1);
    }
    else
    {
        systemChat "No deployment spots left";
    };
} forEach _sortedForces;

_deployArray;