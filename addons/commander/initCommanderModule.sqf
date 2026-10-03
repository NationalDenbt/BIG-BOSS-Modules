private _logic = _this select 0;

private _side1 = call compile (_logic getvariable "_side1");
private _side2 = call compile (_logic getvariable "_side2");

missionNamespace setVariable ["DNBT_CommanderSides", [_side1, _side2], true];