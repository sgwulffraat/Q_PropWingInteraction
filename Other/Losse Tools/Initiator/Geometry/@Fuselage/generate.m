function obj = generate(obj)
%GENERATE Generates the oval fuselage

switch obj.Type
    case 'Oval'
        generateBWB(obj);
    otherwise
        
        Nose = Geometry(obj.Controller);
        Center = Geometry(obj.Controller);
        Aft = Geometry(obj.Controller);
        WallThin = Geometry(obj.Controller);
        
        rGridSize   = max([floor(obj.vGridSize*3/4) 10]); % Circumferential (if this is changed, also change it in getMass of FuselageWeightEstimation)
        
        % 3D Fuselage arcs and wall generation
        FCresults = obj.Controller.getModuleResults('FuselageConfigurator');
        FChandle = obj.Controller.getModuleHandle('FuselageConfigurator');
        [Center,WallThin,Sections] = f3DCenter(obj,FCresults.Sections,rGridSize,Center,WallThin);
        
        % Compute nose geometry
        [Nose,Center] = f3Nose(obj,FChandle,FCresults,Center,Nose);
        
        % Compute aft geometry
        [Aft,Center] = f3Tail(obj,FChandle,FCresults,Center,Aft);
        
        %% Updating the object properties
        
        obj.Sections = Sections;
        
        obj.Surface.Nose = Nose;
        obj.Surface.Center = Center;
        obj.Surface.Aft = Aft;
        obj.Surface.WallThin = WallThin;
        X = [Nose.X Center.X Aft.X];
        Y = [Nose.Y Center.Y Aft.Y];
        Z = [Nose.Z Center.Z Aft.Z];
        obj.Surface.OML.X = X;
        obj.Surface.OML.Y = Y;
        obj.Surface.OML.Z = Z;
        
        % OML
        obj.X = [Nose.X Center.X Aft.X];
        obj.X = [obj.X; flipud(obj.X)];
        obj.Y = [Nose.Y Center.Y Aft.Y];
        obj.Y = [obj.Y; -flipud(obj.Y)];
        obj.Z = [Nose.Z Center.Z Aft.Z];
        obj.Z = [obj.Z; flipud(obj.Z)];
end

% Call superclass method
generate@Part(obj);


end

%% Subfunctions

function [Center,WallThin,Sections] = f3DCenter(obj,Sections,rGridSize,Center,WallThin)

maxy = zeros(numel(Sections.x0),1);
CA = obj.CenterAirfoil;
x = CA(:,1);
y = zeros(size(x));
u = CA(:,2);
l = CA(:,3);
CrownShape = [x,y,u];
BellyShape = [x,y,l];

aGoal = pi/(rGridSize*3);

px = zeros(3*rGridSize-2,length(Sections.x0)); py=px; pz=px;
Center.X = zeros(3*rGridSize-2,1);
Center.Y = zeros(3*rGridSize-2,1);
Center.Z = zeros(3*rGridSize-2,1);
for i=1:length(Sections.x0)
    
    % Grid size division
    n(1) = Sections.a1(i)/aGoal;
    n(2) = Sections.a2(i)/aGoal;
    n(3) = Sections.a3(i)/aGoal;
    % Enforce same grid size per section
    if sum(round(n)) < 3*rGridSize
        [~,ni] = max(mod(n,1));
        n(ni) = ceil(n(ni));
    elseif sum(round(n)) > 3*rGridSize
        [~,ni] = min(mod(n,1));
        n(ni) = floor(n(ni));
    end
    n = round(n);

    % Angle vectors
    a1 = linspace(0,                Sections.a1(i),    n(1))';
    a2 = linspace(Sections.a1(i),   pi-Sections.a3(i), n(2))';
    a3 = linspace(pi-Sections.a3(i),pi,                n(3))';

    % Arcs
    px(:,i) = Sections.x0(i)*ones(3*rGridSize-2,1);
    py1 = Sections.r1ycenter(i) + Sections.r1(i) * sin(a1);
    py2 = Sections.r2ycenter(i) + Sections.r2(i) * sin(a2);
    py3 = Sections.r3ycenter(i) + Sections.r3(i) * sin(a3);
    pz1 = Sections.r1zcenter(i) + Sections.r1(i) * cos(a1);
    pz2 = Sections.r2zcenter(i) + Sections.r2(i) * cos(a2);
    pz3 = Sections.r3zcenter(i) + Sections.r3(i) * cos(a3);

    % Maximum width
    maxy(i) = max(py2);

    % Concatenate arcs of one section
    py(:,i) = [py1(1:end-1); py2(1:end-1); py3(1:end)];
    pz(:,i) = [pz1(1:end-1); pz2(1:end-1); pz3(1:end)];

    % Arc end points
    wallthin = [Sections.x0(i), 0,                0;
                Sections.x0(i), Sections.w(i),    0;
                Sections.x0(i), Sections.w2(i),   Sections.h2(i);
                Sections.x0(i), 0,                Sections.h2(i);];

    % Concatenate arc end points
    WallThin.X = [WallThin.X wallthin(:,1)];
    WallThin.Y = [WallThin.Y wallthin(:,2)];
    WallThin.Z = [WallThin.Z wallthin(:,3)];
end

for i=1:length(Sections.x0)-1
    CurveStart = [px(:,i), py(:,i), pz(:,i)];
    CurveEnd = [px(:,i+1), py(:,i+1), pz(:,i+1)];
    
    % Find function will only work if the x0 from sections is also part of the CenterAirfoil!
    margin = 1*10^-4;
    idStart = find(abs(CrownShape(:,1)-px(1,i))<margin,1,'first');
    idEnd   = find(abs(CrownShape(:,1)-px(1,i+1))<margin,1,'first');
    Shape1 = CrownShape(idStart:idEnd,:);
    Shape2 = BellyShape(idStart:idEnd,:);

    [X,Y,Z] = Geometry.SurfaceC2C(CurveStart,CurveEnd,Shape1,Shape2,'linear');
    
    Center.X = [Center.X(:,1:end-1) X];
    Center.Y = [Center.Y(:,1:end-1) Y];
    Center.Z = [Center.Z(:,1:end-1) Z];
end

Sections.OuterY = maxy';

end

function [Nose,Center] = f3Nose(obj,FChandle,FCresults,Center,Nose)
% Creates Nose geometry and extends the Center geometry if a cabin section
% is placed within the Nose Shape Length (NSL>NL)

% Read inputs
NSL         = obj.NoseShapeFactor*obj.Length;
NL          = obj.NoseLength;
CA          = obj.CenterAirfoil;
WidthShape  = FCresults.NoseShape;

% Check whether the first section of the cabin is within the nose geometry.
% The reference ("ref") point in the existing geometry of the CenterAirfoil
% will be recalculated and the ref>1 is used as trigger later on.
ref = 1;
if NSL-eps(NSL) > NL
    ref = find(abs(Center.X(1,:)-NSL)<0.0001,1,'first')+1;
    iEnd = obj.uGridSize+1; % +1 because the nose section is included
else
    iEnd = obj.uGridSize;
end
% CenterAirfoil data points of interest
x = CA(1:iEnd,1);
u = CA(1:iEnd,2);
l = CA(1:iEnd,3);

%% Cross sections
% Relevant sections of the Center geometry are selected. There always is a
% first section and tangency section (First order continuity).
% The second section is needed if the first section was in the NoseLength.

% First section
xF = Center.X(:,1);
yF = Center.Y(:,1);
zF = Center.Z(:,1);
CenterF = [xF,yF,zF];

% Check for cabin within Nose geometry
iCenter = iEnd;  % Index where center sections start
if ref>1
    iCenter = find(x(:,1)==NL);
    % Second section
    xS = Center.X(:,ref);
    yS = Center.Y(:,ref);
    zS = Center.Z(:,ref);
    CenterS = [xS,yS,zS];
end

% Tangency section
xT = Center.X(:,ref+1);
yT = Center.Y(:,ref+1);
zT = Center.Z(:,ref+1);
CenterT = [xT,yT,zT];

%% Shape lines
% Shape lines are used to scale one cross-section to the next, lofting
% the surface of the nose. They are labeled as A, B and C, cutting one
% side of the aircraft in two surfaces (from A to B and from B to C).
% Two surfaces allow for more asymmetry within the shapes of the upper and
% lower sides of the fuselage (due to nose droop, or non-circular sections)

% A & C both use the center airfoil definition
AShape = [x, zeros(iEnd,1), u(1:iEnd)];
CShape = [x, zeros(iEnd,1), l(1:iEnd)];

% Points of B-shape line, needed to build a Bezier spline.
[~,id] = max(yF);
p0 = [0,0,u(1)];            % Starting point
if ref>1 % Use second section as middle point of spline.
    p1 = CenterF(id,:);     % Mid point
    p2 = CenterS(id,:);     % End point
else % Use fixed Bezier spline, build with the width shape line.
    p2 = CenterF(id,:);
    p2(1) = NSL;
    p1 = [ NSL/2, ...
          interp1(WidthShape(:,1),WidthShape(:,2),NSL/2,'linear','extrap'), ...
          (p2(3)+p0(3))/2 ];
end
a = atan((p0(3)-p2(3))/NSL); % front view angle at the nose: atan(dz/dx)
ps = p0+[0,-cos(a),sin(a)]; % Tangency direction of spline at the nose
pe = CenterT(id,:);         % Tangency direction of spline at the end

% Draw a Bezier spline to connect through the 3 points and the tangencies:
[Bx,By,Bz] = Geometry.bsplinefit(obj,p0,p1,p2,ps,pe,iEnd*10);
% Make the B shape line from the Bezier spline:
BShape = [x, interp1(Bx,[By,Bz],x,'linear','extrap')];

%% Linear curve-to-curve fit
% Use the SurfaceC2C function to create the geometry/mesh/surface. The
% first cross section is scaled along the entire length of the shape
% lines, which all end at the nose tip at x=0.
% More details within the SurfaceC2C function itself.

[X1,Y1,Z1] = Geometry.SurfaceC2C(CenterF(1:id,:),  CenterF(1:id,:),  AShape(1:iCenter,:),BShape(1:iCenter,:),'linear');
[X2,Y2,Z2] = Geometry.SurfaceC2C(CenterF(id:end,:),CenterF(id:end,:),BShape(1:iCenter,:),CShape(1:iCenter,:),'linear');
Nose.X = [X1(1:end-1,:); X2];
Nose.Y = [Y1(1:end-1,:); Y2];
Nose.Z = [Z1(1:end-1,:); Z2];

% Make a separate surface if the first section is within the nose. This
% surface connects the first and second sections along the same shape
% lines. The surface is then concatenated to the center geometry.
if ref>1
    % NoseSection to first CenterSection
    [X1,Y1,Z1] = Geometry.SurfaceC2C(CenterF(1:id,:),  CenterS(1:id,:),  AShape(iCenter+1:end,:),BShape(iCenter+1:end,:),'linear');
    [X2,Y2,Z2] = Geometry.SurfaceC2C(CenterF(id:end,:),CenterS(id:end,:),BShape(iCenter+1:end,:),CShape(iCenter+1:end,:),'linear');
    Nose.X = [Nose.X, [X1(1:end-1,:); X2]];
    Nose.Y = [Nose.Y, [Y1(1:end-1,:); Y2]];
    Nose.Z = [Nose.Z, [Z1(1:end-1,:); Z2]];

    % Place Nose geometry under Center if it envelops the cabin
    iSplit = find(x<=NL,1,'last');
    Center.X = [Nose.X(:,iSplit:end), Center.X(:,ref:end)];
    Center.Y = [Nose.Y(:,iSplit:end), Center.Y(:,ref:end)];
    Center.Z = [Nose.Z(:,iSplit:end), Center.Z(:,ref:end)];
    Nose.X = Nose.X(:,1:iSplit-1);
    Nose.Y = Nose.Y(:,1:iSplit-1);
    Nose.Z = Nose.Z(:,1:iSplit-1);
end

if FChandle.FCplotdebug
    % Plot of shape lines and arcs
    figure(78)
    plotlist(AShape,'-o')
    hold on
    plotlist(BShape,'-s')
    plotlist(CShape,'-x')
    plotlist([p0;p1;p2],'k--s')
    plot3(xF,yF,zF,'-dr');
    if ref>1; plot3(xS,yS,zS,'-dr'); end
    %plot3(xT,yT,zT,'-or');
    hold off
    axis equal
    title('Nose geometry construction')
    legend('Crown','Side','Belly','B-spline','Sections','location','best')
end

end

function [Tail,Center] = f3Tail(obj,FChandle,FCresults,Center,Tail)
% Creates Tail geometry and extends the Center geometry if a cabin section
% is placed within the Tail Shape Length (TSL>TL).
%
% !!! For detailed description, see f3Nose (same method is used there).

% Read inputs
FL          = obj.Length;
TSL         = obj.TailShapeFactor*FL;
TL          = obj.TailLength;
CA          = obj.CenterAirfoil;
WidthShape  = FCresults.TailShape;

ref = 1;
if TSL-eps(TSL) > TL
    iStart = obj.uGridSize+1;
%     ref = 2;
    ref = length(Center.X(1,:)) - find( abs(Center.X(1,:)-(FL-TSL))<0.0001 ,1,'first')+1;
else
    iStart = obj.uGridSize;
end
x = CA(end-iStart+1:end,1);
u = CA(end-iStart+1:end,2);
l = CA(end-iStart+1:end,3);

% Last section
xL = Center.X(:,end);
yL = Center.Y(:,end);
zL = Center.Z(:,end);
CenterL = [xL,yL,zL];
% Check for cabin within Tail geometry
iCenter = iStart;  % Index where center sections start
if ref > 1
    iCenter = iStart-find(x(:,1)==(FL-TL))+1;
    % Before-last section
    xBL = Center.X(:,end-ref);
    yBL = Center.Y(:,end-ref);
    zBL = Center.Z(:,end-ref);
    CenterBL = [xBL,yBL,zBL];
end
% Tangency section
xT = Center.X(:,end-ref-1);
yT = Center.Y(:,end-ref-1);
zT = Center.Z(:,end-ref-1);
CenterT = [xT,yT,zT];

%% Shape lines (inverted in X!!)

% A & C both use the airfoil definition
AShape = flipud([x,zeros(length(x),1),u]);
CShape = flipud([x,zeros(length(x),1),l]);

% B shape requires Bezier spline
[~,id] = max(yL);
% Tail tip, shifted because the base end is not always a point.
p0 = [FL, WidthShape(end,2), ((zL(id)-zL(end))/(zL(1)-zL(end)))*(u(end)-l(end))+l(end)];
% Tangency at tip, extrapolated using the width shape to y=0 (symmetry 
% plane) for the x-coordinate. z-coordinate is extrapolated from ps itself.
ps = interp1(WidthShape(end-2:end-1,2),WidthShape(end-2:end-1,1),0,'linear','extrap');
ps = [ps, interp1(WidthShape(:,1),WidthShape(:,2),ps,'linear','extrap'), p0(3)];
% End point tangency
pe = CenterT(id,:);
if ref>1 % Get midpoint from the tail section
    p1 = CenterL(id,:);
    p2 = CenterBL(id,:);
else % Obtain midpoint from width shape and CenterAirfoil
    imid = round(iStart/2);
    p2 = CenterL(id,:);
    p2(1) = FL-TSL;
    p1 = [ FL-TSL/2, ...
           interp1(WidthShape(:,1),WidthShape(:,2),FL-TSL/2,'linear','extrap'), ...
           (u(imid)-l(imid))/2+l(imid) ];
end
[Bx,By,Bz] = Geometry.bsplinefit(obj,p0,p1,p2,ps,pe,iStart*10);
BShape = [flipud(x), interp1(Bx,[By,Bz],flipud(x),'linear','extrap')];

% Scale the last section of the Center for the tail tip
EndCurve = CenterL;
EndCurve(:,2) = EndCurve(:,2) * obj.AftRatioWidth;
EndCurve(:,3) = EndCurve(:,3) * obj.AftRatioHeight;

% Linear curve-to-curve fit (from tip to last section)
[X1,Y1,Z1] = Geometry.SurfaceC2C(EndCurve(1:id,:),  CenterL(1:id,:),  AShape(1:iCenter,:),BShape(1:iCenter,:),'linear');
[X2,Y2,Z2] = Geometry.SurfaceC2C(EndCurve(id:end,:),CenterL(id:end,:),BShape(1:iCenter,:),CShape(1:iCenter,:),'linear');
Tail.X = fliplr([X1(1:end-1,:); X2]);
Tail.Y = fliplr([Y1(1:end-1,:); Y2]);
Tail.Z = fliplr([Z1(1:end-1,:); Z2]);

if ref>1
    % TailSection to last CenterSection
    [X1,Y1,Z1] = Geometry.SurfaceC2C(CenterL(1:id,:),  CenterBL(1:id,:),  AShape(iCenter+1:end,:),BShape(iCenter+1:end,:),'linear');
    [X2,Y2,Z2] = Geometry.SurfaceC2C(CenterL(id:end,:),CenterBL(id:end,:),BShape(iCenter+1:end,:),CShape(iCenter+1:end,:),'linear');
    Tail.X = [fliplr([X1(1:end-1,:); X2]), Tail.X];
    Tail.Y = [fliplr([Y1(1:end-1,:); Y2]), Tail.Y];
    Tail.Z = [fliplr([Z1(1:end-1,:); Z2]), Tail.Z];

    % Place Tail geometry under Center if it envelops the cabin
    iSplit = find(x<=(FL-TL),1,'last');
    Center.X = [Center.X(:,1:end-ref-1), Tail.X(:,1:iSplit)];
    Center.Y = [Center.Y(:,1:end-ref-1), Tail.Y(:,1:iSplit)];
    Center.Z = [Center.Z(:,1:end-ref-1), Tail.Z(:,1:iSplit)];
    Tail.X = Tail.X(:,iSplit+1:end);
    Tail.Y = Tail.Y(:,iSplit+1:end);
    Tail.Z = Tail.Z(:,iSplit+1:end);
end


if FChandle.FCplotdebug
    % Plot of shape lines and arcs
    figure(79)
    plotlist(AShape,'-o');
    hold on
    plotlist(BShape,'-s');
    plotlist(CShape,'-x');
    plotlist([p0;p1;p2],'k--s')
    plot3(xL,yL,zL,'-dr');
    if ref>1; plot3(xBL,yBL,zBL,'-dr'); end
    % plot3(xT,yT,zT,'-or');
    hold off
    axis equal
    title('Tail geometry construction')
    legend('Crown','Side','Belly','B-spline','Sections','location','best')
end

end

% Kristian Schmidt (2013)
% Rewritten by Martijn Roelofs (2015)
% Reorganized with FuselageConfigurator by Jelle Boersma (2015)