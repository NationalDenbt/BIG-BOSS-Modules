params ["_inputObjective", "_objIndex", "_commanderSides", "_objectiveZoneSettings"];

private _debug = (_objectiveZoneSettings select 7);
//debug modes:
// 0 - none
// 1 - draw centre point only
// 2 - draw centre point and zone outlines
// 3 - draw terrain squares only
// 4 - draw all

//position and direction of objective
private _objPos = _inputObjective select 1;
private _combatAxis = _inputObjective select 2;

//objective initial controlsGroupCtrl
private _objSide = _inputObjective select 0;

// dimensions for building objective zones
private _radiusObjectivePoint = (_objectiveZoneSettings select 0);
private _radiusObjectiveCentre = DNBT_ChunkSize * ((_objectiveZoneSettings select 1) / 2);
private _widthCentre = DNBT_ChunkSize * (_objectiveZoneSettings select 2);
private _depthCentre = DNBT_ChunkSize * (_objectiveZoneSettings select 3);
private _widthFlank = DNBT_ChunkSize * (_objectiveZoneSettings select 4);
private _depthFlank = DNBT_ChunkSize * (_objectiveZoneSettings select 5);
//+ is ahead of obj - is behind
private _offsetFlank = -DNBT_ChunkSize * (_objectiveZoneSettings select 6);

//objective ID
private _objectiveName = "OBJ"+ (str _objIndex);

//draw objective point
private _markerObjectivePoint = createMarker[(_objectiveName + "ObjectivePoint"), _objPos]; 
_markerObjectivePoint setMarkerShape "Ellipse"; 
_markerObjectivePoint setMarkerSize [_radiusObjectivePoint, _radiusObjectivePoint]; 
_markerObjectivePoint setMarkerAlpha 0;

//draw objectiveCentre
private _markerObjectiveCentre = createMarker[(_objectiveName + "ObjectiveCentre"), _objPos]; 
_markerObjectiveCentre setMarkerShape "Rectangle"; 
_markerObjectiveCentre setMarkerSize [_radiusObjectiveCentre, _radiusObjectiveCentre]; 
_markerObjectiveCentre setMarkerDir _combatAxis;
_markerObjectiveCentre setMarkerAlpha 0;

//Draw centre
//for commander 1 offset by - along combat axis
private _XCentre1 = (_objPos select 0) - ((_radiusObjectiveCentre + (_depthCentre/2)) * sin(_combatAxis));
private _YCentre1 = (_objPos select 1) - ((_radiusObjectiveCentre + (_depthCentre/2)) * cos(_combatAxis));
//for commander 2 flank offset + along combat axis
private _XCentre2 = (_objPos select 0) + ((_radiusObjectiveCentre + (_depthCentre/2)) * sin(_combatAxis));
private _YCentre2 = (_objPos select 1) + ((_radiusObjectiveCentre + (_depthCentre/2)) * cos(_combatAxis));

//create centre marker CMD1
private _markerCentre1 = createMarker[(_objectiveName + "Centre1"), [_XCentre1, _YCentre1]]; 
_markerCentre1 setMarkerShape "Rectangle"; 
_markerCentre1 setMarkerSize [_widthCentre/2, _depthCentre/2]; 
_markerCentre1 setMarkerDir _combatAxis;
_markerCentre1 setMarkerAlpha 0;
//create centre marker CMD2
private _markerCentre2 = createMarker[(_objectiveName + "Centre2"), [_XCentre2, _YCentre2]]; 
_markerCentre2 setMarkerShape "Rectangle"; 
_markerCentre2 setMarkerSize [_widthCentre/2, _depthCentre/2]; 
_markerCentre2 setMarkerDir _combatAxis;
_markerCentre2 setMarkerAlpha 0;

//draw FlankL
//offset to left of combat axis by flank
private _XFlankL1 = (_objPos select 0) - ((_radiusObjectiveCentre + (_widthFlank/2)) * cos(_combatAxis));
private _YFlankL1 = (_objPos select 1) + ((_radiusObjectiveCentre + (_widthFlank/2)) * sin(_combatAxis));
//for commander 2 flank offset by -offset along combat axis
private _XFlankL2 = _XFlankL1 - (_offsetFlank * sin(_combatAxis));
private _YFlankL2 = _YFlankL1 - (_offsetFlank * cos(_combatAxis));
//for commander 1 flank offset by +offset along combat axis
_XFlankL1 = _XFlankL1 + (_offsetFlank * sin(_combatAxis));
_YFlankL1 = _YFlankL1 + (_offsetFlank * cos(_combatAxis));

//draw FlankR
//offset to right of combat axis by flank
private _XFlankR1 = (_objPos select 0) + ((_radiusObjectiveCentre + (_widthFlank/2)) * cos(_combatAxis));
private _YFlankR1 = (_objPos select 1) - ((_radiusObjectiveCentre + (_widthFlank/2)) * sin(_combatAxis));
//for commander 2 flank offset by -offset along combat axis
private _XFlankR2 = _XFlankR1 - (_offsetFlank * sin(_combatAxis));
private _YFlankR2 = _YFlankR1 - (_offsetFlank * cos(_combatAxis));
//for commander 1 flank offset by +offset along combat axis
_XFlankR1 = _XFlankR1 + (_offsetFlank * sin(_combatAxis));
_YFlankR1 = _YFlankR1 + (_offsetFlank * cos(_combatAxis));

//create L flank marker CMD1
private _markerFlankL1 = createMarker[(_objectiveName + "FlankL1"), [_XFlankL1, _YFlankL1]]; 
_markerFlankL1 setMarkerShape "Rectangle"; 
_markerFlankL1 setMarkerSize [_widthFlank/2, _depthFlank/2]; 
_markerFlankL1 setMarkerDir _combatAxis;
_markerFlankL1 setMarkerAlpha 0;
//create L flank market CMD2
private _markerFlankL2 = createMarker[(_objectiveName + "FlankL2"), [_XFlankL2, _YFlankL2]]; 
_markerFlankL2 setMarkerShape "Rectangle"; 
_markerFlankL2 setMarkerSize [_widthFlank/2, _depthFlank/2]; 
_markerFlankL2 setMarkerDir _combatAxis;
_markerFlankL2 setMarkerAlpha 0;
//create R flank market CMD1
private _markerFlankR1 = createMarker[(_objectiveName + "FlankR1"), [_XFlankR1, _YFlankR1]]; 
_markerFlankR1 setMarkerShape "Rectangle"; 
_markerFlankR1 setMarkerSize [_widthFlank/2, _depthFlank/2]; 
_markerFlankR1 setMarkerDir _combatAxis;
_markerFlankR1 setMarkerAlpha 0;
//create R flank market CMD2
private _markerFlankR2 = createMarker[(_objectiveName + "FlankR2"), [_XFlankR2, _YFlankR2]]; 
_markerFlankR2 setMarkerShape "Rectangle"; 
_markerFlankR2 setMarkerSize [_widthFlank/2, _depthFlank/2]; 
_markerFlankR2 setMarkerDir _combatAxis;
_markerFlankR2 setMarkerAlpha 0;

//get terrain points for objective elements
private _arrayObjectiveCentre = [_markerObjectiveCentre] call DNBT_fnc_coveredElements;
private _arrayCentre1 = [_markerCentre1] call DNBT_fnc_coveredElements;
private _arrayCentre2 = [_markerCentre2] call DNBT_fnc_coveredElements;
private _arrayFlankL1 = [_markerFlankL1] call DNBT_fnc_coveredElements;
private _arrayFlankL2 = [_markerFlankL2] call DNBT_fnc_coveredElements;
private _arrayFlankR1 = [_markerFlankR1] call DNBT_fnc_coveredElements;
private _arrayFlankR2 = [_markerFlankR2] call DNBT_fnc_coveredElements;

/*
//draw centre point for debug 1, 2 or 4
if ((_debug == 1) or (_debug == 2) or (_debug == 4)) then
{
    private _centreColor = "ColorGrey";
    //check if objective side is combatant before applying colour
    if ((_objSide != civilian) and ((_commanderSides find _objSide) != -1)) then
    {
        _centreColor = [_objSide, true] call BIS_fnc_sideColor;
    };
    _markerObjectivePoint setMarkerAlpha 1;
    _markerObjectivePoint setMarkerColor _centreColor;
    _markerObjectivePoint setMarkerBrush "Solid";
};
*/

//draw zones outlines for debug 2 and 4
if ((_debug == 2) or (_debug == 4)) then
{
    private _commanderColors = _commanderSides apply
    {
        [_x, true] call BIS_fnc_sideColor;
    };

    _markerCentre1 setMarkerAlpha 1;
    _markerCentre1 setMarkerColor (_commanderColors select 0);
    _markerCentre1 setMarkerBrush "Border";

    _markerFlankL1 setMarkerAlpha 1;
    _markerFlankL1 setMarkerColor (_commanderColors select 0);
    _markerFlankL1 setMarkerBrush "Border";

    _markerFlankR1 setMarkerAlpha 1;
    _markerFlankR1 setMarkerColor (_commanderColors select 0);
    _markerFlankR1 setMarkerBrush "Border";

    _markerCentre2 setMarkerAlpha 1;
    _markerCentre2 setMarkerColor (_commanderColors select 1);
    _markerCentre2 setMarkerBrush "Border";

    _markerFlankL2 setMarkerAlpha 1;
    _markerFlankL2 setMarkerColor (_commanderColors select 1);
    _markerFlankL2 setMarkerBrush "Border";

    _markerFlankR2 setMarkerAlpha 1;
    _markerFlankR2 setMarkerColor (_commanderColors select 1);
    _markerFlankR2 setMarkerBrush "Border";

    _markerObjectiveCentre setMarkerAlpha 1;
    _markerObjectiveCentre setMarkerColor "ColorGrey";
    _markerObjectiveCentre setMarkerBrush "Border";
};

//draw objective terrain squares for debug 3 or 4
if ((_debug == 3) or (_debug == 4)) then
{
    //get overall terrain points for CMD1 and CMD2
    private _arrayObjCMD1 = (_arrayObjectiveCentre + _arrayCentre1 + _arrayFlankL1 + _arrayFlankR1) arrayIntersect (_arrayObjectiveCentre + _arrayCentre1 + _arrayFlankL1 + _arrayFlankR1);
    private _arrayObjCMD2 = (_arrayObjectiveCentre + _arrayCentre2 + _arrayFlankL2 + _arrayFlankR2) arrayIntersect (_arrayObjectiveCentre + _arrayCentre2 + _arrayFlankL2 + _arrayFlankR2);

    //get overall terrain points for OBJ
    private _arrayObj = (_arrayObjCMD1 + _arrayObjCMD2) arrayIntersect (_arrayObjCMD1 + _arrayObjCMD2);

    {
        private _currentSquare = (DNBT_AOR_Map select (_x select 0)) select (_x select 1);
        private _marker = format ["%1marker",_currentSquare select 0];
        
        _marker setMarkerShape "Rectangle"; 
        _marker setMarkerAlpha 1;
        
        if (_currentSquare select 2) then
        {
            private _markerMountain = format ["%1mountain",_currentSquare select 0];
            _markerMountain setMarkerType "mil_triangle";
        };
        if (_currentSquare select 3) then
        {
            private _markerRoad = format ["%1road",_currentSquare select 0];
            _markerRoad setMarkerType "mil_dot";
        };
        if (_currentSquare select 4) then
        {
            private _markerHill = format ["%1hilltop",_currentSquare select 0];
            _markerHill setMarkerType "mil_triangle";
        };

    } forEach _arrayObj;
};

//pack arrays for output, returned split by zone
private _return = [_arrayObjectiveCentre, _arrayCentre1, _arrayFlankL1, _arrayFlankR1, _arrayCentre2, _arrayFlankL2, _arrayFlankR2];
_return;