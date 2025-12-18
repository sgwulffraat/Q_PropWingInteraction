function run(obj)
%RUN Run method for the CPACSWriter

CPACSVersion = '3.0';

%% Get Module results

weightData = obj.Controller.getModuleResults('Class2WeightEstimation');

%% Get parts and create UIDs

AllFuselages = obj.Aircraft.findPart('Fuselage',true);
if ~isempty(AllFuselages)
    fuselageNames = cellfun(@(F) F.Name, AllFuselages, 'UniformOutput', false);
    fuselageUIDs = fuselageNames;
%     fuselageUIDs = arrayfun(@(i) ['fuselage_' num2str(i) '_uID'], 1:length(AllFuselages), 'UniformOutput', false);
end

AllWings = obj.Aircraft.findPart('AllWings',true);
if ~isempty(AllWings)
    % unpack boxwing
    Nwing = length(AllWings);
    removeList = zeros(1,Nwing);
    AdditionalParts = {};
    nTails = 0;
    for i = 1:Nwing
        if isa(AllWings{i},'BoxWing')
            [~,~,~,Components] = AllWings{i}.getGeometry;
            removeList(i) = 1;
            AdditionalParts = [AdditionalParts Components];
        end
        if strcmp(AllWings{i}.Type, 'VerticalTail')
            nTails = nTails + 1;
            if AllWings{i}.Position(2) < 0
                removeList(i) = 1;
            end
        end
    end
    AllWings = AllWings(~removeList);
    AllWings = [AdditionalParts AllWings];
    
    if ~obj.Controller.getSetting('CPACSWriteBoxWingConnector')
        AllWings = AllWings(cellfun(@(o) ~isa(o, 'Connector'), AllWings));
    end
    
    wingNames = cellfun(@(W) W.Name, AllWings, 'UniformOutput', false);
    wingUIDs = wingNames;
%     wingUIDs = arrayfun(@(i) ['wing_' num2str(i) '_uID'], 1:length(AllWings), 'UniformOutput', false);
end

AllEngines = obj.Aircraft.findPart('Engine',true);
if ~isempty(AllEngines)
    engineNames = cellfun(@(E) E.Name, AllEngines, 'UniformOutput', false);
    engineUIDs = engineNames;
%     engineUIDs = arrayfun(@(i) ['engine_' num2str(i) '_uID'], 1:length(AllEngines), 'UniformOutput', false);
end

AllGears = obj.Aircraft.findPart('LandingGear',true);
if ~isempty(AllGears)
    gearNames = cellfun(@(G) G.Name, AllGears, 'UniformOutput', false);
    gearUIDs = gearNames;
%     gearUIDs = arrayfun(@(i) ['gear_' num2str(i) '_uID'], 1:length(AllGears), 'UniformOutput', false);
end

% Save UIDs to data
obj.InternalData.AllNames = [fuselageNames wingNames engineNames gearNames];
obj.InternalData.AllUIDs = [fuselageUIDs wingUIDs engineUIDs gearUIDs];
obj.InternalData.AllParts = [AllFuselages AllWings AllEngines AllGears];

obj.InternalData.MainPartUID = obj.InternalData.AllUIDs{...
    ismember(obj.InternalData.AllNames,obj.Aircraft.MainPart)};

%% Open file and write header
global versionString;
h = tixiCreateDocument('cpacs');
obj.InternalData.CPACSHandle = h;

tixiAddCpacsHeader(h,obj.Aircraft.Name,['Aircraft Initiator ' versionString],'1.0','CPACS file written by the Initiator',CPACSVersion);
tixiCreateElement(h,'/cpacs','vehicles');
vehicleXPath = '/cpacs/vehicles';


%% Write engine data
tixiCreateElement(h, vehicleXPath, 'engines');
enginesXPath = [vehicleXPath '/engines'];

% ASSUMPTION: Assume 1 engine type 
engine = AllEngines{1};
tixiCreateElement(h, enginesXPath, 'engine');
tixiAddTextAttribute(h, [enginesXPath '/engine'], 'uID', 'Engine');
tixiCreateElement(h, [enginesXPath '/engine'], 'geometry');
tixiAddDoubleElement(h, [enginesXPath '/engine/geometry'], 'length', engine.Length, '%g');
tixiAddDoubleElement(h, [enginesXPath '/engine/geometry'], 'diameter', engine.Centerbody.Diameter, '%g');
tixiCreateElement(h, [enginesXPath '/engine/geometry'], 'fan');
tixiAddDoubleElement(h, [enginesXPath '/engine/geometry/fan'], 'outerRadius', engine.FanDiameter/2, '%g');
tixiCreateElement(h, [enginesXPath '/engine'], 'analysis');
tixiAddDoubleElement(h, [enginesXPath '/engine/analysis'], 'thrust00', engine.Thrust, '%g');
tixiAddDoubleElement(h, [enginesXPath '/engine/analysis'], 'bpr00', engine.BypassRatio, '%g');

%% Write aircraft data
tixiCreateElement(h,vehicleXPath,'aircraft');
aircraftXPath = [vehicleXPath '/aircraft'];
tixiCreateElement(h,aircraftXPath,'model');
modelXPath = '/cpacs/vehicles/aircraft/model';

[~,shortName,~] = fileparts(obj.Controller.XMLFile);

% uID
tixiAddTextAttribute(h,modelXPath,'uID',obj.Aircraft.Name);
% Name
tixiAddTextElement(h,modelXPath,'name',obj.Aircraft.Name);
% Description
tixiAddTextElement(h,modelXPath,'description',obj.Aircraft.Description);

% References
tixiCreateElement(h,modelXPath,'reference');
referenceXPath = [modelXPath '/reference'];
tixiAddDoubleElement(h,referenceXPath,'area',obj.Aircraft.Reference.Area,'%g');
tixiAddDoubleElement(h,referenceXPath,'length',obj.Aircraft.Reference.Chord,'%g');
if isfield(weightData.MissionCG,'Harmonic')
    CG = weightData.MissionCG.Harmonic(1,:);
else
    CG = [0 0 0];
end
obj.writeXYZVector(h,referenceXPath,'point',CG(1),CG(2),CG(3));

%% Fuselages

noseSectionN = obj.Controller.getSetting('CPACSFuselageNoseSections');
centerSectionN = obj.Controller.getSetting('CPACSFuselageCenterSections');
aftSectionN = obj.Controller.getSetting('CPACSFuselageAftSections');
noseCutoff = obj.Controller.getSetting('CPACSFuselageNoseCutoff');
aftCutoff = obj.Controller.getSetting('CPACSFuselageAftCutoff');

fuselageSections = struct.empty;

if ~isempty(AllFuselages)
    for i = 1:length(AllFuselages)
        fuselage = AllFuselages{i};
        
        [fX,fY,fZ] = fuselage.getGeometry;
        [fX,fY,fZ] = Geometry.translate(fX,fY,fZ,-fuselage.Position);
        [fX,fY,fZ] = Geometry.rotate(fX,fY,fZ,-fuselage.Orientation);
        
        noseStartX = 0;
        xCenter = fuselage.Surface.Center.getGeometry;
        centerStartX = xCenter(1,1);
        noseStartX = noseStartX + noseCutoff*(centerStartX - noseStartX);
        
        xAft = fuselage.Surface.Aft.getGeometry;
        aftStartX = xAft(1,1);
        aftEndX = xAft(1,end);
        aftEndX = aftEndX - aftCutoff*(aftEndX - aftStartX);
        
        cosdist = cosspace(0,2,noseSectionN*2-1);
        noseX = noseStartX + cosdist(1:noseSectionN)*(centerStartX-noseStartX);
        
        centerX = cosspace(centerStartX,aftStartX,centerSectionN+2);
        centerX = centerX(2:end-1);
        
        cosdist = cosspace(-1,1,aftSectionN*2-1);
        
        aftX = aftStartX + cosdist(aftSectionN:end)*(aftEndX-aftStartX);
        
        lengths = [noseX centerX aftX];
        
        N = length(lengths);
        
        [fuseXPath,fuseName,fuseUID] = obj.writePartHeader(fuselage,modelXPath);
        sectionUIDs = arrayfun(@(n) [fuseUID '_section' num2str(n)],1:N,'UniformOutput',false);
        elementUIDs = cellfun(@(id) [id '_element1'],sectionUIDs,'UniformOutput',false);
        tixiCreateElement(h,fuseXPath,'sections')
        
        % Sections
        for n = 1:N
            tixiCreateElementAtIndex(h,[fuseXPath '/sections'],'section',n);
            sectionXPath = [fuseXPath '/sections/section[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,sectionXPath,'uID',sectionUIDs{n});
            % name
            sectionName = [fuseName 'Section' num2str(n)];
            tixiAddTextElement(h,sectionXPath,'name',sectionName);
            % transformation
            obj.writePlacement(h,sectionXPath,'transformation',[0 0 0],[0 0 0],[1 1 1]);
            % section element
            tixiCreateElement(h,sectionXPath,'elements');
            tixiCreateElement(h,[sectionXPath '/elements'],'element');
            elementXPath = [sectionXPath '/elements/element'];
            % id
            tixiAddTextAttribute(h,elementXPath,'uID',elementUIDs{n});
            tixiAddTextElement(h,elementXPath,'name',sectionName);
            
            profileUID = ['Profile_' fuseName '_' num2str(n)];
            fuselageSections(end+1).UID = profileUID;
            fuselageSections(end).Name = ['Profile_' fuseName '_' num2str(n)];
            
            curve = intersectPlaneSurf([lengths(n) 0 0 ],[1 0 0],fX,fY,fZ);
            if curve(2,2) < 0
                curve = flipud(curve);
            end
            fuselageSections(end).X = zeros(size(curve(:,1)));
            fuselageSections(end).Y = curve(:,2);
            fuselageSections(end).Z = curve(:,3);
            scaling = 1;
            tixiAddTextElement(h,elementXPath,'profileUID',profileUID);
            obj.writePlacement(h,elementXPath,'transformation',[0 0 0],[0 0 0],ones(1,3)*scaling);
        end
        
        % Positionings
        positioningUIDs = arrayfun(@(n) [fuseUID '_positioning' num2str(n)],1:N,'UniformOutput',false);
        tixiCreateElement(h,fuseXPath,'positionings');
        
        for n = 1:N
            tixiCreateElementAtIndex(h,[fuseXPath '/positionings'],'positioning',n);
            positioningXPath = [fuseXPath '/positionings/positioning[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,positioningXPath,'uID',positioningUIDs{n});
            % name
            positioningName = [fuseName 'Positioning' num2str(n)];
            tixiAddTextElement(h,positioningXPath,'name',positioningName);
            % data
            tixiAddDoubleElement(h,positioningXPath,'length',lengths(n),'%g');
            tixiAddDoubleElement(h,positioningXPath,'sweepAngle',90,'%g');
            tixiAddDoubleElement(h,positioningXPath,'dihedralAngle',0,'%g');
            if n > 1
                tixiAddTextElement(h,positioningXPath,'fromSectionUID',sectionUIDs{1});
%             else
%                 tixiAddTextElement(h,positioningXPath,'fromSectionUID','None');
            end
            tixiAddTextElement(h,positioningXPath,'toSectionUID',sectionUIDs{n});
        end
        
        % Segments
        segmentUIDs = arrayfun(@(n) [fuseUID '_segment' num2str(n)],1:N,'UniformOutput',false);
        tixiCreateElement(h,fuseXPath,'segments');
        
        for n = 1:N-1
            tixiCreateElementAtIndex(h,[fuseXPath '/segments'],'segment',n);
            segmentXPath = [fuseXPath '/segments/segment[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,segmentXPath,'uID',segmentUIDs{n});
            % name
            segmentName = [fuseName 'Segment' num2str(n)];
            tixiAddTextElement(h,segmentXPath,'name',segmentName);
            % elements
            tixiAddTextElement(h,segmentXPath,'fromElementUID',elementUIDs{n});
            tixiAddTextElement(h,segmentXPath,'toElementUID',elementUIDs{n+1});
        end
    end
end

%% Wings

Airfoils = {};
AirfoilsUID = {};

if ~isempty(AllWings)
    for i = 1:length(AllWings)
        wing = AllWings{i};
        isMirror = isprop(wing,'Mirror') && wing.Mirror;
        
        [wX,wY,wZ] = wing.outerPoints;
        [wX,wY,wZ] = Geometry.translate(wX,wY,wZ,-wing.Position);
        [wX,wY,wZ] = Geometry.rotate(wX,wY,wZ,-wing.Orientation);
        
        if isMirror
            wX = fliplr(wX);
            wY = fliplr(wY);
            wZ = fliplr(wZ);
        end
        
        leX = wX(1,:);
        leY = wY(1,:);
        leZ = wZ(1,:);
        
        % chord lengths
        N = length(wing.Sections);
        chords = diff(wX);
        
        % Positionings
        [az,el, r] = cart2sph(diff(leY),diff(leZ),diff(leX));
        
        lengths = [0 r];
        sweeps = [0 rad2deg(el)];
        dihedrals = [0 rad2deg(az)];
        
        [wingXPath,wingName,wingUID] = obj.writePartHeader(wing,modelXPath);
        
        % nasty hack for v-tails
        if nTails == 2 && strcmp(wing.Type,'VerticalTail')
            tixiAddTextAttribute(h,wingXPath,'symmetry','x-z-plane');
            tixiUpdateTextElement(h,[wingXPath '/name'],'Fin');
        end
        
        sectionUIDs = arrayfun(@(n) [wingUID '_section' num2str(n)],1:N,'UniformOutput',false);
        elementUIDs = cellfun(@(id) [id '_element1'],sectionUIDs,'UniformOutput',false);
        tixiCreateElement(h,wingXPath,'sections')
        
        % Sections
        for n = 1:N
            tixiCreateElementAtIndex(h,[wingXPath '/sections'],'section',n);
            sectionXPath = [wingXPath '/sections/section[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,sectionXPath,'uID',sectionUIDs{n});
            % name
            sectionName = [wingName 'Section' num2str(n)];
            tixiAddTextElement(h,sectionXPath,'name',sectionName);
            % transformation
            obj.writePlacement(h,sectionXPath,'transformation',[0 0 0],[0 0 0],[1 1 1]);
            % section element
            tixiCreateElement(h,sectionXPath,'elements');
            tixiCreateElement(h,[sectionXPath '/elements'],'element');
            elementXPath = [sectionXPath '/elements/element'];
            % id
            tixiAddTextAttribute(h,elementXPath,'uID',elementUIDs{n});
            tixiAddTextElement(h,elementXPath,'name',sectionName);
            
            Airfoils{end+1} = wing.Sections(n);
            AirfoilsUID{end+1} = ['Profile_' wingName '_' num2str(n)];
            tixiAddTextElement(h,elementXPath,'airfoilUID',AirfoilsUID{end});
            orientation = [dihedrals(n) wing.Twists(n) 0];
            obj.writePlacement(h,elementXPath,'transformation',orientation,[0 0 0],ones(1,3)*chords(n));
        end
        
        if isMirror
            lengths = lengths*-1;
        end
        
        positioningUIDs = arrayfun(@(n) [wingUID '_positioning' num2str(n)],1:N,'UniformOutput',false);
        tixiCreateElement(h,wingXPath,'positionings');
        
        for n = 1:N
            tixiCreateElementAtIndex(h,[wingXPath '/positionings'],'positioning',n);
            positioningXPath = [wingXPath '/positionings/positioning[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,positioningXPath,'uID',positioningUIDs{n});
            % name
            positioningName = [wingName 'Positioning' num2str(n)];
            tixiAddTextElement(h,positioningXPath,'name',positioningName);
            % data
            tixiAddDoubleElement(h,positioningXPath,'length',lengths(n),'%g');
            tixiAddDoubleElement(h,positioningXPath,'sweepAngle',sweeps(n),'%g');
            tixiAddDoubleElement(h,positioningXPath,'dihedralAngle',dihedrals(n),'%g');
            if n > 1
                tixiAddTextElement(h,positioningXPath,'fromSectionUID',sectionUIDs{n-1});
%             else
%                 tixiAddTextElement(h,positioningXPath,'fromSectionUID','None');
            end
            tixiAddTextElement(h,positioningXPath,'toSectionUID',sectionUIDs{n});
        end
        
        % Segments
        segmentUIDs = arrayfun(@(n) [wingUID '_segment' num2str(n)],1:N,'UniformOutput',false);
        tixiCreateElement(h,wingXPath,'segments');
        
        for n = 1:N-1
            tixiCreateElementAtIndex(h,[wingXPath '/segments'],'segment',n);
            segmentXPath = [wingXPath '/segments/segment[' num2str(n) ']'];
            % id
            tixiAddTextAttribute(h,segmentXPath,'uID',segmentUIDs{n});
            % name
            segmentName = [wingName 'Segment' num2str(n)];
            tixiAddTextElement(h,segmentXPath,'name',segmentName);
            % elements
            tixiAddTextElement(h,segmentXPath,'fromElementUID',elementUIDs{n});
            tixiAddTextElement(h,segmentXPath,'toElementUID',elementUIDs{n+1});
        end
        
    end
end

%% Engines

for i = 1:length(AllEngines)
    engine = AllEngines{i};
    [engineXpath,~,~] = obj.writePartHeader(engine,modelXPath);
    tixiAddTextElement(h, engineXpath, 'engineUID', 'Engine');
end

if obj.Controller.getSetting('CPACSIncludeEngineSTEP')
    stepFile = 'engine.stp';

    tixiCreateElement(h, modelXPath, 'genericGeometryComponents');
    gcXPath = [modelXPath '/genericGeometryComponents'];
    copyfile(fullfile('Data',stepFile),'.');
    nEngines = 0;
    for i = 1:length(AllEngines)
        engine = AllEngines{i};
        if engine.Position(2) >= 0
            nEngines = nEngines + 1;
            % diameter of step file engine is 1.9040 m
            % length is 3.7980m
            xScale = engine.Length/3.7980;
            yzScale = engine.Diameter/1.9040;
            tixiCreateElementAtIndex(h,gcXPath,'genericGeometryComponent',nEngines);
            xpath = [gcXPath '/genericGeometryComponent[' num2str(nEngines) ']'];
            if engine.Position(2) ~= 0
                tixiAddTextAttribute(h,xpath,'symmetry','x-z-plane');
            else
                tixiAddTextAttribute(h,xpath,'symmetry','none');
            end
            parentUID = obj.getUID(engine.Location);
            parentObj = obj.InternalData.AllParts(strcmp(parentUID,obj.InternalData.AllUIDs));
            parentObj = parentObj{1};
            tixiAddTextAttribute(h,xpath,'uID',['Engine-geom-' num2str(nEngines)]);
            tixiAddTextElement(h,xpath,'parentUID',parentUID);
            tixiAddTextElement(h,xpath,'linkToFile',stepFile);
            tixiAddTextAttribute(h,[xpath '/linkToFile'],'format','Step');
            tixiCreateElement(h,xpath,'transformation');
            tXpath = [xpath '/transformation'];
            obj.writeXYZVector(h,tXpath,'scaling',xScale,yzScale,yzScale);
            obj.writeXYZVector(h,tXpath,'rotation',...
                engine.Orientation(1),engine.Orientation(2),engine.Orientation(3));
            position = engine.Position - parentObj.Position;
            obj.writeXYZVector(h,tXpath,'translation',...
                position(1),position(2),position(3));
            tixiAddTextAttribute(h,[tXpath '/translation'],'refType','absLocal');
        end
    end
end

%% Undercarriage

for i = 1:length(AllGears)
    gear = AllGears{i};
    [gearXPath,~,~] = obj.writePartHeader(gear,modelXPath);
    tixiCreateElement(h, gearXPath, 'global');
    tixiAddDoubleElement(h, [gearXPath '/global'], 'totalLength', gear.Length, '%g');
end



%% Write profiles

tixiCreateElement(h,vehicleXPath,'profiles');
profilesXPath = [vehicleXPath '/profiles'];

tixiCreateElement(h,profilesXPath,'wingAirfoils');
wingAirfoilsXPath = [profilesXPath '/wingAirfoils'];

tixiCreateElement(h,profilesXPath,'fuselageProfiles');
fuselageProfilesXPath = [profilesXPath '/fuselageProfiles'];

% Fuselage profiles
if ~isempty(fuselageSections)
    for i = 1:length(fuselageSections)
        tixiCreateElementAtIndex(h,fuselageProfilesXPath,'fuselageProfile',i);
        profileXPath = [fuselageProfilesXPath '/fuselageProfile[' num2str(i) ']'];
        tixiAddTextAttribute(h,profileXPath,'uID',fuselageSections(i).UID);
        tixiAddTextElement(h,profileXPath,'name',fuselageSections(i).UID);
        obj.writePointList(h,profileXPath,'pointList',fuselageSections(i).X,...
            fuselageSections(i).Y,fuselageSections(i).Z);
    end
end

% Wing airfoils
if ~isempty(Airfoils)
    for i = 1:length(Airfoils)
        uid = AirfoilsUID{i};
        afdata = removeDuplicatePoints(Airfoils{i}.SourceData, 1e-4);
        x = afdata(:,1);
        y = zeros(size(afdata,1),1);
        z = afdata(:,2);
        tixiCreateElementAtIndex(h,wingAirfoilsXPath,'wingAirfoil',i);
        airfoilXPath = [wingAirfoilsXPath '/wingAirfoil[' num2str(i) ']'];
        tixiAddTextAttribute(h,airfoilXPath,'uID',uid);
        tixiAddTextElement(h,airfoilXPath,'name',uid);
        obj.writePointList(h,airfoilXPath,'pointList',x,y,z);
    end
end

%% Write weight data

inertias = obj.Controller.getModuleResults('InertiaEstimation');

analysisXPath = [modelXPath '/analyses'];
tixiCreateElement(h, modelXPath, 'analyses');
massBreakdownXPath = [analysisXPath, '/massBreakdown'];
tixiCreateElement(h, analysisXPath, 'massBreakdown');
designMassesXPath = [massBreakdownXPath, '/designMasses'];
tixiCreateElement(h, massBreakdownXPath, 'designMasses');

% Design masses
mTOM = weightData.HarmonicMission.MTOM;
mZFM = weightData.HarmonicMission.ZFM;
mMLM = weightData.HarmonicMission.MLM;
mMRM = weightData.HarmonicMission.MRM;

mtomCG = weightData.TotalCGHarmonic;
zfmCG = weightData.ZFM_CG_Harmonic;

mPLM = weightData.HarmonicMission.PLM;
plmCG = (mTOM * mtomCG - mZFM * zfmCG) / mPLM;

mlmCG = interp1([mTOM;mZFM],[mtomCG;zfmCG],mMLM);
mrmCG = interp1([mTOM;mZFM],[mtomCG;zfmCG],mMRM,'linear','extrap');

mFM = weightData.FerryMission.FM;
fuelCG = weightData.Fuel_CG;

tixiCreateElement(h, massBreakdownXPath, 'payload');
writeMassDescription(h, [massBreakdownXPath '/payload'], mPLM, plmCG, []);

tixiCreateElement(h, massBreakdownXPath, 'fuel');
writeMassDescription(h, [massBreakdownXPath '/fuel'], mFM, fuelCG, []);

writeMassDescription(h, designMassesXPath, mTOM, mtomCG, inertias.MTOM, 'mTOM');
writeMassDescription(h, designMassesXPath, mZFM, zfmCG, inertias.ZFM, 'mZFM');
writeMassDescription(h, designMassesXPath, mMLM, mlmCG, [], 'mMLM');
writeMassDescription(h, designMassesXPath, mMRM, mrmCG, [], 'mMRM');

mOEM = weightData.OEM;
oemCG = weightData.OEM_CG;

oemXPath = [massBreakdownXPath '/mOEM'];
tixiCreateElement(h, massBreakdownXPath, 'mOEM');
writeMassDescription(h, oemXPath, mOEM, oemCG, inertias.OEM);

systems = weightData.Parts.Systems;

mOperatorItems = Class2WeightEstimation.sumStruct(weightData.Parts.OperationalItems);
if isfield(systems, 'HandlingGear')
    handlingMass = systems.HandlingGear.Mass;
    handlingCg = systems.HandlingGear.CG;
    systems = rmfield(systems, 'HandlingGear');
else
    handlingMass = 0;
    handlingCg = [0 0 0];
end
mOperatorItems.CG = (mOperatorItems.CG * mOperatorItems.Mass + handlingMass * handlingCg) / (mOperatorItems.Mass + handlingMass);
mOperatorItems.Mass = mOperatorItems.Mass + handlingMass;

tixiCreateElement(h, oemXPath, 'mOperatorItems');
writeMassDescription(h, [oemXPath '/mOperatorItems'], mOperatorItems.Mass, mOperatorItems.CG, []);

emXPath = [oemXPath '/mEM'];
tixiCreateElement(h, oemXPath, 'mEM');

structureXPath = [emXPath '/mStructure'];
tixiCreateElement(h, emXPath, 'mStructure');

function writePartMasses(parts, xpath, elName, uids, names)
    totalMass = 0;
    totalCG = [0 0 0];
    for idx = 1:length(parts)
        cWing = parts{idx};
        cName = removeSpaces(cWing.Name);
        cMass = weightData.Parts.(cName).Mass;
        cCG = weightData.Parts.(cName).CG;
        totalCG = (totalCG * totalMass + cCG * cMass) / (totalMass + cMass);
        totalMass = totalMass + cMass;
        tixiCreateElementAtIndex(h, xpath, elName, idx);
        cXpath = [xpath '/' elName '[' num2str(idx) ']'];
        writeMassDescriptionWithUID(h, cXpath, cMass, cCG, [], uids{idx}, names{idx});
    end
    writeMassDescription(h, xpath, totalMass, totalCG, []); 
end

% Wings
wingStrucXPath = [structureXPath '/mWingsStructure'];
tixiCreateElement(h, structureXPath, 'mWingsStructure');

writePartMasses(AllWings, wingStrucXPath, 'mWingStructure', wingUIDs, wingNames);

% Fuselage
fuseStrucXPath = [structureXPath '/mFuselagesStructure'];
tixiCreateElement(h, structureXPath, 'mFuselagesStructure');

writePartMasses(AllFuselages, fuseStrucXPath, 'mFuselageStructure', fuselageUIDs, fuselageNames);

% Undercarriage
gearStrucXPath = [structureXPath '/mLandingGears'];
tixiCreateElement(h, structureXPath, 'mLandingGears');
mainGearIdx = cellfun(@(G) strcmp(G.Type, 'MainGear'), AllGears);
noseGearIdx = cellfun(@(G) strcmp(G.Type, 'NoseGear'), AllGears);

tixiCreateElement(h, gearStrucXPath, 'mMainGears');
writePartMasses(AllGears(mainGearIdx), [gearStrucXPath '/mMainGears'], 'mMainGear', gearUIDs(mainGearIdx), gearNames(mainGearIdx));
tixiCreateElement(h, gearStrucXPath, 'mNoseGears');
writePartMasses(AllGears(noseGearIdx), [gearStrucXPath '/mNoseGears'], 'mNoseGear', gearUIDs(noseGearIdx), gearNames(noseGearIdx));

dryEnginesMass = 0;
dryEnginesCG = [0 0 0];
engineControlMass = 0;
engineControlCG = [0 0 0];
engineNacelleMass = 0;
engineNacelleCG = [0 0 0];

for i = 1:length(engineNames)
    engineMassData = weightData.Parts.(removeSpaces(engineNames{i}));
    
    dryEnginesCG = (dryEnginesCG * dryEnginesMass + ...
        engineMassData.DryEngineMass.Mass * engineMassData.DryEngineMass.CG) / ...
        (engineMassData.DryEngineMass.Mass + dryEnginesMass);
    dryEnginesMass = dryEnginesMass + engineMassData.DryEngineMass.Mass;
    
    engineControlCG = (engineControlCG * engineControlMass + ...
        engineMassData.PropulsionSystem.Mass * engineMassData.PropulsionSystem.CG) / ...
        (engineMassData.PropulsionSystem.Mass + engineControlMass);
    engineControlMass = engineControlMass + engineMassData.PropulsionSystem.Mass;
    
    engineNacelleCG = (engineNacelleCG * engineNacelleMass + ...
        engineMassData.Nacelle.Mass * engineMassData.Nacelle.CG) / ...
        (engineMassData.Nacelle.Mass + engineNacelleMass);
    engineNacelleMass = engineNacelleMass + engineMassData.Nacelle.Mass;
end

equippedEnginesMass = dryEnginesMass + engineNacelleMass;
equippedEnginesCG = (dryEnginesCG * dryEnginesMass + engineNacelleCG * engineNacelleMass) ...
    / equippedEnginesMass;

powerUnitsMass = equippedEnginesMass + engineControlMass;
powerUnitsCG = equippedEnginesMass * equippedEnginesCG + engineControlMass * engineControlCG ...
    / powerUnitsMass;

powerXPath = [emXPath '/mPowerUnits'];
tixiCreateElement(h, emXPath, 'mPowerUnits');
writeMassDescription(h, powerXPath, powerUnitsMass, powerUnitsCG);

tixiCreateElement(h, powerXPath, 'mEquippedEngines');
writeMassDescription(h, [powerXPath '/mEquippedEngines'], equippedEnginesMass, equippedEnginesCG);

tixiCreateElement(h, powerXPath, 'mEngineControl');
writeMassDescription(h, [powerXPath '/mEngineControl'], engineControlMass, engineControlCG);

tixiCreateElement(h, powerXPath, 'mFuelSystem');
writeMassDescription(h, [powerXPath '/mFuelSystem'], systems.FuelSystem.Mass, systems.FuelSystem.CG);
systems = rmfield(systems, 'FuelSystem');

systemsXPath = [emXPath '/mSystems'];
tixiCreateElement(h, emXPath, 'mSystems');

function addSystem(name, cpacsName)
    tixiCreateElement(h, systemsXPath, cpacsName);
    writeMassDescription(h, [systemsXPath '/' cpacsName], systems.(name).Mass, systems.(name).CG);
    systems = rmfield(systems, name);
end

addSystem('APU', 'mAuxillaryPowerUnit');
addSystem('FlightControls', 'mFlightControls');
addSystem('Instrumentation', 'mInstrumentPanel');
% addSystem('Avionics', 'mAutomaticFlightSystem');
% addSystem('Airconditioning', 'mAirConditioning');
% addSystem('AntiIce', 'mDeIcing');
addSystem('Hydraulics', 'mHydraulicDistribution');
addSystem('Electrical', 'mElectricalDistribution');

tixiCreateElement(h, emXPath, 'mFurnishing');
writeMassDescription(h, [emXPath '/mFurnishing'], weightData.Parts.Furnishing.Mass, weightData.Parts.Furnishing.CG, []);


%% Write aero data
aeroXPath = [analysisXPath, '/aeroPerformanceMap'];
tixiCreateElement(h, analysisXPath, 'aeroPerformanceMap');

avlResults = obj.Controller.getModuleResults('AVLVLM');
names = fieldnames(avlResults.DesignCruise);

for i = 1:length(names)

    aeroData = avlResults.DesignCruise.(names{i});
    atm = Atmosphere(obj.Aircraft.Requirements.Altitude);

    re(i) = atm.Density * aeroData.Reference.Airspeed * aeroData.Reference.Chord / atm.DynamicViscosity;
    mach(i) = aeroData.Reference.Airspeed / atm.SpeedOfSound;
    beta(i) = aeroData.Beta;
    alpha(i) = aeroData.Alpha;
    CD(i) = aeroData.CD;
    CL(i) = aeroData.CL;
    Cm(i) = aeroData.Cm;
    
    CYp(i) = aeroData.Derivatives.CYp;
    CYq(i) = aeroData.Derivatives.CYq;
    CYr(i) = aeroData.Derivatives.CYr;
    CLp(i) = aeroData.Derivatives.CLp;
    CLq(i) = aeroData.Derivatives.CLq;
    CLr(i) = aeroData.Derivatives.CLr;
    Clp(i) = aeroData.Derivatives.Clp;
    Clq(i) = aeroData.Derivatives.Clq;
    Clr(i) = aeroData.Derivatives.Clr;
    Cmp(i) = aeroData.Derivatives.Cmp;
    Cmq(i) = aeroData.Derivatives.Cmq;
    Cmr(i) = aeroData.Derivatives.Cmr;
    Cnp(i) = aeroData.Derivatives.Cnp;
    Cnq(i) = aeroData.Derivatives.Cnq;
    Cnr(i) = aeroData.Derivatives.Cnr;
    
    deflection(i) = aeroData.Trim.elevator;
    CDe(i) = aeroData.Derivatives.CDelevator;
    CYe(i) = aeroData.Derivatives.CYelevator;
    CLe(i) = aeroData.Derivatives.CLelevator;
    Cle(i) = aeroData.Derivatives.Clelevator;
    Cme(i) = aeroData.Derivatives.Cmelevator;
    Cne(i) = aeroData.Derivatives.Cnelevator;
end
tixiAddFloatVector(h, aeroXPath, 'machNumber', mach,'%g');
tixiAddFloatVector(h, aeroXPath, 'reynoldsNumber', re,'%g');

tixiAddFloatVector(h, aeroXPath, 'angleOfYaw', beta,'%g');
tixiAddFloatVector(h, aeroXPath, 'angleOfAttack', alpha,'%g');

tixiAddFloatVector(h, aeroXPath, 'cfx', CD,'%g');
tixiAddFloatVector(h, aeroXPath, 'cfz', CL,'%g');
tixiAddFloatVector(h, aeroXPath, 'cmy', Cm,'%g');

tixiCreateElement(h, aeroXPath, 'dampingDerivatives');
tixiCreateElement(h, [aeroXPath '/dampingDerivatives'], 'positiveRates');
derivXPath = [aeroXPath '/dampingDerivatives/positiveRates'];

tixiAddFloatVector(h, derivXPath, 'dcfydpstar', CYp,'%g');
tixiAddFloatVector(h, derivXPath, 'dcfydqstar', CYq,'%g');
tixiAddFloatVector(h, derivXPath, 'dcfydrstar', CYr,'%g');

tixiAddFloatVector(h, derivXPath, 'dcfzdpstar', CLp,'%g');
tixiAddFloatVector(h, derivXPath, 'dcfzdqstar', CLq,'%g');
tixiAddFloatVector(h, derivXPath, 'dcfzdrstar', CLr,'%g');

tixiAddFloatVector(h, derivXPath, 'dcmxdpstar', Clp,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmxdqstar', Clq,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmxdrstar', Clr,'%g');

tixiAddFloatVector(h, derivXPath, 'dcmydpstar', Cmp,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmydqstar', Cmq,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmydrstar', Cmr,'%g');

tixiAddFloatVector(h, derivXPath, 'dcmzdpstar', Cnp,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmzdqstar', Cnq,'%g');
tixiAddFloatVector(h, derivXPath, 'dcmzdrstar', Cnr,'%g');

tixiCreateElement(h, aeroXPath, 'controlSurfaces');
tixiCreateElement(h, [aeroXPath '/controlSurfaces'], 'controlSurface');
ctrlXPath = [aeroXPath '/controlSurfaces/controlSurface'];

tixiAddFloatVector(h, ctrlXPath, 'relDeflection', deflection,'%g');

tixiAddFloatVector(h, ctrlXPath, 'dcfx', CDe,'%g');
tixiAddFloatVector(h, ctrlXPath, 'dcfy', CYe,'%g');
tixiAddFloatVector(h, ctrlXPath, 'dcfz', CLe,'%g');

tixiAddFloatVector(h, ctrlXPath, 'dcmx', Cle,'%g');
tixiAddFloatVector(h, ctrlXPath, 'dcmy', Cme,'%g');
tixiAddFloatVector(h, ctrlXPath, 'dcmz', Cne,'%g');

%% Patch CPACS file with control surfaces (For BoxWing)

    function leDevicesXPath = createLeDevicesElement(wingXPath)
        % create silly CPACS destination for LE devices
        tixiCreateElement(h, wingXPath, 'componentSegments');
        tixiCreateElement(h, [wingXPath '/componentSegments'], 'componentSegment');
        tixiCreateElement(h, [wingXPath '/componentSegments/componentSegment'], 'controlSurfaces');
        tixiCreateElement(h, [wingXPath '/componentSegments/componentSegment/controlSurfaces'], 'trailingEdgeDevices');
        leDevicesXPath = [wingXPath '/componentSegments/componentSegment/controlSurfaces/trailingEdgeDevices'];
    end

    function addLeDevice(xpath, name, uid, parentUID, startEta, stopEta, xsi)
        idx = tixiGetNumberOfChilds(h, xpath)+1;
        tixiCreateElementAtIndex(h, xpath, 'trailingEdgeDevice', idx);
        devXpath = [xpath '/trailingEdgeDevice[' num2str(idx) ']'];
        tixiAddTextAttribute(h, devXpath, 'uID', uid);
        tixiAddTextElement(h, devXpath, 'name', name);
        tixiAddTextElement(h, devXpath, 'parentUID', parentUID);
        tixiCreateElement(h, devXpath, 'outerShape');
        osXpath = [devXpath '/outerShape'];
        
        tixiCreateElement(h, osXpath, 'innerBorder');
        ibXpath = [osXpath '/innerBorder'];
        tixiAddDoubleElement(h, ibXpath, 'etaLE', startEta, '%g');
        tixiAddDoubleElement(h, ibXpath, 'xsiLE', xsi, '%g');
        
        tixiCreateElement(h, osXpath, 'outerBorder');
        obXpath = [osXpath '/outerBorder'];
        tixiAddDoubleElement(h, obXpath, 'etaLE', stopEta, '%g');
        tixiAddDoubleElement(h, obXpath, 'xsiLE', xsi, '%g');
        
        tixiCreateElement(h, devXpath, 'path');
        pathXpath = [devXpath '/path'];
        tixiCreateElement(h, pathXpath, 'innerHingePoint');
        ihXpath = [pathXpath '/innerHingePoint'];
        tixiAddDoubleElement(h, ihXpath, 'hingeXsi', xsi, '%g');
        tixiAddDoubleElement(h, ihXpath, 'hingeRelHeight', 0.5, '%g');
        
        tixiCreateElement(h, pathXpath, 'outerHingePoint');
        ohXpath = [pathXpath '/outerHingePoint'];
        tixiAddDoubleElement(h, ohXpath, 'hingeXsi', xsi, '%g');
        tixiAddDoubleElement(h, ohXpath, 'hingeRelHeight', 0.5, '%g');
    end


if strcmp(obj.Controller.Aircraft.Type, 'Prandtl')
    
    separation = 0.03;
    csSpan = 0.15;
    inboardChord = 0.3;
    outboardChord = 0.25;
    rudderSpan = 0.8;
    rudderChord = 0.25;
    
    % names for control surfaces 2 front, 2 back and 1 rudder
    csNames = {'Fwd inboard CS', 'Fwd outboard CS', 'Aft inboard CS', 'Aft outboard CS', 'Fin CS'};
    csUIDs = arrayfun(@(i) ['cs_' num2str(i) '_uID'], 1:length(csNames), 'UniformOutput', false);
    
    csSpans = [repmat(csSpan, 1, 4) rudderSpan];
    csChords = 1-[inboardChord outboardChord inboardChord outboardChord rudderChord];
    csStart = [separation 1-separation-csSpan separation 1-separation-csSpan (1-rudderSpan)/2];
    csEnd = csStart + csSpans;
    
    % Front wing
    tags = {'FrontWing', 'RearWing', 'Fin'};
    nSurf = [2 2 1];
    
    n = 0;
    for i = 1:length(tags)
        wIdx = find(contains(wingNames, tags{i}));
        wingXPath = [modelXPath '/wings/wing[' num2str(wIdx) ']'];
        wingUID = wingUIDs{wIdx};
        leDevicesXPath = createLeDevicesElement(wingXPath);
        for j = 1:nSurf(i)
            n = n + 1;
            addLeDevice(leDevicesXPath, csNames{n}, csUIDs{n}, wingUID, csStart(n), csEnd(n), csChords(n));
        end
    end 
end

%% Write takeoff and cruise thrust (Parsifal)


tixiCreateElement(h,'/cpacs','toolspecific');
tixiCreateElement(h,'/cpacs/toolspecific','initiator');
toolXPath = '/cpacs/toolspecific/initiator';

nEngines = length(AllEngines);
res = obj.Controller.getModuleResults('MissionAnalysis');
tixiAddDoubleElement(h, toolXPath, 'takeoffThrust', ...
    res.InputMissions{1}.Thrust.Takeoff/nEngines, '%g');
tixiAddDoubleElement(h, toolXPath, 'cruiseThrust', ...
    res.InputMissions{1}.Thrust.CruiseStart/nEngines, '%g');

%% Save & Close
cpacsFile = [shortName '-CPACS.xml'];
tixiSaveDocument(h,cpacsFile);
tixiCloseDocument(h);

obj.showMessage([cpacsFile ' written!']);

% clear internal data
obj.InternalData = struct;

run@WorkflowModule(obj);

end


function out = removeDuplicatePoints(afdata, tol)

mask = true(size(afdata, 1),1);
for i = 2:size(afdata, 1)
    idx = i-1;
    while ~mask(idx)
        idx = idx-1;
    end
    if afdata(i,1) > afdata(idx,1) && afdata(i,1)-tol < afdata(idx,1)
        mask(i) = false;
    elseif afdata(i,1) <= afdata(idx,1) && afdata(i,1)+tol > afdata(idx,1)
        mask(i) = false;        
    end
end

out = afdata(mask,:);

end


function mPath = writeMassDescription(handle, xpath, mass, location, inertia, descName)

if nargin == 6
    name = descName;
else
    name = 'massDescription';
end

mPath = [xpath '/' name];

if tixiCheckElement(handle, mPath)
    tixiRemoveElement(handle, mPath);
end

tixiCreateElement(handle, xpath, name);
tixiAddDoubleElement(handle, mPath, 'mass', mass, '%g');
CPACSWriter.writeXYZVector(handle, mPath, 'location', location(1), location(2), location(3));

if nargin >=5 && ~isempty(inertia)
    tixiCreateElement(handle, mPath, 'massInertia');
    names = {'Jxx','Jyy','Jzz','Jxy','Jyz','Jxz'};
    values = [diag(inertia);diag(inertia,1);diag(inertia,2)];
    for idx = 1:numel(names)
        tixiAddDoubleElement(handle,[mPath '/massInertia'], names{idx}, values(idx), '%g');
    end
end

end

function writeMassDescriptionWithUID(handle, xpath, mass, location, inertia, uid, name)

mPath = writeMassDescription(handle, xpath, mass, location, inertia);
tixiAddTextElement(handle, mPath, 'parentUID', uid);
tixiAddTextElement(handle, mPath, 'name', name);

end
