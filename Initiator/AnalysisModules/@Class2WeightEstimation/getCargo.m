function [results] = getCargo(obj,FixedType)
%CARGO Determine which container will fit best. If no container fits, find the
% most optimal height for the bulk cargo floor

    CargobayMargin              = obj.Controller.getSetting('CargobayMargin');
    FreightPackingEfficiency    = obj.Controller.getSetting('FreightPackingEfficiency');
    FCresults                   = obj.Controller.getModuleResults('FuselageConfigurator');
    CabinCutoff                 = 1-FCresults.FuselageFractions(end);
    FreightFraction             = obj.Controller.getSetting('DefaultFreightFraction');

    FuselagePart = obj.Aircraft.findPart('Fuselage');
    FuselagePart.getGeometry;
    Sections	= FuselagePart.Sections;
    FloorOffset = FuselagePart.FloorOffset(1);

    afc = continuousAirfoil(FuselagePart.CenterAirfoil);

    % Check for Freight configuration setting
    Build_Freight_Bay = false;
    if isfield(obj.Aircraft.ConfigurationParameters,'Freight')
        if obj.Aircraft.ConfigurationParameters.Freight
            Build_Freight_Bay = true;
        end
    end


    %% Cargo floor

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

    Bulk = Cargo('Bulk',obj.Controller);
    Bulk.Type = 'Bulk';
    Bulk.ULDType = 'Bulk';

    try
        Total = GeometryEstimation.sumMassesCG(obj.Aircraft.Parts,{'Enginecontrols', 'Starter', 'Nacelle'});
        XCG   = Total.CG(1);
    catch
        XCG = mean(Sections.x0);
    end


    % Bulk should always be last!
    ContainerTypes = {LD2,LD3,LD345,LD9,Bulk};

    BaysContainer = cell(1,length(ContainerTypes));
    NumContainers = zeros(1,length(ContainerTypes));
    MassCargo = zeros(1,length(ContainerTypes));
    VolumeCargo = zeros(1,length(ContainerTypes));

    % Determine the useable cargo volume for each type of container
    for k = 1:length(ContainerTypes)
        % assign container type as current container type
        CurrentCargoType = ContainerTypes{k};

        % If Container type is known through inside-out design
        if ~isempty(FixedType) && ~strcmpi(CurrentCargoType.ULDType,FixedType)
            continue % Skip calculations of this type
        end       

        % heights of the cargobay
        CargoCeilingZPosition = FloorOffset-CargobayMargin/2; %MFM why /2 ??

        if strcmpi(CurrentCargoType.Type, 'Bulk')
            [~,indexArea] = max(Sections.area3); % area3: area below cabin
            r3Bulk = Sections.r3(indexArea);
            h3Bulk = Sections.h3(indexArea);
            a3Bulk = Sections.a3(indexArea);
            CargoFloorZPosition = r3Bulk-r3Bulk*cos(a3Bulk/3)-h3Bulk;
            CargoH1ZPosition = r3Bulk-r3Bulk*cos(a3Bulk*2/3)-h3Bulk;
        else
            CargoFloorZPosition = CargoCeilingZPosition-CurrentCargoType.ULDData.Height0;
            CargoH1ZPosition = CargoCeilingZPosition-CurrentCargoType.ULDData.Height1;
        end
        % Find intersections with the center airfoil
        x1 = sort(polyxpoly(afc(:,1),afc(:,2),[-1e3;1e3],CargoCeilingZPosition*ones(1,2)));
        x2 = sort(polyxpoly(afc(:,1),afc(:,2),[-1e3;1e3],CargoH1ZPosition*ones(1,2)));
        x3 = sort(polyxpoly(afc(:,1),afc(:,2),[-1e3;1e3],CargoFloorZPosition*ones(1,2)));

        if ~(length(x1)<1 || length(x2)<1 || length(x3)<1 || CargoFloorZPosition<min(afc(:,2)))

            % Determine width of the cargobay at 3 different heights
            CargoFloorZFromBottom = Sections.h3+CargoFloorZPosition;
            CargoH1ZFromBottom = Sections.h3+CargoH1ZPosition;
            CargoCeilingZFromBottom = Sections.h3+CargoCeilingZPosition;

            %MFM real part is to deal with negative values in Z positions
            %=> this means that a floor is infeasible, hence Z should be
            %zero at this position. Realpart is zero.
            %Alternative code:
            CargoH1ZFromBottom(CargoH1ZFromBottom<0)=0;
            CargoCeilingZFromBottom(CargoCeilingZFromBottom<0)=0;
            CargoFloorZFromBottom(CargoFloorZFromBottom<0)=0;
            
%             CargoCeilingWidth = real(sqrt( Sections.r3.^2 - (Sections.r3-CargoCeilingZFromBottom).^2));
%             CargoH1Width = real(sqrt( Sections.r3.^2 - (Sections.r3-CargoH1ZFromBottom).^2));
%             CargoFloorWidth = real(sqrt( Sections.r3.^2 - (Sections.r3-CargoFloorZFromBottom).^2));
             CargoCeilingWidth = sqrt( Sections.r3.^2 - (Sections.r3-CargoCeilingZFromBottom).^2);
             CargoH1Width = sqrt( Sections.r3.^2 - (Sections.r3-CargoH1ZFromBottom).^2);
             CargoFloorWidth = sqrt( Sections.r3.^2 - (Sections.r3-CargoFloorZFromBottom).^2);



%             % Rotate the sections that are at an angle to the centerline
            x0 = Sections.x0;
%     %         angle = Sections.angle;
%             angle = ones(1,length(x0))*pi/2;
%             xCeiling = x0 - cos(angle).*CargoCeilingWidth;
%             CargoCeilingWidth = sin(angle).*CargoCeilingWidth;
%             xH1 = x0 - cos(angle).*CargoH1Width;
%             CargoH1Width = sin(angle).*CargoH1Width;
%             xFloor = x0 - cos(angle).*CargoFloorWidth;
%             CargoFloorWidth = sin(angle).*CargoFloorWidth;

%             % Interpolate all widths onto the same x coordinates
%             % Start from most forward intersection towards most aft
%             % intersection, such that all available space is take into account
%             FrontX = max([xCeiling(1) xH1(1) xFloor(1)]);
%             AftX = min([xCeiling(end) xH1(end) xFloor(end)]);
%             UniformX = linspace(FrontX, AftX, 50);
            UniformX = linspace(x0(1),x0(end),50);
            try
            CargoCeilingWidth = interp1(x0, CargoCeilingWidth, UniformX,'linear','extrap');
            CargoH1Width = interp1(x0, CargoH1Width, UniformX,'linear','extrap');
            CargoFloorWidth = interp1(x0, CargoFloorWidth, UniformX,'linear','extrap');

            catch ME 
                ME.identifier
                switch ME.identifier
                    case 'MATLAB:griddedInterpolant:NonMonotonicCompVecsErrId'
                        warning(ME.message); %non-monotic increasing values (e.g. duplicate x positions), modify x0(end)?
                        x0(end) = x0(end)+1e-12;
                        CargoCeilingWidth = interp1(x0, CargoCeilingWidth, UniformX,'linear','extrap');
                        CargoH1Width = interp1(x0, CargoH1Width, UniformX,'linear','extrap');
                        CargoFloorWidth = interp1(x0, CargoFloorWidth, UniformX,'linear','extrap');

                    case 'MATLAB:griddedInterpolant:NonUniqueCompVecsPtsErrId'
                        warning(ME.message); %non-monotic increasing values (e.g. duplicate x positions), modify x0(end)?
                        x0(end) = x0(end)+1e-12;
                        CargoCeilingWidth = interp1(x0, CargoCeilingWidth, UniformX,'linear','extrap');
                        CargoH1Width = interp1(x0, CargoH1Width, UniformX,'linear','extrap');
                        CargoFloorWidth = interp1(x0, CargoFloorWidth, UniformX,'linear','extrap');

                    otherwise
                        rethrow(ME)
                end
            end 
            

            % Determine location of a carrythrough wing structure
            % Get all the wings
            Allwings = obj.Aircraft.findPart('AllWings');
            if length(Allwings) == 1
                AllWings = cell(1,2);
                AllWings{1} = Allwings;
            else
                AllWings = Allwings;
            end

            % Extract boxwings
            remove = [];
            for i = 1:length(AllWings)

                if isa(AllWings{i},'BoxWing')
                    remove = [remove i];
                    AllWings = [AllWings {AllWings{i}.FrontWing AllWings{i}.RearWing}];
                end
            end
            
            if length(Allwings)>1           
                for i=length(AllWings):-1:1
                    % Remove the mirrored wings
                    if AllWings{i}.Mirror
                        remove = [remove i];
                    end
                end
            end
            AllWings(remove) = [];

            cutX = [];
            for i=1:length(AllWings)
                if ~isempty(AllWings{i})
                [X,Y,Z] = AllWings{i}.outerPoints;
                % transform to local fuselage coords
                [X,Y,Z] = Geometry.rotate(X,Y,Z,-FuselagePart.Orientation);
                [X,Y,Z] = Geometry.translate(X,Y,Z,-FuselagePart.Position);

                lowZ = Z(:,1)-AllWings{i}.TcRatios(1)*AllWings{i}.RootChord/2;
                highZ = Z(:,1)+AllWings{i}.TcRatios(1)*AllWings{i}.RootChord/2;

                % Check if wing intersects cargobay in vertical direction
                if ~(any(lowZ > CargoCeilingZPosition | highZ < CargoFloorZPosition))
                    try
                    xsLE = AllWings{i}.Spars(1).getGeometry;    
                    xsTE = AllWings{i}.Spars(3).getGeometry;
                    X(1,1) = xsLE(3,1);
                    X(2,1) = xsTE(3,1);
                    catch
                    end
                    % find the leading edge intersection point
                    LELimTop = polyxpoly(X(1,:),Y(1,:),UniformX,CargoCeilingWidth);
                    LELimCorner = polyxpoly(X(1,:),Y(1,:),UniformX,CargoH1Width);
                    LELimBottom = polyxpoly(X(1,:),Y(1,:),UniformX,CargoFloorWidth);
                    LELim = min([X(1,1) LELimTop' LELimCorner' LELimBottom']);

                    % find the trailing edge intersection point
                    TELimTop = polyxpoly(X(2,:),Y(2,:),UniformX,CargoCeilingWidth);
                    TELimCorner = polyxpoly(X(2,:),Y(2,:),UniformX,CargoH1Width);
                    TELimBottom = polyxpoly(X(2,:),Y(2,:),UniformX,CargoFloorWidth);
                    TELim = max([X(2,1) TELimTop' TELimCorner' TELimBottom']);

                    cutX = [cutX; LELim TELim];
                end     
                end
            end

            % Determine number of bays by separation of any wings
            nrBays = size(cutX,1)+1;
            for i = 1:size(cutX,1)
                if cutX(i,1) < UniformX(1) % shortens the front
                    nrBays = nrBays-1;
                elseif cutX(i,2) > UniformX(end) % shortens the end
                    nrBays = nrBays-1;
                end
            end

            Bays = cell(nrBays,1);
            RemainingX = UniformX;
            % Create Bay objects
            for i=1:nrBays
                Bay = CargoBay(sprintf('BulkBay%d', i),obj.Controller);
                % Remove the curves that run through the carry through structure
                if i <= size(cutX,1)
                    Bay.x = [RemainingX(RemainingX < cutX(i,1)) cutX(i,1)];
                    RemainingX = [cutX(i,2) RemainingX(RemainingX > cutX(i,2))];
                else
                    Bay.x = RemainingX;
                end

                Bay.FloorWidth = interp1(UniformX,CargoFloorWidth,Bay.x);
                Bay.H1Width = interp1(UniformX,CargoH1Width,Bay.x);
                Bay.CeilingWidth = interp1(UniformX,CargoCeilingWidth,Bay.x);

                Bay.ZCeiling = CargoCeilingZPosition;
                Bay.ZFloor = CargoFloorZPosition;
                Bay.ZH1 = CargoH1ZPosition;
                Bay.Locations = [];
                Bay.CargoType = CurrentCargoType;
                Bay.Position = FuselagePart.Position;
                Bay.Orientation = FuselagePart.Orientation;
                wid = min([Bay.CeilingWidth;Bay.H1Width]);
                Bay.AreaDistribution = 2*wid.*(Bay.ZCeiling - Bay.ZFloor) - ...
                    (wid - Bay.FloorWidth).*(Bay.ZH1-Bay.ZFloor);
                Bay.BulkVolume = trapz(Bay.x, Bay.AreaDistribution)*FreightPackingEfficiency;

                Bays{i} = Bay;

            end

            % Calculate Bulk volume
            if strcmpi(CurrentCargoType.Type, 'Bulk')
                TotalVolume = 0;
                for i = 1:length(Bays)
                    CurrentBay = Bays{i};
                    vol = trapz(CurrentBay.x, CurrentBay.AreaDistribution);
                    TotalVolume = TotalVolume + vol;
                end
                BaysContainer{k} = Bays;
                VolumeCargo(k) = TotalVolume;
                MassCargo(k) = TotalVolume*obj.Controller.getSetting('CargoDensity');
            else % Calculate number of containers per bay
                TotalContainers = 0;
                for i = 1:length(Bays)
                    CurrentBay = Bays{i};

                    MaxRows = floor((CurrentBay.x(end) - CurrentBay.x(1)) / CurrentCargoType.ULDData.Depth);

                    xstart = CurrentBay.x(1);
                    xend = xstart + CurrentCargoType.ULDData.Depth;

                    CurrentBay.NumContainers = 0;
    %                 CurrentBay.RowXLocationMasses = [];
                    for j = 1:MaxRows
                        wH1 = interp1(CurrentBay.x, CurrentBay.H1Width, [xstart, xend]);
                        wFloor = interp1(CurrentBay.x, CurrentBay.FloorWidth, [xstart, xend]);
                        wCeiling = interp1(CurrentBay.x, CurrentBay.CeilingWidth, [xstart, xend]);
                        wH1 = min(wH1)*2;
                        wFloor = min(wFloor)*2;
                        wCeiling = min(wCeiling)*2;

                        %Check amount of containers in floor (where different
                        %widths are present)
                        if ~CurrentCargoType.ULDData.SecondChamfer
                            floornum = floor(wFloor / (CurrentCargoType.ULDData.Width0 - CurrentCargoType.ULDData.Width1));
                        else
                            floornum = floor(wFloor / (CurrentCargoType.ULDData.Width0 - 2*CurrentCargoType.ULDData.Width1));
                        end
                        if floornum > 2
                            floornummid = floor((wFloor - (2*(CurrentCargoType.ULDData.Width0 - CurrentCargoType.ULDData.Width1))) / CurrentCargoType.ULDData.Width0);
                            floornum = floornummid + 2;
                        end

                        NumContRow = min([floor(wH1 / CurrentCargoType.ULDData.Width0),...
                            floor(wCeiling / CurrentCargoType.ULDData.Width0),...
                            floornum]);

                        if (~CurrentCargoType.ULDData.SecondChamfer && NumContRow >= 2) || ...
                                (CurrentCargoType.ULDData.SecondChamfer && NumContRow >= 1)

                            CurrentBay.NumContainers = CurrentBay.NumContainers + NumContRow;
                            TotalContainers = TotalContainers + NumContRow;

    %                         CurrentBay.RowXLocationMasses = [CurrentBay.RowXLocationMasses; ...
    %                             xstart+(CurrentCargoType.ULDData.Depth/2) NumContRow*CurrentCargoType.ULDData.MassFull];

    %                         CurrentBay.Locations = [CurrentBay.Locations; ...
    %                             ones(NumContRow,1)*(xstart+(CurrentCargoType.ULDData.Depth/2)) ...
    %                             ((1-NumContRow)/2*CurrentCargoType.ULDData.Width0+(0:NumContRow-1)*CurrentCargoType.ULDData.Width0)' ...
    %                             ones(NumContRow,1)*CargoFloorZPosition];
                            CurrentBay.Locations = [CurrentBay.Locations; ...
                                ones(NumContRow,1)*(xstart) ...
                                ((-NumContRow)/2*CurrentCargoType.ULDData.Width0+(0:NumContRow-1)*CurrentCargoType.ULDData.Width0)' ...
                                ones(NumContRow,1)*CargoFloorZPosition];
                        end

                        xstart = xstart + CurrentCargoType.ULDData.Depth;
                        xend = xend + CurrentCargoType.ULDData.Depth;
                    end

                    % Compute amount of container rows and remove left over space

                    if size(CurrentBay.Locations,1) > 0
                        L = CurrentBay.x(end) - CurrentBay.x(1);

                        endX = max(CurrentBay.Locations(:,1)) + CurrentCargoType.ULDData.Depth;
                        OccupL = endX - min(CurrentBay.Locations(:,1));

                        LeftOverLength = L - OccupL;

                        if CurrentBay.x(end) < XCG
                            CurrentBay.x = [(CurrentBay.x(1) + LeftOverLength) CurrentBay.x(CurrentBay.x > CurrentBay.x(1) + LeftOverLength)];
                            CurrentBay.Locations(:,1) = CurrentBay.Locations(:,1) + (CurrentBay.x(end) - endX);
                        else
                            CurrentBay.x = [CurrentBay.x(CurrentBay.x < CurrentBay.x(end) - LeftOverLength) (CurrentBay.x(end) - LeftOverLength)];
                        end
                        CurrentBay.FloorWidth = interp1(UniformX,CargoFloorWidth,CurrentBay.x);
                        CurrentBay.H1Width = interp1(UniformX,CargoH1Width,CurrentBay.x);
                        CurrentBay.CeilingWidth = interp1(UniformX,CargoCeilingWidth,CurrentBay.x);
                    end


                    Bays{i} = CurrentBay;
                end

                BaysContainer{k} = Bays;
                NumContainers(k) = TotalContainers;
                MassCargo(k) = TotalContainers * (CurrentCargoType.ULDData.MassFull - CurrentCargoType.ULDData.MassEmpty);
                VolumeCargo(k) = TotalContainers * CurrentCargoType.ULDData.Volume;
            end
        end
    end

    if any(MassCargo > obj.Aircraft.Requirements.CargoMass) % Take cargo bay with sufficient cargo and min containers
        %i = (MassCargo > obj.Aircraft.Requirements.CargoMass) & NumContainers == min(NumContainers(NumContainers > 0));
        i = MassCargo == min(MassCargo(MassCargo > obj.Aircraft.Requirements.CargoMass));
        if sum(i) == 0 % Bulk cargo
            i(end) = 1;
        end
    else % Take cargo bay with maximum cargo
        [~,i] = max(MassCargo);
    end
    Bays = BaysContainer{i};

    for j = 1:length(Bays)
        Bays{j}.Cargofloor = [Bays{j}.x' Bays{j}.FloorWidth' ones(length(Bays{j}.x),1)*Bays{j}.ZFloor];
        Bays{j}.FloorArea = 2*trapz(Bays{j}.Cargofloor(:,1),Bays{j}.Cargofloor(:,2));
    end

    results.CargoBays = Bays;

    if Build_Freight_Bay
        % Check if the fuselage has a section dedicated to just cargo behind the cabin. 

        if FreightFraction <= 0
            error('Freight fraction should be larger than 0!')
        end
        
        % Get cross section at the end of the freight bay
        OML = FuselagePart.Surface.OML;
        FL = FuselagePart.Length;
        aft_idx = (OML.X(1,:)>=CabinCutoff*FL & OML.X(1,:)<=(CabinCutoff+FreightFraction)*FL);
        X_aft = OML.X(:,aft_idx);
        Y_aft = OML.Y(:,aft_idx);
        Z_aft = OML.Z(:,aft_idx);

        % Get area distribution per cross section (x-station)
        XL = size(X_aft,2);                                      
        area_distribution = zeros(XL,1);
        for i = 1:XL
            area_distribution(i) = polyarea(Y_aft(:,i), Z_aft(:,i));
            if area_distribution(i) < 0
                error('Aft section of fuselage has negative cross-sectional area!')
            end
        end
        Volume = trapz(X_aft(1,:), area_distribution)*FreightPackingEfficiency;

        % Same logic as bulk below cabin (see else-statement below)
        freightbay = CargoBay('FreightBay',obj.Controller);
        freightbay.CargoType = Cargo('Bulk',obj.Controller);
        freightbay.CargoType.ULDType = 'Bulk';
        freightbay.CargoType.Type = 'Bulk';

        freightbay.NumContainers = 0;
        freightbay.Locations = [];
        freightbay.Surface.X = X_aft;
        freightbay.Surface.Y = Y_aft;
        freightbay.Surface.Z = Z_aft;
        freightbay.BulkVolume = Volume;
        freightbay.Position = FuselagePart.Position;
        freightbay.Orientation = FuselagePart.Orientation;
        freightbay.x = X_aft(1,:);
        freightbay.AreaDistribution = area_distribution';
        % For plots:
        [Y_contour,iContour] = max(Y_aft);
        freightbay.Cargofloor = [X_aft(1,:)', Y_contour'*0.9, Z_aft(iContour)'];

        results.CargoBays{end+1} = freightbay;
    end

    FuselagePart.CargoBays = results.CargoBays;

end

function afc = continuousAirfoil(af)
    afc = [flipud([af(:,1) af(:,2)]); af(2:end,1) af(2:end,3)];
end

%% Subfunction loadAirfoil
function [af,afc] = loadAirfoil(chord,CenterSection,CenterAirfoil,CenterBernstein)
    % CenterSection
    if isvector(CenterSection) % conventional fuselage
        noseperc = CenterSection(1);
        aftperc = CenterSection(2);
        height = CenterSection(3);
        nosedroop = CenterSection(4); %.15;
        aftdroop = CenterSection(5); % 0.3;

        % Nose
        an = chord*noseperc;
        b = height/2;
        xn = linspace(0,an,80);
        c =-nosedroop*height/an^3*(an-xn).^3;
        ynu = b*sqrt(1-(an-xn).^2/an^2)+c;
        ynl =-b*sqrt(1-(an-xn).^2/an^2)+c;

        % Main
        xm = linspace(noseperc*chord,aftperc*chord,12); 
        xm = xm(2:end-1);
        ymu = xm*0+height/2;
        yml = xm*0-height/2;

        % Aft
        aa = aftperc*chord;

        xa = linspace(aa,chord,80);
        yau =    -aftdroop*height/(chord-aa)^3*(xa-aa).^3+height/2;
        yal = (1-aftdroop)*height/(chord-aa)^3*(xa-aa).^3-height/2;

        % Airfoil
        af = [xn' ynu' ynl'; xm' ymu' yml'; xa' yau' yal'];

    elseif isstruct(CenterBernstein)
        % CenterBernstein
        [af,~] = fCST(CenterBernstein.upper,CenterBernstein.lower,chord);
    elseif ischar(CenterAirfoil) 
        % CenterAirfoil
        data = importdata(['Data' filesep 'AirfoilDB' filesep CenterAirfoil '.dat'], ' ', 1);
        b = size(data.data,1);
        if mod(b,2)
            top = flipud(data.data(1:ceil(b/2),:)); % top
            bottom = data.data(ceil(b/2):end,:); % bottom
        else
            top = flipud(data.data(1:b/2,:)); % top
            bottom = data.data(b/2+1:end,:); % bottom
        end
        af = [top bottom(:,2)]*chord;
    else % error
    end
    af(:,4) = af(:,2)-af(:,3); % [m] airfoil height
    afc = continuousAirfoil(af);
end