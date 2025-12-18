function [CDf,Swet] = horizontalTailDrag(obj,theTail,Transition,CL)

%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
Swing = obj.Aircraft.Reference.Area;

% tailName = removeSpaces(theTail.Name);

% AeroModule = obj.Controller.getModuleHandle('AVLAero');

% % get trimmed drag polar
% polar = AeroModule.getTrimmedPolar(Mach, 0:12);
% alphas = interp1(polar.CL, polar.Alpha, CL, 'linear', 'extrap');
% elevators = interp1(polar.CL, polar.elevator, CL, 'linear', 'extrap');

% CLhtail = zeros(1, length(CL));
% for idx = 1:length(CL)
    % surfaceForces = AeroModule.getSurfaceResults(Mach, alphas(idx), elevators(idx));
    % CLhtail(idx) = surfaceForces.(tailName).CL;
% end

% Read AVL to link the global CL to the tail CL
AVLResult = obj.Controller.getModuleResults('AVLVLM');
CLs = structfun(@(x) x.CL,AVLResult.DesignCruise);
[CLs,order] = sort(CLs);
CLhs = structfun(@(x) x.Surfaces.HorizontalStabiliser.CL,AVLResult.DesignCruise);
CLhs = CLhs(order);
CLhtail = interp1(CLs,CLhs,CL,'linear','extrap');

%% Friction drag

equivalentWing = theTail.equivalentWing;
xCosLambda = cosd(equivalentWing.Sweep(0.25));

macYpos = equivalentWing.MACLEPosition(2);
inboardFoil = find(theTail.SectionPositions < macYpos/(equivalentWing.Span/2),1,'last');
tcRatio = theTail.TcRatios(inboardFoil) + ...
    (theTail.SectionPositions(inboardFoil+1) - macYpos)/...
    (theTail.SectionPositions(inboardFoil+1) - theTail.SectionPositions(inboardFoil)) * ...
    (theTail.TcRatios(inboardFoil+1) - theTail.TcRatios(inboardFoil));

% Lifting surface correction factor
R_ls = interp2(obj.Data.cosLambda, obj.Data.M2, obj.Data.Rls, xCosLambda, Mach);

% Reynolds number
Re = ATM.Density * Mach * ATM.SpeedOfSound * equivalentWing.MAC / ATM.DynamicViscosity;

% Skin friction coefficient
CF = 0*CL;
ReTr = interp1(Transition(:,1),Transition(:,2:3),CLhtail,'linear','extrap');
for i=1:length(CL)
    CF_upper = skinFriction(equivalentWing.MAC,Re,ReTr(i,1),Mach);
    CF_lower = skinFriction(equivalentWing.MAC,Re,ReTr(i,2),Mach);
    CF(i) = (CF_upper+CF_lower)/2;
end

% Thickness ratio factor
L = 1.5;
Swet = theTail.surfaceArea;
CDf = R_ls * CF * (1 + L*tcRatio + 100* tcRatio^4) * Swet / Swing;

end