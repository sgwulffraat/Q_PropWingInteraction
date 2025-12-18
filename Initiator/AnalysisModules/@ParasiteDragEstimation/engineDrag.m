function [CD0,Swet] = engineDrag(obj,theEngine,Transition)
%ENGINEDRAG

%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
EngineType = theEngine.Type;

S = obj.Aircraft.Reference.Area;

%% Zero-lift drag

engineLength = theEngine.Length;
slenderness = engineLength/theEngine.Diameter;

Re = ATM.Density * Mach * ATM.SpeedOfSound * engineLength / ATM.DynamicViscosity;

% Take upper surface ReTr value from Xfoil-analysis (or just the ReTransition setting)
ReTr = Transition(1,2);

% Skin friction coefficient
CF = skinFriction(engineLength,Re,ReTr,Mach);

% Raymer equation 12.31 (page 283) or Roskam (fuselage) equation 4.30 (page 44)
% This formula is sensitive to low (<6) slenderness. 
% fLD = 1 + (60 / slenderness^3) + 0.0025 * slenderness;

% Raymer equation 12.32
% This formula is far more constant, but might underpredict fLD
fLD = 1 + 0.35/slenderness;
if strcmp(EngineType,'TurboFan') || strcmp(EngineType, 'DuctedFan') || strcmp(EngineType, 'BoostedTurboFan')
    fM = 1 - 0.08 * Mach^1.45; % Unknown function
%     Swet = theEngine.surfaceArea*2/3; % REDUCED to ignore inside of the engine!
    Swet = theEngine.Nacelle.getRevProperties.Swet;
elseif strcmp(EngineType,'TurboProp') || strcmp(EngineType,'ElectroProp') || strcmp(EngineType,'TurboGen')
    if ~isempty(theEngine.Centerbody)
        Swet = theEngine.Centerbody.getRevProperties.Swet;
    else
        Swet = theEngine.surfaceArea*2/3;
    end
    fM = 1.5; %%interferance factor
%     obj.showMessage(['HARDCODED Engine drag!']);
end
    
CD0 = CF * fLD * fM * (Swet / S);

%% Pylon Drag - DUUC Only
% For the DUUC the pylons can be quite large, therefore they are too big to
% be neglected. However, it is uncertain if the turbofan drag estimation
% includes the pylon drag. Therefore, for the DUUC only, an additional
% calculation is done for the pylon drag, which is then included in the
% nacelle drag. 

% Nick van den Dungen (2016-2017)

% Check if the Pylon will be included or not, based on the settings file

if strcmp(obj.Aircraft.Type, 'DUUC') && obj.Controller.Settings.pylonstabilitymode
    Pylon = theEngine.Pylon;
    RePylon = ATM.Density * Mach * ATM.SpeedOfSound * Pylon.RootChord / ATM.DynamicViscosity;
    % Skin friction coefficient
    CFPylon = skinFriction(engineLength,RePylon,ReTr,Mach);
    SwetPylon = GeometryEstimation.getPylonCleanArea(obj)*2; % Crude assumption, but it should work. 
    fLDpylon = Pylon.Sections(1).Chord/Pylon.Span;
    CD0Pylon = CFPylon * fLDpylon * fM * (SwetPylon / S);
	Swet = Swet + SwetPylon;
    CD0Nacelle = CD0;
    CD0 = CD0Nacelle + CD0Pylon;
end