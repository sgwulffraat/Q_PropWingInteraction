function [sections,sectionPositions,twists,TcRatios] = getSections(obj,Kink)
% Get section airfoil properties from configuration or settings.

defaultFoil = obj.ModuleInput.DefaultAirfoil;

% Get airfoils
if isfield(obj.Aircraft.ConfigurationParameters,'RootAirfoil')
    rootFoil = obj.Aircraft.ConfigurationParameters.RootAirfoil;
else
    rootFoil = defaultFoil;
end
if isfield(obj.Aircraft.ConfigurationParameters,'TipAirfoil')
    tipFoil = obj.Aircraft.ConfigurationParameters.TipAirfoil;
else
    tipFoil = defaultFoil;
end

% get wing twist
%root twist is wing incidence. all other are relative to this
%i.e. the wing incidence determines the incidence of the entire wing, if
%you add a kink twist of e.g. 1 degree; you get a linear distribution
%between the root and kink, adding 1 degree twist. No tip twist in this
%case means that from kink to tip the same angle is maintained. Adding 1
%degree to the tip means that you get another linear distribution between
%kink and tip. 
WingIncidence = obj.Controller.getSetting('WingIncidence');

if isfield(obj.Aircraft.ConfigurationParameters,'KinkTwist')
    kinkTwist = obj.Aircraft.ConfigurationParameters.KinkTwist + WingIncidence;
else
    kinkTwist = 0 + WingIncidence;
end

if isfield(obj.Aircraft.ConfigurationParameters,'TipTwist')
    tipTwist = obj.Aircraft.ConfigurationParameters.TipTwist + kinkTwist;
else
    tipTwist = 0 + kinkTwist;
end


% Implement kink in parameters
if Kink
    if isfield(obj.Aircraft.ConfigurationParameters,'KinkAirfoil')
        kinkFoil = obj.Aircraft.ConfigurationParameters.KinkAirfoil;
    else
        kinkFoil = defaultFoil;
    end   
   
    sectionNames = {rootFoil, kinkFoil, tipFoil};
    sectionPositions = [0 Kink 1];
    twists = [WingIncidence kinkTwist tipTwist];
else
    sectionNames = {rootFoil, tipFoil};
    sectionPositions = [0 1];
    twists = [WingIncidence tipTwist];
end

% Create Airfoil class object per section
sections = Airfoil.empty;
for i = 1:length(sectionNames)
    sections(i) = Airfoil(obj.Controller,sectionNames{i});
end

% Thickness-to-ratio determination
if isfield(obj.ModuleInput,'WingTcRatios')
    TcRatios = obj.ModuleInput.WingTcRatios;
    if length(TcRatios)~=length(sections)
        error('ModuleInput WingTcRatios not equal to number of airfoil sections!')
    end
    for i = 1:length(sections)
        sections(i).TcRatio = TcRatios(i);
    end
else
    TcRatios = arrayfun(@(profile) profile.TcRatio,sections);
end

end