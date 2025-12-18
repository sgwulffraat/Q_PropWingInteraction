function run(obj)
% Run function for Fuselage Configurator. In case of bugs, turn on the
% property FCplotdebug in the class definition and run the PlotTool.

% Remaining issues:
% - Outside-in is incomplete (and untested)
%   - No cabin seats, causing AircraftCG in C2WE to crash
%   - Requires similar margins/tweaks as used for inside-out
% - Freight mass calculation is hardcoded in getCenterGeometry

%% Settings and hardcoded values

FuselagePart        = obj.Aircraft.findPart('Fuselage');
Cabins              = FuselagePart.Cabins;
nC                  = length(Cabins);
FuselageSections    = obj.ModuleInput.FuselageSections;
FuseFractions       = diff(FuselageSections); % [Nose,Cabin,Tail] as fraction of fuselage length

CabinHeight         = obj.ModuleInput.CabinHeight;
LR                  = obj.ModuleInput.CabinLengthRatios;
WR                  = obj.ModuleInput.CabinWidthRatios;
CpW                 = obj.ModuleInput.CockpitWidth;
ConvergenceMargin   = obj.ModuleInput.ConvergenceMargin;
LengthScalingFactor = obj.ModuleInput.LengthScalingFactor;

NoseShapeFactor     = obj.ModuleInput.NoseShapeFactor;
TailShapeFactor     = obj.ModuleInput.TailShapeFactor;
NoseDroop           = obj.ModuleInput.NoseDroop;
UpSweep             = obj.ModuleInput.UpSweep;
DefFZ               = obj.ModuleInput.DefFZ;
FrameSpacing        = obj.ModuleInput.FrameSpacing;
FuselagePart.AftRatioWidth = obj.ModuleInput.AftRatioWidth;
FuselagePart.AftRatioHeight = obj.ModuleInput.AftRatioHeight;

% FillCabin input
CabinInput.AreaLav      = obj.ModuleInput.AreaLav;
CabinInput.AreaGPP      = obj.ModuleInput.AreaGPP;
CabinInput.PaxpLav      = obj.ModuleInput.PaxpLav;
CabinInput.AisleWidth   = obj.ModuleInput.AisleWidth;

% InsideOutOptimization input
IOOinput.Type           = FuselagePart.Type;
IOOinput.Margins.Floor	= obj.ModuleInput.FloorMargin;
IOOinput.Margins.Cargo  = obj.ModuleInput.CargoMargin;
IOOinput.Margins.Hull   = obj.ModuleInput.HullMargin;
IOOinput.FloorOffset    = obj.ModuleInput.FloorOffset;
IOOinput.Circularity    = obj.ModuleInput.Circularity;
FuselagePart.FloorOffset = IOOinput.FloorOffset;

% Center geometry input
CenterInput.FF          = obj.ModuleInput.FreightFraction;
CenterInput.FM          = obj.ModuleInput.FreightMass;
CenterInput.FPE         = obj.ModuleInput.FreightPackaging;
CenterInput.CF          = obj.ModuleInput.ContainerCutoff;
CenterInput.rho         = obj.ModuleInput.CargoDensity;
CenterInput.BM          = obj.ModuleInput.BulkMargin;
if isfield(obj.Aircraft.ConfigurationParameters,'CargoType')
    CenterInput.Container   = {Cargo(obj.Aircraft.ConfigurationParameters.CargoType,obj.Controller)};
    CenterInput.Container{1}.Type = 'ULD';
    CenterInput.Container{1}.ULDType = obj.Aircraft.ConfigurationParameters.CargoType;
else
    CenterInput.Container   = []; % If Container Type is enforced
end
CenterInput.H           = []; % Handle for geometry update
CenterInput.CM          = ConvergenceMargin;
CenterInput.maxSlope    = obj.ModuleInput.maxSlope;

% End geometry input
EndInput.step           = obj.ModuleInput.EndStepSize;
EndInput.NoseBluntness  = obj.ModuleInput.NoseBluntness;
EndInput.BoatTailAngle  = obj.ModuleInput.BoatTailAngle;
CabinMargin             = obj.ModuleInput.CabinMargin;

% Grid settings
uGridSize           = FuselagePart.uGridSize; % Longitudinal

%% Check the ModuleInputs (MI)

% ModuleInputs being checked:
MI_list = {'FuselageLength';'NoseLength';'CabinLength';'TailLength';'FuselageWidth';'CabinWidth'};
MI = zeros(1,length(MI_list));
Flags=zeros(1,5);

% Load ModuleInputs
for i = length(MI_list)
    if isfield(obj.ModuleInput,MI_list{i})
        MI(i) = obj.ModuleInput.(MI_list{i});
    end
end
IN = MI~=0; % boolean list of given MIs (INPUT)
%solving = find(MI);

% Issue: Cabin dimensions for inside-out
if strcmpi(obj.Controller.getSetting('DesignMethod'),'inside-out') && (MI(3) || MI(6))
    MI(3)=0; MI(6)=0;
    IN(3)=0; IN(6)=0;
    obj.showMessage('ModuleInputs for inside-out method should not contain cabin dimensions: input discarded.');
    Flags(1) = 1;
end
% Issue: Impossible widths for outside-in
if MI(5)<MI(6); % 6 is cleared for inside-out at previous issue
    MI(6)=0; IN(6)=0;
    obj.showMessage('ModuleInput for CabinWidth too large for fuselage: CabinWidth discarded.');
    Flags(2) = 1;
end
% Issue: Uniquely defined length
if sum(IN(1:4)) == 3 && Flags(1) == 0 % will prevent opposite of first issue
    if IN(1) == 0
        MI(1) = sum(MI(2:4));
    else
        MI(find(~MI,1,'first')) = MI(1)-sum(MI(2:4));
    end
    IN(1:4) = [1 1 1 1];
    Flags(3) = 1;
end
% Issue: Overconstrained length
if sum(IN(1:4)) == 4 && MI(1)-sum(MI(2:4)) ~= 0
    MI(1) = 0;
    IN(1) = 0;
    obj.showMessage('ModuleInputs over-constrain fuselage length: FuselageLength discarded.');
    Flags(4) = 1;
end
% Issue: Inside-out with cabin length implied through other MIs
if strcmpi(obj.Controller.getSetting('DesignMethod'),'inside-out') && IN(1)==1 && IN(3)==1 && IN(4)==1
    obj.showMessage('ModuleInput FuselageLength is overwritten during inside-out design.')
    Flags(5) = 1;
    IN(1) = 0;
    MI(1) = 0;
end
% Issue: Widths defined for inside-out
if strcmpi(obj.Controller.getSetting('DesignMethod'),'inside-out') && IN(5)==1
    MI(5)=0; IN(5)=0;
    obj.showMessage('ModuleInput for FuselageWidth is overwritten during inside-out design.');
    Flags(6) = 1;
end

% Convert moduleinputs to a struct
MI = cell2struct(num2cell(MI)',MI_list);


%% Fuselage Design

if ~isnan(obj.Controller.getSetting('UseParafuse')) && obj.Controller.getSetting('UseParafuse')
    obj.runParafuse;
    run@SizingModule(obj);
    return
end

if obj.FCplotting
    figureHandle = obj.Controller.getFigure(70);
    clf
    set(figureHandle,'Name','Fuselage Configurator')
end

% Get aircraft data from database for outside-in method, or first measures
% for inside-out method.
DatabaseHandle = obj.Controller.getModuleHandle('Database');
dbMTOM       = DatabaseHandle.getReferenceAircraft('MTOM');
dbFuseLength = DatabaseHandle.getReferenceAircraft('FuseLength');
dbFuseHeight = DatabaseHandle.getReferenceAircraft('FuseHeight');
C = polyfit(dbMTOM,dbFuseLength,1);
weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
dbLength = polyval(C,weightResults.HarmonicMission.MTOM) * LengthScalingFactor;
C = polyfit(dbMTOM,dbFuseHeight,1);
dbDiameter = polyval(C,weightResults.HarmonicMission.MTOM);

if strcmpi(obj.Controller.getSetting('DesignMethod'),'inside-out')
    %% Inside-out method
    
    % First estimates
    FL = dbLength;
    NPA = obj.ModuleInput.NosePinchAngle;
    TPA = obj.ModuleInput.TailPinchAngle;
    if strcmpi(FuselagePart.Type,'Conventional') || strcmpi(FuselagePart.Type,'StraightOval')
        %% A convergence on three variables is performed: The pinching angles of the front and rear
        % of the cabin, plus the total length of the fuselage. Two nested while loops are used.
        % The inner loop changes the fuselage length by modifying the cabin layout and scaling the
        % fuselage with a constant fraction ratio.
        % The outer loop includes the nose and tail geometries, which will determine how much the
        % cabin has to reduce in width because of the tapering shape of both the nose and tail.
        
        
        ConvergedPA = false;
        % first guess for cabin length(s)
        if isfield(obj.ModuleInput,'CabinLengths')
            CL = obj.ModuleInput.CabinLengths;
        else
            CL = FuselagePart.PaxDivision*FuseFractions(2)*FL;
        end
        FirstLoop = true;
        while ~ConvergedPA % Pinch angle convergence
            
            % Divide passengers over the cabins
            CabinInput.PaxDivision = floor(FuselagePart.PaxDivision*...
                obj.Aircraft.Requirements.MaxPaxInitial);
            
            % Get feasible cabin designs with current pinch angles
            % The iterative scheme for the cabin length is inside getCabins
            [Cabins,CL] = obj.getCabins(Cabins,CabinInput,IOOinput,NPA,TPA,CL);
            
            % Update fuselage dimensions
            FL = CL(1)/FuseFractions(2);
            NL = FuseFractions(1)*FL;
            TL = FuseFractions(end)*FL;
            
            % Number of placed seats
            nrSeats = sum( cellfun(@(x) x.NumPax, Cabins) );
            
            %% End of Cabin Length - Fuselage Length convergence
            % For given pinch ratios, the cabin converged on a feasible layout. Now the outer geometry of
            % the nose and tail will be created. The tapering of the ends of the fuselage determine the new
            % pinching ratios.
            
            if obj.FCplotting
                obj.PlotCabin(Cabins);
            end
            
            % Overwrite NL or TL if input
            if MI.NoseLength;
                NL = MI.NoseLength;
            end
            if MI.TailLength;
                TL = MI.TailLength;
            end
            % Update total length and fractions
            FL = NL+max(CL)+TL;
            FuseFractions = [NL max(CL) TL]./FL;
            
            FuselagePart.Length = FL;
            FuselagePart.NoseLength = NL;
            FuselagePart.TailLength = TL;
            FuselagePart.NoseShapeFactor = NoseShapeFactor;
            FuselagePart.TailShapeFactor = TailShapeFactor;
            NSL = NoseShapeFactor*FL;
            TSL = TailShapeFactor*FL;
            
            
            %% Center geometry and cargo selection
            % Creates sections at start and end of cargo bay
            
            [Center,SectionsCenter,ContainerType] = obj.getCenterGeometry(FuselagePart,CenterInput,IOOinput);
            CenterInput.H = [];
            
            %% Nose and Tail geometry
            % Create the tapered shapes of both ends of the cabin
            
            HeightSum = Cabins{end}.Position(3)+Cabins{end}.CabinHeight - Cabins{1}.Position(3); % Sum from top to bottom of all cabins
            EndInput.CM = sqrt(HeightSum*max(Cabins{1}.w))*CabinMargin;
            EndInput.NPA = NPA;
            EndInput.TPA = TPA;
            
            % No cargo in remaining sections
            IOOinput.Cargo.w=0; IOOinput.Cargo.h=0;
            
            % Get geometry of Nose
            [Nose,SectionsNose,NoseShape,NPAnew] = obj.getNoseGeometry(FuselagePart,Center,SectionsCenter,NoseDroop,EndInput,IOOinput);
            EndInput.NoseBluntness = FuselagePart.NoseBluntness;
            % Get geometry of Tail
            [Tail,SectionsTail,TailShape,TPAnew] = obj.getTailGeometry(FuselagePart,Center,SectionsCenter,UpSweep,EndInput,IOOinput);
            EndInput.BoatTailAngle = FuselagePart.BoatTailAngle;
            
            % Side-view airfoil
            FuselagePart.CenterAirfoil = [Nose(1:end-1,:); Center; Tail(2:end,:)];
            
            % Update pinch width ratio for next iteration
            if (abs(NPAnew-NPA)/NPA < ConvergenceMargin || NPA==0) && (abs(TPAnew-TPA)/TPA < ConvergenceMargin || TPA==0) && ~FirstLoop
                ConvergedPA = true;
            end
            FirstLoop = false;
            NPA = NPAnew;
            TPA = TPAnew;
            
        end
        
        %% End of Pinch Ratio - Fuselage Length convergence
        % The geometry of the fuselage has been defined. Some post-processing is required for the outputs.
        
        
        %% Collect Sections
        % This section changes the data structure: the cell array of
        % Sections is changed to 1 struct with all fields being arrays.
        
        if NL>NSL
            SectionsCenter = {SectionsCenter{1} SectionsCenter{:}};
            SectionsCenter{1}.x0 = NSL;
        end
        if TL>TSL
            SectionsCenter = {SectionsCenter{:} SectionsCenter{end}};
            SectionsCenter{end}.x0 = FL-TSL;
        end
        
        fieldNames = fieldnames(SectionsCenter{1});
        LN = length(SectionsNose);
        LC = length(SectionsCenter);
        LT = length(SectionsTail);
        
        for i = 1:length(fieldNames)
            values = zeros(1,LN+LC+LT);
            for iN = 1:LN
                values(iN) = SectionsNose.(fieldNames{i});
            end
            for iC = 1:LC
                values(LN+iC) = SectionsCenter{iC}.(fieldNames{i});
            end
            for iT = 1:LT
                values(LN+LC+iT) = SectionsTail.(fieldNames{i});
            end
            Sections.(fieldNames{i}) = values;
        end
        
        %% Global fuselage properties
        
        FuselagePart.Diameter = max(Sections.d);
        FuselagePart.Height = max(Sections.h);
        for i = 1:nC
            try
                FuselagePart.Cabins{i}.FloorWidth = 2*interp1(Sections.x0-Cabins{i}.Position(1),Sections.(['FW' num2str(i)]),Cabins{i}.x,'linear','extrap');
                %FuselagePart.Cabins{i}.FloorWidth = 2*interp1(Sections.x0-Cabins{i}.Position(1),Sections.(['FW' num2str(i)]),Cabins{i}.x,'nearest','extrap');
                
            catch ME 
                ME.identifier
                switch ME.identifier
                    case 'MATLAB:griddedInterpolant:NonMonotonicCompVecsErrId'
                        warning(ME.message); %non-monotic increasing values (e.g. duplicate x positions), modify x0(end)?
                        [~, ind] = unique(Sections.x0);
                        % duplicate indices
                        duplicate_ind = setdiff(1:length(Sections.x0), ind);
                        for idx = 1:length(duplicate_ind)
                            Sections.x0(duplicate_ind(idx)) = Sections.x0(duplicate_ind(idx)) + (idx)*1e-12;
                        end
%                         Sections.x0(end) = Sections.x0(end)+1e-12;
                        FuselagePart.Cabins{i}.FloorWidth = 2*interp1(Sections.x0-Cabins{i}.Position(1),Sections.(['FW' num2str(i)]),Cabins{i}.x,'linear','extrap');
                    case 'MATLAB:griddedInterpolant:NonUniqueCompVecsPtsErrId'
                        warning(ME.message); %non-monotic increasing values (e.g. duplicate x positions), modify x0(end)?
                        [~, ind] = unique(Sections.x0);
                        % duplicate indices
                        duplicate_ind = setdiff(1:length(Sections.x0), ind);
                        for idx = 1:length(duplicate_ind)
                            Sections.x0(duplicate_ind(idx)) = Sections.x0(duplicate_ind(idx)) + (idx)*1e-12;
                        end
                        FuselagePart.Cabins{i}.FloorWidth = 2*interp1(Sections.x0-Cabins{i}.Position(1),Sections.(['FW' num2str(i)]),Cabins{i}.x,'linear','extrap');
                    otherwise
                        rethrow(ME)
                end
            end 
            FuselagePart.Cabins{i}.Windows = obj.getWindows(Cabins{i},Sections,FrameSpacing);
        end
        
        % Shift remaining cabin components from local cabin coordinates to global AC
        %         FuselagePart.Cabins = ShiftCabinsGlobal(FuselagePart.Cabins);
        
        
    else
        error('Inside-out design approach for this fuselage type is not supported!');
    end
    
    obj.Results.Container = ContainerType;
    
    % Update Pax and CargoMass requirements if more seats than passengers are
    % available. (DONT DO IT, aircraft will contain more passengers than required (which is stupid))
    obj.Aircraft.Requirements.MaxPax = nrSeats;
%     [maxPaxMiss,maxPaxMissIdx] = max(cellfun(@(x) x.Pax,obj.Aircraft.MissionRequirements.Mission));
%     if maxPaxMiss ~= nrSeats
%         obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.Pax = nrSeats;
%         
%         CargoMass =  obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.PayloadMass-nrSeats*obj.Controller.getSetting('PaxMass');
%         if CargoMass < nrSeats*obj.Controller.getSetting('LuggageMass')
%             error('Not enough payload mass for all the passengers and luggage after FillCabin')
%         else
%             obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.CargoMass = CargoMass;
%         end
%         if length(obj.Aircraft.MissionRequirements.Mission) == 1
%             obj.Aircraft.Requirements.Pax = nrSeats;
%             obj.Aircraft.Requirements.CargoMass = CargoMass;
%         end
%     end
    % Store cabin dimensions and pinch angles for future FuselageConfigurator iterations
    FCModuleInput.NosePinchAngle = NPA;
    FCModuleInput.TailPinchAngle = TPA;
    FCModuleInput.CabinLengths = CL;
    obj.Controller.writeModuleInput('FuselageConfigurator',FCModuleInput);
    
    if obj.FCplotting
        figHandleCab = obj.PlotCabin(FuselagePart.Cabins);
    end
    
else % Outside-in method
    
    % Estimate floor area from Pax requirement
    floorArea = obj.Aircraft.Requirements.MaxPaxInitial/obj.Controller.getSetting('PaxPerArea');

    if strcmpi(FuselagePart.Type,'Oval')    % Fuselage sizing for an Oval BWB
        
        % Determine length parameter of cabin definition based on
        % length ratios, cocpit width and and width ratios
        % length parameter is given by the smallest non-zero root of the equation
        p1 = 0.5*WR(1) + WR(1)*LR(1) + 0.5*(WR(1)+WR(2))*LR(2);
        p2 = 0.5*CpW;
        p3 = -floorArea;
        
        Lroots = roots([p1 p2 p3]);
        L = min(Lroots(Lroots>0));
        
        % total cabin length
        CL = L*(1+LR(1)+LR(2));
        
        % load airfoil into airfoils field - first run of FC the airfoil names 
        % are stored in a struct which will subsequently be overwritten by an
        % array of airfoil objects so this will only run on the first run after
        % which the proper airfoil objects are used (done like this due to Initiator
        % input methods and the possibility for multiple airfoils)
        if isstruct(FuselagePart.Airfoils)
            temp = FuselagePart.Airfoils;
            FuselagePart.Airfoils = [];
            fld = fields(temp);
            for v = 1:length(fld)
                name = temp.(fld{v}).Name;
                AF(v) = Airfoil(obj.Controller,name);
            end
            FuselagePart.Airfoils = AF;
        end
       
        %% Optimise the fit of the cabin in the airfoil
        % center airfoil chord, thus fuselage length, is scaled such that the cabin fits optimally
        
        H1 = obj.ModuleInput.H1H3(1);            % Minimum values of h1 and h3 in oval definition (ratio of cabin height)
        H3 = obj.ModuleInput.H1H3(2);    % BWB150
        
        % structural height - cabin equally spaced between h1 and h3 and a structural margin
        StrucHeight = CabinHeight*(1+(H1+H3)) + 2*obj.ModuleInput.HullMargin;
        if isempty(FuselagePart.Length)
            FL0 = StrucHeight/FuselagePart.Airfoils(1).TcRatio*1.5;        % Initial fuselage length guess
        else
            FL0 = FuselagePart.Length;
        end
        Scaling = FL0;
                
        lb = StrucHeight/FuselagePart.Airfoils(1).TcRatio*1.1/Scaling;
        ub = inf/Scaling;
        
        options = optimoptions('fmincon','FunctionTolerance',1e-3,'ConstraintTolerance',1e-3,'Display','off');
        ObjectiveFun = @(x,Scaling) x*Scaling;    % objective is simply the fuselage length
        [DesVec,~,flag] = fmincon(@(x) ObjectiveFun(x,Scaling),1,[],[],[],[],lb,ub,@(x) FitCabin(x,Scaling,FuselagePart,StrucHeight,CL,H1,H3),options);
        if flag == -2
            obj.showMessage('Fitting cabin within airfoil failed')
            keyboard
        end
        
        % final fitting of the cabin with optimised fuselage length
        FL = DesVec*Scaling;
        [~,~,FuselagePart,Twist] = FitCabin(DesVec,Scaling,FuselagePart,StrucHeight,CL,H1,H3);
%         CabinError
        % Z positioning of the fuselage such that the cabin floor lies on the zero datum
        % taking the equal structural heights h1 and h3 into account as mentioned in FitCabin
        FuselagePart.Position(3) = FuselagePart.Position(3)-H3*CabinHeight;  
        FuselagePart.Airfoils(1).Chord = FL;
        FuselagePart.Airfoils(1).Twist = Twist;
        FuselagePart.Airfoils(1).Position = FuselagePart.Position;        
        
        % assign the fuselage centre airfoil in the expected data layout
        [~,~,~,upper,lower] = FuselagePart.Airfoils(1).getGeometry(true);
        FuselagePart.CenterAirfoil = [upper lower(:,2)];
        
        % define x position and widths of the 4 distinct cabin sections
        x0 = [FuselagePart.NoseLength,FuselagePart.NoseLength+L,FuselagePart.NoseLength+L*(1+LR(1)),...
            FuselagePart.NoseLength+L*(1+LR(1)+LR(2))];
        w = [CpW,L.*[WR(1),WR(1),WR(2)]]./2;
        % determine the parameters of the oval sections at these locations
        Sections = obj.getSections(x0,w,CabinHeight,FuselagePart.CenterAirfoil,FuselagePart.Cabins{1});
        
        % fuselage diameter defined as the maximum outer structural width of the pressure shell
        FuselagePart.Diameter = max(Sections.r2ycenter+Sections.r2)*2;
        
        %% Fill the defined cabin with seats
        % note: still only single cabins possible - Cabins{1}
        seatArrangement(obj, Cabins{1},CabinInput,Sections)
        for g = 1:length(Sections.w)
            Sections.FW1(g) = Sections.w(g);
        end
        NPA = atand(((WR(1)*L-CpW)/2)/L);               % nose pinch angle
        TPA = atand(((WR(1)-WR(2))*L/2)/(LR(2)*L));     % tail pinch angle
        Lpf = L;                                        % length of pinched section fore
        Lpr = L+LR(1)*L;                                  % length of pinched section aft
        % division of pax between multiple cabins (only one for now)
        CabinInput.PaxDivision = floor(FuselagePart.PaxDivision*...
            obj.Aircraft.Requirements.MaxPaxInitial);
        Cabins{1}.NumPax = obj.Aircraft.Requirements.MaxPaxInitial;
        [ Cabins{1}, CLnew, feasible ] = obj.FillCabin(Cabins{1}, CabinInput, Lpf, Lpr, NPA, TPA, CL);
        for i = 1:nC
            FuselagePart.Cabins{i}.FloorWidth = 2*interp1(Sections.x0-Cabins{i}.Position(1),Sections.(['FW' num2str(i)]),Cabins{i}.x,'linear','extrap');
            %             FuselagePart.Cabins{i}.Windows = obj.getWindows(Cabins{i},Sections,FrameSpacing);
        end
        Cabins{1}.FloorArea = trapz(Cabins{1}.x,Cabins{1}.w);
        % Number of placed seats
        nrSeats = sum( cellfun(@(x) x.NumPax, Cabins) );
        
        % Update Pax and CargoMass requirements if more seats than passengers are available.
        obj.Aircraft.Requirements.MaxPax = nrSeats;
        [maxPaxMiss,maxPaxMissIdx] = max(cellfun(@(x) x.Pax,obj.Aircraft.MissionRequirements.Mission));
        if maxPaxMiss ~= nrSeats
            obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.Pax = nrSeats;
            
            CargoMass =  obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.PayloadMass-nrSeats*obj.Controller.getSetting('PaxMass');
            if CargoMass < nrSeats*obj.Controller.getSetting('LuggageMass')
                error('Not enough payload mass for all the passengers and luggage after FillCabin')
            else
                obj.Aircraft.MissionRequirements.Mission{maxPaxMissIdx}.CargoMass = CargoMass;
            end
            if length(obj.Aircraft.MissionRequirements.Mission) == 1
                obj.Aircraft.Requirements.Pax = nrSeats;
                obj.Aircraft.Requirements.CargoMass = CargoMass;
            end
        end

        %% Get the planform shape of the BWB fuselage        
        [LEcurve,TEcurve] = getPlanformShape(obj,FuselagePart,FL,Sections);
        NoseShape = [];
        TailShape = [];
        
        % Planform area of fuselage (including fairing up to wing root)
        TEx = interp1(TEcurve(:,2),TEcurve(:,1),LEcurve(:,2),'spline');
        Lengths = TEx-LEcurve(:,1);
        Area = 2*trapz(LEcurve(:,2),Lengths);
  
        %% Assign final geometry to fuselage part
        FuselagePart.Length = FL;
        FuselagePart.Height = FuselagePart.Airfoils(1).TcRatio*FL;
        FuselagePart.PlanformArea = Area;
        FuselagePart.LEtype = obj.Aircraft.ConfigurationParameters.LEtype;
        FuselagePart.TEtype = obj.Aircraft.ConfigurationParameters.TEtype;
        FuselagePart.LEcurve = LEcurve;
        FuselagePart.TEcurve = TEcurve;
        % Positions and chords of airfoil sections
        afY = (FuselagePart.AirfoilYfracs*FuselagePart.Diameter/2)';
        temp = interp1(LEcurve(:,2),[LEcurve(:,1),LEcurve(:,3)],afY,'spline');
        afLE = [temp(:,1) afY temp(:,2)];
        temp = interp1(TEcurve(:,2),[TEcurve(:,1) TEcurve(:,3)],afY,'spline');
        afTE = [temp(:,1) afY temp(:,2)];
        Chords =  afTE(:,1)-afLE(:,1);
        for v = 1:length(FuselagePart.Airfoils)
            FuselagePart.Airfoils(v).Position = afLE(v,:)-[FuselagePart.Airfoils(v).Upper(1,1) 0 FuselagePart.Airfoils(v).Upper(1,2)];
            FuselagePart.Airfoils(v).Chord = Chords(v);
        end       
            
        obj.Results.LEcurve = LEcurve;
        obj.Results.TEcurve = TEcurve;
        obj.Results.Container = [];
        
        %% Plotting
        if obj.FCplotting
            obj.plotSection(Sections,[],[],false,false)
            hold on
            plot([Sections.x0(1) Sections.x0 Sections.x0(end) Sections.x0(1)],[0 Sections.w 0 0],'Color',[230 70 22]/255)
            plot3([Sections.x0(1) Sections.x0 Sections.x0(end) Sections.x0(1)],[0 Sections.w 0 0],ones(length(Sections.x0)+3,1)*CabinHeight,'Color',[230 70 22]/255)
            plot3(LEcurve(:,1),LEcurve(:,2),LEcurve(:,3),'g')
            plot3(TEcurve(:,1),TEcurve(:,2),TEcurve(:,3),'g')
            for v = 1:length(FuselagePart.Airfoils)
                [x,y,z] = FuselagePart.Airfoils(v).getGeometry;
                plot3(x,y,z,'r')
            end
            view(0,90)
            pause(0.0001)
        end
        
        if obj.FCplotting
            figHandleCab = obj.PlotCabin(FuselagePart.Cabins);
        end


    elseif strcmpi(FuselagePart.Type,'Conventional') || strcmpi(FuselagePart.Type,'StraightOval')
        % Use DB and fractions to obtain values. Overwrite with ModuleInputs if given.
        
        FL = dbLength;
        FW = dbDiameter;
        
        if MI.FuselageWidth
            FW = MI.FuselageWidth;
        end
        if MI.FuselageLength
            FL = MI.FuselageLength;
        end
        FuselagePart.Length = FL;
        
        % Implicitly include MI by modifying fuselage fractions
        if MI.NoseLength
            FuseFractions(1) = MI.NoseLength / FL;
        end
        if MI.TailLength
            FuseFractions(3) = MI.TailLength / FL;
        end
        FuselagePart.NoseLength = FuseFractions(1) * FL;
        % Emperical relation from A300B A320-200 F100 B777-300ER DC9-15 ATR42 L1011-1 DC10-10 DC8-72 DC8-55 B707-121 B707-320 B727-200 B727-100 B737-100
        % FuselagePart.NoseLength = 1/19.20 * FL + 2.45;
        FuselagePart.TailLength = FuseFractions(3) * FL;
        FuseFractions(2) = 1-FuseFractions(1)-FuseFractions(3); % Correct cabin length fraction
        
        % Cabin
        CL = FuseFractions(2)*FL;
        if MI.CabinLength
            CL = MI.CabinLength;
        end
        %         CW = floorArea/CL;
        %         if MI.CabinWidth
        %             CW = MI.CabinWidth;
        %         end
        %         if CW>FW
        %             if ~MI.FuselageWidth
        %                 FW = CW*widthRatio;
        %             else
        %                 Error('ModuleInputs cause CabinWidth > FuselageWidth!')
        %             end
        %         end
        CornerWidths = FuselagePart.CornerWidths;
        if length(CornerWidths) ~= 3
            error('CornerWidths should contain 3 values!')
        end
        % Here the second straight part width is added
        CornerWidths = [CornerWidths(1) CornerWidths(2) ...
            CornerWidths(2) CornerWidths(3)];
        
        FH = FW; % Assume circular section
        FZ = DefFZ*FH; % With respect to midpoint of fuselage!
        FuselagePart.Height = FH;
        FuselagePart.Diameter = FW;
        
        %% Create 3D properties
        
        % CenterSection contains shape settings also used in inside-out design:
        CenterSection = [NoseShapeFactor 1-TailShapeFactor FH NoseDroop UpSweep];
        % CenterAirfoil or CenterBernstein are possible inputs, unused at this time:
        [CenterAirfoil,ContinuousAirfoil] = obj.getCenterAirfoil(uGridSize,FL,-FZ,CenterSection);
        FuselagePart.NoseShapeFactor = NoseShapeFactor;
        FuselagePart.TailShapeFactor = TailShapeFactor;
        FuselagePart.CenterAirfoil = CenterAirfoil;
        
        % Using the CenterAirfoil and cabin width the outline of the floor is constructed.
        [x0, w] = obj.getFloorCorners(CenterAirfoil,ContinuousAirfoil,CabinHeight,FuselagePart,CornerWidths);
        
        % Build sections around cabin floor taking 3-Dimensional geometry into account.
        Sections = obj.getSections(x0,w,CabinHeight,CenterAirfoil);
        
        %% Width shape of nose and tail
        
        dTail = Sections.d(end)/2;
        TSL = TailShapeFactor*FL;
        TaperAngle = atan( (Sections.d(end-1)/2-dTail) / ...
            (Sections.x0(end)-Sections.x0(end-1)) );
        [TailShape,FuselagePart.BoatTailAngle] = obj.getTailWidth(TSL,dTail,FuselagePart.AftRatioWidth,EndInput.BoatTailAngle,TaperAngle,FL,uGridSize);
        
        dNose = Sections.d(1)/2;
        NSL = NoseShapeFactor*FL;
        TaperAngle = atan( (Sections.d(2)/2-dNose) / (Sections.x0(2)-Sections.x0(1)) );
        NoseShape = obj.getNoseWidth(NSL,dNose,EndInput.NoseBluntness,TaperAngle,uGridSize);
        
        NL = FuseFractions(1)*FL;
        TL = FuseFractions(end)*FL;
        
        widthchange = abs(diff(CornerWidths));
        NPA = atan(widthchange(1)/(NSL-NL));
        TPA = atan(widthchange(2)/(TSL-TL));
        
        %% Make cabin object
        Cabins{1}.NumPax = obj.Aircraft.Requirements.MaxPaxInitial;
        CabinInput.Cabin = Cabins{1};
        %         Cabins{1} = Cabin('Cabin_1',obj.Controller);
        %         Cabins{1}.x = x0;
        %         Cabins{1}.w = w;
        %         Cabins{1}.FloorArea = floorArea;
        %         Cabins{1}.CabinHeight = CabinHeight;
        
        cab = obj.FillCabin(CabinInput, NSL - NL, TSL - TL, NPA, TPA, FL - NL - TL, 0);
        %         Cabins{1}.Exits = floorArea/37.9; % Factor determined from 16 exit doors on A380
        cab.Windows = obj.getWindows(cab,Sections,FrameSpacing);
        cab.Position = [FuselagePart.NoseLength 0 obj.ModuleInput.CargoMargin/2];
        cab.FloorArea = trapz(cab.x,cab.w);
        cab.CabinHeight = CabinHeight;
        
        figHandleCab = obj.PlotCabin({cab});
        
        FuselagePart.Cabins = {cab};
        
    else
        error('Outside-in design approach for this fuselage or aircraft type is not supported!');
    end
    
end

% Method indepedent
CA = FuselagePart.CenterAirfoil;
FuselagePart.MidHeight = trapz(CA(:,1),((CA(:,2)+CA(:,3))./2).^2)./trapz(CA(:,1),(CA(:,2)+CA(:,3))./2);

% These results are required for the Fuselage generate.m function.
obj.Results.NoseShape = NoseShape;
obj.Results.TailShape = TailShape;
obj.Results.FuselageFractions = FuseFractions;
obj.Results.Sections  = Sections;

if FuselagePart.Length > 80
    obj.showMessage('Warning, fuselage length is larger than 80 meters. Conflict with ICAO guidelines');
end

if obj.FCplotting && ~strcmpi(FuselagePart.Type,'Oval') % BWB oval plotting already done
    obj.Controller.getFigure(70);
    obj.plotSection(Sections); pause(0.001);
    PlotTool.addPlot(figureHandle,'Fuselage Configurator',class(obj));
    PlotTool.addPlot(figHandleCab,'Cabin(s)',class(obj));
end

run@SizingModule(obj);
end

function seatArrangement(obj,Cabin,CabinInput,Sections)

classes = fields(Cabin.Classes);

w = 2*max(Sections.w);

for i = 1:length(classes)
    
    wSeat = Cabin.Classes.(classes{i}).seatingDim(1);
    wArm = Cabin.Classes.(classes{i}).seatingDim(2);
    wAllAisles = CabinInput.AisleWidth;
    if strcmp(classes{i}, 'EC')
        n = 4;
    elseif strcmp(classes{i}, 'ECP')
        n = 3;
    elseif strcmp(classes{i}, 'BC')
        n = 2;
    elseif strcmp(classes{i}, 'FC')
        n = 1;
    else
        error('Non-existent class name specified!')
    end
    wAisle = wAllAisles(n);  
    
    arr = []; wCur = [];
    
    arr(1) = 3;
    wCur = arr(1)*(wSeat+wArm) + 2*wArm + wAisle;
    if wCur < w/2
        p = 2;
        arr(p) = 1;
        wCur = wCur +wSeat;
    end
    while wCur <= w/2
        if arr(p) < 6
            arr(p) = arr(p) + 1;
            wCur = wCur + wSeat;
        else
            p = p + 1;
            arr(p) = 1;
            wCur = wCur + wSeat + wAisle;
        end
    end
    if wCur > w/2
        if arr(end) == 1
            arr(end) = [];
        else
            arr(end) = arr(end)-1;
        end
    end
    if arr(end) > 3
        Cabin.Classes.(classes{i}).seatingArr = [arr fliplr(arr)];
    else
        Cabin.Classes.(classes{i}).seatingArr = [arr(1:end-1) 2*arr(end) fliplr(arr(1:end-1))];
    end
end

%     Wmax = sum(cab.Classes.(className).seatingArr)*(cab.Classes.(className).seatingDim(1) + ...
%         cab.Classes.(className).seatingDim(2)) + (n_aisle+1)*cab.Classes.(className).seatingDim(2) + ...
%         cab.Classes.(className).Aisle*n_aisle;
 
end

function [Pt] = PointOnLine(Pt1,Pt2,Shape)
if Shape == 1
    Pt = Pt1;
elseif Shape == 0
    Pt = Pt2;
else
    Vnorm = (Pt1 - Pt2)/norm(Pt1-Pt2);
    d = Pt1(2)*(Shape - 1)/Vnorm(2);
    dy = Pt1(2)*(Shape - 1);
    dx = d*Vnorm(1);
    dz = d*Vnorm(3);
    
    Pt = Pt1 + [dx dy dz];
end
end


function [C,Ceq,FuselagePart,Twist] = FitCabin(DesVar,Scaling,FuselagePart,StrucHeight,CL,H1,H3)
% this function performs the fitting of a rectangular cabin cross section 
% within the defined center airfoil of the oval fuselage during optimisation
% Output is the error between required cabin length and available cabin length
% for the input fuselage (chord) length

FL = DesVar*Scaling;

AF = FuselagePart.Airfoils(1);
% set airfoil chord to current fuselage length so the upper and lower recieve current scaling, origin [0,0] LE
AF.Chord = FL;

xPts = AF.Upper(:,1);
LowerInterp = interp1(AF.Lower(:,1),AF.Lower(:,2),xPts);

Thickness = AF.Upper(:,2)-LowerInterp;

% find where the structural height fits within airfoil thickness fore and aft
IdxFr = find(Thickness>StrucHeight,1,'first');
IdxAft = find(Thickness>StrucHeight,1,'last');

% interpolate between points for exact structural height
% front side
m1 = (AF.Upper(IdxFr,2)-AF.Upper(IdxFr-1,2))/...
    (AF.Upper(IdxFr,1) - AF.Upper(IdxFr-1,1));

m2 = (LowerInterp(IdxFr)-LowerInterp(IdxFr-1))/...
    (AF.Upper(IdxFr,1) - AF.Upper(IdxFr-1,1));

c1 = AF.Upper(IdxFr,2) - m1*AF.Upper(IdxFr,1);
c2 = LowerInterp(IdxFr) - m2*AF.Upper(IdxFr,1);

xFr = (StrucHeight-c1+c2)/(m1-m2);
upperFr = interp1(AF.Upper(:,1),AF.Upper(:,2),xFr);
lowerFr = interp1(AF.Upper(:,1),LowerInterp,xFr);

% rear side
m1 = (AF.Upper(IdxAft+1,2)-AF.Upper(IdxAft,2))/...
    (AF.Upper(IdxAft+1,1) - AF.Upper(IdxAft,1));

m2 = (LowerInterp(IdxAft+1)-LowerInterp(IdxAft))/...
    (AF.Upper(IdxAft+1,1) - AF.Upper(IdxAft,1));

c1 = AF.Upper(IdxAft,2) - m1*AF.Upper(IdxAft,1);
c2 = LowerInterp(IdxAft) - m2*AF.Upper(IdxAft,1); 

xAft = (StrucHeight-c1+c2)/(m1-m2);
upperAft = interp1(AF.Upper(:,1),AF.Upper(:,2),xAft);
lowerAft = interp1(AF.Upper(:,1),LowerInterp,xAft);


% check that upper curve doesnt intersect anywhere between thickness points
[intUpX,intUpZ] = polyxpoly(xPts,AF.Upper(:,2),[xFr xAft],[upperFr upperAft]);
if length(intUpX)>2
    keyboard
    xAft = intUpX(2);
    upperAft = intUpZ(2);
end

% check that lower curve doesnt intersect anywhere between thickness points
[intLoX,intLoZ] = polyxpoly(xPts,AF.Upper(:,2),[xFr xAft],[upperFr upperAft]);
if length(intLoX)>2
    keyboard
    if xAft>inxLoX(2);
    xAft = intLoX(2);
    end
    lowerAft = intLoZ(2);
end

CLact = xAft-xFr;

C = [];
Ceq = CLact-CL;

% de-rotate the cabin
alpha = atan2d(lowerFr-0,xFr-0.25*FL);
beta = atan2d(lowerAft-0,xAft-0.25*FL);

r1 = norm([0.25*FL 0]-[xFr lowerFr]);
r2 = norm([0.25*FL 0]-[xAft lowerAft]);

phi0 = atand((lowerAft-lowerFr)/(xAft-xFr));

fun = @(phi) r1*sind(alpha-phi) - r2*sind(beta-phi);
phi = fzero(fun,phi0);
Twist = AF.Twist + phi;

cabinCorner = r1*sind(alpha-phi);

% obj.Controller.getFigure(90);
% hold off
% plot3(xPts,zeros(length(xPts),1),AF.Upper(:,2),'b.-',xPts,zeros(length(xPts),1),LowerInterp,'b.-')
% axis equal
% hold on
% plot3([xFr;xFr],[0;0],[upperFr;lowerFr],'cs')
% plot3([xAft;xAft],[0;0],[upperAft;lowerAft],'gs')
% view(0,0)
% pause(0.1)


% FuselagePart.Airfoils(1).Twist = Twist;
FuselagePart.NoseLength = xFr;
FuselagePart.TailLength = FL - xAft;
FuselagePart.Cabins{1}.Position = [FuselagePart.NoseLength,0,0];        % note: not actual cabin Z location yet as current height has structural and min H1H3 included
FuselagePart.Position = [0,0,-cabinCorner];

end