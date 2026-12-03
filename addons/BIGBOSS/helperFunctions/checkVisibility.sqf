params ["_posFrom", "_posTo"];
//ASL
private _heightOffset = 2;
private _minClearance = 5;

private _posFromAdjusted = _posFrom vectorAdd [0, 0, _heightOffset];
private _posToAdjusted = _posTo vectorAdd [0, 0, _heightOffset];
private _visible = !terrainIntersectASL [_posFromAdjusted, _posToAdjusted];

private _hasClearance = false;

if (_visible) then
{
    _hasClearance = true;
    
    // Calculate horizontal distance between points
    private _dist = _posFrom distance2D _posTo;
    
    // Define sample spacing (e.g., 1 sample check every 250 meters)
    private _sampleInterval = 500;
    private _numSamples = round (_dist / _sampleInterval);
    
    // Clamp the number of samples so it stays performant yet accurate (min 2, max 10)
    _numSamples = (_numSamples max 2) min 10;

    // Loop through dynamically generated sample points along the ray
    for "_i" from 1 to _numSamples do 
    {
        // Calculate even fraction step (e.g., if 3 samples, fractions are 0.25, 0.50, 0.75)
        private _fraction = _i / (_numSamples + 1);
        
        // Calculate 2D coordinates at this fraction
        private _samplePos = [
            (_posFrom select 0) + (((_posTo select 0) - (_posFrom select 0)) * _fraction),
            (_posFrom select 1) + (((_posTo select 1) - (_posFrom select 1)) * _fraction)
        ];

        // Get terrain height at the sample point
        private _terrainH = getTerrainHeight _samplePos;

        // Calculate expected ray height at this exact fraction along the vector
        private _rayH = (_posFrom select 2) + (((_posTo select 2) - (_posFrom select 2)) * _fraction);

        // If any of the points fails the clearance threshold, drop it to false and exit
        if ((_rayH - _terrainH) < _minClearance) exitWith 
        {
            _hasClearance = false;
        };
    };
};

_hasClearance;