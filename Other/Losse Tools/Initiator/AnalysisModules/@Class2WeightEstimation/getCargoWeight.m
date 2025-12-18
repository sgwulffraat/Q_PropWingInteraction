function [result] = getCargoWeight(obj)
%GETCARGOWEIGHT

% Fit cargo within Fuselage, given a container
FCoutput = obj.Controller.getModuleResults('FuselageConfigurator');
FuselagePart = obj.Aircraft.findPart('Fuselage');
CargoResult = obj.getCargo(FCoutput.Container);
FuselagePart.CargoBays = CargoResult.CargoBays;

Wings = obj.Aircraft.findPart('AllWings',true);
if ~iscell(Wings);
    Wings = {Wings};
end
% Fuselages = obj.Aircraft.findPart('Fuselage',true);
TheParts = [Wings FuselagePart];

for i = 1:length(TheParts)
    if ~isempty(TheParts{i}.CargoBays)
        Bays = TheParts{i}.CargoBays;
        for j = 1:length(TheParts{i}.CargoBays)
            [Mass,CG] = Bays{j}.calcMass;
            result.(removeSpaces(Bays{j}.Name)).MaxMass = Mass;
            result.(removeSpaces(Bays{j}.Name)).CG = CG;
        end
    end
end

total = obj.sumStruct(result);
maxCargo = total.MaxMass;

% Luggage
if isfield(obj.Aircraft.MissionRequirements.Mission{obj.MTOMMission},'Pax')
    luggageMass = obj.Controller.getSetting('LuggageMass') * obj.Aircraft.MissionRequirements.Mission{obj.MTOMMission}.Pax;
else
    luggageMass = 0;
end

if isfield(obj.Aircraft.Requirements,'CargoMass')
    requiredCargo = obj.Aircraft.Requirements.CargoMass + luggageMass;
    cargoScalingFactor = requiredCargo / maxCargo;
    if cargoScalingFactor > 1
        obj.showMessage('Required CargoMass does not fit!');
    end
else
    cargoScalingFactor = obj.RemainingPayloadMass / maxCargo;
    if cargoScalingFactor > 1
        obj.showMessage('Required CargoMass does not fit!');
    end
end

cargoParts = fieldnames(result);
for i = 1:length(cargoParts)
%     if cargoScalingFactor < 1
        result.(cargoParts{i}).Mass = result.(cargoParts{i}).MaxMass * cargoScalingFactor;
%     else
%         result.(cargoParts{i}).Mass = result.(cargoParts{i}).MaxMass;
%     end
end

if cargoScalingFactor < 1
    obj.RemainingPayloadMass = obj.RemainingPayloadMass - ...
        maxCargo * cargoScalingFactor;
else
    obj.RemainingPayloadMass = 0;
end

obj.CargoScalingFactor = cargoScalingFactor;

end