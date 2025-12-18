function obj = getLongitudinalLoads( obj )
%GETDISTRIBUTION Get the moment and shear distribution along the length of
%the fuselage
%   This function extracts the moment and shear distribution along the
%   length of the fuselage using the weight data and lift data. The
%   function takes into account the location of each part connected to the
%   fuselage and the locations along the fuselage it is connected to.

%% Reassign names
FuselagePart = obj.Aircraft.findPart('Fuselage');
Sections = obj.Sections;
x0 = Sections.x0;
weightHandle = obj.Controller.getModuleHandle('Class2WeightEstimation');

%% Get weight and aerodynamic data

WeightData = obj.AircraftWeightData;
AeroData = obj.AircraftAeroData;
%AeroReferencePoint = [AeroData.Totals.Xref AeroData.Totals.Yref AeroData.Totals.Zref];
AeroReferencePoint = obj.AircraftAeroData.DesignCruise.Cruise.Reference.Point;

%% Prop parameters
MTOM = obj.AircraftWeightData.Total.MTOM;
PlanArea = obj.Aircraft.Parts.MainWing.Area;
CLmaxTO = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
g = Atmosphere(0).Gravity;
Density = Atmosphere(0).Density;
SpeedTakeOff = sqrt( (2*g*MTOM) / (CLmaxTO*.9*PlanArea*Density));
ClimbpropEff= 1;

Engine = obj.Aircraft.findPart('Engine');
Inputs.engineType  = Engine{1}.Type;

if strcmp(Inputs.engineType, 'TurboProp') || strcmp(Inputs.engineType, 'DuctedFan')
        ClimbpropEff = obj.Aircraft.PerformanceParameters.ClimbPropEfficiency;
end


%% Fuselage Beam Model

% Collect all names and types
AllParts = obj.Aircraft.findPart('allparts');

% Expand boxwing into its parts
remove = [];
for i = 1:length(AllParts)
    if isa(AllParts{i},'BoxWing')
        [~,~,~,Components] = AllParts{i}.getGeometry;
        AllParts = [AllParts Components];
        remove = [remove i];
    end
end
AllParts(remove) = [];

% Collect ShortNames, Classes and Types of all the Parts
AllShortNames = cell(1,length(AllParts));
AllClasses = cell(1,length(AllParts));
AllTypes = cell(1,length(AllParts));
for i = 1:length(AllParts)
    AllShortNames{i} = removeSpaces(AllParts{i}.Name);
    AllClasses{i} = class(AllParts{i});
    AllTypes{i} = AllParts{i}.Type;
end

% Check if shortnames are unique
if length(AllShortNames)~=length(unique(AllShortNames))
    obj.showMessage('Names of parts are not unique');
end

[MassDistributionData, massCGres] = obj.CreateMassDistribution(WeightData, weightHandle, FuselagePart, AllParts, AllShortNames);

AeroDistributionData = obj.CreateAeroDistribution( AeroData, AllParts, AllShortNames );

SideForceData = obj.CreateLateralDistribution(obj,AllParts, WeightData, SpeedTakeOff, ClimbpropEff); %%SpeedTakeOff used for determination Turboprop thrust
%% Construct distributed weight and lift

% Mass distribution
MassFieldnames = fieldnames(MassDistributionData);
% for i=1:length(MassFieldnames)
%     CurrentName = MassFieldnames{i};
%     if strcmp(MassDistributionData.(CurrentName).Type,'LinearDistribution')
%         [~,MassDistributionData.(CurrentName).DistributedMass] = TranslateDistributeForce(MassDistributionData.(CurrentName).Position,...
%             MassDistributionData.(CurrentName).XCG,MassDistributionData.(CurrentName).Mass);    
%     end
% end

% Aero distribution
AeroFieldnames = fieldnames(AeroDistributionData);
% for i=1:length(AeroFieldnames)
%     CurrentName = AeroFieldnames{i};
%     if strcmp(AeroDistributionData.(CurrentName).Type,'LinearDistribution')
%         [~,AeroDistributionData.(CurrentName).DistributedLift] = TranslateDistributeForce(AeroDistributionData.(CurrentName).Position,...
%             AeroReferencePoint(1),AeroDistributionData.(CurrentName).Lift,AeroDistributionData.(CurrentName).Moment);
%     end
% end

%% Mass verification check
% Verify calculated CG with CG from WeightData
CalculatedTotalCG = massCGres.totalCG;
%GivenTotalCG = mean(WeightData.CGfly(:,1));
GivenTotalCG = AeroReferencePoint(1);
if abs((CalculatedTotalCG-GivenTotalCG)/GivenTotalCG)>.0001
    obj.showMessage([num2str((CalculatedTotalCG-GivenTotalCG)/GivenTotalCG*100,'%3.3f') '% CG difference from weight estimation for total CG']);
end

% Verify total mass
GivenTotalMass = WeightData.Total.MTOM;
CalculatedTotalMass = massCGres.totalmass;
if abs((CalculatedTotalMass-GivenTotalMass)/GivenTotalMass)>.0001
    obj.showMessage([num2str((CalculatedTotalMass-GivenTotalMass)/GivenTotalMass*100,'%3.3f') '% difference from total MTOM']);
end

%% Aerodynamic verification check
%   Total lift and total weight
TotalLiftCheck = sumDistributionData(AeroDistributionData,'Lift');
scalingaero = TotalLiftCheck/9.81/GivenTotalMass;
%GivenTotalMass = obj.sumStruct(WeightData,{'Total'});
if abs((TotalLiftCheck/9.81-GivenTotalMass)/GivenTotalMass)>.0001
    obj.showMessage(['A deviation between the cruise lift and the aircraft weight is found: ' num2str((TotalLiftCheck/9.81-GivenTotalMass)/GivenTotalMass*100) '%']);
end

%% Determine total moment and total shear distribution acting on the fuselage
FuselageBeamPosition = linspace(0,FuselagePart.Length, 200)+FuselagePart.Position(1);

% Determine the moment and shear distribution from the mass distribution at
% 1-gload.
h=obj.Controller.getFigure(107);
hold on

legend_entries = {};

WeightInducedMoment = zeros(1,length(FuselageBeamPosition));
WeightInducedShear  = zeros(1,length(FuselageBeamPosition));
for j = 1:length(MassFieldnames)
    CurrentMassField = MassFieldnames{j};
    % Different methods for each distribution type
    if ~strcmpi(CurrentMassField,'DorsalFin') %not implementend, only for plotting
        switch MassDistributionData.(CurrentMassField).Type
            case 'Point'
                PointWeight = -MassDistributionData.(CurrentMassField).Mass*9.81;
                PointForcePosition = MassDistributionData.(CurrentMassField).Position;
                ApplicableEntries = MassDistributionData.(CurrentMassField).Position<FuselageBeamPosition;
                DistanceFromPointForce = FuselageBeamPosition(ApplicableEntries)-PointForcePosition;
                WeightDistributionData.(CurrentMassField).SectionMoment(ApplicableEntries) = DistanceFromPointForce*PointWeight + ...
                    MassDistributionData.(CurrentMassField).Moment;
                WeightDistributionData.(CurrentMassField).SectionShear(ApplicableEntries) =  PointWeight;
                if ~isempty(WeightDistributionData.(CurrentMassField).SectionMoment)
                    plot(FuselageBeamPosition, WeightDistributionData.(CurrentMassField).SectionMoment);                   
                    legend_entries{end + 1} = CurrentMassField;
                end
            case {'LinearDistribution','NonLinearDistribution'}
                WeightDistributionData.(CurrentMassField) = InterpolateToSections(MassDistributionData.(CurrentMassField),'DistributedMass',FuselageBeamPosition,-9.81);

                plot(FuselageBeamPosition, WeightDistributionData.(CurrentMassField).SectionMoment);
                legend_entries{end + 1} = CurrentMassField;

                % Verification
                GivenMoment = WeightDistributionData.(CurrentMassField).Mass*-9.81*(FuselageBeamPosition(end) - WeightDistributionData.(CurrentMassField).XCG);
                CalculatedMoment = WeightDistributionData.(CurrentMassField).SectionMoment(end);
                if abs( (CalculatedMoment-GivenMoment)/GivenMoment ) >.001 && FuselageBeamPosition(end) > max(WeightDistributionData.(CurrentMassField).Position)
                    obj.showMessage(['Difference in mass section moment calculation in ' (CurrentMassField) ' error: ' num2str( (CalculatedMoment-GivenMoment)/GivenMoment*100 ) '%'] );
                end
        end
        if ~isempty(WeightDistributionData.(CurrentMassField).SectionMoment)
            WeightInducedMoment = WeightInducedMoment + WeightDistributionData.(CurrentMassField).SectionMoment;
            WeightInducedShear  = WeightInducedShear  + WeightDistributionData.(CurrentMassField).SectionShear;
        end
    end
end

%% Determine Shear Distribution
SideInducedMoment = zeros(1,length(FuselageBeamPosition));
SideInducedShear  = zeros(1,length(FuselageBeamPosition));
SideFieldnames = fieldnames(SideForceData);
for j = 1:length(SideFieldnames)
    CurrentSideField = SideFieldnames{j};
    % Different methods for each distribution type
    if ~isnan(SideForceData.(CurrentSideField).Position)
        switch SideForceData.(CurrentSideField).Type
            case 'Point'
                PointWeight = SideForceData.(CurrentSideField).Force;
                PointForcePosition = SideForceData.(CurrentSideField).Position;
                ApplicableEntries = SideForceData.(CurrentSideField).Position<FuselageBeamPosition;
                DistanceFromPointForce = FuselageBeamPosition(ApplicableEntries)-PointForcePosition;
                SideDistributionData.(CurrentSideField).SectionMoment(ApplicableEntries) = DistanceFromPointForce*PointWeight;
                SideDistributionData.(CurrentSideField).SectionShear(ApplicableEntries) =  PointWeight;
            case 'Moment'
                PointMoment = SideForceData.(CurrentSideField).Moment;
                ApplicableEntries = SideForceData.(CurrentSideField).Position<FuselageBeamPosition;
                SideDistributionData.(CurrentSideField).SectionMoment(ApplicableEntries) = PointMoment;
                SideDistributionData.(CurrentSideField).SectionShear(ApplicableEntries) =  0;

        end
        SideInducedMoment = SideInducedMoment + SideDistributionData.(CurrentSideField).SectionMoment;
        SideInducedShear  = SideInducedShear  + SideDistributionData.(CurrentSideField).SectionShear;
    end
end

%% Determine the moment and shear distribution from the lift distribution at
% 1-gload.

AeroInducedMoment = zeros(1,length(FuselageBeamPosition));
AeroInducedShear  = zeros(1,length(FuselageBeamPosition));
for j = 1:length(AeroFieldnames)
    % Different methods for each distribution type
    switch AeroDistributionData.(AeroFieldnames{j}).Type
%         case {'LinearDistribution','NonLinearDistribution'}
%             AeroDistributionData.(AeroFieldnames{j}) = InterpolateToSections(AeroDistributionData.(AeroFieldnames{j}),'DistributedLift',FuselageBeamPosition,1);
%             
%             plot(h,FuselageBeamPosition, AeroDistributionData.(AeroFieldnames{j}).SectionMoment);
% %             legend_entries{end + 1} = strcat(AeroFieldnames{j}, ' aero');
%             % Verification
%             GivenMoment = AeroDistributionData.(AeroFieldnames{j}).Lift*(FuselageBeamPosition(end) - AeroReferencePoint(1)) + AeroDistributionData.(AeroFieldnames{j}).Moment;
%             CalculatedMoment = AeroDistributionData.(AeroFieldnames{j}).SectionMoment(end);
%             if abs( (CalculatedMoment-GivenMoment)/GivenMoment ) >.001 && FuselageBeamPosition(end) > max(WeightDistributionData.(MassFieldnames{j}).Position)
%                 obj.showMessage(['Difference in aerodynamic section moment calculation in ' (AeroFieldnames{j}) ' error: ' num2str( (CalculatedMoment-GivenMoment)/GivenMoment*100 ) '%'] );
%             end
        case 'Point'
            PointWeight = AeroDistributionData.(AeroFieldnames{j}).Lift/scalingaero;
            PointForcePosition = AeroDistributionData.(AeroFieldnames{j}).Position;
            ApplicableEntries = AeroDistributionData.(AeroFieldnames{j}).Position<FuselageBeamPosition;
            DistanceFromPointForce = FuselageBeamPosition(ApplicableEntries)-PointForcePosition;
            AeroDistributionData.(AeroFieldnames{j}).SectionMoment(ApplicableEntries) = DistanceFromPointForce*PointWeight + ...
                AeroDistributionData.(AeroFieldnames{j}).Moment/scalingaero + ...
                AeroDistributionData.(AeroFieldnames{j}).Lift/scalingaero*(PointForcePosition - AeroReferencePoint(1));
            AeroDistributionData.(AeroFieldnames{j}).SectionShear(ApplicableEntries) =  PointWeight;

    end 
AeroInducedMoment = AeroInducedMoment + AeroDistributionData.(AeroFieldnames{j}).SectionMoment;
AeroInducedShear  = AeroInducedShear  + AeroDistributionData.(AeroFieldnames{j}).SectionShear;    
end
legend(legend_entries)
set(h,'UserData',legend_entries)
% dcmH = datacursormode(h); 
% set(dcmH,'UpdateFcn',@myfunction)

% Total moment and shear distribution in cruise
TotalCruiseMoment = WeightInducedMoment + AeroInducedMoment;
TotalCruiseShear  = WeightInducedShear + AeroInducedShear;

% Verify
if abs(TotalCruiseShear(end)/max(abs(TotalCruiseShear)))>.001
   obj.showMessage(['Shear force during cruise is not zero at end of fuselage: ' num2str(TotalCruiseShear(end)/max(abs(TotalCruiseShear))*100) '% of maximum shear force']); 
end
% Verify
if abs(TotalCruiseMoment(end)/max(abs(TotalCruiseMoment)))>.001
   obj.showMessage(['Bending moment during cruise is not zero at end of fuselage: ' num2str(TotalCruiseMoment(end)/max(abs(TotalCruiseMoment))*100) '% of maximum bending moment']); 
end

% Total moment and shear distribution at landing
Logical = strcmp(AllClasses,'LandingGear');
AllGears = AllParts(Logical);
AllGearTypes = AllTypes(Logical);
MainGears = AllGears(strcmp(AllGearTypes,'MainGear'));

numberOfMainGears = length(MainGears);
hasNoseGear = length(AllGears{strcmp(AllGearTypes,'NoseGear')});

MainGearPosition = zeros(1,numberOfMainGears);
for i = 1:length(MainGears)
    MainGearPosition(i) = AllGears{i}.Position(1);
end

if  numberOfMainGears && hasNoseGear
    NoseGearPosition = AllGears{strcmp(AllGearTypes,'NoseGear')}.Position(1);
    MainGearsPosition = mean(MainGearPosition);
    
    CGx = GivenTotalCG;
    MTOW = WeightData.Total.MTOM*9.81;
    A = [NoseGearPosition MainGearsPosition; 1 1];
    b = [CGx*MTOW; MTOW];
    F = A\b;
    ForceNoseGear = F(1);
    ForceMainGears = F(2);
    
    NoseGearInducedShear = (FuselageBeamPosition>=NoseGearPosition).*ForceNoseGear;
    NoseGearInducedMoment = (FuselageBeamPosition>=NoseGearPosition).*ForceNoseGear.*(FuselageBeamPosition-NoseGearPosition);
    
    MainGearsInducedShear = (FuselageBeamPosition>=MainGearsPosition).*ForceMainGears;
    MainGearsInducedMoment = (FuselageBeamPosition>=MainGearsPosition).*ForceMainGears.*(FuselageBeamPosition-MainGearsPosition);
    
    LandingGearInducedShear = NoseGearInducedShear+MainGearsInducedShear;
    LandingGearInducedMoment= NoseGearInducedMoment+MainGearsInducedMoment;
    
    TotalLandingShear  = LandingGearInducedShear + WeightInducedShear;
    TotalLandingMoment = LandingGearInducedMoment*(obj.ModuleInput.LandingGearLoadFraction) + AeroInducedMoment*(1-obj.ModuleInput.LandingGearLoadFraction) + WeightInducedMoment;
    
    % Verify
    if abs(TotalLandingMoment(end)/max(abs(TotalLandingMoment)))>.001
       obj.showMessage(['Bending moment during landing is not zero at end of fuselage: ' num2str(TotalLandingMoment(end)/max(abs(TotalLandingMoment))*100) '% of maximum bending moment']); 
    end
else
    obj.showMessage('No nose gear and main gear found, landing load case set to zero');
    TotalLandingMoment = TotalCruiseMoment*0;
    TotalLandingShear  = TotalCruiseShear*0;    
end

% Interpolate for the fuselage section centroids
FuselageSectionsCentroid = [x0+FuselagePart.Position(1)]'; % the average x-location of the section is used

CruiseMoment = interp1(FuselageBeamPosition,TotalCruiseMoment,FuselageSectionsCentroid)';
CruiseShear  = interp1(FuselageBeamPosition,TotalCruiseShear,FuselageSectionsCentroid)';

LandingWeightFactor = WeightData.Total.DLM / WeightData.Total.MTOM;

LandingMoment = interp1(FuselageBeamPosition,TotalLandingMoment,FuselageSectionsCentroid)'*LandingWeightFactor;
LandingShear  = interp1(FuselageBeamPosition,TotalLandingShear,FuselageSectionsCentroid)'*LandingWeightFactor;

CruiseSideMoment = interp1(FuselageBeamPosition,SideInducedMoment,FuselageSectionsCentroid)';
CruiseSideShear  = interp1(FuselageBeamPosition,SideInducedShear,FuselageSectionsCentroid)';

%% Write loads to object
% Change sign convention to have tension to be positive at the top
CruiseMoment =-CruiseMoment;
LandingMoment=-LandingMoment;

CruiseShear  =-CruiseShear;
LandingShear =-LandingShear;

obj.Loads.TotalLongitudinal.Cruise.Moment = CruiseMoment;
obj.Loads.TotalLongitudinal.Cruise.Shear = CruiseShear;
obj.Loads.TotalLongitudinal.Landing.Moment = LandingMoment;
obj.Loads.TotalLongitudinal.Landing.Shear = LandingShear;
obj.Loads.TotalLongitudinal.Cruise.SideMoment = CruiseSideMoment;
obj.Loads.TotalLongitudinal.Cruise.SideShear = CruiseSideShear;

%% Write additional results to object
obj.Results.Additional.LongitudinalLoads.X = FuselageBeamPosition;
obj.Results.Additional.LongitudinalLoads.CruiseMoment = TotalCruiseMoment;
obj.Results.Additional.LongitudinalLoads.LandingMoment = TotalLandingMoment;
obj.Results.Additional.LongitudinalLoads.CruiseShear = TotalCruiseShear;
obj.Results.Additional.LongitudinalLoads.LandingShear = TotalLandingShear;
obj.Results.Additional.SideForceData = SideForceData;
end

function DistributionData = InterpolateToSections(DistributionData,ValueName,SectionPositions,ConversionFactor,XCG)
    % Calculates the moment and shear at the SectionsPositions from the
    % DistributionData structure. Moment and shear follow convention: a
    % positive moments results in compression at the top of the beam, downward
    % shear results in decrease in shear force.
    % Values and position
    DistributionValues = DistributionData.(ValueName)*ConversionFactor;
    DistributionPositions= DistributionData.Position;
    
    % Make sure input data is in row vector
    DistributionValues = reshape(DistributionValues, 1, length(DistributionValues));
    DistributionPositions = reshape(DistributionPositions, 1, length(DistributionPositions));

    % Indexes within the distribution and starting from the distribution
    LogicalInDistribution = SectionPositions>DistributionPositions(1) & SectionPositions<DistributionPositions(end);
    LogicalFromDistribution = SectionPositions>DistributionPositions(1);

    % Positions in the distribution
    PositionsInDistribution = SectionPositions(LogicalInDistribution);

    % Positions starting from the distribution
    PositionsStartingFromDistribution = SectionPositions(LogicalFromDistribution);

    % Interpolation of the section positions with the distribution
    F = interp1(DistributionPositions',DistributionValues', SectionPositions(LogicalInDistribution));
    try
        InterpolatedValues = [DistributionValues F];
    catch
        warning('oops')
    end

    InterpolatedPosition = [DistributionPositions PositionsInDistribution];

    % Distribution with section positions interpolated onto the distribution
    A = [InterpolatedPosition' InterpolatedValues'];
    A = unique(sortrows(A),'rows');
    DistributionPositions = A(:,1)';
    DistributionValues = A(:,2)';

    % Midpoint
    PositionMidpoint = (DistributionPositions(2:end)+DistributionPositions(1:end-1))/2;
    ValueAtMidpoint = (DistributionValues(2:end)+DistributionValues(1:end-1))/2;
    ForceAtMidpoint = ValueAtMidpoint.*diff(DistributionPositions);

    % Pre allocate arrays
    DistributionData.SectionMoment = zeros(1,length(SectionPositions));
    DistributionData.SectionShear = zeros(1,length(SectionPositions));

    for i=1:length(PositionsStartingFromDistribution)
        CurrentPosition = PositionsStartingFromDistribution(i);

        CurrentDistributionPosition = DistributionPositions(DistributionPositions<=CurrentPosition);
        CurrentDistributionValues   = DistributionValues(DistributionPositions<=CurrentPosition);
        CurrentDistributionMidPositions = (CurrentDistributionPosition(1:end-1)+CurrentDistributionPosition(2:end))/2;

        RectangularMoment = sum( CurrentDistributionValues(1:end-1).*diff(CurrentDistributionPosition).*(CurrentPosition-CurrentDistributionMidPositions) );
        TriangularMoment  = sum( 1/2*diff(CurrentDistributionValues).*diff(CurrentDistributionPosition).*...
            (CurrentPosition-(CurrentDistributionPosition(1:end-1)+2/3.*diff(CurrentDistributionPosition))) );

        Moment = RectangularMoment + TriangularMoment;
        Shear = trapz(CurrentDistributionPosition,CurrentDistributionValues);

        DistributionData.SectionMoment(SectionPositions==CurrentPosition) = Moment;
        DistributionData.SectionShear(SectionPositions==CurrentPosition) = Shear;

    end
end

function [X,q] = TranslateDistributeForce(X,Xref,Force,Moment)
% Translate a force and moment from a point to a equivalent force and
% moment acting on a finite length
    if nargin<4
        Moment = 0;
    end
    X = sort(X);
    ForceAtMeanX = Force;
    MomentAtMeanX= Moment + Force * (mean(X)-Xref);
    
    qByForce = ForceAtMeanX/abs(diff(X));
    qByMoment= (6*MomentAtMeanX)/diff(X)^2;
    
    q = [qByForce+qByMoment qByForce-qByMoment];
    end

function Total = sumDistributionData(Data,ValueName)
% Sum the valuename of a structure 1 level deep 
Names = fieldnames(Data);
Total = 0;
for i=1:length(Names)
    Total = Total + Data.(Names{i}).(ValueName);
end
end
