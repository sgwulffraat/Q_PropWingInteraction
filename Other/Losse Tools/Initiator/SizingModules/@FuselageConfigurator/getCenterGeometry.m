function [Center,SectionsCenter,Container] = getCenterGeometry(obj,FuselagePart,CenterInputs,IOOinput)
% Determine feasible container configurations and build 'Sections' for the
% the cargo bay for container type 'Container'.

% Assumptions:
% - All containers are no wider than the Cabin{1} width

% WARNING
% Freight mass calculation hardcoded

% Read inputs
uGridSize = FuselagePart.uGridSize;
FL = FuselagePart.Length;
NL = FuselagePart.NoseLength;
TL = FuselagePart.TailLength;
NSL = FuselagePart.NoseShapeFactor*FL;
TSL = FuselagePart.TailShapeFactor*FL;
xCE = CenterInputs.CF*FL; % Container-end station
bulkMargin = CenterInputs.BM;
HC = CenterInputs.H;
maxSlope = CenterInputs.maxSlope;

% WingBox 
if strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
    WingBoxLength = obj.ModuleInput.WingBoxLength*FL;
    xFrontSparRoot = obj.ModuleInput.xFrontSparRoot*FL;
    x0WingBox = round([xFrontSparRoot, xFrontSparRoot+WingBoxLength],8);
else
    x0WingBox = [0 0];
end

% All unique sections
x0 = [];
for i = 1:length(FuselagePart.Cabins)
    Cabin = FuselagePart.Cabins{i};
    x0 = [x0, Cabin.x+Cabin.Position(1)];
end
x0shaped = [x0,NSL,FL-TSL]; % include shape ends
x0unique = unique(round(x0shaped,5)); % all uniquely defined x stations
Nl = max(NL,NSL);
Tl = max(TL,TSL);
xCenter = x0unique(x0unique>=round(Nl,5) & x0unique<=round(FL-Tl,5));

% Add more sections if the steps in X are too large, useful for smoothing
% of the Crown & Belly curves (see section at the end of this function).
steps = diff(xCenter);
j = 1;
for i = 1:length(steps)
    if steps(i)>20 % 20 meters means extra sections
        extra = floor(steps(i)./15); % number of additions, place extra section every 15 meters (robustness)
        dx = linspace(0,steps(i),extra+2);
        xCenter = [xCenter(1:j), xCenter(j)+dx(2:end-1), xCenter(j+1:end)];
        j = j+extra+1;
    else
        j = j+1;
    end
end

% Freight
requiredMass = obj.Aircraft.Requirements.CargoMass;
if obj.Aircraft.ConfigurationParameters.Freight % Use freight bay behind cabin
    if CenterInputs.FM == 0 % If not given as input, rough estimate
        freightLength = CenterInputs.FF*FL;
        % Mass = Density * volume * packaging efficieny:
        freightMass = CenterInputs.rho * freightLength*FuselagePart.Cabins{1}.w(end)*FuselagePart.Cabins{1}.CabinHeight * CenterInputs.FPE;
    else % freight mass given as input
        freightMass = CenterInputs.FM;
    end
    containerMass = requiredMass-freightMass;
else
    containerMass = requiredMass;
end

if containerMass<=0 || strcmpi(CenterInputs.Container,'bulk')
    %% Create sections without containers
    IOOinput.Cargo.w = 0;
    IOOinput.Cargo.h = 0;
    SectionsCenter = cell(1,length(xCenter));
    area3 = zeros(length(xCenter),1);
    for j = 1:length(xCenter)
        if ~isempty(HC)
            hConstraint = HC(j,:);
        else
            hConstraint = [0 0];
        end
        SectionsCenter{j} = obj.InsideOutOptimization(IOOinput,FuselagePart,xCenter(j),1,hConstraint);
        area3(j) = SectionsCenter{j}.area3;
    end
    Container = 'bulk';
    if mean(area3) < bulkMargin % no cargo below floor
        Container = 'none';
    end
    ContainerStruct = 'bulk';
    
else
    %% Create sections with containers
    
    % Get stations around cargobay
    if x0WingBox(1)~=0 
        xCenter = sort([x0WingBox, xCenter]);
    end
    % Select x-positions before container-end station
    xCenter = unique([xCenter(xCenter<xCE) min([xCE,xCenter(end)])]);
    
    if isempty(CenterInputs.Container)
        ContainerTypes = getContainer(obj);
    else
        ContainerTypes =  CenterInputs.Container;
    end
    minVolume = Inf;
    for i = 1:length(ContainerTypes)  
        % Get total capacity and outer dimensions of container per section
        [Capacity,CargoDims] = FillCargo(containerMass,xCenter,x0WingBox,FuselagePart.Cabins{1},ContainerTypes{i});

        % Make sections if sufficient capacity
        if Capacity > containerMass
            Sections = cell(1,length(xCenter));
            Volume = 0;
            for j = 1:length(xCenter)
                IOOinput.Cargo = CargoDims{j};
                if ~isempty(HC)
                    hConstraint = HC(j,:);
                else
                    hConstraint = [];
                end
                Sections{j} = obj.InsideOutOptimization(IOOinput,FuselagePart,xCenter(j),1,hConstraint);
                if j>1 % trapezoid integration of volume
                    Volume = Volume + (Sections{j}.x0-Sections{j-1}.x0)*(Sections{j}.area+Sections{j-1}.area)/2;
                end
            end
            % Select minimum cargo bay volume
            if Volume < minVolume
                minVolume = Volume;
                SectionsCenter = Sections;
                Container = ContainerTypes{i}.ULDType;
                ContainerStruct = ContainerTypes{i};
            end
        end
    end

    % Create identical section at TSL if xCE was constraining the cargo space.
    if round(xCE,5)<round(FL-TSL,5)
        SectionsCenter{end+1} = SectionsCenter{end};
        SectionsCenter{end}.x0 = FL-TSL;
        xCenter(end+1) = FL-TSL;
    end

    if ~exist('Container','var')
        error('No type of container can carry all cargo mass! Change TailShapeFactor, ContainerCutoff or FreightFraction settings.')
    end
end


%% Crown & Belly curves
% The side-view geometry has to obey some slope requirements.
% The upper and lower points of the sections are altered with 2 loops.

uPoints = zeros(1,length(SectionsCenter)); lPoints = uPoints;
for i = 1:length(SectionsCenter)
    uPoints(i) = SectionsCenter{i}.h1+SectionsCenter{i}.h2;
    lPoints(i) = -SectionsCenter{i}.h3;
end

uPointsOld = round(uPoints,5); lPointsOld = round(lPoints,5);
modified = false;
% Force some straightening, dependent on aircraft type
if strcmpi(FuselagePart.Type,'Conventional') || strcmpi(FuselagePart.Type,'StraightOval')
    straighten = 1:2; % horizontal at ends
else
    straighten = 2; % always horizontal, or tapering smaller to the ends
end

% Apply minimum slope to upper curve
fixed = false;
counter = 0;
while ~fixed
    newPoints = max([uPoints;
            maxSlope*xCenter(1:end-1) + (uPoints(2:end)-maxSlope*xCenter(2:end)), 0;
    	    0, -maxSlope*xCenter(2:end) + (uPoints(1:end-1)+maxSlope*xCenter(1:end-1))]);
    newPoints(straighten) = max(newPoints(1:2));
    newPoints(end-straighten+1) = max(newPoints(end-1:end));
    if ~any(round(uPoints-newPoints,4))
        fixed = true;
    else
        modified = true;
    end
    uPoints = round(newPoints,5);
    counter = counter+1;
    if counter > 100
        error('Crown curve of fuselage center part wont straighten!')
    end
end

% Apply minimum slope to lower curve
fixed = false;
counter = 0;
while ~fixed
    newPoints = min([lPoints;
            -maxSlope*xCenter(1:end-1) + (lPoints(2:end)+maxSlope*xCenter(2:end)), 0;
    	    0, maxSlope*xCenter(2:end) + (lPoints(1:end-1)-maxSlope*xCenter(1:end-1))]);
    newPoints(straighten) = min(newPoints(1:2));
    newPoints(end-straighten+1) = min(newPoints(end-1:end));
    if ~any(round(lPoints-newPoints,4))
        fixed = true;
    else
        modified = true;
    end
    lPoints = round(newPoints,5);
    counter = counter+1;
    if counter > 100
        error('Belly curve of fuselage center part wont straighten!')
    end
end

% Interpolate curves with uGridSize
% x0Center = linspace(xCenter(1),xCenter(end),uGridSize);
x0Center = linspace(NSL,FL-TSL,uGridSize);
upper = interp1(xCenter,uPoints,x0Center,'linear','extrap');
lower = interp1(xCenter,lPoints,x0Center,'linear','extrap');

% Center part of the aircraft's side-view shape
Center = unique(round([[x0Center' upper' lower' (upper-lower)']; ...
           xCenter' uPoints' lPoints' (uPoints-lPoints)'],5),'rows');


%% Rerun getCenterGeometry

% If the crown & belly curves have been changed, run this function again
if modified && isempty(HC) % only once extra
    h1Constraint = zeros(size(uPoints));
    h3Constraint = zeros(size(lPoints));
    h1Constraint(uPointsOld~=uPoints) = uPoints(uPointsOld~=uPoints);
    h3Constraint(lPointsOld~=lPoints) = lPoints(lPointsOld~=lPoints);
    CenterInputs.H = [h1Constraint; h3Constraint]';
    % The containers needs to be fixed, to prevent infeasible IOO runs.
    CenterInputs.Container = {ContainerStruct};
    [Center,SectionsCenter,Container] = getCenterGeometry(obj,FuselagePart,CenterInputs,IOOinput);
end

% Plot Sections
if obj.FCplotting; obj.plotSection(SectionsCenter); pause(0.0001); end

end

function [ContainerTypes] = getContainer(obj)
% Get container definitions

LD2 = Cargo('LD2',obj.Controller);
LD2.Type = 'ULD';
LD2.ULDType = 'LD2';

LD3 = Cargo('LD3',obj.Controller);
LD3.Type = 'ULD';
LD3.ULDType = 'LD3';

LD345 = Cargo('LD3-45',obj.Controller);
LD345.Type = 'ULD';
LD345.ULDType = 'LD3-45';

LD9 = Cargo('LD9',obj.Controller);
LD9.Type = 'ULD';
LD9.ULDType = 'LD9';

ContainerTypes = {LD2,LD3,LD345,LD9};
end

function [Capacity,CargoDims] = FillCargo(Mass,x,xWB,Cabin,Container)
% Function to determine cargo dimensions for the inside-out design approach.
% Cargo is limited to the cabin width given through Cabin.

% Separate the stations 'x' into two bays because of the wing box.
if sum(xWB)>0
    xB{1} = x(x<=xWB(1));
    xB{2} = x(x>=xWB(2));
else
    xB{1} = x;
end

w = interp1(Cabin.x+Cabin.Position(1),Cabin.w,x,'linear','extrap');

% Get cargo properties
h0 = Container.ULDData.Height0;
h1 = Container.ULDData.Height1;
w1 = Container.ULDData.Width1;  
w0 = Container.ULDData.Width0;
d = Container.ULDData.Depth;
mass = Container.ULDData.MassFull - Container.ULDData.MassEmpty;
SC = Container.ULDData.SecondChamfer;
% Volume = Container.ULDData.Volume;
% Area = h0*w0 - 0.5*(h0-h1)*w1 - SC*0.5*(h0-h1)*w1;

% Check if any container might fit
if floor(max(w)/w0) == 0
    Capacity = 0;
    CargoDims = [];
    return
end

% stepwise increasing the limit for the number of columns
for limit = 1:floor(max(w)/w0);
    n = 0; % total number of containers
    dims = [];
    % solve each bay separately
    for i = 1:length(xB)
        if isempty(xB{i})
            continue
        end
        xStart = xB{i}(1);
        xEnd   = xB{i}(end);
        rMax = floor((xEnd-xStart)/d); % maximum number of container rows
        dimensions = zeros(2*rMax,2);
        for rows = 1:rMax;
            width1 = interp1(x,w,xStart+(rows-1)*d,'linear','extrap');
            width2 = interp1(x,w,xStart+rows*d,'linear','extrap');
            % nc: number of columns
            nc = min(limit,floor(max([width1,width2])/w0));
            n = n+nc;
            % store both starting and end width
            dimensions(rows*2-1,:) = [xStart+(rows-1)*d, nc];
            dimensions(rows*2,:)   = [xStart+rows*d, nc];
        end
        dims = [dims; dimensions];
    end
    Capacity = n*mass;
    if Capacity >= Mass
        break
    end
end

% Get dimensions at x stations
CargoDims = cell(1,length(x));
for i = 1:length(x);
    index = [find(dims(:,1)<=x(i),1,'last'), find(dims(:,1)>=x(i),1,'first')];
    nc = max(dims(index,2));
    wRef = w0*(nc/2-1);
    % single column of single chamfered containers - move to the middle and use squared corner as constraint point
    if nc == 1 && ~SC % use square corner
        CargoDims{i}.w = w0+wRef;
        CargoDims{i}.h = h0;
    else % use chamfered corner
        CargoDims{i}.w = [w0 w0-w1]+wRef;
        CargoDims{i}.h = [h1 h0];
    end
end

end