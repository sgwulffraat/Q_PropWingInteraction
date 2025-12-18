function [Aero] = DatcomPitchMoment(obj,Aero)
%% This function determines the pitching moment of the clean wing about 
% the aerodynamic centre using the digital datcom module. Pitching moment 
% found at zero lift is assumed to be the pitching moment about the AC
% since it is independent of lift and the offset Cm_x = Cmac + CL(x - xAC) 
% will be zero meaning Cm_x (Cm found from datcom) = Cmac

% Written by: Malcom Brown - 2016

%% Low speed Condition - setting Datcom inputs
DgDatIn.Mach = Aero.Mach.Landing;
DgDatIn.Altitude = 0;
DgDatIn.Alpha = [-4 -2 0 2]';
DgDatIn.RunFuselage = false;
DgDatIn.RunHTail = false;
DgDatIn.RunVTail = false;
obj.Controller.resetModule('DigitalDatcom');
obj.Controller.writeModuleInput('DigitalDatcom',DgDatIn);
obj.Controller.runModule('DigitalDatcom');
DatcomResults = obj.Controller.getModuleResults('DigitalDatcom');
fn = fieldnames(DatcomResults);

CLs = DatcomResults.(fn{1}).cl;
CMs = DatcomResults.(fn{1}).cm;
% find the alpha corresponding to zero CL by root finding the fit CL-alpha
alpha_CL0 = roots(polyfit(DgDatIn.Alpha,CLs,1));
% determine the pitching moment from interpolation between pitching moment
% calculated at known alphas in DATCOM
Aero.CMac.WingClean = polyval(polyfit(DgDatIn.Alpha,CMs,1),alpha_CL0);

if alpha_CL0 < -10 || alpha_CL0 > 0
    obj.showMessage(['Zero-lift AoA of ' num2str(alpha_CL0) ' not feasible!'])
end
Aero.alpha_CL0.WingClean = alpha_CL0;

%% MH this is roughly the same as for landing, so don't expect a difference with landing!
% %% Takeoff condition  - setting Datcom inputs
% DgDatIn.Mach = Aero.Mach.Takeoff;
% obj.Controller.resetModule('DigitalDatcom');
% obj.Controller.writeModuleInput('DigitalDatcom',DgDatIn);
% obj.Controller.runModule('DigitalDatcom');
% DatcomResults2 = obj.Controller.getModuleResults('DigitalDatcom');
% fn = fieldnames(DatcomResults2);
% 
% CLs = DatcomResults2.(fn{1}).cl;
% CMs = DatcomResults2.(fn{1}).cm;
% % find the alpha corresponding to zero CL by root finding the fit CL-alpha
% alpha_CL0 = roots(polyfit(DgDatIn.Alpha,CLs,1));
% % determine the pitching moment from interpollation between pitching moment
% % calculated at known alphas in DATCOM
% Aero.CMac.WingClean.Takeoff = polyval(polyfit(DgDatIn.Alpha,CMs,1),alpha_CL0);
% 
% if alpha_CL0 < -10 || alpha_CL0 > 0
%     obj.showMessage(['Zero-lift AoA of ' num2str(alpha_CL0) ' not feasible!'])
% end
Aero.alpha_CL0.Takeoff = alpha_CL0;

% %% Cruise Condition (Dario Cosenza)
% DgDatIn.Mach = 0.52;%Aero.Mach.Cruise;
% DgDatIn.Altitude = obj.Aircraft.Requirements.Altitude;
% obj.Controller.resetModule('DigitalDatcom');
% obj.Controller.writeModuleInput('DigitalDatcom',DgDatIn);
% obj.Controller.runModule('DigitalDatcom');
% DatcomResults3 = obj.Controller.getModuleResults('DigitalDatcom');
% fn = fieldnames(DatcomResults3);
% 
% CLs = DatcomResults3.(fn{1}).cl;
% CMs = DatcomResults3.(fn{1}).cm;
% % find the alpha corresponding to zero CL by root finding the fit CL-alpha
% alpha_CL0 = roots(polyfit(DgDatIn.Alpha,CLs,1));
% % determine the pitching moment from interpollation between pitching moment
% % calculated at known alphas in DATCOM
% Aero.CMac.WingClean.Cruise = polyval(polyfit(DgDatIn.Alpha,CMs,1),alpha_CL0);
% if alpha_CL0 < -10 || alpha_CL0 > 0
%     obj.showMessage(['Zero-lift AoA of ' num2str(alpha_CL0) ' not feasible!'])
% end
% 
% Aero.alpha_CL0.Cruise = alpha_CL0;
end

