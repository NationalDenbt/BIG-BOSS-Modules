params ["_objectiveOverallWeights","_objState", "_inputForces", "_commanderIndex"];


private _totalSidePower = 0;

//get total power of deployed groups
{
    _totalSidePower = (_totalSidePower + (_x select 4));
}
forEach _objState;

//get total power of input groups
{
    private _squadPower = (_x getVariable ["DNBT_SquadPower", 1]);
    _totalSidePower = (_totalSidePower + _squadPower);
}
forEach _inputForces;

//modify proportionally for objective
private _targetPower = _totalSidePower / (count _objState);
private _modifiedWeights = [];

{
    private _currentPower = (_objState select _forEachIndex) select 5;
    private _powerDeficit = (_targetPower - _currentPower) max 0.05;

    private _momentum = (_objState select _forEachIndex) select 7;

    if (_momentum < 0) then
    {
        _powerDeficit = _powerDeficit * ((1.0 + (abs _momentum * 0.05)) min 2);
    };
    
    _modifiedWeights pushBack (_x vectorMultiply _powerDeficit); 
}
forEach _objectiveOverallWeights;



//output total side power as mission variable for respawn modules
private _powerArray = missionNamespace getVariable "DNBT_SideCurrentPower";
(_powerArray select _commanderIndex) set [1, _totalSidePower];
missionNamespace setVariable ["DNBT_SideCurrentPower", _powerArray, true];


_modifiedWeights;

