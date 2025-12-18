function [CDf] = ParasiticDrag(obj,HT,~,Tail,~,Data)
%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
Swing = obj.Aircraft.Reference.Area;
%% Obtain the skin friction coefficient from the parasitic drag estimation module
DragEstimation = obj.Controller.getModuleResults('ParasiteDragEstimation');
CF = DragEstimation.Components.HorizontalStabiliser.CF(1,1);

%% Friction drag
xCosLambda = cosd(HT.SweepsQC);
macYpos = HT.MAC_position(2);
inboardFoil = find(Tail.SectionPositions < macYpos/(HT.Span/2),1,'last');
tcRatio = Tail.TcRatios(inboardFoil) + ...
    (Tail.SectionPositions(inboardFoil+1) - macYpos)/...
    (Tail.SectionPositions(inboardFoil+1) - Tail.SectionPositions(inboardFoil)) * ...
    (Tail.TcRatios(inboardFoil+1) - Tail.TcRatios(inboardFoil));

% Lifting surface correction factor
R_ls = interp2(Data.cosLambda, Data.M2, Data.Rls, xCosLambda, Mach);
% Thickness ratio factor
L = 1.5;
%% Calculation of Parasitic Drag - The wetted Area is considered double the reference area
CDf = R_ls * CF * (1 + L*tcRatio + 100* tcRatio^4) * ((2*HT.Area) / Swing);


end

