function run(obj)
%CALC Calculation method for the PositionLandingGear module
%   This module determines the best feasible location of the nose and main 
%   landing gear, the layout of the bogies, gear components characteristics
%   and the weight of each landing gear
%
%   Only the tricycle gear layout is supported

% plot landing gear figures?
obj.debug = false;

% display positioning warnings?
% obj.displayWarnings = obj.Controller.getSetting('GearPositioningWarnings');
obj.displayWarnings = false;

if ~ismember(obj.Aircraft.Type,{'Conventional'})
  error('Initiator:argChk', 'Unconventional aircraft types not supported');
end

% Reference dimensions
fusePart = obj.Aircraft.findPart('Fuselage');
obj.xRef = fusePart.CenterAirfoil(1,1);  % Fuselage nose height [m]
obj.zRef = min(fusePart.CenterAirfoil(:,3));  % fuselage belly [m]

% Latest weight results
WeightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);

% Analyse the aircraft and find the lowest possible landing gear positions
obj.findLowestLandingGear(WeightResults)

if ~obj.Results.UseClassTwo % Property written in findLowestLandingGear
  % Find feasible bogie layouts and their characteristics
  [MainGearPart,NoseGearPart] = obj.designBogies(WeightResults);
  obj.getLandingGearWeight
  obj.makeGearPlots(MainGearPart,NoseGearPart)
end

run@DesignModule(obj);

end
