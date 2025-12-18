function structure = CreateStructure(designVars,sizingData)

surfaces = aswe.WingSurface.empty;
surfaceNames = cell(1,length(sizingData.surface));
for idx = 1:length(sizingData.surface)
    surfaceNames{idx} = sizingData.surface(idx).name;
    nBeams = sizingData.surface(idx).nBeams;
    
    fuelStartEta = sizingData.surface(idx).fuelStartEta;
    fuelEndEta = sizingData.surface(idx).fuelEndEta;
    
    trunks = aswe.WingTrunk.empty;
    for jdx = 1:length(nBeams)
        if jdx == 1
            varIdx = 1:nBeams(1);
        else
            varIdx = varIdx(end)+(1:nBeams(jdx));
        end
        trunks(jdx) = aswe.WingTrunk('Sections', sizingData.surface(idx).sections(jdx:jdx+1),...
            'BoomDensity',sizingData.material.density,'SkinDensity',sizingData.material.density,...
            'UpperBoomAreas',designVars(idx).upperBooms(varIdx,:),...
            'LowerBoomAreas',designVars(idx).lowerBooms(varIdx,:),...
            'UpperSkinThicknesses',designVars(idx).upperSkins(varIdx,:),...
            'LowerSkinThicknesses',designVars(idx).lowerSkins(varIdx,:),...
            'FrontSparThickness',designVars(idx).frontSpar(varIdx,:),...
            'RearSparThickness',designVars(idx).rearSpar(varIdx,:));
    end
    surfaces(idx) = aswe.WingSurface('Trunks',trunks,...
        'FuelTankStartEta',fuelStartEta, 'FuelTankStopEta', fuelEndEta);
end

loadCases = struct.empty;
for idx = 1:length(sizingData.loadCases)
    loadFactor = sizingData.loadCases.loadFactor;
    loads = aswe.Load.empty;
    nLoads = 0;
    if isfield(sizingData.loadCases(idx),'aero')
        for jdx = 1:length(sizingData.loadCases(idx).aero)
            aero = sizingData.loadCases(idx).aero(jdx);
            aeroSurf = surfaces(ismember(surfaceNames,aero.surface));
            nLoads = nLoads + 1;
            loads(nLoads) = aswe.AeroLoad('Surface',aeroSurf,...
                'Eta',aero.eta, 'Lift',aero.lift, 'Drag',aero.drag,...
                'PitchMoment',aero.pitchMoment);
        end
    end
    if isfield(sizingData.loadCases(idx),'fuel')
        for jdx = 1:length(sizingData.loadCases(idx).fuel)
            fuel = sizingData.loadCases(idx).fuel(jdx);
            fuelSurf = surfaces(ismember(surfaceNames,fuel.surface));
            nLoads = nLoads + 1;
            loads(nLoads) = aswe.FuelLoad('Surface',fuelSurf,...
                'FuelMass',fuel.mass,'LoadFactor',-1*loadFactor);
        end
    end
    if isfield(sizingData.loadCases(idx),'discrete')
        for jdx = 1:length(sizingData.loadCases(idx).discrete)
            loadData = sizingData.loadCases(idx).discrete(jdx);
            appliedSurf = surfaces(ismember(surfaceNames,loadData.surface));
            nLoads = nLoads + 1;
            if isfield(loadData,'forces')
                forces = loadData.forces;
            else
                forces = [];
            end
            if isfield(loadData,'moments')
                moments = loadData.moments;
            else
                moments = [];
            end
            loads(nLoads) = aswe.DiscreteLoad('Surface',appliedSurf,...
                'Eta',loadData.eta,'Location',loadData.location,...
                'Forces',forces,'Moments',moments);
        end
    end
    for jdx = 1:length(surfaces)
        nLoads = nLoads + 1;
        loads(nLoads) = aswe.StructureLoad('Surface', surfaces(jdx),...
            'LoadFactor', -1*loadFactor);
    end
    
    loadCases(idx).name = sizingData.loadCases(idx).name;
    loadCases(idx).loads = loads;
end

structure = aswe.WingStructure('Surfaces',surfaces,'LoadCases',loadCases,...
    'BeamElasticModulus',sizingData.material.elasticModulus,...
    'BeamShearModulus',sizingData.material.shearModulus);

end
