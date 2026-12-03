params ["_commanderSides", "_commanderIndex", "_objIndex", "_objStates", "_assignedGroups"];

private _objState = (_objStates select _commanderIndex) select _objIndex;

private _side = _commanderSides select _commanderIndex;
//get index of enemy commander
private _enemyIndex = 0;
if (_commanderIndex == 0) then
{
    _enemyIndex = 1
};



// ==================== FRIENDLY POWER AND DELTA POWER ====================

private _objPower = 0;
private _assignedPower = 0;
private _objDeltaPower = 0;
private _activeFriendlyGroups = [];

//get all friendy groups assigned to objective
private _friendlyGroups = (_assignedGroups select _commanderIndex) select _objIndex;

//calculate total friendly power at objective
{
    private _groupState = _x getVariable "DNBT_SquadState";

    //dont include groups outside combat zone for available power
    if (_groupState >= 0) then
    {
        private _groupPower = _x getVariable ["DNBT_SquadPower", 1];
        _objPower = _objPower + _groupPower;
        _assignedPower = _assignedPower + _groupPower;

        _activeFriendlyGroups pushBack _x;
    }
    //include all groups in assigned power calculation
    else
    {
        private _groupPower = _x getVariable ["DNBT_SquadPower", 1];
        _assignedPower = _assignedPower + _groupPower;
    };
}
forEach _friendlyGroups;

//calculate change in power since last turn
private _lastFriendPower = _objState select 5;
_objDeltaPower = _objPower - _lastFriendPower;



// ==================== ENEMY POWER AND DELTA POWER ====================

private _objThreat = 0;
private _objDeltaThreat = 0;

//get all enemy groups assigned to objective
private _enemyGroups = (_assignedGroups select _enemyIndex) select _objIndex;
private _knownEnemyGroups = [];

//get enemy groups at objective known to side
// Short-circuit on the first spotted soldier or occupied vehicle in each enemy group
{
    if (!isNull _x) then
    {
        private _grpUnits = units _x;
        private _isKnown = (_grpUnits findIf {
            alive _x && {
                ((_side knowsAbout _x) >= 0.5) || {
                    private _veh = objectParent _x;
                    !isNull _veh && { alive _veh } && { (_side knowsAbout _veh) >= 0.5 }
                }
            }
        }) != -1;

        if (_isKnown) then
        {
            _knownEnemyGroups pushBack _x;
            _objThreat = _objThreat + (_x getVariable ["DNBT_SquadPower", 1]);
        };
    };
} forEach _enemyGroups;

//calculate change in threat since last turn
private _lastThreatPower = _objState select 6;
_objDeltaThreat = _objThreat - _lastThreatPower;



// ==================== MOMENTUM CALCULATION ====================

// Avoid division by zero if no enemies are known
if (_objThreat <= 0) then { _objThreat = 1; }; 
private _combatMomentum = ((_objPower + _objDeltaPower - _objDeltaThreat) / _objThreat);



// ==================== RETURN UPDATED OBJ STATE ====================

//add new calculated values
_objState set [4, _assignedPower];
_objState set [5, _objPower];
_objState set [6, _objThreat];
_objState set [7, _combatMomentum];

//output objective state as well as active groups
[_objState, _activeFriendlyGroups, _knownEnemyGroups];