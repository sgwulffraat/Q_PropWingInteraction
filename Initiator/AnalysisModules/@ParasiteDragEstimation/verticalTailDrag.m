function [CDf,Area] = verticalTailDrag(obj,VTail,Transition,CL)

%% Global data

Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
Swing = obj.Aircraft.Reference.Area;

%% Vertical tail data

MAC = VTail.MAC;
sweepQC = VTail.sweepQC;
Area = VTail.surfaceArea;
TcRatio = VTail.TcRatio;
maxThickness = VTail.maxThickness;

%% Friction drag

% Reynolds number
Re = ATM.Density * Mach * ATM.SpeedOfSound * MAC / ATM.DynamicViscosity;

% Skin friction coefficient
CLvtail = 0*CL; % Symmetric flight
CF = 0*CL; % Pre-allocate
ReTr = interp1(Transition(:,1),Transition(:,2:3),CLvtail,'linear',Re/50);
for i=1:length(CL)
    CF_upper = skinFriction(MAC,Re,ReTr(i,1),Mach);
    CF_lower = skinFriction(MAC,Re,ReTr(i,2),Mach);
    CF(i) = (CF_upper+CF_lower)/2;
end

% Lifting surface correction factor
R_ls = interp2(ParasiteDragEstimation.Data.cosLambda, ParasiteDragEstimation.Data.M2, ParasiteDragEstimation.Data.Rls, cosd(sweepQC), Mach);

% Thickness ratio factor 
L = 0.6/maxThickness; % Raymer page 283

CDf = R_ls * CF * (1 + L*TcRatio + 100* TcRatio^4) * Area / Swing;

end