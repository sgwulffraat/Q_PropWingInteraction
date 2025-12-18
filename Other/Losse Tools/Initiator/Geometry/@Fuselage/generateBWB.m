function obj = generateBWB(obj)
CenterPressShell = Geometry(obj.Controller);
Nose = Geometry(obj.Controller);
AftPress = Geometry(obj.Controller);
PressShell = Geometry(obj.Controller); 
AeroSurf = Geometry(obj.Controller);
rGridSize   = max([floor(obj.vGridSize*3/4) 10]); % Circumferential (if this is changed, also change it in getMass of FuselageWeightEstimation)

% 3D Fuselage arcs and wall generation
FCresults = obj.Controller.getModuleResults('FuselageConfigurator');

[CenterPressShell,Sections] = f3DCenter(obj,FCresults,rGridSize,CenterPressShell);

[AftPress] = AftPressureBulkhead(AftPress,CenterPressShell,rGridSize);


PressShell.X = [CenterPressShell.X AftPress.X(:,2:end)];
PressShell.Y = [CenterPressShell.Y AftPress.Y(:,2:end)];
PressShell.Z = [CenterPressShell.Z AftPress.Z(:,2:end)];
PressShell.X = [PressShell.X; flipud(PressShell.X(1:end-1,:))];
PressShell.Y = [PressShell.Y; -flipud(PressShell.Y(1:end-1,:))];
PressShell.Z = [PressShell.Z; flipud(PressShell.Z(1:end-1,:))];

BWBaero.BWBairfoilIntersection(obj,PressShell);

[AeroSurf] = AeroShell(obj,AeroSurf);

[Nose] = NoseGeom2(obj,Nose,AeroSurf);

% Compute nose geometry
% [Nose,Center,Shell] = NoseGeom(obj,FCresults,Center,Nose,Shell);

% [Tail,Center,Shell] = TailGeom(obj,FCresults,Center,Tail,Shell);

%% Translate Coordinates of surfaces to local coordinates as they have been created in global since the input curves are global ie. CenterAirfoil and LE/TE shapes

% [Center.X Center.Y Center.Z] = Geometry.translate(Center.X,Center.Y,Center.Z,-obj.Position);
% [Center.X Center.Y Center.Z] = Geometry.rotate(Center.X,Center.Y,Center.Z,-obj.Orientation);
% 
% [AftPress.X AftPress.Y AftPress.Z] = Geometry.translate(AftPress.X,AftPress.Y,AftPress.Z,-obj.Position);
% [AftPress.X AftPress.Y AftPress.Z] = Geometry.rotate(AftPress.X,AftPress.Y,AftPress.Z,-obj.Orientation);

[AeroSurf.X, AeroSurf.Y, AeroSurf.Z] = Geometry.translate(AeroSurf.X, AeroSurf.Y, AeroSurf.Z,-obj.Position);
[AeroSurf.X, AeroSurf.Y, AeroSurf.Z] = Geometry.rotate(AeroSurf.X, AeroSurf.Y, AeroSurf.Z,-obj.Orientation);
% [AeroSurf.Upper.X, AeroSurf.Upper.Y, AeroSurf.Upper.Z] = Geometry.translate(AeroSurf.Upper.X, AeroSurf.Upper.Y, AeroSurf.Upper.Z,-obj.Position);
% [AeroSurf.Upper.X, AeroSurf.Upper.Y, AeroSurf.Upper.Z] = Geometry.rotate(AeroSurf.Upper.X, AeroSurf.Upper.Y, AeroSurf.Upper.Z,-obj.Orientation);
% [AeroSurf.Lower.X, AeroSurf.Lower.Y, AeroSurf.Lower.Z] = Geometry.translate(AeroSurf.Lower.X, AeroSurf.Lower.Y, AeroSurf.Lower.Z,-obj.Position);
% [AeroSurf.Lower.X, AeroSurf.Lower.Y, AeroSurf.Lower.Z] = Geometry.rotate(AeroSurf.Lower.X, AeroSurf.Lower.Y, AeroSurf.Lower.Z,-obj.Orientation);

% [Nose.X Nose.Y Nose.Z] = Geometry.translate(Nose.X,Nose.Y,Nose.Z,-obj.Position);
% [Nose.X Nose.Y Nose.Z] = Geometry.rotate(Nose.X,Nose.Y,Nose.Z,-obj.Orientation);
%
% [Tail.X Tail.Y Tail.Z] = Geometry.translate(Tail.X,Tail.Y,Tail.Z,-obj.Position);
% [Tail.X Tail.Y Tail.Z] = Geometry.rotate(Tail.X,Tail.Y,Tail.Z,-obj.Orientation);

obj.Sections = Sections;

Nose.X = [Nose.X flipud(Nose.X)];
Nose.Y = [Nose.Y -flipud(Nose.Y)];
Nose.Z = [Nose.Z flipud(Nose.Z)];
obj.Surface.Nose = Nose;

CenterPressShell.X = [CenterPressShell.X; flipud(CenterPressShell.X(1:end-1,:))];
CenterPressShell.Y = [CenterPressShell.Y; -flipud(CenterPressShell.Y(1:end-1,:))];
CenterPressShell.Z = [CenterPressShell.Z; flipud(CenterPressShell.Z(1:end-1,:))];
obj.Surface.Center = CenterPressShell;


AftPress.X = [AftPress.X; flipud(AftPress.X(1:end-1,:))];
AftPress.Y = [AftPress.Y; -flipud(AftPress.Y(1:end-1,:))];
AftPress.Z = [AftPress.Z; flipud(AftPress.Z(1:end-1,:))];
obj.Surface.AftPresBulkhead = AftPress;
% obj.Surface.Aft = Tail;
obj.Surface.PressureShell = PressShell;
% obj.Surface.PressureShell.Upper.X = Shell.Xup;
% obj.Surface.PressureShell.Upper.Y = Shell.Yup;
% obj.Surface.PressureShell.Upper.Z = Shell.Zup;
% obj.Surface.PressureShell.Lower.X = Shell.Xlo;
% obj.Surface.PressureShell.Lower.Y = Shell.Ylo;
% obj.Surface.PressureShell.Lower.Z = Shell.Zlo;
% obj.Surface.Aero.Upper.X = SplitSurf.Upper.X;
% obj.Surface.Aero.Upper.Y = SplitSurf.Upper.Y;
% obj.Surface.Aero.Upper.Z = SplitSurf.Upper.Z;
% obj.Surface.Aero.Lower.X = SplitSurf.Lower.Z;
% obj.Surface.Aero.Lower.Y = SplitSurf.Lower.Y;
% obj.Surface.Aero.Lower.Z = SplitSurf.Lower.Z;

% obj.Surface.WallThin = WallThin;
% X = [Nose.X Center.X Tail.X];
% Y = [Nose.Y Center.Y Tail.Y];
% Z = [Nose.Z Center.Z Tail.Z];
X = AeroSurf.X;
Y = AeroSurf.Y;
Z = AeroSurf.Z;
obj.Surface.OML.X = X;
obj.Surface.OML.Y = Y;
obj.Surface.OML.Z = Z;


% obj.Surface.PressureShell.X = [CenterPressShell.X AftPress.X(:,2:end); flipud([CenterPressShell.X(1:end-1,:) AftPress.X(1:end-1,2:end)])];
% obj.Surface.PressureShell.Y = [CenterPressShell.Y AftPress.Y(:,2:end); -flipud([CenterPressShell.Y(1:end-1,:) AftPress.Y(1:end-1,2:end)])];
% obj.Surface.PressureShell.Z = [CenterPressShell.Z AftPress.Z(:,2:end); flipud([CenterPressShell.Z(1:end-1,:) AftPress.Z(1:end-1,2:end)])];


% OML
% obj.X = [Nose.X Center.X Tail.X];
% obj.X = [obj.X; flipud(obj.X)];
% obj.Y = [Nose.Y Center.Y Tail.Y];
% obj.Y = [obj.Y; -flipud(obj.Y)];
% obj.Z = [Nose.Z Center.Z Tail.Z];
% obj.Z = [obj.Z; flipud(obj.Z)];
obj.X = AeroSurf.X;
obj.X = [flipud(obj.X); obj.X];
obj.Y = AeroSurf.Y;
obj.Y = [flipud(obj.Y); -obj.Y];
obj.Z = AeroSurf.Z;
obj.Z = [flipud(obj.Z); obj.Z];


end

function Nose = NoseGeom2(obj,Nose,AeroSurf)

% split aeroshell surface into upper and lower halves
[~,id] = max(AeroSurf.X(:,1));
xu = AeroSurf.X(1:id,:); yu = AeroSurf.Y(1:id,:); zu = AeroSurf.Z(1:id,:);
xl = AeroSurf.X(id+1:end,:); yl = AeroSurf.Y(id+1:end,:); zl = AeroSurf.Z(id+1:end,:);

% split the pressure shell mesh into singular points (upper then lower)
Xreshape= reshape(xu,[numel(xu),1]);
Yreshape= reshape(yu,[numel(yu),1]);
Zreshape= reshape(zu,[numel(zu),1]);

reshaped = unique([Xreshape Yreshape Zreshape],'rows');

% create a scattered interpolant of these points with which to interpolate the airfoils
InterpFunUp = scatteredInterpolant(reshaped(:,1),reshaped(:,2),reshaped(:,3));

xIntU = linspace(obj.Position(1),obj.Position(1)+obj.NoseLength,15);
temp = interp1(obj.LEcurve(:,1),[obj.LEcurve(:,2) obj.LEcurve(:,3)],xIntU);
for i = 1:length(xIntU)
    yIntU(:,i) = linspace(0,temp(i,1),10)';
end
xIntU = repmat(xIntU,size(yIntU,1),1);
zIntU = InterpFunUp(xIntU,yIntU);

% split the pressure shell mesh into singular points (upper then lower)
Xreshape= reshape(xl,[numel(xl),1]);
Yreshape= reshape(yl,[numel(yl),1]);
Zreshape= reshape(zl,[numel(zl),1]);

reshaped = unique([Xreshape Yreshape Zreshape],'rows');

% create a scattered interpolant of these points with which to interpolate the airfoils
InterpFunLo = scatteredInterpolant(reshaped(:,1),reshaped(:,2),reshaped(:,3));

xIntL = linspace(obj.Position(1),obj.Position(1)+obj.NoseLength,15);
temp = interp1(obj.LEcurve(:,1),[obj.LEcurve(:,2) obj.LEcurve(:,3)],xIntL);
for i = 1:length(xIntL)
    yIntL(:,i) = linspace(0,temp(i,1),10)';
end
xIntL = repmat(xIntL,size(yIntL,1),1);
zIntL = InterpFunLo(xIntL,yIntL);


Nose.Position = obj.Position;
Nose.X = [xIntU fliplr(xIntL)]; 
Nose.Y = [yIntU fliplr(yIntL)]; 
Nose.Z = [zIntU fliplr(zIntL)];

end

function [AeroSurf] = AeroShell(obj,AeroSurf)

Wing = obj.Controller.Aircraft.findPart('MainWing');

AF = [obj.Airfoils Wing.Sections(1)];

AFposY = arrayfun(@(x) x.Position(2),AF);

for j = 1:length(AF)
    [~,~,~,AFupper{j},AFlower{j}] = AF(j).getGeometry(1);
    AFupper{j} = [AFupper{j}(:,1) AFposY(j).*ones(length(AFupper{j}(:,1)),1) AFupper{j}(:,2)];
    AFlower{j} = [AFlower{j}(:,1) AFposY(j).*ones(length(AFlower{j}(:,1)),1) AFlower{j}(:,2)];
end

% AFupper = arrayfun(@(x) {[x.Upper(:,1) x.Position(2).*ones(length(x.Upper),1) x.Upper(:,2)]},AF);
% AFlower = arrayfun(@(x) {[x.Lower(:,1) x.Position(2).*ones(length(x.Lower),1) x.Lower(:,2)]},AF);

yPts = linspace(0,AFposY(end),obj.vGridSize)';

temp = interp1(obj.LEcurve(:,2),[obj.LEcurve(:,1) obj.LEcurve(:,3)],yPts,'spline');
LEint = [temp(:,1) yPts temp(:,2)];
temp = interp1(obj.TEcurve(:,2),[obj.TEcurve(:,1) obj.TEcurve(:,3)],yPts,'spline');
TEint = [temp(:,1) yPts temp(:,2)];


for i = 1:length(AF)-1
    idstart = find(LEint(:,2)>AFposY(i),1,'first');
    idend = find(LEint(:,2)<AFposY(i+1),1,'last');
    LEcurve{i} = [AFupper{i}(1,1) AFposY(i) AFupper{i}(1,3); LEint(idstart:idend,:);...
                  AFupper{i+1}(1,1) AFposY(i+1) AFupper{i+1}(1,3)];
    idstart = find(TEint(:,2)>AFposY(i),1,'first');
    idend = find(TEint(:,2)<AFposY(i+1),1,'last');
    TEcurve{i} = [AFupper{i}(end,1) AFposY(i) AFupper{i}(end,3); TEint(idstart:idend,:);...
                  AFupper{i+1}(end,1) AFposY(i+1) AFupper{i+1}(end,3)];
end
TopSurf.X = []; TopSurf.Y = []; TopSurf.Z = [];
BotSurf.X = []; BotSurf.Y = []; BotSurf.Z = [];
for i = 1:length(AF)-1
    [x,y,z] = Geometry.SurfaceC2C(AFupper{i},AFupper{i+1},LEcurve{i},TEcurve{i});
    TopSurf.X = [TopSurf.X(:,1:end-1) x];
    TopSurf.Y = [TopSurf.Y(:,1:end-1) y];
    TopSurf.Z = [TopSurf.Z(:,1:end-1) z];
    [x,y,z] = Geometry.SurfaceC2C(AFlower{i},AFlower{i+1},LEcurve{i},TEcurve{i});
    BotSurf.X = [BotSurf.X(:,1:end-1) x];
    BotSurf.Y = [BotSurf.Y(:,1:end-1) y];
    BotSurf.Z = [BotSurf.Z(:,1:end-1) z];

end

AeroSurf.X = [TopSurf.X fliplr(BotSurf.X)]';
AeroSurf.Y = [TopSurf.Y fliplr(BotSurf.Y)]';
AeroSurf.Z = [TopSurf.Z fliplr(BotSurf.Z)]';

% SplitSurf.Upper.X = TopSurf.X';
% SplitSurf.Upper.Y = TopSurf.Y';
% SplitSurf.Upper.Z = TopSurf.Z';
% SplitSurf.Lower.X = fliplr(BotSurf.X)';
% SplitSurf.Lower.Y = fliplr(BotSurf.Y)';
% SplitSurf.Lower.Z = fliplr(BotSurf.Z)';

end

function [Center,Sections,Shell] = f3DCenter(obj,FCresults,rGridSize,Center)

Sections = FCresults.Sections;

maxy = zeros(numel(Sections.x0),1);
CA = obj.CenterAirfoil;
x = CA(:,1);
y = zeros(size(x));
u = CA(:,2);
l = CA(:,3);
CrownShape = [x,y,u];
BellyShape = [x,y,l];

uGoal = obj.Length/obj.uGridSize;

% pxArc1 = zeros(3*rGridSize-2,length(Sections.x0)); pyArc1=pxArc1; pyArc2=pxArc1; pzArc1=pxArc1; pzArc2=pxArc1;
Center.X = zeros(2*rGridSize-3,1);
Center.Y = zeros(2*rGridSize-3,1);
Center.Z = zeros(2*rGridSize-3,1);
Shell.Xup = [];
Shell.Xlo = [];
Shell.Yup = [];
Shell.Ylo = [];
Shell.Zup = [];
Shell.Zlo = [];
for i=1:length(Sections.x0)
    
    % Grid size division
    ArcLup = Sections.a1(i)*Sections.r1(i) + Sections.a2(i)*Sections.r2(i)/2;
    ArcLlo = Sections.a2(i)*Sections.r2(i)/2 + Sections.a3(i)*Sections.r3(i);
    aGoalup = ArcLup/rGridSize;
    aGoallo = ArcLlo/rGridSize;
    n(1) = Sections.a1(i)*Sections.r1(i)/aGoalup;
    n(2) = Sections.a2(i)/2*Sections.r2(i)/aGoalup;
    n(3) = Sections.a2(i)/2*Sections.r2(i)/aGoallo;
    n(4) = Sections.a3(i)*Sections.r3(i)/aGoallo;
    
    if sum(round(n(1:2))) < rGridSize
        [~,ni] = max(mod(n(1:2),1));
        n(ni) = ceil(n(ni));
    elseif sum(round(n(1:2))) > rGridSize
        [~,ni] = min(mod(n(1:2),1));
        n(ni) = floor(n(ni));
    end
    
    if sum(round(n(3:4))) < rGridSize
        [~,ni] = max(mod(n(3:4),1));
        n(ni) = ceil(n(ni));
    elseif sum(round(n(3:4))) > rGridSize
        [~,ni] = min(mod(n(3:4),1));
        n(ni) = floor(n(ni));
    end
    n = round(n);
    
    % Angle vectors
    a1 = linspace(0,Sections.a1(i),n(1))';
    a2up = linspace(Sections.a1(i),pi/2,n(2))';
    a2lo = linspace(pi/2,pi-Sections.a3(i),n(3))';
    a3 = linspace(pi-Sections.a3(i),pi,n(4))';
    
    % Arcs
    px = Sections.x0(i)*ones(3*rGridSize-2,1);
    py1 = Sections.r1ycenter(i) + Sections.r1(i) * sin(a1);
    py2up = Sections.r2ycenter(i) + Sections.r2(i) * sin(a2up);
    py2lo = Sections.r2ycenter(i) + Sections.r2(i) * sin(a2lo);
    py3 = Sections.r3ycenter(i) + Sections.r3(i) * sin(a3);
    pz1 = Sections.r1zcenter(i) + Sections.r1(i) * cos(a1);
    pz2up = Sections.r2zcenter(i) + Sections.r2(i) * cos(a2up);
    pz2lo = Sections.r2zcenter(i) + Sections.r2(i) * cos(a2lo);
    pz3 = Sections.r3zcenter(i) + Sections.r3(i) * cos(a3);
    
    % Split arc2 at LE point
%     idSplit = find(pz2<Sections.r2zcenter(i),1,'first');
    splitPt(i,:) = [px(1) Sections.r2ycenter(i) + Sections.r2(i) Sections.r2zcenter(i)];
    % Maximum width
    maxy(i) = Sections.r2ycenter(i) + Sections.r2(i);
    
    % Concatenate arcs of one section
    pyArc1(:,i) = [py1(1:end-1); py2up];
    pzArc1(:,i) = [pz1(1:end-1); pz2up];
    pxArc1(:,i) = px(1:length(pyArc1));
    
    pyArc2(:,i) = [py2lo(1:end-1); py3];
    pzArc2(:,i) = [pz2lo(1:end-1); pz3];
    pxArc2(:,i) = px(1:length(pyArc2));
end

for i=1:length(Sections.x0)-1
    CurveStart1 = [pxArc1(:,i), pyArc1(:,i), pzArc1(:,i)];
    CurveEnd1 = [pxArc1(:,i+1), pyArc1(:,i+1), pzArc1(:,i+1)];
    
    CurveStart2 = [pxArc2(:,i), pyArc2(:,i), pzArc2(:,i)];
    CurveEnd2 = [pxArc2(:,i+1), pyArc2(:,i+1), pzArc2(:,i+1)];
    
    nu = ceil((Sections.x0(i+1)-Sections.x0(i))/uGoal);
    if nu < 2
        nu = 2;
    end
    ux = linspace(Sections.x0(i),Sections.x0(i+1),nu)';
    Shape1 = [ux zeros(length(ux),1) interp1(CrownShape(:,1),CrownShape(:,3),ux)];
    Shape2 = [ux zeros(length(ux),1) interp1(BellyShape(:,1),BellyShape(:,3),ux)];
    
    splitShape = [ux interp1([splitPt(i:i+1,1)],[splitPt(i:i+1,2) splitPt(i:i+1,3)],ux)];
    
    [X1,Y1,Z1] = Geometry.SurfaceC2C(CurveStart1,CurveEnd1,Shape1,splitShape,'linear');
    [X2,Y2,Z2] = Geometry.SurfaceC2C(CurveStart2,CurveEnd2,splitShape,Shape2,'linear');
    
    X = []; Y = []; Z = [];
    X = [X1(1:end-1,:); X2]; Y = [Y1(1:end-1,:); Y2]; Z = [Z1(1:end-1,:); Z2];
    Center.X = [Center.X(:,1:end-1) X];
    Center.Y = [Center.Y(:,1:end-1) Y];
    Center.Z = [Center.Z(:,1:end-1) Z];
end

Sections.OuterY = maxy';

end

function [AftPress] = AftPressureBulkhead(AftPress,Center,rGridSize)

BulkheadType = 'Bezier';

[~,id] = max(Center.Y(:,1));
Xup = Center.X(1:id,:); Yup = Center.Y(1:id,:); Zup = Center.Z(1:id,:); 
Xlo = Center.X(id:end,:); Ylo = Center.Y(id:end,:); Zlo = Center.Z(id:end,:); 

LastUp = [Xup(:,end) Yup(:,end) Zup(:,end)];
Last2Up = [Xup(:,end-1) Yup(:,end-1) Zup(:,end-1)];

temp = interp1(Ylo(:,end),[Xlo(:,end) Zlo(:,end)],LastUp(:,2),'spline');
LastLo = [temp(:,1) LastUp(:,2) temp(:,2)];
temp = interp1(Ylo(:,end-1),[Xlo(:,end-1) Zlo(:,end-1)],Last2Up(:,2),'spline');
Last2Lo = [temp(:,1) Last2Up(:,2) temp(:,2)];

if strcmpi(BulkheadType,'Bezier')
    m1 = (LastUp(:,3)-Last2Up(:,3))./(LastUp(:,1)-Last2Up(:,1));
    m2 = (LastLo(:,3)-Last2Lo(:,3))./(LastLo(:,1)-Last2Lo(:,1));
    c1 = LastUp(:,3)-m1.*LastUp(:,1);
    c2 = LastLo(:,3)-m2.*LastLo(:,1);

    xi = LastUp(:,1) + 1.2*(LastUp(:,3)-LastLo(:,3))/2;
    ziUp = m1.*xi+c1;
    ziLo = m2.*xi+c2;
    yi = LastUp(:,2);
    intUp = [xi yi ziUp];
    intLo = [xi yi ziLo];
    
    xSplit = xi.*ones(size(Xup,1),1);
    zSplit = Zup(end,end)*ones(size(Zup,1),1);
    ySplit = LastUp(:,2);
    
    SplitPt = [xSplit ySplit zSplit];
    
    t = linspace(0,1,rGridSize/2);
    for i = 1:length(LastUp)
        cntPt(1,:) = LastUp(i,:);
        cntPt(2,:) = intUp(i,:);
        cntPt(3,:) = SplitPt(i,:);
        bPoints = bernsteinMatrix(size(cntPt,1)-1,t);
        Upper(i,:,:) = bPoints*cntPt;
    end
    
    for i = 1:length(LastLo)
        cntPt(1,:) = LastLo(i,:);
        cntPt(2,:) = intLo(i,:);
        cntPt(3,:) = SplitPt(i,:);
        bPoints = bernsteinMatrix(size(cntPt,1)-1,t);
        Lower(i,:,:) = bPoints*cntPt;
    end
    
    Temp.Xup = Upper(:,:,1);
    Temp.Yup = Upper(:,:,2);
    Temp.Zup = Upper(:,:,3);
    
    Temp.Xlo = flipud(Lower(:,:,1));
    Temp.Ylo = flipud(Lower(:,:,2));
    Temp.Zlo = flipud(Lower(:,:,3));
        
    AftPress.X = [Temp.Xup(1:end-1,:); Temp.Xlo];
    AftPress.Y = [Temp.Yup(1:end-1,:); Temp.Ylo];
    AftPress.Z = [Temp.Zup(1:end-1,:); Temp.Zlo];
    
elseif strcmpi(BulkheadType,'Circular')
    
    m1 = -(LastUp(:,1)-Last2Up(:,1))./(LastUp(:,3)-Last2Up(:,3));
    m2 = -(LastLo(:,1)-Last2Lo(:,1))./(LastLo(:,3)-Last2Lo(:,3));
    c1 = LastUp(:,3)-m1.*LastUp(:,1);
    c2 = LastLo(:,3)-m2.*LastLo(:,1);
    
    % Testing
    % mt1 = (LastUp(:,3)-Last2Up(:,3))./(LastUp(:,1)-Last2Up(:,1));
    % mt2 = (LastLo(:,3)-Last2Lo(:,3))./(LastLo(:,1)-Last2Lo(:,1));
    % ct1 = LastUp(:,3)-mt1.*LastUp(:,1);
    % ct2 = LastLo(:,3)-mt2.*LastLo(:,1);
    %
    % xt = linspace(Last2Up(1,1),24,3);
    % zt1 = mt1(1).*xt+ct1(1);
    % zt2 = mt2(1).*xt+ct2(1);
    
    % zn1 = linspace(LastUp(1,3),0,3);
    % zn2 = linspace(LastLo(1,3),2,3);
    % xt1 = (zn1-c1(1))./m1(1);
    % xt2 = (zn2-c2(1))./m2(1);
    
    xi = (c2-c1)./(m1-m2);
    ziUp = xi.*m1+c1;
    yi = LastUp(:,2);
    
    intUp = [xi yi ziUp];
    
    for i = 1:length(intUp)
        r(i,1) = norm(LastUp(i,:)-intUp(i,:));
        rt(i,1) = norm(LastLo(i,:)-intUp(i,:));
    end
    
    Angle1 = acosd((LastUp(:,1)-intUp(:,1))./r)
    Angle2 = -acosd((LastLo(:,1)-intUp(:,1))./r)
    
    for i = 1:length(Angle1)
        a(i,:) = linspace(Angle1(i),Angle2(i),rGridSize);
    end
    
    dx = repmat(r,1,size(a,2)).*cosd(a);
    dz = repmat(r,1,size(a,2)).*sind(a);
    dy = zeros(size(dx));
    
    AftX = repmat(intUp(:,1),1,size(dx,2))+dx;
    AftY = repmat(intUp(:,2),1,size(dy,2))+dy;
    AftZ = repmat(intUp(:,3),1,size(dz,2))+dz;
    
end

end

function [Nose,Center,Shell] = NoseGeom(obj,FCresults,Center,Nose,Shell)

Sections = FCresults.Sections;

switch obj.Controller.Aircraft.ConfigurationParameters.FairingType
    case 'Structural'
        
        % Crown and belly shaps
        maxy = zeros(numel(Sections.x0),1);
        CA = obj.CenterAirfoil;
        x = CA(:,1);
        y = zeros(size(x));
        u = CA(:,2);
        l = CA(:,3);
        CrownShape = [x,y,u];
        BellyShape = [x,y,l];
        
        % First section
        xF = Center.X(:,1);
        yF = Center.Y(:,1);
        zF = Center.Z(:,1);
        CenterF = [xF,yF,zF];
        
        % Split arc2 at LE point
        id = find(zF==FCresults.NoseShape(end,3));
        if isempty(id)
            disp('Mismatch between fuselage surface LE and Nose LE in fuselage generate')
            keyboard
        end
        Curve1 = CenterF(1:id,:);
        Curve2 = CenterF(id:end,:);
        
        uGoal = obj.Length/(3*obj.uGridSize);
        nu = ceil(obj.NoseLength/uGoal);
        ux = linspace(0,obj.NoseLength,nu)';
        Shape1 = [ux zeros(length(ux),1) interp1(CrownShape(:,1),CrownShape(:,3),ux)];
        Shape2 = [ux zeros(length(ux),1) interp1(BellyShape(:,1),BellyShape(:,3),ux)];
        
        LEShape = [ux interp1(FCresults.NoseShape(:,1),[FCresults.NoseShape(:,2) FCresults.NoseShape(:,3)],ux,'spline')];
        
        [X1,Y1,Z1] = Geometry.SurfaceC2C(Curve1,Curve1,Shape1,LEShape,'linear');
        [X2,Y2,Z2] = Geometry.SurfaceC2C(Curve2,Curve2,LEShape,Shape2,'linear');
        
        X = [X1(1:end-1,:); X2]; Y = [Y1(1:end-1,:); Y2]; Z = [Z1(1:end-1,:); Z2];
        
        Nose.X = X;
        Nose.Y = Y;
        Nose.Z = Z;
        Shell.Xup = [X1 Shell.Xup(:,1:end-1)];
        Shell.Xlo = [X2 Shell.Xlo(:,1:end-1)];
        Shell.Yup = [Y1 Shell.Yup(:,1:end-1)];
        Shell.Ylo = [Y2 Shell.Ylo(:,1:end-1)];
        Shell.Zup = [Z1 Shell.Zup(:,1:end-1)];
        Shell.Zlo = [Z2 Shell.Zlo(:,1:end-1)];
        
end

end

function [Tail,Center,Shell] = TailGeom(obj,FCresults,Center,Tail,Shell)

Sections = FCresults.Sections;

switch obj.Controller.Aircraft.ConfigurationParameters.FairingType
    case 'Structural'
        
        % Crown and belly shaps
        maxy = zeros(numel(Sections.x0),1);
        CA = obj.CenterAirfoil;
        x = CA(:,1);
        y = zeros(size(x));
        u = CA(:,2);
        l = CA(:,3);
        CrownShape = [x,y,u];
        BellyShape = [x,y,l];
        
        % last section
        xL = Center.X(:,end);
        yL = Center.Y(:,end);
        zL = Center.Z(:,end);
        CenterL = [xL,yL,zL];
        
        % Split arc2 at LE point
        id = find(zL==FCresults.TailShape(end,3));
        if isempty(id)
            disp('Mismatch between fuselage surface TE and Tail TE in fuselage generate')
            keyboard
        end
        Curve1 = CenterL(1:id,:);
        Curve2 = CenterL(id:end,:);
        
        uGoal = obj.Length/(3*obj.uGridSize);
        nu = ceil(obj.TailLength/uGoal);
        ux = linspace(xL(1),obj.Length,nu)';
        Shape1 = [ux zeros(length(ux),1) interp1(CrownShape(:,1),CrownShape(:,3),ux)];
        Shape2 = [ux zeros(length(ux),1) interp1(BellyShape(:,1),BellyShape(:,3),ux)];
        
        TEShape = [ux interp1(FCresults.TailShape(:,1),[FCresults.TailShape(:,2) FCresults.TailShape(:,3)],ux,'spline')];
        
        [X1,Y1,Z1] = Geometry.SurfaceC2C(Curve1,Curve1,Shape1,TEShape,'linear');
        [X2,Y2,Z2] = Geometry.SurfaceC2C(Curve2,Curve2,TEShape,Shape2,'linear');
        
        X = [X1(1:end-1,:); X2]; Y = [Y1(1:end-1,:); Y2]; Z = [Z1(1:end-1,:); Z2];
        
        Tail.X = X;
        Tail.Y = Y;
        Tail.Z = Z;
        Shell.Xup = [Shell.Xup(:,1:end-1) X1];
        Shell.Xlo = [Shell.Xlo(:,1:end-1) X2];
        Shell.Yup = [Shell.Yup(:,1:end-1) Y1];
        Shell.Ylo = [Shell.Ylo(:,1:end-1) Y2];
        Shell.Zup = [Shell.Zup(:,1:end-1) Z1];
        Shell.Zlo = [Shell.Zlo(:,1:end-1) Z2];
end

end