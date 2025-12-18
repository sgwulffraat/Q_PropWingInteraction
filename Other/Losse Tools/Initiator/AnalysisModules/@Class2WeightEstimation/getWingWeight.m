function [results] = getWingWeight(obj,WingPart,Method)
%GETWINGWEIGHT %%ONLY FOR EMPENNAGE!!!
% Estimates the wing weight with the Raymer, GD and Torenbeek method

% Constants (hardcoded included)
Kuht = 1.143;           % All moving tail: 1.143 Fixed Tail = 1
MaxMachSeaLevel = 0.5;  % Maximum Mach number at sea level

% Settings
DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor'); % Ratio Dive speed and Cruise speed

% Correction if composites are used
if obj.Aircraft.ConfigurationParameters.CompositeStructures(3) == 1
    Kcomp = obj.Controller.getSetting('CompositeCorrection');
    Kcomp = Kcomp(3);
else
    Kcomp = 1;
end

%Global variables
Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed

FusePart = obj.Aircraft.findPart('Fuselage');
if ~isempty(FusePart)
    hasFuselage = true;
else
    hasFuselage = false;
end
MainWingPart = obj.Aircraft.findPart('MainWing');
[MACmain,xMACmain] = MainWingPart.meanAeroChord;
qMACMainWing = xMACmain(1)+0.25*MACmain;

% Using the equivalent wing
EquivalentWing = WingPart.equivalentWing;

Wdesign = kg2lb(obj.WeightResults.HarmonicMission.MTOM);
Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
    obj.Controller.getSetting('SafetyFactor');
Swing = m2ft(WingPart.Area,2);
if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    HTarea = m2ft(obj.Aircraft.Parts.HorizontalStabiliser.Area,2);
end
AR = EquivalentWing.AR;
rootTC = EquivalentWing.RootTC;
tr = m2ft(EquivalentWing.RootTC*EquivalentWing.RootChord);
sweepLE = EquivalentWing.Sweep(0);
sweepQC = EquivalentWing.Sweep(0.25);
sweep_half= EquivalentWing.Sweep(0.5);  
span = m2ft(WingPart.Span);
chord_mean = m2ft(Swing/span);
ElevatorFraction = obj.Controller.getSetting('ElevatorChordCoeff');
Scontrol = Swing*ElevatorFraction;
taper = EquivalentWing.Taper;


% get wing type
switch WingPart.Type
    case {'HorizontalTail','Canard'}
        %Variables
        if hasFuselage
            % get fuselage width at wing position
            [X,Y,~] = FusePart.getGeometry;
            idx = floor(size(Y,1)/2);
            DY = abs(Y(1:idx,:) - Y(end-idx+1:end,:));
            width = max(DY);
            FuselageWidthLE = width(find(X(1,:) > WingPart.Position(1),1));
            FuselageWidthTE = width(find(X(1,:) > WingPart.Position(1)+WingPart.RootChord,1));
            if isempty(FuselageWidthLE)
                FuselageWidthLE = 0;
            end
            if isempty(FuselageWidthTE)
                FuselageWidthTE = 0;
            end
        else
            FuselageWidthLE = 0;
            FuselageWidthTE = 0;
        end
        Fw = m2ft((FuselageWidthLE+FuselageWidthTE)/2);
        qMACWing = EquivalentWing.MACLEPosition(1)+0.25* ...
                    EquivalentWing.MAC;
        Lt = m2ft(abs(qMACWing-qMACMainWing));
        
        % Switch between the methods to estimate the horizontal tail/canard weight
        switch Method
            case 'Raymer'
                % Here correction factor for composites is not applied, because 
                % this method is not part of Roskam
                Ky = 0.3 * Lt;
                weight = 0.0379*Kuht*(1+Fw/span)^-0.25 * Wdesign^0.639 * ...
                    Nz^0.10 * Swing^0.75 * Lt^-1.0 * Ky^0.704 * ...
                    cosd(sweepLE)^-1.0 * AR^0.166 * (1+Scontrol/Swing)^0.1;
            case 'GD'
                weight = Kcomp*0.0034*((Wdesign*Nz)^0.813*Swing^0.584*...
                    (span/tr)^0.033 *(chord_mean/Lt)^0.28)^0.915;
            case 'Torenbeek'
                weight = Kcomp*Kuht*Swing*(3.81*( (Swing^0.2*VD)/(1000*cosd(sweep_half)^0.5) )-0.287);
        end
        
    case 'VerticalTail'
        
        % ANY MODIFICATIONS TO THIS CODE SHOULD BE COPIED IN THE DIRECTIONAL
        % STABILITY ESTIMATION MODULE, SEE THE OBJECTIVE FUNCTION.
        
        %Variables
        if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
            if strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'TTail')
                HtHv = 1;
                Zh=span;
                Kv = 1 + 0.15*(HTarea*Zh/(Swing*span));
            elseif strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'Cruciform')
                HtHv = obj.Controller.getSetting('HTailVTailFraction');
                Zh = HtHv*span;
                Kv = 1 + 0.15*(HTarea*Zh/(Swing*span));
            else
                Zh = 0;
                HtHv = 0;
                Kv = 1;
            end
        else
            HtHv = 0;
            Kv=1;
        end
        qMACWing = EquivalentWing.MACLEPosition(1)+0.25*EquivalentWing.MAC;
        Lt = m2ft(abs(qMACWing-qMACMainWing));
        Kz = Lt;
        
        switch Method
            case 'Raymer'
                % Here correction factor for composites is not applied, because 
                % this method is not part of Roskam
                weight = 0.0026*(1+HtHv)^0.225 * Wdesign^0.556 * ...
                    Nz^0.536 * Lt^-0.5 * Swing^0.5 * Kz^0.875 * ...
                    cosd(sweepLE)^-1 * AR^0.35 * rootTC^-0.5;
            case 'GD'
                weight = Kcomp*0.19*(  (1+Zh/span)^0.5 * (Wdesign*Nz)^0.363 * Swing^1.089 * MaxMachSeaLevel^0.601 ...
                    * Lt^-0.726 * (1+ElevatorFraction)^0.217 * AR^0.337 * (1+taper)^0.363 * ...
                    cosd(sweepQC)^-0.484  )^1.014;
            case 'Torenbeek'
                weight = Kcomp*Kv*Swing*(3.81*( (Swing^0.2*VD)/(1000*cosd(sweep_half)^0.5) )-0.287); 
        end
    otherwise
        obj.showMessage(['Unknown wing type: ' WingPart.Type]);
        weight = 0;
end

CG = WingPart.getCG;

results.Mass = lb2kg(weight);
results.CG = CG;

end