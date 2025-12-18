function [Cm25_wing_flaps,dCm25df] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,WingSweepQC,Condition,varargin)
% This function calculates the pitching moment and lift at zero alpha of the 
% wing with flaps deployed based upon the Torenbeek methods for different flap
% types and deflections
switch nargin
    case 10
        power = varargin{1};
        PowerCondition = horzcat(Condition,'Power');
    otherwise 
        power = false;
        PowerCondition = Condition;
end

%area ratio same as span ratio for equivalent wing
[MU2] = TBFIGG16(obj,HLDresults.TE.Swf_S.(HLDresults.TE.critical),EqWing.Taper);
[MU3] = TBFIGG17(obj,HLDresults.TE.Swf_S.(HLDresults.TE.critical),EqWing.Taper);

% pitching moment functions of the flaps: Torenbeek
if strcmpi(Condition,'TakeOff')
    % Torenbeek G-37
    cl = Aero.CLmax.(Condition) + HLDresults.TE.deltaClmax.Takeoff*(1-HLDresults.TE.Swf_S.(HLDresults.TE.critical));
    % change in airfoil pitching moment due to flaps: Torenbeek G-35
    [MU1] = TBFIGG15(obj,HLDresults.TE.device,HLDresults.inputs.cf_c_TE/HLDresults.TE.cprime_c.Takeoff,HLDresults.ModuleAssumptions.(HLDresults.TE.device).Deflection_TO);
    dcm25df = - MU1 * HLDresults.TE.deltaClmax.Takeoff* HLDresults.TE.cprime_c.Takeoff- cl/8*HLDresults.TE.cprime_c.Takeoff*(HLDresults.TE.cprime_c.Takeoff-1);
    % change in wing pitching moment due to flaps: Torenbeek G-36
    dCm25df = MU2*dcm25df+ 0.7*(AR/(1+2/AR))*MU3*HLDresults.TE.deltaClmax.Takeoff*tand(WingSweepQC);
elseif strcmpi(Condition,'Landing')
    % Torenbeek G-37
    cl = Aero.CLmax.(Condition) + HLDresults.TE.deltaClmax.Land*(1-HLDresults.TE.Swf_S.(HLDresults.TE.critical));
    % change in airfoil pitching moment due to flaps: Torenbeek G-35
    [MU1] = TBFIGG15(obj,HLDresults.TE.device,HLDresults.inputs.cf_c_TE/HLDresults.TE.cprime_c.Land,HLDresults.ModuleAssumptions.(HLDresults.TE.device).Deflection_L);
    dcm25df = - MU1 * HLDresults.TE.deltaClmax.Land* HLDresults.TE.cprime_c.Land- cl/8*HLDresults.TE.cprime_c.Land*(HLDresults.TE.cprime_c.Land-1);
    % change in wing pitching moment due to flaps: Torenbeek G-36
    dCm25df = MU2*dcm25df+ 0.7*(AR/(1+2/AR))*MU3*HLDresults.TE.deltaClmax.Land*tand(WingSweepQC);
else
    warning('unknown condition');
end


% clean wing pitching moment with flaps up about 0.25MAC (Cm already obtained about AC by digital datcom)
if ~power
    Cm25 = Aero.CMac.WingClean + (Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.(Condition).Clean);
else
    Cm25 = Aero.CMac.WingClean + (Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.(PowerCondition));
end

% total pitching moment of the wing with flaps about 0.25MAC
Cm25_wing_flaps = Cm25 + dCm25df;
end