function [results] = getMainWingWeight(obj,WingPart,Method)
%GETMAINWINGWEIGHT Calculates the weight of the main wing

%Hardcoded correction factors for Torenbeek wing weight estimation
Ks = 0.02;                                                                  % Correction for spoilers (0 if not included, 0.02 if installed)

% Correction Factors
% Find the number of wingmounted engines and determine the correction
% factor
Engines = obj.Aircraft.findPart('Engine');                                  % Call the engines
Ne = length(Engines);                                                       % Determine amount of engines
A = zeros(Ne,1);
for i = 1:Ne
    A(i,1) = strcmp(Engines{1,i}.Location,'Main Wing');
end
Nnw = sum(A);                                                               % Number of wing mounted nacelles
if Nnw == 2
    Kn = -0.05;                                                             % Reduction factor for number of engines
elseif Nnw == 4
    Kn = -0.10;
elseif Nnw > 4
    Kn = -0.15;     % M. Brown - Own assumption of 5% extra mass reduction due to more engines
else
    Kn = 0;
end

% Correction for landing gear (0 if mounted under wing, -0.05 if not
% mounted under wing
if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
    if ~strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
        Klg = -0.05;
    else
        Klg = 0;
    end
else
    Klg = 0;
end
% Correction for fowler flaps (0 if regular flaps, 0.02 if fowler flaps)
Kf = 0;

% Correction if composites are used
if obj.Aircraft.ConfigurationParameters.CompositeStructures(2) ==1
    Kcomp = obj.Controller.getSetting('CompositeCorrection');
    Kcomp = Kcomp(2);
else
    Kcomp = 1;
end

% Using the equivalent wing
EquivalentWing = WingPart.equivalentWing;

Wdesign = kg2lb(obj.WeightResults.HarmonicMission.MTOM);                % Gross weight [lbs]
MZF = kg2lb(obj.WeightResults.HarmonicMission.ZFM);                     % ZFM [lbs]
if Wdesign <= 12500
    Wg = Wdesign;
else
    Wg = MZF;
end
Nz = obj.Controller.getSetting('MaxLoadFactor') * ...                   % Ultimate load factor [-]
    obj.Controller.getSetting('SafetyFactor');
Swing = m2ft(WingPart.planform,2);                                      % Wing area [ft^2]
AR = EquivalentWing.AR;                                                 % Wing Aspect Ratio [-]
b = m2ft(EquivalentWing.Span);                                          % Wing Span [ft]
rootTC = EquivalentWing.RootTC;                                         % Wing Root thickness ratio [-]
tr = m2ft(rootTC*EquivalentWing.RootChord);                             % Wing Root thickness [ft]
taper = EquivalentWing.Taper;                                           % Wing taper [-]
sweepLE = EquivalentWing.Sweep(0);                                       % Wing sweep (quarter chord) [deg]
sweep_half= EquivalentWing.Sweep(0.5);                                  % Wing semi-chord sweep angle

Scontrol = Swing*0.2;                                                   % Wing mounted control surfaces, assumed 20% - M. Brown

Mh = obj.Controller.Aircraft.Requirements.CruiseMach;                   % Max Mach at sealevel (currently cruise Mach number --> to be adjusted!)

switch Method
    case 'Raymer'
        % Here correction factor for composites is not applied, because
        % this method is not part of Roskam
        weight = lb2kg(0.0051*(Wdesign*Nz)^0.557* ...                   % Wing Weight Using Raymer [kg]
            Swing^0.649*AR^0.5*rootTC^-0.4*(1+taper)^0.1* ...
            cosd(sweepLE)^-1.0*Scontrol^0.1);
        
    case 'GD'
        weight = Kcomp*lb2kg((0.00428*Swing^0.48*AR*Mh^0.43* ...        % Wing Weight According to GD-method [kg]
            (Wdesign*Nz)^0.84*taper^0.14)/((100*rootTC)^0.76* ...
            (cosd(sweep_half))^1.54));
    case 'Torenbeek'
        weight_to = 0.0017*Wg*((b/cosd(sweep_half))^0.75)* ...         % Weight without correction
            (1+(6.3*(cosd(sweep_half))/b)^0.5)*Nz^0.55*((b*Swing)/ ...
            (tr*Wg*cosd(sweep_half)))^0.3;
        weight = Kcomp*lb2kg(weight_to+(Ks+Kn+Klg+Kf)*weight_to);       % Weight with correction factors
end

CG = WingPart.getCG;

results.Mass = weight;
results.CG = CG;

end
