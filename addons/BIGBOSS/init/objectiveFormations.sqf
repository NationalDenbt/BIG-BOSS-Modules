params ["_commanderNum","_formation"];

/*
Zones format: [_arrayObjectiveCentre, _arrayCentre1, _arrayFlankL1, _arrayFlankR1, _arrayCentre2, _arrayFlankL2, _arrayFlankR2]

OPBJECTIVE ZONES
   ┌─────┐                              
   │  4  │                             
┌──└┌───┐┘──┐                           
│ 5 │   │ 6 │                        
┌───│ 0 │───┐                        
│ 2 │   │ 3 │                           
└──┌└───┘┐──┘                           
   │  1  │                            
   └─────┘   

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

private _objZones = [];

//commander 1
if (_commanderNum == 0) then 
{
   switch _formation do 
   { 
      //OBJECTIVE ZONES format: [_arrayObjectiveCentre, _arrayCentre1, _arrayFlankL1, _arrayFlankR1, _arrayCentre2, _arrayFlankL2, _arrayFlankR2]
      case "STAGE-NARROW":    {_objZones = [1]};
      case "STAGE-WIDE":      {_objZones = [1,2,3]};

      case "ATTACK-MINIMUM":  {_objZones = [0]};
      case "ATTACK-NARROW":   {_objZones = [0,1]};
      case "ATTACK-WIDE":     {_objZones = [0,2,3]};
      case "ATTACK-FULL":     {_objZones = [0,1,2,3]};

      case "DEFEND-MINIMUM":  {_objZones = [0]};
      case "DEFEND-WIDE":     {_objZones = [0,5,6]};
      case "DEFEND-FULL":     {_objZones = [0,4,5,6]};
   };
}
else
//commander 2
{
   switch _formation do 
   { 
      //OBJECTIVE ZONES format: [_arrayObjectiveCentre, _arrayCentre1, _arrayFlankL1, _arrayFlankR1, _arrayCentre2, _arrayFlankL2, _arrayFlankR2]
      case "STAGE-NARROW":    {_objZones = [4]};
      case "STAGE-WIDE":      {_objZones = [4,5,6]};

      case "ATTACK-MINIMUM":  {_objZones = [0]};
      case "ATTACK-NARROW":   {_objZones = [0,4]};
      case "ATTACK-WIDE":     {_objZones = [0,5,6]};
      case "ATTACK-FULL":     {_objZones = [0,4,5,6]};

      case "DEFEND-MINIMUM":  {_objZones = [0]};
      case "DEFEND-WIDE":     {_objZones = [0,2,3]};
      case "DEFEND-FULL":     {_objZones = [0,1,2,3]};
   };
};

_objZones;