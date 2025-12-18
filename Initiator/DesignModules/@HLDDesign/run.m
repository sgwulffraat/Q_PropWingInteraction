function run(obj)

CLmaxClean = obj.Aircraft.PerformanceParameters.CLmaxClean;
CLmaxTO = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
CLmaxLand = obj.Aircraft.PerformanceParameters.CLmaxLanding;

Wing = obj.Aircraft.findPart('MainWing');
eqWing = Wing.equivalentWing;
[MAC LEMAC] = Wing.meanAeroChord;


Fuselage = obj.Aircraft.findPart('Fuselage');

WeightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);

% initial guess Sf/S
Aileron = [0.7 0.95];
InAileron = false;
AuxSpar = true;
AuxSparPos = 0.7;
FlapMargin = 0.005;

eta(1) = (Fuselage.Diameter)/Wing.Span;
if length(Wing.Sections)>2 && AuxSpar
    cRatio(1) = 1-AuxSparPos-FlapMargin;
    cRatio(2) = 1-Wing.SparPositions(2)-FlapMargin;
    eta(2) = Wing.SectionPositions(2);
    eta(3) = Aileron(1); 
    Cr = Wing.RootChord;
    Ck = Cr*Wing.Tapers(1);
    S1 = 0.5* (2*Cr-Cr*(1-Wing.Tapers(1))*(eta(1)+eta(2))) *(eta(2)-eta(1)) *Wing.Span/2;
    S2 = 0.5* (2*Ck-Ck*(1-Wing.Tapers(2))*(eta(2)+eta(3))) *(eta(3)-eta(2)) *Wing.Span/2;
    Sf_S = 2*(S1+S2)/Wing.Area;
    
elseif length(Wing.Setions)>2
    cRatio(1) = 1-Wing.SparPositions(2)-FlapMargin;
    cRatio(2) = cRatio(1);
    eta(2) = Wing.SectionPositions(2);
    eta(3) = Aileron(1);
else
    cRatio = 1-AuxSparPos-FlapMargin;
    eta(2) = Aileron(1);
end

[x y] = Wing.outerPoints;
cfend = Ck-(Ck*(1-Wing.Tapers(2))*eta(3));
xfend = x(2,3)-(x(2,3)-x(2,2))/(y(2,3)-y(2,2))*(y(2,3)-eta(3)*Wing.Span/2);
obj.Controller.getFigure(61);
plot([x(1,1) x(1,3) x(2,3) x(2,2) x(2,1)],[y(1,1) y(1,3) y(2,3) y(2,2) y(2,1)],'bx-')
hold on
g = eta.*Wing.Span/2;
plot([x(2,1) x(2,1)-cRatio(1)*Ck x(2,1)-cRatio(1)*Ck x(2,2)],[g(1) g(1) g(2) g(2)],'rx-')
plot([x(2,2) x(2,2)-cRatio(2)*Ck xfend-cRatio(2)*cfend xfend],[y(2,2) y(2,2) g(3) g(3)],'gx-')

% determine coupling for trim correction
lh = obj.Aircraft.Parts.HorizontalStabiliser.Position(1) - (LEMAC(1)+0.25*MAC);
cGeom = Wing.Area/Wing.Span;

if lh/cGeom < 3.0
    % short coupled
    CLmaxTrim = 1.1*CLmaxClean;
elseif lh/cGeom > 5.0
    CLmaxTrim = 1.05*CLmaxClean;
else
    CLmaxTrim = 1.1-0.05/2*(5-(lh/cGeom))*CLmaxClean;
end

CLmaxW = CLmaxTrim*cosd(eqWing.Sweep(0.25));     
    
dCLmaxTO = 1.05*(CLmaxTO - CLmaxClean);
dCLmaxLand = 1.05*(CLmaxLand - CLmaxClean);

k_lam = (1-0.08*cosd(eqWing.Sweep(0.25))^2)*cosd(eqWing.Sweep(0.25))^(3/4);
dClmaxReq = max([dCLmaxTO dCLmaxLand])* (1/Sf_S) * k_lam;



if ~isempty(Wing.FlapLayout)
    mode = 2;
else 
    mode = 1;
end



kill = 1;


end