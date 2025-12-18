function [Nose,SectionNose,NoseShape,NosePinchAngle] = getNoseGeometry(obj,FuselagePart,Center,SectionsCenter,NoseDroop,EndInput,IOOinput)
% Build geometry for nose and tail parts of the fuselage.

% Settings specifically for Nose geometry
NB = EndInput.NoseBluntness; % Range between min- and maximum wedge angle
DesignFactor = 3; % fraction of fuselage height for maximum nose radius, largely cosmetic
IOOinput.Type = 'Nose'; % Nose is not expected to be circular

% Abbreviate input
uGridSize = FuselagePart.uGridSize;
Cabins = FuselagePart.Cabins;
nC = length(Cabins);
FL = FuselagePart.Length;
NL = FuselagePart.NoseLength;
NSL = FuselagePart.NoseShapeFactor*FL;
CPSteps = EndInput.step;
CM = EndInput.CM;

if obj.FCplotting
    % Initiate plot
    obj.Controller.getFigure(70);
    handle = subplot(2,2,3);
    cla(handle)
    title('Nose Geometry')
    hold on
end


%% Nose Geometry
% Nose side-view geometry is defined using three arcs (top, nose, bottom)
% connected with 2 straight lines, while the top and bottom end
% horizontally. In the order given above, the radii are r1, r2 and r3 with
% center points (r1x,r1z), etc.
% These lines are constructed using five bounding points which form an 
% envelope around the nose geometry: the top of the center geometry, 
% control points 1, 2 & 3 and the bottom of the center geometry.

% short notation for upper and lower points of first section
% (angles positive: curve goes towards centerline)
u = Center(1,2);
l = Center(1,3);
h = Center(1,4);
midPoint = l + h/2;
uAngle = atan((Center(2,2)-u)/(Center(2,1)-Center(1,1)));
lAngle = atan((Center(2,3)-l)/(Center(2,1)-Center(1,1)));

% Make a list of cabin corners which must fit within the nose envelope
j = 0;
for i = 1:nC
    if round(Cabins{i}.Position(1),5) < round(NSL,5)
        j = j+1;
        % Store cabin corner points as (x,upper,lower)
        CabDim(j,:) = [Cabins{i}.Position(1), ...
                       Cabins{i}.Position(3)+Cabins{i}.CabinHeight, ...
                       Cabins{i}.Position(3)];
    end
end
nC = j; % only consider the conflicting cabins
if nC == 0
    CabDim = [NSL ones(1,2)*midPoint];
    nC = 1;
end

% Plot cabin edge
cabinx = zeros(nC*2,1); cabinz = cabinx;
for i = 1:nC
    cabinx(2*i-1:2*i) = CabDim(i,1);
    cabinz(2*i-1:2*i) = fliplr(CabDim(i,2:3));
end
if obj.FCplotting; plot(cabinx,cabinz,'go-'); end


% Loop to fit cabin within bounding points
NB_initial = NB;
while NB <= 1
    % Side-view limits
    r2 = NB*h/DesignFactor + h*0.01; % Nose radius
    if (0.5-NoseDroop)*h < r2 % nose arc ends below lower limit
        r2 = 0.9*(0.5-NoseDroop)*h;
    end
    zTip = l + (0.5-NoseDroop)*h;
    % Angles from nose tip to control points 1 and 3
    % Here is where NoseBluntness is used to scale the geometry!
    a = pi/2 - (pi/2-atan(u/NSL))*(1-NB); % angle of top 
    b = pi/2 - (pi/2-atan(-l/NSL))*(1-NB); % angle of bottom
    % Control points 1 and 3
    CP1x = (u-tan(uAngle)*NSL)/(tan(a)-tan(uAngle));
    CP1z = tan(a)*CP1x;
    CP3x = (-tan(lAngle)*NSL-l)/(tan(b)-tan(lAngle));
    CP3z = -tan(b)*CP3x;
    % center of arc 2
    r2x = r2;
    r2z = zTip;
    % Angles from cp2 to cp1 & 3
    a = pi/2 - asin(r2/sqrt((CP1x-r2x)^2+(CP1z-r2z)^2)) - atan((CP1x-r2x)/(CP1z-r2z));
    b = pi/2 - asin(r2/sqrt((CP3x-r2x)^2+(r2z-CP3z)^2)) - atan((CP3x-r2x)/(r2z-CP3z));
    % Points A & B are the terminating ends of arc 2
    A = [r2x - sin(a)*r2, r2z + cos(a)*r2];
    B = [r2x - sin(b)*r2, r2z - cos(b)*r2];
    % use intersection of tangent lines at A and B to obtain control point 2
    CP2x = (B(2) - tan(-b)*B(1) - A(2) + tan(a)*A(1)) / (tan(a)-tan(-b));
    CP2z = tan(a)*CP2x + A(2) - tan(a)*A(1);
    % Check if cabins fit
    fit = true;
    for i = 1:nC
        if atan(((CabDim(i,2)+CM)-CP2z)/(CabDim(i,1)-CP2x)) > a || atan((CP2z-(CabDim(i,3)+CM+IOOinput.Margins.Cargo))/(CabDim(i,1)-CP2x)) > b
            fit = false;
            break
        end
    end
    if ~fit
        NB = NB+0.05;
        continue
    end
    break
end
FuselagePart.NoseBluntness = NB;
if NB_initial ~= NB
    obj.showMessage(['NoseBluntness increased to ' num2str(NB) ' to fit the cabin.']);
end

if obj.FCplotting
    % Plot bounding points
    CPx = [NSL CP1x CP2x CP3x NSL];
    CPz = [u CP1z CP2z CP3z l];
    plot(CPx,CPz,'ko--')
    plot(A(1),A(2),'kx')
    plot(B(1),B(2),'kx')
    axis equal
    axis([CP2x-1 NSL+1 CP3z-0.5 CP1z+0.5])
end

%% Find r1 & r3
% Loop both r1 and r3 until cabin fits, limited to r1>0 and r3>0.
% The maximum radii of the arcs 1 and 3 are used, but iteratively reduced
% until the cabin (if within the nose shape length) also fits.

% Calculate maximum radii, either limited by the distance 's' to the center
% section or the distance 's' to arc 2. 
s1max = min([(CP1z-CP2z)/sin(a) - r2/tan(a), sqrt((u-CP1z)^2+(NSL-CP1x)^2)]);
r1max = s1max/tan((a-uAngle)/2);
s3max = min([(CP2z-CP3z)/sin(b) - r2/tan(b), sqrt((CP3z-l)^2+(NSL-CP3x)^2)]);
r3max = s3max/tan((b-lAngle)/2);

% Build arc at 1
r1 = r1max;
while r1>=0
    s1 = r1*tan((a-uAngle)/2);
    r1x = CP1x+cos(uAngle)*s1+sin(uAngle)*r1;
    r1z = CP1z+sin(uAngle)*s1-cos(uAngle)*r1;
    % Check if cabin fits within r1

    fit = true;
    for i = 1:nC
        if CP1x+cos(uAngle)*s1>CabDim(i,1) && ...                              % First, if it is below arc 1 longitudinally
           sqrt((r1x-(NSL-CabDim(i,1)))^2+((CabDim(i,2)+CM)-r1z)^2)>r1 && ...       % Second, if distance to arc's center is larger than r1
           r1>=CPSteps                                                              % Third, only if r1 is large enough to decrease further
            fit = false;
            break
        end
    end
    if ~fit
        r1 = r1-CPSteps;
        continue
    end
    break
end

% Build arc at 3
r3 = r3max;
while r3>=0
    s3 = r3*tan((b-lAngle)/2);
    r3x = CP3x+cos(lAngle)*s3+sin(lAngle)*r3;
    r3z = CP3z-sin(lAngle)*s3+cos(lAngle)*r3;
    % Check if cabin fits within r3, same checks as for arc 1
    fit = true;
    for i = 1:nC
        if CP3x+cos(lAngle)*s3>CabDim(i,1) && ...
           sqrt((r3x-(NSL-CabDim(i,1)))^2+(r3z-(CabDim(i,3)-CM-IOOinput.Margins.Cargo))^2)>r3 && ...
           r3>=CPSteps
            fit = false;
            break
        end
    end
    if ~fit
        r3 = r3-CPSteps;
        continue
    end
    break
end


%% Make airfoil by interpolating arcs
% The three arcs are discretized to form an airfoil profile (side-view) for
% the nose shape. To ensure proper curvature, aGridSize is at least 100
% points. Some if-statements are needed to cope with infinitely small arcs
% or 90 degree arcs.

% Discretization
xNose = (1-cos(linspace(0,pi/2,uGridSize)))*NSL;
aGridSize = 100;

% Top
if r1 <= 0 % no arc 1
    arc1 = [CP1x NSL; CP1z u];
else
    a1 = linspace(-a,-uAngle,aGridSize);
    arc1 = [r1x+sin(a1)*r1, NSL; r1z+cos(a1)*r1, u];
end
if a == pi/2 % no upper portion of arc 2
    arc2 = [0;0];
else
    a2 = linspace(-pi/2,-a,aGridSize);
    arc2 = [r2x+sin(a2)*r2; r2z+cos(a2)*r2];
end
shapeU = unique(round([arc2,arc1].',8),'rows');
zNoseUpper = interp1(shapeU(:,1),shapeU(:,2),xNose,'linear','extrap');

% Bottom
if r3 <= 0 % no arc 3
    arc3 = [CP3x NSL; CP3z l];
else 
    a3 = linspace(-pi+b,-pi+lAngle,aGridSize);
    arc3 = [r3x+sin(a3)*r3, NSL; r3z+cos(a3)*r3, l];
end
if b == pi/2 % no lower portion of arc 2
    arc2 = [0;0];
else
    a2 = linspace(-pi/2,-pi+b,aGridSize);
    arc2 = [r2x+sin(a2)*r2; r2z+cos(a2)*r2];
end
shapeL = unique(round([arc2,arc3].',8),'rows');
zNoseLower = interp1(shapeL(:,1),shapeL(:,2),xNose,'linear','extrap');

% Collect points
Nose = [xNose; zNoseUpper; zNoseLower; (zNoseUpper-zNoseLower)]';

if obj.FCplotting
    % Plots
    % Arc centers
    rx = [r1x r2x r3x];
    rz = [r1z r2z r3z];
    plot(rx,rz,'rx')
    plot(Nose(:,1),Nose(:,2:3),'b-')
    hold off
end

%% Nose width shape
dNose = SectionsCenter{1}.d/2;
dx = SectionsCenter{2}.x0-SectionsCenter{1}.x0;
% Numerical accuracy of SectionsCenter.d is not high enough to consistently
% calculate the TaperAngle if dx is too small.
if abs(dx)< 10^-2;
    TaperAngle = 0;
else
    TaperAngle = atan((SectionsCenter{2}.d/2-dNose)/dx);
end

NoseShape = obj.getNoseWidth(NSL,dNose,NB,TaperAngle,uGridSize);

%% Additional section for cabin in Nose
% Tapering of the cabin is implemented here to iterate the Front Pinch
% Width Ratio (FPWR) until there is consistency between the FPWR taken from
% the outer geometry (width shape, or outside-in) and the cabin (result of
% the inside-out optimization). 

if NSL-eps(NSL) > NL 
    % Implement Section into airfoil shape
    NS = interp1(Nose(:,1),Nose(:,2:4),NL);
    idNS = find(Nose(:,1)>NL,1,'first');
    Nose = [Nose(1:idNS-1,:); [NL NS]; Nose(idNS:end,:)];

    % Pinch ratio of outer shape (outside-in)
    FPWR_OI = interp1(NoseShape(:,1),NoseShape(:,2),NL)/(SectionsCenter{1}.d/2);

    % Calculate section
    % Define h1 and h3 constraints
    hConstraints = [Nose(idNS,2), Nose(idNS,3)];

    % Iterate until FPWR of shape is consistent with IOO section design
    FPWRold = 1-tand(EndInput.NPA)*(NSL-NL)/dNose;
    if FPWRold==1
        pinch = FPWR_OI;    % Guess for pinch ratio of cabin width
    else
        pinch = FPWRold;
    end
    Margin = obj.Controller.getSetting('InsideOutMargin');
    counter = 0;
    err = inf;
    while err >= Margin/2 % needs to be lower than while loop in run.m!
        SectionNose = obj.InsideOutOptimization(IOOinput,FuselagePart,NL,pinch,hConstraints);
        FPWR_IO = SectionNose.d/SectionsCenter{1}.d; % Pinch ratio of outer shape (inside-out)
        pinch = min(pinch*sqrt(FPWR_OI/FPWR_IO),1);
        err = abs((FPWR_IO-FPWR_OI)/FPWR_OI);
        counter = counter + 1;
        if counter > 50
            error('Front tapering of cabin does not converge!')
        end
    end
    FPWR = pinch*FPWRold;
    NosePinchAngle = atand(dNose*(1-FPWR)/(NSL-NL)/2);
%     if FCplotting; obj.plotSection(SectionNose); end
else
    SectionNose = {};
    NosePinchAngle = 0;
end

end