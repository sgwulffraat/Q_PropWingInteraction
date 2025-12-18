function [WingGroupRes, Class2Parts] = WeightDistribution(obj, Class2Parts)

% Class2 = obj.Controller.getModuleResults('Class2WeightEstimation');
% Class2Parts = Class2.Parts;


FuselageFractions = obj.Controller.getSetting('FuselageFractions');
NoseFraction = FuselageFractions(2);% The Cockpit is assumed to be in the first 10 percent of the Fuselage, used for the distribution of the instruments mass
WingTypes = {'MainWing', 'HorizontalStabiliser', 'VerticalStabiliser','Canard'}; % Add the different types of wings 

Wings = obj.Aircraft.findPart('AllWings',true);

for i = 1:length(Wings)
    if isa(Wings{i},'BoxWing')
        Wings = [Wings {Wings{i}.FrontWing, Wings{i}.RearWing}];
        Wings(i) = [];
    end
end
Fuselages = obj.Aircraft.findPart('Fuselage',true);

% WingData = zeros(length(Wings),6);
StaCoords = [];
PtsCoords = [];
SecArea = [];
SecPerim = [];
SecLength = [];
StaID1 = 1;
StaID2 = 0;
PtsID1 = 1;
PtsID2 = 0;
for i = 1:length(Wings)
    if Wings{i}.Symmetric==1
        Sec_Num = ceil(Wings{i}.Span/2);
        SemiSpan = Wings{i}.Span/2;
    else
        Sec_Num = ceil(Wings{i}.Span);
        SemiSpan = Wings{i}.Span;
    end
    StaID2 = StaID2+Sec_Num-1;
    PtsID2 = PtsID2+Sec_Num;
    WingData(i,:) = [i Wings{i}.Position, SemiSpan, Wings{i}.Symmetric, Sec_Num, StaID1, StaID2, PtsID1, PtsID2, Wings{i}.RootChord];
    [Sta, Pts,PartSecArea, PartSecPerim] = PointDistribution(Wings{i},Sec_Num,'Wing');
    StaCoords = [StaCoords; Sta];
    PtsCoords = [PtsCoords; Pts];
    PartSecLength = sqrt(sum(diff(Pts).^2,2));
    SecArea = [SecArea; PartSecArea];
    SecPerim = [SecPerim; PartSecPerim];
    SecLength = [SecLength; PartSecLength];
    PartNames{i,1} = removeSpaces(Wings{i}.Name);
    StaID1 = StaID1+Sec_Num-1;
    PtsID1 = PtsID1+Sec_Num;
end

for i = 1:length(Fuselages)
    k = i+length(Wings);
    Sec_Num = ceil(Fuselages{i}.Length);
    StaID2 = StaID2+Sec_Num-1;
    PtsID2 = PtsID2+Sec_Num;
    FuselageData(i,:) = [k Fuselages{i}.Position, Fuselages{i}.Length, 0 Sec_Num, StaID1, StaID2, PtsID1, PtsID2,0];
    [Sta,Pts,PartSecArea,PartSecPerim] = PointDistribution(Fuselages{i},Sec_Num,'Fuselage');
    StaCoords = [StaCoords; Sta];
    PtsCoords = [PtsCoords; Pts];
    PartSecLength = sqrt(sum(diff(Pts).^2,2));
    SecArea = [SecArea; PartSecArea];
    SecPerim = [SecPerim; PartSecPerim];
    SecLength = [SecLength; PartSecLength];
    PartNames{k,1} = removeSpaces(Fuselages{i}.Name);
    StaID1 = StaID1+Sec_Num-1;
    PtsID1 = PtsID1+Sec_Num;
end

Data = [WingData; FuselageData];
SecMass = zeros(size(StaCoords,1),1);

% Get Class2Parts And Distribute their masses around the aircraft
Parts={};
fields = fieldnames(Class2Parts);
for i = 1:length(fields)
    if ~isfield(Class2Parts.(fields{i}),'CG')

        substruct = Class2Parts.(fields{i});
        subfields = fieldnames(substruct);

        for j = 1:length(subfields)
            if isfield(substruct.(subfields{j}),'CG')
                Parts{end+1,1} = subfields{j};
                Parts{end,2} = substruct.(subfields{j}).Mass;
                Parts{end,3} = mat2cell(substruct.(subfields{j}).CG,1,3);
            end

        end
    else
        Parts{end+1,1} = fields{i};
                Parts{end,2} = (Class2Parts.(fields{i}).Mass);
                Parts{end,3} = mat2cell(Class2Parts.(fields{i}).CG,1,3);
    end
end

PointMass = [];
PointMassCG = [];
for i = 1:length(Parts)
    
    CurrentPart = Parts{i,1};
    Mass = Parts{i,2}/2; 
    PM = 0;
    TF = strncmp(CurrentPart,WingTypes,length(CurrentPart)-2);
    if sum(TF)>=1
        CurrentPartType = 'WingType';
    else
        CurrentPartType = CurrentPart;
    end
    switch CurrentPartType
        case 'WingType'
            ID = strmatch(CurrentPart,PartNames);
            [PartSecMass] = WingMassDistribution(Data, SecArea,SecLength, ID, Mass);
            
        case 'Fuselage'
            ID = strmatch(CurrentPart,PartNames);
            [PartSecMass] = FuselageMassDistribution(Data, SecArea, SecLength, ID, Mass);
     
        case 'Furnishing'
            [PartSecMass] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,Mass);
            
%         case 'APU'
%             PartSecMass = zeros(size(SecMass));
%             
%             CGAPU = 0.95*FuselageData(1,5);
%             
% %           Assuming the APU is two lumped masses nearest to its cg location in the First Fuselage
%             XfuseSta = StaCoords(FuselageData(1,8):FuselageData(1,9),1);
%             CGX = CGAPU(1,1);
%             Ind = find(XfuseSta<CGX,1,'last');
%             
%             StaX = XfuseSta(Ind-1:Ind,1);
%             
%             PartSecMass((Ind-1:Ind)+FuselageData(1,8)-1,:) = Mass.*abs(StaX-CGX)./diff(StaX);
       
        case 'ResidualFuel'
            [PartSecMass] = FuelMassDistribution(Wings,WingData,StaCoords,SecArea,SecLength,Mass);
            
        case 'CabinSupplies'
            [PartSecMass] = CabinSuppliesMassDistribution(Fuselages, FuselageData, StaCoords, Mass);

        case 'SafetyEquipment'
            [PartSecMass] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,Mass);
            
        case 'Oxygen'
            [PartSecMass] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,Mass);    
        case 'WaterToiletChemicals'
            [PartSecMass] = CabinSuppliesMassDistribution(Fuselages, FuselageData, StaCoords, Mass);
         
        case 'CrewProvisions'
            [PartSecMass] = CabinSuppliesMassDistribution(Fuselages, FuselageData, StaCoords, Mass);
            
        case 'Instrumentation'
            [PartSecMass] = InstrumentsMassDistribution(Fuselages,FuselageData,NoseFraction,StaCoords,Mass);
            
        case 'Avionics'
            [PartSecMass] = InstrumentsMassDistribution(Fuselages,FuselageData,NoseFraction,StaCoords,Mass);
        
        case 'Hydraulics'
            [PartSecMass] = HydraulicMassDistribution(WingData, StaCoords, Mass, SecLength);
        
        case 'Electrical'
            [PartSecMass] = Mass.*SecLength/sum(SecLength);
        case 'Paint'
            SurfArea = SecPerim.*SecLength;
            AreaMass = Mass/sum(SurfArea);
            PartSecMass = AreaMass.*SurfArea;
            
        case 'FlightControls'
            [PartSecMass] = FlightControlsMassDistribution(WingData, FuselageData, StaCoords, Mass, SecLength);
        case 'FuelSystem'
            
            [PartSecMass] = FuelMassDistribution(Wings,WingData,StaCoords,SecArea,SecLength,Mass);
            
        case 'AircoPressurizationAntiIce'
            MassonWing = 0.4*Mass;
            MassonFuse = 0.6*Mass;
            if any(ismember(PartNames,'FrontWing')==1)
                IDFront = strmatch('FrontWing',PartNames);
                IDRear = strmatch('RearWing',PartNames);
                [PartSecMassWingFront] = WingMassDistribution(Data, SecArea,SecLength, IDFront, MassonWing/2);
                [PartSecMassWingRear] = WingMassDistribution(Data, SecArea,SecLength, IDRear, MassonWing/2);
                PartSecMassWing = PartSecMassWingFront + PartSecMassWingRear;
            else
                ID = strmatch('MainWing',PartNames);
                [PartSecMassWing] = WingMassDistribution(Data, SecArea,SecLength, ID, MassonWing);
            end
            [PartSecMassFuse] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,MassonFuse);
            PartSecMass = PartSecMassWing+PartSecMassFuse;
            
        case 'Airconditioning'
            MassonWing = 0.2*Mass;
            MassonFuse = 0.8*Mass;
            if any(ismember(PartNames,'FrontWing')==1)
                IDFront = strmatch('FrontWing',PartNames);
                IDRear = strmatch('RearWing',PartNames);
                [PartSecMassWingFront] = WingMassDistribution(Data, SecArea,SecLength, IDFront, MassonWing/2);
                [PartSecMassWingRear] = WingMassDistribution(Data, SecArea,SecLength, IDRear, MassonWing/2);
                PartSecMassWing = PartSecMassWingFront + PartSecMassWingRear;
            else
                ID = strmatch('MainWing',PartNames);
                [PartSecMassWing] = WingMassDistribution(Data, SecArea,SecLength, ID, MassonWing);
            end
            [PartSecMassFuse] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,MassonFuse);
            PartSecMass = PartSecMassWing+PartSecMassFuse;
        
        case 'AntiIce'
            % Distributed over the length of the lifting surfaces
            [PartSecMass] = HydraulicMassDistribution(WingData, StaCoords, Mass, SecLength);
            
        case 'HandlingGear'
            [PartSecMass] = CabinSuppliesMassDistribution(Fuselages, FuselageData, StaCoords, Mass);
        
        case 'hybridElectWingCable'
            ID = strmatch('MainWing',PartNames);
            [PartSecMass] = WingMassDistribution(Data, SecArea,SecLength, ID, Mass);
        case 'hybridElectFuseCable'
            [PartSecMass] = hybridElectFuseCableMassDistribution(obj,Fuselages,FuselageData,StaCoords,Mass);

        otherwise
            PartSecMass = zeros(size(StaCoords,1),1);
            PointMass(end+1,1) = max(Mass*2,10^-6);
            PointMassCG(end+1,:) = cell2mat(Parts{i,3});
            PM=1;
            NCG(i,:) = cell2mat(Parts{i,3});
    end
    
    if PM ==0
        PCGX = (sum(StaCoords(:,1).*PartSecMass)+sum(StaCoords(:,1).*PartSecMass))/(2*sum(PartSecMass));
        PCGY = (sum(StaCoords(:,2).*PartSecMass)+sum(-StaCoords(:,2).*PartSecMass))/(2*sum(PartSecMass));
        PCGZ = (sum(StaCoords(:,3).*PartSecMass)+sum(StaCoords(:,3).*PartSecMass))/(2*sum(PartSecMass));

        NCG(i,:) = [PCGX, PCGY, PCGZ];
        if isnan(NCG(i,:))
             NCG(i,:) = [0,0,0];
        end
    end
    SecMass = SecMass+PartSecMass;
end


CGX = (sum(StaCoords(:,1).*SecMass)+sum(StaCoords(:,1).*SecMass)+sum(PointMassCG(:,1).*PointMass))/(2*sum(SecMass)+sum(PointMass));
CGY = (sum(StaCoords(:,2).*SecMass)+sum(-StaCoords(:,2).*SecMass)+sum(PointMassCG(:,2).*PointMass))/(2*sum(SecMass)+sum(PointMass));
CGZ = (sum(StaCoords(:,3).*SecMass)+sum(StaCoords(:,3).*SecMass)+sum(PointMassCG(:,3).*PointMass))/(2*sum(SecMass)+sum(PointMass));


h=obj.Controller.getFigure(55);
set(h,'Name','Weight Distribution');
title('Weight Distribution')
scatter3(StaCoords(:,1),StaCoords(:,2),StaCoords(:,3),SecMass+0.001)
hold on
scatter3(StaCoords(:,1),-StaCoords(:,2),StaCoords(:,3),SecMass+0.001)
scatter3(PointMassCG(:,1),PointMassCG(:,2),PointMassCG(:,3),PointMass)
scatter3(CGX,CGY,CGZ)
axis equal
hold off

% CGX = (sum(StaCoords(:,1).*SecMass)+sum(StaCoords(:,1).*SecMass)+sum(PointMassCG(:,1).*PointMass))/(2*sum(SecMass)+sum(PointMass));
% CGY = (sum(StaCoords(:,2).*SecMass)+sum(-StaCoords(:,2).*SecMass)+sum(PointMassCG(:,2).*PointMass))/(2*sum(SecMass)+sum(PointMass));
% CGZ = (sum(StaCoords(:,3).*SecMass)+sum(StaCoords(:,3).*SecMass)+sum(PointMassCG(:,3).*PointMass))/(2*sum(SecMass)+sum(PointMass));

% (CGX-LEMAC(1))/MAC

% obj.Results.OEM_CG = [CGX CGY CGZ];
% obj.Results.Parts = Parts;
% obj.Results.Loads.DistributedMass = SecMass;
% obj.Results.Loads.Sta = StaCoords;
% obj.Results.Loads.PointMass = PointMass;
% obj.Results.Loads.PointMassCG = PointMassCG;
% obj.Results.Loads.PartData = Data;
% obj.Results.NCG = NCG;
obj.Loads.DistributedMass = SecMass;
obj.Loads.Sta = StaCoords;
obj.Loads.PointMass = PointMass;
obj.Loads.PointMassCG = PointMassCG;
obj.Loads.PartData = Data;



% Replace the CGs of the different components with the new CGs calculated.
fields = fieldnames(Class2Parts);
count = 1;
for i = 1:length(fields)
    if ~isfield(Class2Parts.(fields{i}),'CG')

        substruct = Class2Parts.(fields{i});
        subfields = fieldnames(substruct);

        for j = 1:length(subfields)
            if isfield(substruct.(subfields{j}),'CG')
                Class2Parts.(fields{i}).(subfields{j}).CG = NCG(count,:);
                count = count+1;

            end

        end
    else
        Class2Parts.(fields{i}).CG = NCG(count,:);
        count = count+1;
    end
end


% obj.Results.Parts = Class2Parts;


%% Used for the WingGroupWeightResults for horizontal stability
% Outputs the weight and cg of the MainWing with the systems attached to it.
WingID = find(strcmp('MainWing',PartNames)==1);

WingMass = SecMass(Data(WingID,8):Data(WingID,9),1);
WingSta = StaCoords(Data(WingID,8):Data(WingID,9),:);

WingCGX = sum(WingMass.*WingSta(:,1))/sum(WingMass);
WingCGY = 0; % Assuming Symetrical wing
WingCGZ = sum(WingMass.*WingSta(:,3))/sum(WingMass);

WingGroupRes.Mass = 2*sum(WingMass);
WingGroupRes.CG = [WingCGX, WingCGY, WingCGZ];


end





function [Sta, Pts, Sec_Area,Sec_Perim] = PointDistribution(Part,NSta,Type)

switch Type
    case 'Wing'
        % Distributes Points along a wing section
        spanpos = Part.SectionPositions;
        Chords = Part.getChords;
        YPts = 0;
        for j = 1:length(Chords)-1
            y1 = linspace(spanpos(j),spanpos(j+1),ceil((spanpos(j+1)-spanpos(j))*NSta));
            YPts = [YPts, y1(2:end)];
        end

        YSta = mean([YPts(1:end-1);YPts(2:end)]);
        LEPts = zeros(NSta,3);
        TEPts = zeros(NSta,3);
        LESta = zeros(NSta-1,3);
        TESta = zeros(NSta-1,3);

        for l = 1:length(YPts)
            LEPts(l,:) = getPosOnLeadingEdge(Part,YPts(l));
            TEPts(l,:) = getPosOnTrailingEdge(Part,YPts(l));
        end

        for l = 1:length(YSta)
            LESta(l,:) = getPosOnLeadingEdge(Part,YSta(l));
            TESta(l,:) = getPosOnTrailingEdge(Part,YSta(l));
        end

        Pts = (LEPts+TEPts)/2;
        Sta = (LESta+TESta)/2;
        
        
        % Get coordinates
        [X,Y,Z] = Part.getGeometry; % Global        
        [X,Y,Z] = Geometry.rotate(X,Y,Z,-Part.Orientation);
        [X,Y,Z] = Geometry.translate(X,Y,Z,-Part.Position); % Local
        
        [StaR(:,1),StaR(:,2),StaR(:,3)] = Part.rotate(Sta(:,1),Sta(:,2),Sta(:,3),-Part.Orientation);
        [StaR(:,1),StaR(:,2),StaR(:,3)] = Part.translate(StaR(:,1),StaR(:,2),StaR(:,3),-Part.Position);
                
        p = [0;1;0];
        
        % Calculate Area of the sections
        N = size(StaR,1);
        Sec_Area = zeros(N,1);
        Sec_Perim = zeros(N,1);
        for  i = 1:N
            Points = intersectPlaneSurf(StaR(i,:), p, X, Y, Z);
            Sec_Area(i) = polyarea(Points(:,1),Points(:,3));
            Sec_Perim(i) = sum(sqrt(sum(diff(Points).^2,2)));
        end
         
    case 'Fuselage'
        % Create equally spaced Points along fuselage centerline
        XFuse = Part.CenterAirfoil(:,1)';
        ZUFuse = Part.CenterAirfoil(:,2)';
        ZLFuse = Part.CenterAirfoil(:,3)';
        XFusePts = linspace(min(XFuse),max(XFuse),NSta)';
        YFusePts = zeros(size(XFusePts));
        ZU = interp1(XFuse,ZUFuse,XFusePts);
        ZL = interp1(XFuse,ZLFuse,XFusePts);
        ZFusePts = ZL+((ZU-ZL)/2);

        XFuseSta = mean([XFusePts(1:end-1)';XFusePts(2:end)'])';
        YFuseSta = zeros(size(XFuseSta));
        ZFuseSta = mean([ZFusePts(1:end-1)';ZFusePts(2:end)'])';


        Pts = [XFusePts, YFusePts, ZFusePts];
        Sta = [XFuseSta, YFuseSta, ZFuseSta];
        
        [Xfuse, Yfuse, Zfuse] = Part.getGeometry;
        
        [StaT(:,1),StaT(:,2),StaT(:,3)] = Part.rotate(Sta(:,1),Sta(:,2),Sta(:,3),-Part.Orientation);
        [StaR(:,1),StaR(:,2),StaR(:,3)] = Part.translate(StaT(:,1),StaT(:,2),StaT(:,3),-Part.Position);
    
        N = size(StaR,1);
        Sec_Area = zeros(N,1);
        Sec_Perim = zeros(N,1);
        for i = 1:N
            CrossSec = intersectPlaneSurf([StaR(i,1),0,0], [1,0,0], Xfuse, Yfuse, Zfuse);
            k = convhull(CrossSec(:,2:3));
            CrossSec = CrossSec(k,:);

            Sec_Area(i) = polyarea(CrossSec(:,2),CrossSec(:,3));
            Sec_Perim(i) = sum(sqrt(sum(diff(CrossSec).^2,2)));
        end
end

end



function [Sec_Mass] = WingMassDistribution(Data, SecArea, SecLength, ID, Mass)

% if Data(ID,6) == 1
%     Mass = Mass/2;
% end

Scale = zeros(size(SecArea));
Scale(Data(ID,8):Data(ID,9),1) = 1;

Area = SecLength.*SecArea.*Scale;


AreaMass = Mass/sum(Area);
Sec_Mass = AreaMass.*Area;

end

function [Sec_Mass] = FuselageMassDistribution(Data, SecArea, SecLength, ID, Mass)

% if Data(ID,6) == 1
%     Mass = Mass/2;
% end

Scale = zeros(size(SecArea,1),1);
Scale(Data(ID,8):Data(ID,9),1) = 1;

Area = SecLength.*SecArea.*Scale;


AreaMass = Mass/sum(Area);
Sec_Mass = AreaMass.*Area;

end


function [Sec_Mass] = FuelMassDistribution(Wings,WingData,StaCoords,SecArea,SecLength,FuelMass)

Scale = zeros(size(StaCoords,1),1);

for k = 1:length(Wings)
    Wing = Wings{k};
    if Wing.FuelTank.HasTank == 1
        YSta = StaCoords(WingData(k,8):WingData(k,9),2);
        TankStart = find(YSta>=Wing.FuelTank.SpanPosition(1)*WingData(k,5));
        TankEnd = find(YSta>=Wing.FuelTank.SpanPosition(2)*WingData(k,5));
        
        Scale((TankStart:TankEnd)+(WingData(k,8)-1),1) = 1*Wing.FuelTank.Volume;
    end
end
Scale = Scale./sum(Scale);
SecVol = SecArea.*SecLength.*Scale;
VolMass = FuelMass/sum(SecVol);

Sec_Mass = VolMass.*SecVol;

end

function [Sec_Mass] = CabinSuppliesMassDistribution(Fuselages, FuselageData, StaCoords, Mass)

Sec_Mass = zeros(size(StaCoords,1),1);
count = 0;

for k = 1:length(Fuselages)
    Fuselage = Fuselages{k};
    Cabins = Fuselage.Cabins;
    XSta = StaCoords(FuselageData(k,8):FuselageData(k,9),1);
    for i = 1:length(Cabins)
        NG = length(Cabins{1,i}.PlotGL);
        for j = 1:NG
        XGalley = cell2mat(Cabins{1,i}.PlotGL{1,j}(1));
        Xmin = min(XGalley)+ Fuselage.Cabins{1, i}.Position(1,1);
        Xmax = max(XGalley)+ Fuselage.Cabins{1, i}.Position(1,1);
        Ind = find(XSta>Xmin & XSta<Xmax)+(FuselageData(k,8)-1);
        if isempty(Ind)
            
            [~, a] = min(abs(XSta-Xmin));
            [~, b] = min(abs(XSta-Xmax));
            if a == b
                Ind = a+(FuselageData(k,8)-1);
            else
                Ind = [a;b]+(FuselageData(k,8)-1);
            end
        end
            
        Sec_Mass(Ind) = Sec_Mass(Ind)+(ones(length(Ind),1)/length(Ind));

        end
        count = count+NG;
    end
end
AveGalMass = Mass/count;
Sec_Mass = Sec_Mass.*AveGalMass;
end

function [Sec_Mass] = InstrumentsMassDistribution(Fuselages,FuselageData,NoseFraction,StaCoords,Mass)

Sec_Mass = zeros(size(StaCoords,1),1);
Fuselage = Fuselages{1};
CockpitLength = NoseFraction*Fuselage.Length;

XSta = StaCoords(FuselageData(1,8):FuselageData(1,9),1);


Ind = find(XSta<=CockpitLength)+FuselageData(1,8);

Sec_Mass(Ind) = ones(length(Ind),1).*Mass/length(Ind);
end

function [Sec_Mass] = hybridElectFuseCableMassDistribution(obj,Fuselages,FuselageData,StaCoords,Mass)

Sec_Mass = zeros(size(StaCoords,1),1);
Fuselage = Fuselages{1};
UseLength = obj.Aircraft.findPart('MainWing').Position(1);

XSta = StaCoords(FuselageData(1,8):FuselageData(1,9),1);


Ind = find(XSta>=UseLength);

Sec_Mass(Ind) = ones(length(Ind),1).*Mass/length(Ind);
end


function [Sec_Mass] = FlightControlsMassDistribution(WingData, FuselageData, StaCoords, Mass, SecLength)

Scale = zeros(size(StaCoords,1),1);
XSta = StaCoords(FuselageData(1,8):FuselageData(1,9),1);
Apexs = [FuselageData(1,2); sort(WingData(:,2)+WingData(:,12)/2)];
NC = length(Apexs);
for i = 1:NC-1
    Id = find(XSta>= Apexs(i) & XSta<Apexs(i+1));
    Scale(Id+FuselageData(1,8)-1) = NC;
    NC = NC-1;
end

Scale(WingData(1,8):WingData(end,9),1) = 1;
Length = SecLength.*Scale;
MassLength = Mass/sum(Length);
Sec_Mass = Length.*MassLength;

end

function [Sec_Mass] = HydraulicMassDistribution(WingData, StaCoords, Mass, SecLength)

Scale = zeros(size(StaCoords,1),1);
Scale(WingData(1,8):WingData(end,9),1) = 1;
Length = SecLength.*Scale;
MassLength = Mass/sum(Length);
Sec_Mass = Length.*MassLength;

end


function [Sec_Mass] = FurnishingMassDistribution(Fuselages,FuselageData,StaCoords,PtsCoords,Furn_Mass)

CabinSecArea = zeros(size(StaCoords,1),1);
[N,~] = size(FuselageData);
for h = 1:N

Cabins = Fuselages{h}.Cabins;
XFusePts = PtsCoords(FuselageData(h,10):FuselageData(h,11),1);
for i = 1:length(Cabins)
    W = zeros(size(XFusePts));
    X = XFusePts;
    w = Cabins{1, i}.w;
    x = Cabins{1, i}.x + Cabins{1, i}.Position(1);
    
    IndStart = find(X<x(1));
    IndEnd = find(X>x(end));
    
    X(IndStart(end)) = x(1);
    X(IndEnd(1)) = x(end);

    
    W(IndStart(1:end-1)) = 0;
    W(IndStart(end)) = w(1);
    W((IndStart(end)+1):(IndEnd(1)-1))=interp1(x,w,X((IndStart(end)+1):(IndEnd(1)-1)),'linear');
    W(IndEnd(2:end)) = 0;
    W(IndEnd(1)) = w(end);
    
    
    Sec_Area = zeros(length(X)-1,1);
    for j = 1:length(X)-1
        Sec_Area(j) = (X(j+1)-X(j))*((W(j+1)+W(j))/2);
    end
    Sec_Area(IndStart(end)-1) = 0;
    Sec_Area(IndEnd(1))=0;
    
    CabinSecArea(FuselageData(h,8):FuselageData(h,9),1) = CabinSecArea(FuselageData(h,8):FuselageData(h,9),1)+Sec_Area;
end


AreaMass = Furn_Mass/sum(CabinSecArea);
Sec_Mass = AreaMass.*CabinSecArea;

end
end