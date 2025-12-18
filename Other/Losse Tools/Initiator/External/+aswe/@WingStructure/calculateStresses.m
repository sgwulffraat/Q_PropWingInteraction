function stresses = calculateStresses(self)

nModels = length(self.FemModels);
stresses = struct;

% Get results from FEM model
for mIdx = 1:nModels
    elResults = [self.FemModels(mIdx).Results.elements.global];
    elMoments = [elResults.moments]';
    sectionMoments = elMoments(1:2:end,:);
    elForces = [elResults.forces]';
    sectionForces = elForces(1:2:end,:);

    % Apply loads to sections
    beamSections = [self.Trunks.BeamSections];
    nSections = length(beamSections);
    nSectionsPerTrunk = arrayfun(@(t) length(t.BeamSections), self.Trunks);
    xAxes = vertcat(self.Trunks.BeamXAxes);
    yAxes = vertcat(self.Trunks.BeamYAxes);

    for idx = 1:nSections
        T = I3.Vector2dcm(xAxes(idx,:), yAxes(idx,:));
        beamSections(idx).Forces = (T*sectionForces(idx,:)')';
        beamSections(idx).Moments = (T*sectionMoments(idx,:)')';
        beamSections(idx).ForcesPosition = beamSections(idx).Centroid;
    end

    % Get results from sections and store in an struct
    boomStresses = arrayfun(@(section) section.BoomStresses,...
        beamSections, 'UniformOutput', false);
    wallStresses = arrayfun(@(section) section.WallStresses,...
        beamSections, 'UniformOutput', false);

    modelStresses = struct;
    currentTrunk = 1;
    n = 1;
    for idx = 1:nSections
        if idx > sum(nSectionsPerTrunk(1:currentTrunk))
            currentTrunk = currentTrunk + 1;
            n = 1;
        end
        nUpperBooms = size(self.Trunks(currentTrunk).UpperBoomAreas,2);
        nUpperSkins = size(self.Trunks(currentTrunk).UpperSkinThicknesses,2);
        nLowerSkins = size(self.Trunks(currentTrunk).LowerSkinThicknesses,2);
        modelStresses.trunk(currentTrunk).lowerBooms(n,:) = boomStresses{idx}(1:nUpperBooms);
        modelStresses.trunk(currentTrunk).upperBooms(n,:) = fliplr(boomStresses{idx}(nUpperBooms+1:end));
        modelStresses.trunk(currentTrunk).upperSkins(n,:) = fliplr(wallStresses{idx}(1:nLowerSkins));
        modelStresses.trunk(currentTrunk).lowerSkins(n,:) = wallStresses{idx}(end-nUpperSkins:end-1);
        modelStresses.trunk(currentTrunk).rearSpar(n,:) = wallStresses{idx}(nLowerSkins+1);
        modelStresses.trunk(currentTrunk).frontSpar(n,:) = wallStresses{idx}(end);
        n = n + 1;
    end
    
    caseName = matlab.lang.makeValidName(self.LoadCases(mIdx).name);
    stresses.(caseName) = modelStresses;
end
end
