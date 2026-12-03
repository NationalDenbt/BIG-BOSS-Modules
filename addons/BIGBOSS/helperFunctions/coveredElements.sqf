params["_marker"];

private _markerPos = markerPos _marker;
_markerPos =  [(round (((_markerPos select 0) - 50) / 100)) * 100, (round (((_markerPos select 1) - 50) / 100)) * 100];

private _markerSize = markerSize _marker;

//get max distance from marker centre
private _boxCorner = sqrt ((_markerSize select 0) * (_markerSize select 0) + (_markerSize select 1) * (_markerSize select 1));

// Calculate bounding box edges aligned to the map grid
private _minX = ((round (((_markerPos select 0) - _boxCorner - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
private _minY = ((round (((_markerPos select 1) - _boxCorner - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
private _maxX = ((round (((_markerPos select 0) + _boxCorner - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);
private _maxY = ((round (((_markerPos select 1) + _boxCorner - 50) / DNBT_ChunkSize)) * DNBT_ChunkSize) + (DNBT_ChunkSize / 2);

_return = [];

// Loop through the X and Y coordinates to find grid centers
for "_x" from _minX to _maxX step DNBT_ChunkSize do 
{
    for "_y" from _minY to _maxY step DNBT_ChunkSize do 
    {            
        // Check if the grid center actually falls inside the marker shape
        if ([_x, _y] inArea _marker) then 
        {
            private _mapX = round ((_x - (DNBT_AOR_Origin select 0)) / DNBT_ChunkSize);
            private _mapY = round ((_y - (DNBT_AOR_Origin select 1)) / DNBT_ChunkSize);
            if (_mapX >= 0 && { _mapX <= DNBT_AOR_X } && { _mapY >= 0 } && { _mapY <= DNBT_AOR_Y }) then {
                _return pushBack [_mapX, _mapY];
            };
        };
    };
};

_return;