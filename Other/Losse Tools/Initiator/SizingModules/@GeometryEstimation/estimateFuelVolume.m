function [FuelGeometric] = estimateFuelVolume(obj)

fuelDensity = obj.Controller.getSetting('FuelDensity');
usableFraction = obj.Controller.getSetting('UsableFuelVolume');

%% Wing objects
Wings = obj.Aircraft.findPart('AllWings',true);
if ~iscell(Wings);
    Wings = {Wings};
end

MainBoxWing = 0;
for i = 1:length(Wings)
    if isa(Wings{i},'BoxWing')
        Wings = [Wings {Wings{i}.FrontWing, Wings{i}.RearWing}];
        MainBoxWing = Wings{i};
        Wings(i) = [];
    end
end

j=1;
for i = 1:length(Wings)
    if Wings{i}.FuelTank.HasTank
        V(j,1) = Wings{i}.getFuelVolume * usableFraction;
        CG(j,:) = Wings{i}.getFuelTankCG;
        M = V(j,1) * fuelDensity;
        if MainBoxWing ~= 0 && i >= length(Wings)-1
            obj.Aircraft.Parts.(removeSpaces(MainBoxWing.Name)).(removeSpaces(Wings{i}.Name)).FuelTank.Volume = V(j);
            obj.Aircraft.Parts.(removeSpaces(MainBoxWing.Name)).(removeSpaces(Wings{i}.Name)).FuelTank.CG = CG(j,:);
            obj.Aircraft.Parts.(removeSpaces(MainBoxWing.Name)).(removeSpaces(Wings{i}.Name)).FuelTank.Mass = M;
        else
            obj.Aircraft.Parts.(removeSpaces(Wings{i}.Name)).FuelTank.Volume = V(j);
            obj.Aircraft.Parts.(removeSpaces(Wings{i}.Name)).FuelTank.CG = CG(j,:);
            obj.Aircraft.Parts.(removeSpaces(Wings{i}.Name)).FuelTank.Mass = M;
        end
        % if the wing is symmetric there will be a fuel tank in each side thus add add a tank and halve volume
        if Wings{i}.Symmetric
            V(j,1) = V(j,1)/2;
            V(j+1,1) = V(j,1);
            CG(j+1,:) = CG(j,:);
            j = j+1;
        end
        j=j+1;
    end
end

Fuselages = obj.Aircraft.findPart('Fuselage',true);
for i = 1:length(Fuselages)
    if Fuselages{i}.FuelTank.HasTank && Fuselages{i}.FuelTank.DesignVolume>0
        V(j,1) = Fuselages{i}.getFuelVolume * usableFraction;
        CG(j,:) = Fuselages{i}.getFuelTankCG;
        M = V(j,1) * fuelDensity;
        obj.Aircraft.Parts.(removeSpaces(Fuselages{i}.Name)).FuelTank.Volume = V(j);
        obj.Aircraft.Parts.(removeSpaces(Fuselages{i}.Name)).FuelTank.CG = CG(j,:);
        obj.Aircraft.Parts.(removeSpaces(Fuselages{i}.Name)).FuelTank.Mass = M;
        j=j+1;
    end
end

%% Decide on fuselage tank

if obj.Aircraft.ConfigurationParameters.FuselageTank
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
    if isstruct(weightResults.InputMissions) % it's a struct
        FuelMass = weightResults.InputMissions.FM;
    else % it's a cell array of structs
        FuelMass = max(cellfun(@(mission) mission.FM,weightResults.InputMissions));
    end
    requiredVolume = FuelMass / fuelDensity;

    % If required volume is more than what is available, 
    % toggle fuselage tank if not done so already.
    if requiredVolume > sum(V) && ~FuselagePart.FuelTank.HasTank
        FuselagePart.FuelTank.HasTank = true;
        FuselagePart.FuelTank.DesignVolume = requiredVolume-sum(V);

        % Recursively call this function to include the new tank
        obj.estimateFuelVolume;
        return
    end
end


%% Write results

obj.Results.FuelGeometric.TotalFV = sum(V);
obj.Results.FuelGeometric.TotalFM = sum(V) * fuelDensity;
obj.Results.FuelGeometric.TotalCG = [CG(:,1)'*V/sum(V) CG(:,2)'*V/sum(V) CG(:,3)'*V/sum(V)];
obj.Results.FuelGeometric.Vs = V;
obj.Results.FuelGeometric.CGs = CG;

end