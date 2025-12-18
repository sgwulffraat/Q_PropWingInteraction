function [Tail,SectionTail,TailShape,TailPinchAngle] = getTailGeometry(obj,FuselagePart,Center,SectionsCenter,UpSweep,EndInput,IOOinput)
% Build geometry for nose and tail parts of the fuselage.

% Settings unique to Tail geometry
IOOinput.Type = 'Tail'; % Tail is not expected to be circular

% Abbreviate input
uGridSize = FuselagePart.uGridSize;
Cabins = FuselagePart.Cabins;
nC = length(Cabins);
FL = FuselagePart.Length;
TL = FuselagePart.TailLength;
TSL = FuselagePart.TailShapeFactor*FL;
CPSteps = EndInput.step;
CM = EndInput.CM;
AftRatioWidth = FuselagePart.AftRatioWidth;
AftRatioHeight = FuselagePart.AftRatioHeight;
errorFlag = false;

if obj.FCplotting   
    % Initiate plot
    obj.Controller.getFigure(70);
    handle = subplot(2,2,4);
    cla(handle)
    title('Tail Geometry')
    hold on
end


%% Tail Geometry
% The top and bottom curves are defined with third order B-splines to
% ensure tangency at the final center section. An iteration is performed to
% fit the curves around the cabin.

% End of center geometry properties
% (angles positive: curve goes towards centerline)
u = Center(end,2);
l = Center(end,3);
h = Center(end,4);
midPoint = l + h/2;
uAngle = atan((Center(end-1,2)-u)/(Center(end,1)-Center(end-1,1)));
lAngle = atan((Center(end-1,3)-l)/(Center(end,1)-Center(end-1,1)));

% Make a list of cabin corners which must fit within the tail envelope
j = 0;
for i = 1:nC
    if round(Cabins{i}.Position(1)+Cabins{i}.x(end),5) > round(FL-TSL,5)
        j = j+1;
        % Store cabin corner points as (x,upper,lower)
        CabDim(j,:) = [Cabins{i}.Position(1)+Cabins{i}.x(end), ...
                       Cabins{i}.Position(3)+Cabins{i}.CabinHeight, ...
                       Cabins{i}.Position(3)];
    end
end
nC = j;
if nC==0
    CabDim = [FL-TSL ones(1,2)*midPoint];
    nC = 1;
end

if obj.FCplotting
    % Cabin edge
    cabinx = zeros(nC*2,1); cabinz = cabinx;
    for i = 1:nC
        cabinx(2*i-1:2*i) = CabDim(i,1);
        cabinz(2*i-1:2*i) = fliplr(CabDim(i,2:3));
    end
    plot(cabinx,cabinz,'go-')
end

% Upper curve
TopCheck = -10;
xScale = 0.25;
while any(TopCheck<(CabDim(:,2)+CM))
    xScale = xScale+CPSteps;
    if xScale >= 1
        errorFlag = true;
        break
    end
    cp2x = xScale*TSL;
    cp2z = u-cp2x*tan(uAngle);
    cPointsUpper = [FL-TSL u; FL-TSL+cp2x cp2z; FL (UpSweep+AftRatioHeight/2)*h + midPoint];
    bPoints = bernsteinMatrix(length(cPointsUpper)-1,linspace(0,1,uGridSize));
    bezierCurve = bPoints*cPointsUpper;
    x0TailUpper = bezierCurve(:,1);
    zTailUpper = bezierCurve(:,2);
    TopCheck = interp1(x0TailUpper,zTailUpper,CabDim(:,1),'linear',zTailUpper(1));
end

if obj.FCplotting
    % Control points upper curve
    CPu = [cPointsUpper(:,1),cPointsUpper(:,2)];
    plot(CPu(:,1),CPu(:,2),'kx--')
    plot(x0TailUpper,zTailUpper,'b-')
end
if errorFlag
    error('Upper curve of tail wont fit around cabin(s)! Change FloorOffset or AisleHeight.')
end

% Lower curve
BottomCheck = 10;
xScale = 0.25;
while any(BottomCheck>(CabDim(:,3)-CM-IOOinput.Margins.Cargo))
    % Bezier curve method
    xScale = xScale+CPSteps;
    if xScale >= 1
        errorFlag = true;
        break
    end
    % cPoints = [TSL, tangent control point, tail tip ratio]
    cp2x = xScale*TSL;
    cp2z = l+cp2x*tan(lAngle);
    cPointsLower = [FL-TSL l; FL-TSL+cp2x cp2z; FL (UpSweep-AftRatioHeight/2)*h + midPoint];
    bPoints = bernsteinMatrix(length(cPointsLower)-1,linspace(0,1,uGridSize));
    bezierCurve = bPoints*cPointsLower;
    x0TailLower = bezierCurve(:,1);
    zTailLower = bezierCurve(:,2);
    BottomCheck = interp1(x0TailLower,zTailLower,CabDim(:,1),'linear',zTailLower(1));
end

% Check if curve will be concave (can be expected for rear loading)
uAngleMax = atan((Center(end,2)-zTailUpper(end))/TSL);
lAngleMax = atan((zTailLower(end)-Center(end,3))/TSL);
if uAngle>uAngleMax || lAngle>lAngleMax && ~FuselagePart.LiftingBody
    obj.showMessage('Tail shape will be concave because of center sections!')
end


% Collect points
zTailLower = interp1(x0TailLower,zTailLower,x0TailUpper,'linear','extrap');
Tail = [x0TailUpper, zTailUpper, zTailLower, zTailUpper-zTailLower];

if obj.FCplotting
    plot(x0TailUpper,zTailLower,'b-')
    plot(cPointsLower(:,1),cPointsLower(:,2),'kx--')
    hold off
    axis equal
    pause(0.0001)
end
if errorFlag
    error('Lower curve of tail wont fit around cabin(s)! Change FloorOffset or AisleHeight.')
end


%% Width shape

dTail = SectionsCenter{end}.d/2;
% Tapering angle (positive: tail tapers to aft)
dx = SectionsCenter{end}.x0-SectionsCenter{end-1}.x0;
% Numerical accuracy of SectionsCenter.d is not high enough to consistently
% calculate the TaperAngle if dx is too small.
if abs(dx)< 10^-2;
    TaperAngle = 0;
else
    TaperAngle = atan( (SectionsCenter{end-1}.d/2-dTail) / dx );
end

[TailShape,FuselagePart.BoatTailAngle] = obj.getTailWidth(TSL,dTail,AftRatioWidth,EndInput.BoatTailAngle,TaperAngle,FL,uGridSize);

%% Additional Section for Cabin in Tail
% Tapering of the cabin is implemented here to iterate the Aft Pinch
% Width Ratio (APWR) until there is consistency between the APWR taken from
% the outer geometry (width shape, or outside-in) and the cabin (result of
% the inside-out optimization). 


if TSL-eps(TSL) > TL 
    % Implement Section into airfoil shape
    TS = interp1(Tail(:,1),Tail(:,2:4),FL-TL);
    idTS = find(Tail(:,1)>FL-TL,1,'first');
    Tail = [Tail(1:idTS-1,:); [FL-TL TS]; Tail(idTS:end,:)];

    % Pinch ratio of outer shape (outside-in)
    APWR_OI = interp1(TailShape(:,1),TailShape(:,2),FL-TL,'linear',TailShape(1,2)) / dTail;

    % Calculate section
    % Define h1 and h3 constraints
    hConstraints = [Tail(idTS,2), Tail(idTS,3)];

    % Iterate until FPWR of shape is consistent with IOO section design
    APWRold = 1 - tand(EndInput.TPA)*(TSL-TL)/dTail;
    if APWRold==1
        pinch = APWR_OI;    % Guess for pinch ratio of cabin width
    else
        pinch = APWRold;
    end
    Margin = obj.Controller.getSetting('InsideOutMargin');
    counter = 0;
    err = inf;
    while err >= Margin/2 % needs to be lower than while loop in run.m!
        SectionTail = obj.InsideOutOptimization(IOOinput,FuselagePart,FL-TL,pinch,hConstraints);
        APWR_IO = SectionTail.d/SectionsCenter{end}.d; % Pinch ratio of outer shape (inside-out)
        pinch = min(pinch*sqrt(APWR_OI/APWR_IO),1);
        err = abs((APWR_IO-APWR_OI)/APWR_OI);
        counter = counter+1;
        if counter > 50
            error('Aft tapering of cabin does not converge!')
        end
    end
    APWR = pinch*APWRold;
    TailPinchAngle = atand(dTail*(1-APWR)/(TSL-TL)/2);
%     if obj.FCplotting; obj.plotSection(SectionTail); end
else
    SectionTail = {};
    TailPinchAngle = 0;
end

end