function h = plotGeometry(obj,partNames,outer,alpha,newFigure)
%PLOTGEOMETRY Plots the aircraft geometry to a MATLAB figure
% partNames: Cellarray of parts to plot, 'all' plots all parts
% outer: only plot outer geometry
% alpha: face transparency
% newFilge: create new figure

%%

v = ver;
if any(strcmp('Parallel Computing Toolbox', {v.Name})) && ~isempty(getCurrentTask())
    return;
end

defaultColour = ones(1,3)*0.9;
if nargin>=4 && ~isempty(alpha)
    defaultAlpha = alpha;
else
    defaultAlpha = 1.0;
end
edgefactor = 0.6;
sparColour = [110 235 0]/255;
fuelTankColour = [255 230 0]/255;
elevatorColour = [0 204 255]/255;
rudderColour = [255 100 0]/255;
cargoColour = [0 115 255]/255;
tyreColour = [15 15 15]/255;
fuselageColour = [0 .8 1];
trapezoidColour = [100 0 255]/255;

MainPart = obj.Aircraft.findPart('MainPart');
% make sure mainpart is generated
MainPart.getGeometry;


if nargin == 1
    partNames = 'all';
else
    partNames = lower(partNames);
end

if nargin <= 2
    outer = false;
end

if nargin < 5
    newFigure = true;
end

AllParts = obj.Aircraft.findPart('AllParts');
remove = [];
for i = 1:length(AllParts)
    if isa(AllParts{i},'BoxWing')
        [~,~,~,SubParts] = AllParts{i}.getGeometry;
        AllParts = [AllParts SubParts];
        remove = [remove i];
    end
end

AllParts(remove) = [];

if newFigure
    h = figure;
    axis equal
    hold on
else
    h = gcf;
    axis equal
    hold on
end

%% CG Locations 

CGon = true;

if CGon
    if isfield(obj.Controller.AnalysisModules, 'Class2WeightEstimation')
        C2WEresults = obj.Controller.AnalysisModules.Class2WeightEstimation.Results;
        if isfield(C2WEresults, 'OEM_CG')
            CGoem       = C2WEresults.OEM_CG;
            plot3(CGoem(1), CGoem(2), CGoem(3), 'k.', 'MarkerSize', 20, 'DisplayName', 'CG OEM');
        end
        if isfield(C2WEresults, 'CGground')
            CGground    = C2WEresults.CGground;
            plot3(CGground(1,1), CGground(1,2), CGground(1,3), 'b.', 'MarkerSize', 20, 'DisplayName', 'CG front max');
            plot3(CGground(2,1), CGground(2,2), CGground(2,3), 'r.', 'MarkerSize', 20, 'DisplayName', 'CG aft max');
            legend('CG OEM', 'CG front max', 'CG aft max')
        end
    end
end

%%
seatHeight = 0.3*obj.Controller.getSetting('HeadRoom');


for i = 1:length(AllParts)
    CurrentPart = AllParts{i};
    if (ischar(partNames) && (strcmpi(partNames,CurrentPart.Name) || strcmpi(partNames,'all'))) ...
            || (iscell(partNames) && ismember(lower(CurrentPart.Name),partNames))
        switch class(CurrentPart)
            
            case 'Wing'
                % plot wing
                [X,Y,Z] = CurrentPart.getGeometry;
                if defaultAlpha == 0
                    surface(X,Y,Z,...
                        'FaceColor','none',...
                        'EdgeColor',defaultColour*edgefactor);
                else
                    surface(X,Y,Z,...
                        'FaceColor',defaultColour,...
                        'EdgeColor',defaultColour*edgefactor,...
                        'FaceAlpha',defaultAlpha);
                end
                if CurrentPart.Mirror
                    if defaultAlpha == 0
                        surface(X,-Y,Z,...
                            'FaceColor','none',...
                            'EdgeColor',defaultColour*edgefactor);
                    else
                        surface(X,-Y,Z,...
                            'FaceColor',defaultColour,...
                            'EdgeColor',defaultColour*edgefactor,...
                            'FaceAlpha',defaultAlpha);
                    end
                end
                
                if ~outer
                    Sections = CurrentPart.Sections;
                    % plot spars
                    if (ischar(partNames) && (strcmpi(partNames,'Spars') || strcmpi(partNames,'all'))) ...
                            || (iscell(partNames) && ismember(lower('Spars'),partNames))
                        sparCount = length(CurrentPart.Spars);
                        if  sparCount > 0
                            for j = 1:sparCount
                                [X,Y,Z] = CurrentPart.Spars(j).getGeometry;
                                surface(X,Y,Z,...
                                    'FaceColor',sparColour,...
                                    'EdgeColor',sparColour*edgefactor);
                                if CurrentPart.Mirror
                                    surface(X,-Y,Z,...
                                        'FaceColor',sparColour,...
                                        'EdgeColor',sparColour*edgefactor);
                                end
                            end
                        end
                        
                        
                        % plot sections
                        for j = 1:length(Sections)
                            [X,Y,Z] = Sections(j).getGeometry;
                            if Sections(j).Symmetric % concatenate mirrored version
                                X = [fliplr(X) X];
                                Y = [fliplr(Y) -Y];
                                Z = [fliplr(Z) Z];
                            end
                            if Sections(j).Mirror % plot separate mirrored version
                                Ymirror = -Y; % 
                                fill3(X,Ymirror,Z,sparColour,'EdgeColor',sparColour*0.6);
                            end
                            fill3(X,Y,Z,sparColour,'EdgeColor',sparColour*0.6);
                        end
                    end
                    
                    % plot fueltank
                    if (ischar(partNames) && (strcmpi(partNames,'Fueltank') || strcmpi(partNames,'all'))) ...
                            || (iscell(partNames) && ismember(lower('Fueltank'),partNames))
                        if CurrentPart.FuelTank.HasTank
                            [X,Y,Z] = CurrentPart.getFuelTankGeometry;
                            surface(X,Y,Z,...
                                'FaceColor',fuelTankColour,...
                                'EdgeColor',fuelTankColour*edgefactor);
                            if CurrentPart.Symmetric || CurrentPart.Mirror
                                surface(X,-Y,Z,...
                                    'FaceColor',fuelTankColour,...
                                    'EdgeColor',fuelTankColour*edgefactor);
                            end
                        end
                    end
                end
                
                % plot winglets
                if CurrentPart.Winglets
                    for j = 1:length(CurrentPart.Winglet)
                        [X,Y,Z] = CurrentPart.Winglet(j).getGeometry;
                        if defaultAlpha == 0
                            surface(X,Y,Z,...
                                'FaceColor','none',...
                                'EdgeColor',defaultColour*edgefactor);
                        else
                            surface(X,Y,Z,...
                                'FaceColor',defaultColour,...
                                'EdgeColor',defaultColour*edgefactor,...
                                'FaceAlpha',defaultAlpha);
                        end
                        if  CurrentPart.Winglet(j).Mirror
                            Ymirror = -Y;
                            if defaultAlpha == 0
                                surface(X,Ymirror,Z,...
                                    'FaceColor','none',...
                                    'EdgeColor',defaultColour*edgefactor);
                            else
                                surface(X,Ymirror,Z,...
                                    'FaceColor',defaultColour,...
                                    'EdgeColor',defaultColour*edgefactor,...
                                    'FaceAlpha',defaultAlpha);
                            end
                        end
                    end
                end
                
            case 'Fuselage'
                % plot fuselage
                [X,Y,Z] = CurrentPart.getGeometry;
                if defaultAlpha == 0
                    surface(X,Y,Z,...
                        'FaceColor','none',...
                        'EdgeColor',defaultColour*edgefactor);
                else
                    surface(X,Y,Z,...
                        'FaceColor',defaultColour,...
                        'EdgeColor',defaultColour*edgefactor,...
                        'FaceAlpha',defaultAlpha);
                end
                
                if ~outer
                    % plot floor
                    for j=1:length(CurrentPart.Cabins)
                        [X,Y,Z] = CurrentPart.Cabins{j}.getGeometry;
                        surface(X, Y, Z,...
                            'FaceColor',trapezoidColour,...
                            'EdgeColor',trapezoidColour*edgefactor);
                        surface(X, -Y, Z,...
                            'FaceColor',trapezoidColour,...
                            'EdgeColor',trapezoidColour*edgefactor);
                    end
                    if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
                        for j=1:length(CurrentPart.Cabins)
                        [X,Y,Z] = CurrentPart.Cabins{j}.getGeometry;
                        Z = Z + 1.93;
                        surface(X, Y, Z,...
                            'FaceColor',trapezoidColour,...
                            'EdgeColor',trapezoidColour*edgefactor);
                        surface(X, -Y, Z,...
                            'FaceColor',trapezoidColour,...
                            'EdgeColor',trapezoidColour*edgefactor);
                        end
                    end
                    
                    % Cargo bay
                    if ~isempty(CurrentPart.CargoBays)
                        for nrBays = 1:length(CurrentPart.CargoBays)
                            ULDs = CurrentPart.CargoBays{nrBays}.getULDs;
                            for u = 1:length(ULDs);
                                [X,Y,Z,face] = ULDs{u}.getGeometry;
                                close = face;
                                close.X = close.X + ULDs{u}.Depth;
                                Z = Z + 10^-4; % offset to prevent overlap
                                surface(X,Y,Z,...
                                    'FaceColor',cargoColour,...
                                    'EdgeColor',cargoColour*edgefactor);
                                surface(face.X,face.Y,face.Z,...
                                    'FaceColor',cargoColour,...
                                    'EdgeColor',cargoColour*edgefactor);
                                surface(close.X,close.Y,close.Z,...
                                    'FaceColor',cargoColour,...
                                    'EdgeColor',cargoColour*edgefactor);
                            end
                        end
                    end
                    
                    % Cargo floor
                    if ~isempty(CurrentPart.CargoBays)
                        for k=1:length(CurrentPart.CargoBays)
                            X = [CurrentPart.CargoBays{k}.Cargofloor(:,1), CurrentPart.CargoBays{k}.Cargofloor(:,1)];
                            Y = [CurrentPart.CargoBays{k}.Cargofloor(:,2), -CurrentPart.CargoBays{k}.Cargofloor(:,2)];
                            Z = [CurrentPart.CargoBays{k}.Cargofloor(:,3), CurrentPart.CargoBays{k}.Cargofloor(:,3)];
                            surface(X,Y,Z,... 
                                'FaceColor',cargoColour,...
                                'EdgeColor',cargoColour*edgefactor);
                        end
                    end
                    
                    % plot fueltank
                    if (ischar(partNames) && (strcmpi(partNames,'Fueltank') || strcmpi(partNames,'all'))) ...
                            || (iscell(partNames) && ismember(lower('Fueltank'),partNames))
                        if CurrentPart.FuelTank.HasTank
                            [X,Y,Z,faces] = CurrentPart.getFuelTankGeometry;
                            surface(X,Y,Z,...
                                'FaceColor',fuelTankColour,...
                                'EdgeColor',fuelTankColour*edgefactor);
                            for j = [1,2]
                                surface(faces{j}.X,faces{j}.Y,faces{j}.Z,...
                                'FaceColor',fuelTankColour,...
                                'EdgeColor',fuelTankColour*edgefactor);
                            end
                            
                        end
                    end
                    
                    % plot seats 
                    if ~isempty(CurrentPart.Cabins{1}.x)
                    CabinCount = length(CurrentPart.Cabins);
                    ClassCount = 0;
                    for k = 1:CabinCount;
                        Classes = fieldnames(CurrentPart.Cabins{k}.Classes);
                        for l = 1:length(Classes);
                            SeatCoord = [];
                            CabinPos = CurrentPart.Cabins{k}.Position;
                            CurrentClass = Classes{l};
                            SeatDim = CurrentPart.Cabins{k}.Classes.(CurrentClass).seatingDim;
                            % Seat coordinates from fuselage configurator are local coordinates
                            % they get translated to the current cabin position and seats are raised to the input seat height
                            SeatCoord(:,1) = CurrentPart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,1)+CabinPos(1); % only x
                            SeatCoord(:,2) = CurrentPart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,2)+CabinPos(2); % only y
                            SeatCoord(:,3) = CurrentPart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,3)+CabinPos(3)+seatHeight; % only z
                            obj.seatPlotter(SeatDim,SeatCoord,CurrentClass,h)
                        end
                    end
                    end
                    
                    % Plot pressure shell
                    if isfield(CurrentPart.Surface,'PressureShell')
                        [X,Y,Z] = CurrentPart.Surface.PressureShell.getGeometry;
                        surface(X,Y,Z,'FaceColor',sparColour,'EdgeColor',sparColour*edgefactor)
                    end
                end
                    
                
            case 'LandingGear'
                Tyres = CurrentPart.getTyreGeometry;
                for x = 1:size(Tyres,1)
                    for y = 1:size(Tyres,2)
                        surface(Tyres(x,y).X,Tyres(x,y).Y,Tyres(x,y).Z,...
                            'FaceColor',tyreColour,...
                            'EdgeColor',tyreColour*edgefactor);
                    end
                end
                
            case 'Connector'
                [X,Y,Z] = CurrentPart.getGeometry;
                if defaultAlpha == 0
                    surface(X,Y,Z,...
                        'FaceColor','none',...
                        'EdgeColor',defaultColour*edgefactor);
                    surface(X,-Y,Z,...
                        'FaceColor','none',...
                        'EdgeColor',defaultColour*edgefactor);
                else
                    surface(X,Y,Z,...
                        'FaceColor',defaultColour,...
                        'EdgeColor',defaultColour*edgefactor,...
                        'FaceAlpha',defaultAlpha);
                    surface(X,-Y,Z,...
                        'FaceColor',defaultColour,...
                        'EdgeColor',defaultColour*edgefactor,...
                        'FaceAlpha',defaultAlpha);
                end
                
            case 'Engine'
                CurrentPart.plot(h,defaultColour,defaultAlpha,outer,edgefactor);
                
            otherwise
                [X,Y,Z] = CurrentPart.getGeometry;
                if defaultAlpha == 0
                    surface(X,Y,Z,...
                        'FaceColor','none',...
                        'EdgeColor',defaultColour*edgefactor);
                else
                    surface(X,Y,Z,...
                        'FaceColor',defaultColour,...
                        'EdgeColor',defaultColour*edgefactor,...
                        'FaceAlpha',defaultAlpha);
                end
        end
    end
end

%%

if newFigure
    az = -60;
    el = 15;
    view(az,el);
    hold off
    axis off
    
    ax = gca;
    ax.Clipping = 'off';
%     camlight
%     lighting gouraud    
    
    set(h,'Name','Aircraft Geometry');
    if obj.WriteToScreen
        set(h,'Visible','on');
    end
    if obj.WriteToFile
        if ~exist('Plots','dir')
            mkdir('Plots');
        end
        cd Plots
        print(h,[obj.Aircraft.Name ' Geometry'],strcat('-d',obj.FileFormat));
        cd ..
    end
end

end

