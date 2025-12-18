function [normalizedMass,DragMass] = VTobjective(obj,x,Inputs)
% The objective function uses the Class 2 Weight Estimation relations to estimate
% the wing weight. The resulting mass will be minimized by the optimization.

% Hardcoded
FACTOR           = 1; % Weighing factor for drag versus the mass
Flow             = Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseMach       = obj.Controller.Aircraft.Requirements.CruiseMach;
CruiseAirspeed   = CruiseMach*Flow.SpeedOfSound;
VD               = ms2kts(obj.Controller.getSetting('DiveMachFactor')*CruiseAirspeed);  % dive speed [kt/s]
MaxMachSeaLevel  = 0.5;

% Denormalize and create planform in Initiator definition
X = x.*Inputs.xNorm;
VT = obj.VTconvert(X,Inputs,false);

% Convert to imperial units
VT.Span = m2ft(VT.Span);
VT.Area = m2ft(VT.Area,2);
VT.RootChord = m2ft(VT.RootChord);
HTarea0 = m2ft(obj.Aircraft.Parts.HorizontalStabiliser.Area,2);
Wdesign = kg2lb(Inputs.MTOM);


% Offset quarter-chords of MAC main wing and MAC vertical tail
Lt = m2ft(VT.MAC_QCposition(1)-Inputs.MainWing_MAC_QC);
Nz = obj.Controller.getSetting('MaxLoadFactor') * obj.Controller.getSetting('SafetyFactor');

% Constants depending on tail type
if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
    if strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'TTail')
        HtHv = 1;
        Zh = VT.Span;
        % Scale HT area change in moment arm
        HTarea = HTarea0 * HtHv * Inputs.HTarmLength / ... % Old moment arm 
            (VT.Outline(4,1)+Inputs.HTmac/4 - Inputs.MainWing_MAC_QC); % New moment arm
        Kv = 1+ 0.15*(HTarea*Zh/(VT.Area*VT.Span));
    elseif strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'Cruciform')
        HtHv = obj.Controller.getSetting('HTailVTailFraction');
        Zh = HtHv*VT.Span;
        % Scale HT area change in moment arm
        HTarea = HTarea0 * HtHv * Inputs.HTarmLength / ... % Old moment arm 
            (VT.Outline(4,1)+Inputs.HTmac/4 - Inputs.MainWing_MAC_QC); % New moment arm
        Kv = 1+ 0.15*(HTarea*Zh/(VT.Area*VT.Span));
    else
        Zh = 0;
        HtHv = 0;
        Kv = 1;
    end
else
    HtHv = 0;
    Kv=1;
end

Method = obj.Controller.getSetting('C2WeightMethod');

switch Method
    case 'Raymer'
        Weight = 0.0026*(1+HtHv)^0.225 * Wdesign^0.556 * ...
            Nz^0.536 * Lt^-0.5 * VT.Area^0.5 * Lt^0.875 * ...
            cosd(VT.SweepsQC)^-1 * VT.AR^0.35 * Inputs.RootTC^-0.5;
    case 'GD'
        ElevatorFraction = obj.Controller.getSetting('ElevatorChordCoeff'); % Fraction of surface area which is rudder
        Weight = 0.19*(  (1+Zh/VT.Span)^0.5 * (Wdesign*Nz)^0.363 * VT.Area^1.089 * MaxMachSeaLevel^0.601 ...
               * Lt^-0.726 * (1+ElevatorFraction)^0.217 * VT.AR^0.337 *(1+VT.Tapers)^0.363 * ...
               cosd(VT.SweepsQC)^-0.484  )^1.014;
    case 'Torenbeek'
        Weight = Kv*VT.Area*(3.81*( (VT.Area^0.2*VD)/(1000*cosd(VT.SweepsSC)^0.5) )-0.287);

end

Mass = lb2kg(Weight);

%% Equivalent mass from friction drag

ReTransition = obj.Controller.getSetting('ReTransition');

% Convert back to metric unit
VT.Area = ft2m(VT.Area,2);

% Use Parasite Drag Estimation module
Tail.MAC = VT.MAC;
Tail.sweepQC = VT.SweepsQC;
Tail.surfaceArea = VT.Area;
Tail.TcRatio = Inputs.TcRatio;
Tail.maxThickness = Inputs.maxThickness;

% Friction drag coefficient of the vertical tail
Transition = [[-1;1], repmat(ReTransition,2,2)];
[CDf] = ParasiteDragEstimation.verticalTailDrag(obj,Tail,Transition,0);

% Calculate drag, and equivalent mass using L/D of the aircraft during cruise
WingArea = obj.Aircraft.Reference.Area;
QS = 0.5*Flow.Density*CruiseAirspeed^2*WingArea;
Drag = CDf*QS;
CL_cruise = Inputs.MassCruise*Flow.Gravity / QS;
CD_cruise = Inputs.DragModule.DragPolarClean(CL_cruise);
LD_cruise = CL_cruise/CD_cruise;
DragMass = Drag*LD_cruise / Flow.Gravity * FACTOR;

% Sum masses to incorporate drag effects
Mass = Mass + DragMass;

% Normalize for tolerances
normalizedMass = Mass/Inputs.Mass0;

%% Original method by Ton Hettema

% Parameters for when a weight optimization is used

% VTchord0 = (2/3)*VTrootChord0*((1+VTtaper0+VTtaper0^2)/(1+VTtaper0));    % Vertical tail mean aerodynamic chord
% VTsweepLE0 = atand(tand(VTsweep0)+((1-VTtaper0)/(2*VTAR0*(1+VTtaper0))));   % Vertical tail leading edge sweep
% VTpos0 = [XX-0.5*VTrootChord0, VTposition0(2), ZZ];
% VTrootTC = verticalTail.TcRatios(1);    % Vertical tail root chord thickness to chord ratio
% % Determination of the position of the quarter-chord point of the mean aerodynamic chord for the vertical tail
% Zv0 = (VTspan0/3)*((1+2*VTtaper0)/(1+VTtaper0));        % Relative Z-position of the MAC
% VTmacPosX0 = VTpos0(1)+Zv0*tand(VTsweepLE0);             % Absolute position of the MAC                        % Absolute Y-position of the MAC
% VTqMACposX0 = VTmacPosX0(1)+0.25*VTchord0;               % Quarter MAC position
% % Wing parameters
% [wingChord, wingMACposX] = wing.meanAeroChord;
% wingQmacPosX = wingMACposX(1)+0.25*wingChord;
% % Initial parameters in Imperial units
% wingQmacPosXI = m2ft(wingQmacPosX);
% VTqMACposXI0 = m2ft(VTqMACposX0);
% Lt0 = abs(VTqMACposXI0-wingQmacPosXI);
% Kz0 = Lt0;
% VTspanI0 = m2ft(VTspan0);
% VTareaI0 = m2ft(VTarea0,2);
% Wdesign = kg2lb(weights.HarmonicMission.MTOM);
% if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
% 	if strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'TTail')
% 	    HtHv = 1;
%     else
% 	    HtHv = 0;
% 	end
% else
% 	HtHv = 0;
% end
% Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
%     obj.Controller.getSetting('SafetyFactor');
% VTweightI0 = 0.0026*(1+HtHv)^0.225 * Wdesign^0.556 * Nz^0.536 * Lt0^-0.5 * ...
%             VTareaI0^0.5 * Kz0^0.875 * cosd(VTsweep0)^-1 * (VTAR0)^0.35 * VTrootTC^-0.5;
% 
% VTspanI = @(x)x(1)*VTspanI0;
% VTAR = @(x)x(2)*VTAR0;
% VTsweep = @(x)x(3)*VTsweep0;
% VTtaper = @(x)x(4)*VTtaper0;
% VTareaI = @(x)VTspanI(x)^2/VTAR(x);
% VTrootChordI = @(x)(2*VTareaI(x))/(VTspanI(x)*(1+VTtaper(x)));
% VTchordI = @(x)(2/3)*VTrootChordI(x)*((1+VTtaper(x)+VTtaper(x)^2)/(1+VTtaper(x)));    % Vertical tail mean aerodynamic chord
% VTsweepLE = @(x)atand(tand(VTsweep(x))+((1-VTtaper(x))/(2*VTAR(x)*(1+VTtaper(x)))));   % Vertical tail leading edge sweep
% VTposXI = @(x)m2ft(XX)-0.5*VTrootChordI(x);
% % Determination of the position of the quarter-chord point of the mean aerodynamic chord for the vertical tail
% ZvI = @(x)(VTspanI(x)/3)*((1+2*VTtaper(x))/(1+VTtaper(x)));        % Relative Z-position of the MAC
% VTmacPosXI = @(x)VTposXI(x)+ZvI(x)*tand(VTsweepLE(x));             % Absolute position of the MAC                        % Absolute Y-position of the MAC
% VTqMACposXI = @(x)VTmacPosXI(x)+0.25*VTchordI(x);               % Quarter MAC position
% Lt = @(x)abs(VTqMACposXI(x)-wingQmacPosXI);
% Kz = @(x)Lt(x);
% Woptimization = @(x)(0.0026*(1+HtHv)^0.225 * Wdesign^0.556 * Nz^0.536 * Lt(x)^-0.5 * ...
%             VTareaI(x)^0.5 * Kz(x)^0.875 * cosd(VTsweep(x))^-1 * VTAR(x)^0.35 * VTrootTC^-0.5)/VTweightI0;

end