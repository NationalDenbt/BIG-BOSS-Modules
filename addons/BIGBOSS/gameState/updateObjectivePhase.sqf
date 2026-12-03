params ["_commanderSides", "_commanderIndex", "_objInfo", "_objState"];

private _side = _commanderSides select _commanderIndex;
private _friendlyPower = _objState select 5;
private _momentum = _objState select 7;
private _idleTurns = _objState select 8;

private _objSide = _objInfo select 0;
private _objChanged = _objInfo select 1;

private _objPhase = _objState select 0;
private _newPhase = _objPhase;

//momentum thresholds
private _mLowThreshold = 0;
private _mMidThreshold = 1;
private _mHighThreshold = 1.5;

//turn thresholds
private _turnsPatient = 8;
private _turnsFast = 2;

//find control of obj
private _objControl = "ENEMY";
if (_objSide == _side) then
{
    _objControl = "FRIENDLY"
}
else
{
    if (_objSide == civilian) then
    {
        _objControl = "NEUTRAL"
    } 
};


//FSM to find obj phase
switch (_objControl) do
{
    case "ENEMY":
    {
        if (_objChanged) then
        {
            _newPhase = "STAGE";
        }
        else
        {
            switch (_objPhase) do
            {
                case "STAGE":
                {
                    if ((_momentum > _mHighThreshold) or ((_idleTurns >= _turnsPatient) and (_friendlyPower > 0))) then {_newPhase = "ATTACK";};
                };
                case "ATTACK":
                {
                    if (_momentum < _mLowThreshold) then {_newPhase = "STAGE";};
                };
            };
        };
    };
    case "FRIENDLY":
    {
        if (_objChanged) then
        {
            _newPhase = "ATTACK";
        }
        else
        {
            switch (_objPhase) do
            {
                case "STAGE":
                {
                    if (_momentum > _mMidThreshold) then {
                        _newPhase = "DEFEND";
                    } else {
                        _newPhase = "ATTACK";
                    };
                };
                case "ATTACK":
                {
                    if (_momentum > _mMidThreshold) then {_newPhase = "DEFEND";};
                };
                case "DEFEND":
                {
                    if (_momentum < _mLowThreshold) then {_newPhase = "ATTACK";};
                };
            };
        };
    };
    //default to neutral
    default
    {
        if (_objChanged) then
        {
            _newPhase = "STAGE";
        }
        else
        {
            switch (_objPhase) do
            {
                case "STAGE":
                {
                    private _enemyThreat = _objState select 6;
                    private _clearToAdvance = (_enemyThreat <= 0) && { _friendlyPower > 0 } && { _idleTurns >= _turnsFast };
                    private _overwhelmingPush = (_enemyThreat > 0) && { _momentum > _mHighThreshold } && { _idleTurns >= _turnsFast };
                    
                    if (_clearToAdvance || _overwhelmingPush || { (_idleTurns >= _turnsPatient) && (_friendlyPower > 0) }) then {
                        _newPhase = "ATTACK";
                    };
                };
                case "ATTACK":
                {
                    if (_momentum < _mLowThreshold) then {_newPhase = "STAGE";};
                };
            };
        };
    };
};

//increment or reset idle turns
if (_objPhase == _newPhase) then
{
    _idleTurns = _idleTurns + 1;
    _objState set [1, false];
}
else
{
    _idleTurns = 0;
    _objState set [1, true];
};

//hold idle turns at zero if nobody is there so objective doesnt automatically jump to attack
if (_friendlyPower <= 0) then
{
    _idleTurns = 0;
};

//return phase and idle turns in current obj state
_objState set [0, _newPhase];
_objState set [8, _idleTurns];

_objState;