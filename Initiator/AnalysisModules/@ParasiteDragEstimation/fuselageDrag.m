function [CD0,CDb,CDl,Swet] = fuselageDrag(obj,theFuselage,ReTr,AoA)
%FUSELAGEDRAG

if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    [CD0,CDb,CDl,Swet] = BWBfusDrag(obj,theFuselage,ReTr,AoA);
return
end

%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);

MainWings = obj.Aircraft.findPart('MainWing',true);
S = obj.Aircraft.Reference.Area;

%% Zero-lift drag
Swet = theFuselage.surfaceArea;

% checking which boxwing part intersect the fuselage
if isa(MainWings{1},'BoxWing')
    [~,~,~,WingComponents] = MainWings{1}.getGeometry;
    idx = cellfun(@(P) Geometry.intersect(theFuselage,P), WingComponents);
    theWings = WingComponents(idx);
else
    theWings = MainWings(1);
end

for i = 1:length(theWings)
    theWing = theWings{i};
      
    % subtract wing intersection
    if theWing.Symmetric
        intersection = theFuselage.Diameter/theWing.Span;
        etas = theWing.SectionPositions;
        idx = find(etas < intersection,1,'last');
        
        AreaInboard = theWing.Sections(idx).area;
        AreaOutboard = theWing.Sections(idx+1).area;
        AreaIntersection = interp1(etas(idx:idx+1),[AreaInboard AreaOutboard],intersection);
        
        Swet = Swet - 2*AreaIntersection;
    else
        Swet = Swet - 2*theWing.Sections(1).area;
    end
end

% Cross-section
if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    [x,y,z] = theFuselage.getGeometry;
    xS = theFuselage.LEcurve(end,1);
    xMaxArea = fminsearch(@(xCur) maxArea(xCur,x,y,z),xS);
    Area = 1/maxArea(xMaxArea,x,y,z);
else
    Area = max(theFuselage.Sections.area);
end
equivalentDiameter = sqrt(4*Area/pi);

% Reynolds number
Re = ATM.Density * Mach * ATM.SpeedOfSound * theFuselage.Length / ATM.DynamicViscosity;

% Skin friction coefficient
CF = skinFriction(theFuselage.Length,Re,ReTr,Mach);

fLD = 1 + (60 / (theFuselage.Length/equivalentDiameter)^3) +...
    0.0025 * (theFuselage.Length/equivalentDiameter);
fM = 1 - 0.08 * Mach^1.45;
CD0 = CF * fLD * fM * (Swet / S);

%% Base drag
dbase = trapz(theFuselage.Surface.OML.Y(:,end),theFuselage.Surface.OML.Z(:,end));
if dbase > 1
    dbase = 0.5;
end

Sbfus = (pi/4) * dbase^2;

CDb = (Area / S) * (0.029 * (dbase/equivalentDiameter)^3) / (sqrt(CD0 * (Area / S)));

%% Lift-dependent drag

finenessRatio = theFuselage.Length / equivalentDiameter;

eta_l_d = [0.56 0.6 0.63 0.66 0.68 0.71 0.725 0.74 0.75 0.76 0.77 0.775 0.78 0.785];    % Eta is a function of fineness ratio
l_d     = [2 4 6 8 10 12 14 16 18 20 22 24 26 28];                                      % Fineness ratios
cdc_Mc  = [1.2 1.2 1.2 1.22 1.27 1.37 1.5 1.68 1.78 1.8 1.78];                          % c_d_c is a function of mach number
Mc      = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1];                                    % Mach numbers

eta = interp1(l_d, eta_l_d, finenessRatio);
cdc = interp1(Mc, cdc_Mc, Mach);

CDl = 2*(Sbfus/S)*AoA.^2 + eta*cdc*(theFuselage.planform/S) * abs(AoA.^3);

%% Main Gear Fairing Drag
% Nick van den Dungen (2016-2017)
% !! WARNING BEUN-MODE ACTIVATED!! --> Approved By Roelof
% corrected by Maurice Hoogreef (2017) % code was in fact written for
% high-wing aircraft...

% Based on Torenbeek Section F-5.2 and F-5.3 it is given that for canopy
% shaped objections, wich also goes for main gear fairings, various methods
% exist to determine the drag of this object. One of those methods, is that
% it can be assumed that the main gear drag equals 3% of the fuselage drag%
% NOTE that this only goes for low wing aircraft

WingLocation = obj.Aircraft.ConfigurationParameters.WingLocation;
MainGearFairingDrag = obj.Controller.getSetting('MainGearFairingDragIncrement'); % The main gear fairing drag increment is given as a percentage of the fuselage drag

% Check if the main gear fairing drag should be included or not. The
% aircraft settings fail will have a field with the percentual increment,
% if this is indeed the case
    if isnan(MainGearFairingDrag)
       %skip code when nana 
    else
        if strcmp(WingLocation, 'Low')
            warning('!!Hardcoded Main Gear Fairing Parasite Drag!!')
            CD0 = CD0 * (1+MainGearFairingDrag);
        elseif strcmp(obj.Aircraft.Type, 'DUUC')
            % Check if landing gear "fits" within the wing or not
            Gears = obj.Aircraft.findPart('LandingGear', true);
            MainGear = Gears{1};
            x_lg            = MainGear.Position(1);
            x_LEwingRoot    = MainWings{1}.Position(1);
            RootChord       = MainWings{1}.RootChord;
            x_TEwingRoot    = x_LEwingRoot + RootChord; 
            % Check if the landing gear is located within the root chord. If not, a
            % landing gear fairing should be included. 
            if ~(x_lg >= x_LEwingRoot && x_lg <= x_TEwingRoot) % If lg is NOT in the wing root, then include drag
                warning('!!Hardcoded Main Gear Fairing Parasite Drag!!')
                CD0 = CD0 * (1+MainGearFairingDrag);
            end
        end
    end
end

function J = maxArea(xDes,x,y,z)
sec = intersectPlaneSurf([xDes 0 0],[1 0 0],x,y,z);
area = polyarea(sec(:,2),sec(:,3));
J = 1/area;
end

function [CD0,CDb,CDl,Swet] = BWBfusDrag(obj,theFuselage,ReTr,AoA)

theWing = obj.Aircraft.findPart('MainWing');

%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);

% Get wing data
Splan = theFuselage.PlanformArea;
Swet = theFuselage.surfaceArea;
 
% T/C ratio
AF = [theFuselage.Airfoils theWing.Sections(1)];
for i = 1:length(AF)
    AFshared = AF(i).formatAirfoil./AF(i).Chord;
    [tcRatios(i),idx] = max(AFshared(:,4));
    maxThicknessAll(i) = AFshared(idx,1);
end

AFposX = arrayfun(@(x) x.Position(1),AF);
AFposY = arrayfun(@(x) x.Position(2),AF);
[x,y,z] = theFuselage.getGeometry;
fh = obj.Controller.getFigure(900);
set(fh,'Visible','Off')

for i = 1:length(AF)-1
    AFposX = [AF(i).Position(1) AF(i+1).Position(1)];
    AFposY = [AF(i).Position(2) AF(i+1).Position(2)];
    SweepLE = atand(diff(AFposX)/diff(AFposY));
    taper = AF(i+1).Chord/AF(i).Chord;
    SweepMaxTc = atand(tand(SweepLE)-maxThicknessAll(i)/(AF(i).Chord*theFuselage.LEcurve(2,end))*(1-taper));
    tcRatio = mean(tcRatios(i:i+1));
    maxThickness = mean(maxThicknessAll(i:i+1));
    id = find(y(:,1)>=AFposY(1) & y(:,1)<=AFposY(2));
    xSec = x(id,:); ySec = y(id,:); zSec = z(id,:);
    if i == 1
        xSec(end-1:end,:) = []; ySec(end-1:end,:) = []; zSec(end-1:end,:) = [];
    end
    [~,id] = max(ySec(:,1));
    xSecS = [xSec(1:id,:) rot90(xSec(id+1:end,:),2)];
    ySecS = [ySec(1:id,:) rot90(ySec(id+1:end,:),2)];
    zSecS = [zSec(1:id,:) rot90(zSec(id+1:end,:),2)];
    h = surface(xSecS,ySecS,zSecS);
    p = surf2patch(h);
    SwetSec(i) = meshSurfaceArea(p.vertices,p.faces);


% Weighted average of TC ratios
% Should be at the mean geometric chord position, not a weighted average, but that is ignored atm.
% tcRatio = sum((tcRatios(1:end-1)+diff(tcRatios)./2).*diff(AFposY))/sum(diff(AFposY));
% maxThickness = sum((maxThickness(1:end-1)+diff(maxThickness)./2).*diff(AFposY))/sum(diff(AFposY));
% SweepMaxTc = sum((SweepMaxTc+diff(SweepMaxTc)./2).*diff(AFposY))/sum(diff(AFposY));
%% Friction drag

% Wing - fuselage interference factor
if ~isempty(theFuselage) && Geometry.intersect(theFuselage,theWing)
    ReFusi = ATM.Density * Mach * ATM.SpeedOfSound * theFuselage.Length / ATM.DynamicViscosity;
    R_wb(i) = interp2(obj.Data.ReynoldsFus, obj.Data.M1, obj.Data.Rwb, ReFusi, Mach);
else
    R_wb(i) = 1;
end

% Lifting surface correction factor
% Sweep should be measured at max t/c
if SweepMaxTc<60
R_ls(i) = interp2(obj.Data.cosLambda, obj.Data.M2, obj.Data.Rls, cosd(SweepMaxTc),Mach);
else
    %original fit for wings is limited to 60deg sweep so just using the value for 60deg and interp for Mach
    R_ls(i) = interp1(obj.Data.M2, obj.Data.Rls(:,1)',Mach);
end

% Reynolds number of the wing
Re = ATM.Density * Mach * ATM.SpeedOfSound * mean([AF(i).Chord AF(i+1).Chord]) / ATM.DynamicViscosity;

% Skin friction coefficient
% CF = 0*CL;
% ReTr = interp1(Transition(:,1),Transition(:,2:3),CL,'linear','extrap');
% ReTr = 0;
% for i=1:length(CL)
    CF_upper = skinFriction(mean([AF(i).Chord AF(i+1).Chord]),Re,ReTr,Mach);
    CF_lower = skinFriction(mean([AF(i).Chord AF(i+1).Chord]),Re,ReTr,Mach);
%     CF(i) = (CF_upper+CF_lower)/2;
    CF(i) = (CF_upper+CF_lower)/2;
% end

% Thickness ratio factor 
L = 0.6/maxThickness; % Raymer (page 283)

% Calculation of total friction drag coefficient of the wing
CDf(i) = R_wb(i) * R_ls(i) * CF(i) * (1 + L*tcRatio + 100* tcRatio^4) * SwetSec(i) / obj.Aircraft.Reference.Area;


end

CD0 = 2*sum(CDf);

CDb = 0;
CDl = zeros(length(AoA),1);

cMean = diff(arrayfun(@(p) p.Chord,AF))/2+arrayfun(@(p) p.Chord,AF(1:end-1));
yMean = diff(arrayfun(@(p) p.Position(2),AF))+arrayfun(@(p) p.Position(2),AF(1:end-1));
obj.Results.CFf=CF;
obj.Results.cf=cMean;
obj.Results.yf=yMean;

end