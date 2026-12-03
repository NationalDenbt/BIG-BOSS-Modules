/*
STAGE-        STAGE-
NARROW        WIDE     
   ┌─────┐       ┌─────┐                               
   │     │       │     │                               
┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐                            
│   │   │   │ │   │   │   │                            
┌───│   │───┐ ┌───│   │───┐                            
│   │   │   │ │xxx│   │xxx│                            
└──┌└───┘┐──┘ └──┌└───┘┐──┘                            
   │xxxxx│       │xxxxx│                               
   └─────┘       └─────┘                               

ATTACK-       ATTACK-       ATTACK-       ATTACK-
MINIMUM       NARROW        WIDE          FULL
   ┌─────┐       ┌─────┐       ┌─────┐       ┌─────┐   
   │     │       │     │       │     │       │     │   
┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐
│   │xxx│   │ │   │xxx│   │ │   │xxx│   │ │   │xxx│   │
┌───│xxx│───┐ ┌───│xxx│───┐ ┌───│xxx│───┐ ┌───│xxx│───┐
│   │xxx│   │ │   │xxx│   │ │xxx│xxx│xxx│ │xxx│xxx│xxx│
└──┌└───┘┐──┘ └──┌└───┘┐──┘ └──┌└───┘┐──┘ └──┌└───┘┐──┘
   │     │       │xxxxx│       │     │       │xxxxx│   
   └─────┘       └─────┘       └─────┘       └─────┘   

DEFEND-       DEFEND-       DEFEND-
MINIMUM       WIDE          FULL
   ┌─────┐       ┌─────┐       ┌─────┐                 
   │     │       │     │       │xxxxx│                 
┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐ ┌──└┌───┐┘──┐              
│   │xxx│   │ │xxx│xxx│xxx│ │xxx│xxx│xxx│              
┌───│xxx│───┐ ┌───│xxx│───┐ ┌───│xxx│───┐              
│   │xxx│   │ │   │xxx│   │ │   │xxx│   │              
└──┌└───┘┐──┘ └──┌└───┘┐──┘ └──┌└───┘┐──┘              
   │     │       │     │       │     │                 
   └─────┘       └─────┘       └─────┘                 

*/

params ["_objState", "_forcesPool"];

private _smallThreshold = 4;
private _largeThreshold = 10;

private _objPhase = _objState select 0;
private _currentFormation = _objState select 2;

//get total number of available squads
private _availableSquads = count _forcesPool;

// 1. Universal Fallback Rule (Applies to all phases)
if (_availableSquads <= _smallThreshold) exitWith 
{
    private _fallbackFormation = switch _objPhase do 
    {
        case "STAGE":  { "STAGE-NARROW" };
        case "ATTACK": { "ATTACK-MINIMUM" };
        default        { "DEFEND-MINIMUM" };
    };

    if (_fallbackFormation == _currentFormation) then 
    {
        _objState set [3, false];
    } 
    else 
    {
        _objState set [3, true];
    };
    
    _objState set [2, _fallbackFormation];
    _objState; // FIX 2: Always return the full structural array payload
};

// 2. Main Logic Matrix (For squad counts > _smallThreshold)
private _returnFormation = switch _objPhase do 
{ 
    case "STAGE": { "STAGE-WIDE" };

    case "ATTACK": 
    {
         private _result = "ATTACK-WIDE";
        
        if (_currentFormation in ["STAGE-NARROW", "ATTACK-MINIMUM"]) then 
        {
            _result = "ATTACK-NARROW";
        } 
        else 
        {
            if (_availableSquads > _largeThreshold) then 
            {
                _result = "ATTACK-FULL";
            } 
            else 
            {
                if (_currentFormation == "ATTACK-NARROW") then 
                {
                    _result = "ATTACK-NARROW";
                };
            };
        };
        
        _result;
    };

    case "DEFEND": 
    {
        private _result = "DEFEND-WIDE";
        
        if (_availableSquads > _largeThreshold) then {
            _result = "DEFEND-FULL";
        };
        
        _result;
    };

    default { "DEFEND-MINIMUM" }; // Ultimate fallback
};

//check for formation change
if (_returnFormation == _currentFormation) then
{
    _objState set [3, false];
}
else
{
    _objState set [3, true];
};

_objState set [2, _returnFormation];

_objState;