function positionWing(obj)
%POSITIONWING Positions the main wing part

% Get reference lengths
[xRef,yRef,zRef,posRef] = obj.getReferenceDimensions;

% Get parts
Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');

xFraction = obj.ModuleInput.MainWingXPosition;

if ismember(obj.Aircraft.Type,{'Conventional','Bizjet','ThreeSurface'})
    % Set longitudinal wing location
    Wing.Position(1) = xRef * xFraction;
    
    % Set lateral wing location
    Wing.Position(2) = 0;
    
    % Set vertical wing location
    if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
        location = lower(obj.Aircraft.ConfigurationParameters.WingLocation);
    else
        obj.showMessage('WingLocation not set, assuming low wing!');
        location = 'low';
    end
    
    switch location
        case 'low'
            Wing.Position(3) = zRef/2 * obj.Controller.getSetting('LowWingPosition');
        case 'middle'
            Wing.Position(3) = zRef/2 * obj.Controller.getSetting('MiddleWingPosition');
        case 'high'
            Wing.Position(3) = zRef/2 * obj.Controller.getSetting('HighWingPosition');
        otherwise
            error(['Invalid wing location: ' location '. Valid options: Low, Mid, High. Please set in AC file>config parameters']);
    end

elseif strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    % Set longitudinal wing location
    Wing.Position(1) = xRef * xFraction;
        
    % Set lateral wing location
    Wing.Position(2) = obj.Controller.getSetting('MainWingYPosition') * Fuselage.Diameter/2;
        
    % Set vertical wing location
    if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
        location = lower(obj.Aircraft.ConfigurationParameters.WingLocation);
    else
        obj.showMessage('WingLocation not set, assuming mid wing!');
        location = 'mid';
    end
    
    FuseConfigRes = obj.Controller.getModuleResults('FuselageConfigurator');
    
    [~,idx] =  min(abs(FuseConfigRes.Sections.x0-Wing.Position(1)));
    dihedOffset = (Wing.Position(2)-Fuselage.Diameter/2)*tand(Wing.Dihedrals);
    
    switch location
        case 'low'
            Wing.Position(3) = FuseConfigRes.Sections.r2zcenter(idx) +  zRef/2 * obj.Controller.getSetting('LowWingPosition')+dihedOffset;
        case 'middle'
            Wing.Position(3) = FuseConfigRes.Sections.r2zcenter(idx) +  zRef/2 * obj.Controller.getSetting('MiddleWingPosition')+dihedOffset;
        case 'high'
            Wing.Position(3) = FuseConfigRes.Sections.r2zcenter(idx) +  zRef/2 * obj.Controller.getSetting('HighWingPosition')+dihedOffset;
        otherwise
            error(['Invalid wing location: ' location '. Valid options: Low, Mid, High. Please set in AC file>config parameters']);
    end

elseif strcmpi(obj.Aircraft.Type,'Prandtl')
    for i = 1:length(Wing)
        % Set longitudinal wing location
        Wing.Position(1) = xRef * xFraction;
        
        % Set lateral wing location
        Wing.Position(2) = 0;
        
        % Set vertical wing location
        if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
            location = lower(obj.Aircraft.ConfigurationParameters.WingLocation);
        else
            obj.showMessage('WingLocation not set, assuming low wing!');
            location = 'low';
        end
        switch location
            case 'low'
                Wing.Position(3) = zRef/2 * obj.Controller.getSetting('LowWingPosition');
            case 'middle'
                Wing.Position(3) = zRef/2 * obj.Controller.getSetting('MiddleWingPosition');
            case 'high'
                Wing.Position(3) = zRef/2 * obj.Controller.getSetting('HighWingPosition');
            otherwise
                error(['Invalid wing location: ' location '. Valid options: Low, Mid, High']);
        end
        
        if isnan(Wing.Position(3))
            error([location 'WingLocation not set in settings.xml']);
        end
        
        if isa(Wing,'BoxWing')
            
            position = obj.Controller.getSetting('RearWingPosition');
            
            switch lower(position)
                case 'verticaltail'
                    
                    difference = inf;
                    tol = 1e-3;
                    while difference > tol
                        % Place on top of vertical tail
                        TailParts = obj.Aircraft.findPart('VerticalTail',true);
                        if isempty(TailParts)
                            error('No vertical tail present in configuration!');
                        end

                        if length(TailParts) > 1
                            if TailParts{1}.Position(2) > 1
                                TailPart = TailParts{1};
                            else
                                TailPart = TailParts{2};
                            end
                        else
                            TailPart = TailParts{1};
                        end
                        
                        rearWingOffset = obj.Controller.getSetting('BoxWingWingDistanceOffset');

                        if length(TailParts) >= 2
                            allY = cellfun(@(p) p(2), cellfun(@(P) P.getPosOnLeadingEdge(1),TailParts,'UniformOutput',false));
                            tailYdistance = diff([min(allY) max(allY)]);
                            extraZ = tand(-Wing.RearWing.Dihedrals(1))*0.5*tailYdistance;
                        else
                            extraZ = 0;
                        end

                        tailTipPosition = TailPart.getPosOnLeadingEdge(1);
                        
                        previousDistance = Wing.WingDistance;
                        wingDistance = tailTipPosition.*[1 0 1] - Wing.Position + [0 0 1] * extraZ;
                        Wing.WingDistance = wingDistance + rearWingOffset;
                        Wing.RearWing.Location = TailPart.Name;

                        % Generate so positions are set to the front and rear wing
                        Wing.getGeometry;

                        % re-apply vertical tail sizing (since wing MAC is changed)
                        obj.estimateControlSurfaces;
                        obj.positionControlSurfaces;
                        
                        difference = norm(Wing.WingDistance - previousDistance);
                    end
                    
                case 'fuselage'
                    TailParts = obj.Aircraft.findPart('VerticalTail',true);
                    FusePart = obj.Aircraft.findPart('Fuselage');
                    if isempty(TailParts)
                        FusePart = obj.Aircraft.findPart('Fuselage');
                        [X,Y,Z] = FusePart.getGeometry;
                        apexX = FusePart.Length - Wing{i}.RearWing.RootChord;
                        [~,idx] = min(abs(X(1,:) - apexX));
                        [apexZ,idz] = max(Z(:,idx));
                        apexY = Y(idz,idx);
                        Wing.WingDistance = [apexX apexY apexZ] - Wing.Position;
                        Wing.RearWing.Location = FusePart.Name;
                    else
                        TailPart = TailParts{1};
                        tailRootPosition = TailPart.getPosOnLeadingEdge(0);
                        Wing.WingDistance = tailRootPosition.*[1 0 1] - Wing.Position;
                        Wing.RearWing.Location = FusePart.Name;
                    end
                otherwise
                    error('Unknown rearwing position');
            end
            
            if i==1 % In case of (front) main wing, pass wing root spars to Fuselage Configurator
                FuselagePart = obj.Aircraft.findPart('Fuselage');
                SparLocations = Wing.FrontWing.getSparLocations;
                Spars = SparLocations(1,:)*Wing.FrontWing.RootChord;
                FCinput.xFrontSparRoot = (Wing.Position(1) + Spars(1))/FuselagePart.Length;
                FCinput.WingBoxLength = abs(Spars(end)-Spars(1))/FuselagePart.Length;
                obj.Controller.writeModuleInput('FuselageConfigurator',FCinput);
            end
        elseif i==1 % In case of (front) main wing, pass wing root spars to Fuselage Configurator
            FuselagePart = obj.Aircraft.findPart('Fuselage');
            SparLocations = Wing.getSparLocations;
            Spars = SparLocations(1,:)*Wing.RootChord;
            FCinput.xFrontSparRoot = (Wing.Position(1) + Spars(1))/FuselagePart.Length;
            FCinput.WingBoxLength = abs(Spars(end)-Spars(1))/FuselagePart.Length;
            obj.Controller.writeModuleInput('FuselageConfigurator',FCinput);
        end
    end
    
end

% Compute wingbox carry-through structure
if strcmpi(Wing.Type,'BoxWing')
    wing = Wing.FrontWing;
else
    wing = Wing;
end
SparLocations = wing.getSparLocations;
SparRoot = SparLocations(1,:)*wing.RootChord;

% Write fractions to Fuselage Configurator
FCinput.xFrontSparRoot = (wing.Position(1) + SparRoot(1))/Fuselage.Length;
FCinput.WingBoxLength = abs(SparRoot(end)-SparRoot(1))/Fuselage.Length;
obj.Controller.writeModuleInput('FuselageConfigurator',FCinput);

end
