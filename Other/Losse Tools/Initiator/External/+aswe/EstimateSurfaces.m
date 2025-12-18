function [results, params] = EstimateSurfaces(surfaces,loadCases,mtom,mlm,varargin)

options.ShowPlots = false;
options.WingBoxCorrection = 1.0;

options = I3.ProcessArguments(options,varargin{:});

optionsArray = I3.Options2cell(options);
sizingData = aswe.CreateWingSizingData(surfaces,loadCases,optionsArray{:});

[structure, params] = aswe.WingBoxSizing(sizingData, optionsArray{:});

basicMasses = [structure.Surfaces.Mass];

breakdown = aswe.MassCorrections(basicMasses, mtom, mlm, surfaces,...
    'WingBoxCorrection', options.WingBoxCorrection);

for idx = 1:length(surfaces)
    name = matlab.lang.makeValidName(surfaces(idx).name);
    totalMass = sum(cellfun(@(f) breakdown(idx).(f), fieldnames(breakdown(idx))));
    inertiaScaling = totalMass/breakdown(idx).wingBox;
    
    results.(name).breakdown = breakdown(idx);
    results.(name).mass = totalMass;
    
    surfaceCG = structure.Surfaces(idx).CG;
    surfaceInertia = structure.Surfaces(idx).Inertias * inertiaScaling;
    
    if surfaces(idx).symmetric
        distance = surfaceCG(2);
        surfaceCG = [surfaceCG(1) 0 surfaceCG(3)];
        t = createTranslation3d(0, -distance, 0);
        inertia = I3.TransformInertia(surfaceInertia, totalMass, t);
        symmInertia = inertia;
        yi = logical([0 1 0;1 0 1;0 1 0]);
        symmInertia(yi) = -symmInertia(yi);
        surfaceInertia = inertia + symmInertia;
    end
    
    results.(name).cg = surfaceCG;
    results.(name).inertias = surfaceInertia;
end

if options.ShowPlots
    % FEM model
    for idx = 1:length(structure.FemModels)
        fig = figure;
        ax = axes('Parent',fig);
        structure.FemModels(idx).plot('Axis',ax,'PlotType','deformations');
        xlabel(ax, 'x');
        ylabel(ax, 'y');
        zlabel(ax ,'z');
        ax.View = [-120 30];
        axis(ax, 'equal');
    end
    
    % boom areas
    allAreas = [vertcat(structure.Trunks.LowerBoomAreas) ...
        vertcat(structure.Trunks.UpperBoomAreas)];
    lineScaling = 10/max(allAreas(:));
    
    stresses = structure.Stresses;
    cases = fieldnames(stresses);
    for idx = 1:length(cases)
        caseStesses = stresses.(cases{idx});
        allStresses = [vertcat(caseStesses.trunk.lowerBooms) ...
            vertcat(caseStesses.trunk.upperBooms)];
        minStress = min(abs(allStresses(:)));
        maxStress = max(abs(allStresses(:)));

        colors = parula;
        colorStresses = linspace(minStress,maxStress,size(colors,1))';

        fig = figure;
        ax = axes('Parent',fig);

        for iTrunk = 1:length(structure.Trunks)
            trunk = structure.Trunks(iTrunk);
            boomAreas = [trunk.LowerBoomAreas fliplr(trunk.UpperBoomAreas)];
            boomStresses = [caseStesses.trunk(iTrunk).lowerBooms ...
                caseStesses.trunk(iTrunk).upperBooms];
            nSections = size(boomAreas,1);
            boomPnts = [trunk.WingboxPoints.Positioned];
            for iBoom = 1:size(boomAreas,2)
                boomLocs = interp1([0;1],[boomPnts(1).Location(iBoom,:);...
                    boomPnts(2).Location(iBoom,:)],linspace(0,1,nSections+1));
                for iSection = 1:nSections
                    locs = boomLocs(iSection:iSection+1,:);
                    stress = abs(boomStresses(iSection,iBoom));
                    line(ax,locs(:,1),locs(:,2),locs(:,3),...
                        'LineWidth',lineScaling*boomAreas(iSection,iBoom),...
                        'Color',interp1(colorStresses,colors,stress));
                end
            end
        end
        xlabel(ax, 'x');
        ylabel(ax, 'y');
        zlabel(ax ,'z');
        ax.View = [-120 30];
        axis(ax, 'equal');
    end
end

end
