/*
    DNBT_fnc_createAORMarker
    Dynamically calculates a bounding box enclosing all commander HQs,
    objectives, unload waypoints, and off-objective maneuver zones,
    creates a rectangular map marker, and returns its marker name.
*/

params ["_inputObjectives", "_objectiveZoneSettings", "_offObjReach", "_debug"];

private _allAORPositions = [];

// 1. Collect all objective positions: [side, pos, direction]
{
    _allAORPositions pushBack (_x select 1);
} 
forEach _inputObjectives;

// Fallback to map center if no module positions exist
if (_allAORPositions isEqualTo []) then {
    _allAORPositions pushBack [worldSize / 2, worldSize / 2, 0];
};

// 3. Compute bounding box extents
private _minX = 999999;
private _maxX = -999999;
private _minY = 999999;
private _maxY = -999999;

{
    private _px = _x select 0;
    private _py = _x select 1;

    if (_px < _minX) then { _minX = _px; };
    if (_px > _maxX) then { _maxX = _px; };
    if (_py < _minY) then { _minY = _py; };
    if (_py > _maxY) then { _maxY = _py; };
} 
forEach _allAORPositions;

// 4. Calculate buffer padding from objective zone settings + off-objective reach
private _zoneReach = 1000;
if (count _objectiveZoneSettings >= 7) then {
    _zoneReach = ((_objectiveZoneSettings select 3) max ((_objectiveZoneSettings select 4) + (_objectiveZoneSettings select 6))) * 100;
};
private _bufferPadding = (_zoneReach + _offObjReach) max 1600;

// Clamp bounds strictly within world limits [0, worldSize]
_minX = (_minX - _bufferPadding) max 0;
_maxX = (_maxX + _bufferPadding) min worldSize;
_minY = (_minY - _bufferPadding) max 0;
_maxY = (_maxY + _bufferPadding) min worldSize;

// 5. Compute center and half-extents (enforcing a minimum 400x400m AOR)
private _centreX = (_minX + _maxX) / 2;
private _centreY = (_minY + _maxY) / 2;
private _sizeX   = ((_maxX - _minX) / 2) max 200;
private _sizeY   = ((_maxY - _minY) / 2) max 200;

// 6. Create and configure the marker
private _AORRef = "DNBT_Dynamic_AOR";
deleteMarker _AORRef;

private _aorMarker = createMarker [_AORRef, [_centreX, _centreY]];
_aorMarker setMarkerShape "RECTANGLE";
_aorMarker setMarkerSize [_sizeX, _sizeY];
_aorMarker setMarkerBrush "Border";
_aorMarker setMarkerColor "ColorBlack";

if (_debug != 1) then {
    _aorMarker setMarkerAlpha 0;
} else {
    _aorMarker setMarkerAlpha 1;
};

_AORRef;