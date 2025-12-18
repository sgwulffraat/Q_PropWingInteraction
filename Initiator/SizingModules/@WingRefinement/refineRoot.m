function refineRoot(obj,CLtotal)


%% Generated airfoil section (file) names

% Database directory set for initiator, do not change!
airfoilDir = ['.' filesep 'Data' filesep 'AirfoilDB' filesep];
genericSectionName = @(i) ['generatedRootAF_' num2str(i)];

%% Load wings
if strcmp(obj.Aircraft.Type,'Prandtl')
    CombinedWings = obj.Aircraft.findPart('MainWing',true);
    MainWings{1} = CombinedWings{1}.FrontWing;
    MainWings{2} = CombinedWings{1}.RearWing;
else
    MainWings = obj.Aircraft.findPart('MainWing',true);
end

for i=1:length(MainWings)
    
    %% New airfoil file
    
    genericFile = [airfoilDir genericSectionName(i) '.dat'];
    if exist(genericFile, 'file')
        delete(genericFile);
    end

    %% Import data for Root Design
    
    Wing = MainWings{i};
    wingCL = CLtotal/length(MainWings); % Same Cl for both wings in case of Prandtl plane
       
    %check for kink position
    if Wing.Kink > 0.5;
        warning('Kink position larger than outboard position. Wing Root Design results might not be valid.');
    end

    %% Perform wing root design scheme
    % Based on thesis of M.B. Sol

    [refinedRootAirfoil] = obj.wingRootDesign(Wing,wingCL);

    %% Write airfoil .dat file
    
    airfoilFile = strcat(airfoilDir,[genericSectionName(i) '.dat']);
    obj.writeAirfoil(refinedRootAirfoil,airfoilFile)

    %% Update Initiator objects

    oldSection = Wing.Sections(1);
    % New airfoil objects to renew source data
    newSection = Airfoil(obj.Controller,genericSectionName(i));
    newSection.TcRatio = oldSection.TcRatio;
    newSection.Twist = oldSection.Twist;
    newSection.Chord = oldSection.Chord;
    Wing.Sections(1) = newSection;

end

end

%(M.B. Sol, 2015)