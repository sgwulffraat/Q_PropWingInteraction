function [class1WeightResults] = estimateClass1Weight(obj)
%estimate weight for class 1 hybrid, similar to class 1 weight estimation
%uses better estimate if available.

% Get mission payload requirements
missionCount = length(obj.Aircraft.MissionRequirements.Mission);
MassPerPax = obj.Controller.getSetting('PaxMass');
LuggageMassPerPax = obj.Controller.getSetting('LuggageMass');

NoPax = zeros(missionCount);
for idx = 1:missionCount
    if isfield(obj.Aircraft.MissionRequirements.Mission{idx},'Pax')
        NoPax(idx) = obj.Aircraft.MissionRequirements.Mission{idx}.Pax;
    else
        NoPax(idx) = 0;
    end
end
MaxPax = max(NoPax);
obj.Aircraft.Requirements.MaxPax = MaxPax;
if ~isfield(obj.Aircraft.Requirements,'MaxPaxInitial')
    obj.Aircraft.Requirements.MaxPaxInitial = MaxPax;
end

allCargo = zeros(missionCount,1);
missionPLM = zeros(missionCount,1);
range = zeros(missionCount,1);
    
for idx = 1:missionCount
    MissionName = removeSpaces(obj.Aircraft.MissionRequirements.Mission{idx}.Name);
    
    PaxMass = 0;
    CargoMass = 0;
    LuggageMass = 0;
    PayloadMass = 0;
    
    PaxCase = false;
    CargoCase = false;
    PayloadCase = false;
    
    if isfield(obj.MissionCases, MissionName)
        PaxCase = obj.MissionCases.(MissionName).PaxCase;
        CargoCase = obj.MissionCases.(MissionName).CargoCase;
        PayloadCase = obj.MissionCases.(MissionName).PayloadCase;
        if PaxCase
            PaxMass = obj.Aircraft.MissionRequirements.Mission{idx}.Pax*MassPerPax;
            LuggageMass = obj.Aircraft.MissionRequirements.Mission{idx}.Pax*LuggageMassPerPax;
        end
        if CargoCase
            CargoMass = obj.Aircraft.MissionRequirements.Mission{idx}.CargoMass;
        end
        if PayloadCase
            PayloadMass = obj.Aircraft.MissionRequirements.Mission{idx}.PayloadMass;
        end
    else
        % check if payload, pax and cargo requirements are input
        if isfield(obj.Aircraft.MissionRequirements.Mission{idx},'Pax')
            PaxCase = true;
            PaxMass = obj.Aircraft.MissionRequirements.Mission{idx}.Pax*MassPerPax;
            LuggageMass = obj.Aircraft.MissionRequirements.Mission{idx}.Pax*LuggageMassPerPax;
        end
        
        if isfield(obj.Aircraft.MissionRequirements.Mission{idx},'Cargo')
            CargoCase = true;
            CargoMass = obj.Aircraft.MissionRequirements.Mission{idx}.CargoMass;
        end
        
        if isfield(obj.Aircraft.MissionRequirements.Mission{idx},'PayloadMass')
            PayloadCase = true;
            PayloadMass = obj.Aircraft.MissionRequirements.Mission{idx}.PayloadMass;
        end
        
        obj.MissionCases.(MissionName).PaxCase = PaxCase;
        obj.MissionCases.(MissionName).CargoCase = CargoCase;
        obj.MissionCases.(MissionName).PayloadCase = PayloadCase;
    end     
    
    % determine the correct division of payload over pax and cargo
    if PayloadCase
        if PaxCase && CargoCase
            CargoMass = CargoMass + LuggageMass;
            if CargoMass + PaxMass ~= PayloadMass
                error('Payload, passenger and cargo requirements do not match for %s', MissionName')
            end
        elseif PaxCase
            CargoMass = PayloadMass - PaxMass;
            if CargoMass < LuggageMass 
                error('Not enough payload for passengers and luggage for mission %s',MissionName)
            end
        else
            PaxFull = round(PayloadMass/(MassPerPax+LuggageMassPerPax));
            RemPax = MaxPax-PaxFull;
            if RemPax < 0 
                PaxFull = MaxPax;
                PaxMass = PaxFull*MassPerPax;
                CargoMass = PayloadMass-PaxMass;
            else
                CargoMass = PaxFull*LuggageMassPerPax;
            end
        end
    elseif PaxCase && CargoCase
        CargoMass = CargoMass + LuggageMass;
        PayloadMass = PaxMass + CargoMass;
    elseif PaxCase
        CargoMass = LuggageMass;
        PayloadMass = PaxMass + CargoMass;
    elseif CargoCase
        PayloadMass = CargoMass;
    else
        error('Please specify PayloadMass OR Pax and/or CargoMass for %s', MissionName)
    end
    obj.Aircraft.MissionRequirements.Mission{idx}.PayloadMass = PayloadMass;
    obj.Aircraft.MissionRequirements.Mission{idx}.PaxMass = PaxMass;
    obj.Aircraft.MissionRequirements.Mission{idx}.CargoMass = CargoMass;
    allCargo(idx) = CargoMass;
    missionPLM(idx) = PayloadMass;
    range(idx) = obj.Aircraft.MissionRequirements.Mission{idx}.Range;
end

obj.Aircraft.Requirements.MaxCargoMass = max(allCargo);

%% Estimate OEM for harmonic mission from reference aircraft database

% Get data from reference aircraft
DatabaseHandle = obj.Controller.getModuleHandle('Database');
dbOEM   = DatabaseHandle.getReferenceAircraft('OEM');
dbPLM   = DatabaseHandle.getReferenceAircraft('PayloadMass');

% determine max payload mass and for which mission it occurs
[maxPLM, maxPLMindex]= max(missionPLM);

if isfield(obj.ModuleInput,'WeightResults')
    %retrieve better estimate if known
    OEM = obj.ModuleInput.WeightResults.OEM;
else
    if strcmpi(obj.Aircraft.Type,'Bizjet')
        % linear fit between ref AC sqrt(payload*range) and OEM
        dbRange = DatabaseHandle.getReferenceAircraft('Range');
        PolyOEM = polyfit(sqrt(dbPLM.*dbRange),dbOEM,1);
        % OEM determined from OEM fit
        maxPLMrange = range(maxPLMindex);
        OEM = polyval(PolyOEM,sqrt(maxPLM*maxPLMrange));
    else
        % linear fit between ref AC payload and OEM
        PolyOEM = polyfit(dbPLM,dbOEM,1);
        % OEM determined from OEM fit
        OEM = polyval(PolyOEM,maxPLM);
    end
    % Correct OEM for any structures made out of composite: see Roskam I table
    % 2.16 It is assumed that fuselage and wing are 25% of EOM (see Torenbeek 
    % Fig 42.25) 
    if any(obj.Aircraft.ConfigurationParameters.CompositeStructures)
        Correction = obj.Aircraft.ConfigurationParameters.CompositeStructures.*...
            obj.Controller.getSetting('CompositeCorrection');
        OEMContribution = [0.25 0.25 0.03];
        PartWeight = zeros(1,3);
        for n=1:3
            if Correction(n) > 0
                PartWeight(n) = Correction(n)*OEMContribution(n)*OEM;
            else
                PartWeight(n) = OEMContribution(n)*OEM;
            end    
        end
        OEM = (1-sum(OEMContribution))*OEM + sum(PartWeight);
    end  
end

% Write the OEM to the results struct (only OEM save location)
class1WeightResults.OEMexBat = OEM;
class1WeightResults.maxPLM = maxPLM;
class1WeightResults.maxPLMindex = maxPLMindex;
class1WeightResults.MaxCargoMass = max(allCargo);
end