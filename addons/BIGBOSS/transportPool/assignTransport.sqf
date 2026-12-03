params ["_needTransport", "_transportPool", "_transportPairs", "_leftoverGroups"];

{
	private _transportRequest = _x;
	private _infGroup = _transportRequest select 3;
	private _assigned = false;

	if (!isNull _infGroup && { ({ alive _x } count (units _infGroup)) > 0 }) then
	{
		// Skip if this squad already has an active transport validated by updateTransportPool
		if (!isNull (_infGroup getVariable ["DNBT_AssignedTransport", objNull])) then
		{
			_assigned = true;
		}
		else
		{
			{
				// Assign if transport is available, enabled, and large enough
				private _currTransport = _x select 2;
				private _transportAvailable = _currTransport getVariable ["DNBT_AssetAvailable", false];
				private _heliData = _currTransport getVariable ["DNBT_HeliData", [true]];
				
				if (((_x select 1) >= (_transportRequest select 0)) && _transportAvailable && (_heliData select 0)) exitWith
				{
					private _isHeli = (((_x select 0) == 0) || ((_x select 0) == 2));

					// Clear any leftover RTB / previous task waypoints immediately
					while { count (waypoints _currTransport) > 0 } do {
						deleteWaypoint ((waypoints _currTransport) select 0);
					};
					_currTransport setVariable ["DNBT_CurrentIntermediatePos", [], true];

					// Format: [group, transport group, isheli, destination]
					_transportPairs pushBack [_infGroup, _currTransport, _isHeli, (_transportRequest select 2)];
					
					// Set availability, and store bidirectional references
					_currTransport setVariable ["DNBT_AssetAvailable", false, true];
					_currTransport setVariable ["DNBT_AssignedInfGroup", _transportRequest, true];
					_infGroup setVariable ["DNBT_AssignedTransport", _currTransport, true];

					_assigned = true;

					private _tVeh = vehicle (leader _currTransport);
				};
			} forEach _transportPool;

			// If no transport was found for this request, add it to leftovers
			if (!_assigned) then 
			{
				_leftoverGroups pushBack _transportRequest;
			};
		};
	};
} forEach _needTransport;

[_transportPairs, _leftoverGroups];