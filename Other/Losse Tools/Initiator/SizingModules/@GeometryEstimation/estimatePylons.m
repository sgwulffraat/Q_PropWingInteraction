function estimatePylons(obj)
% ESTIMATEPYLONS Define the pylons between the engines and the fuselage/wings.

% The pylon is placed between the center body or nacelle, and the
% 'parent', which is usually the fuselage or wing.

Engines = obj.Aircraft.findPart('Engine');
FuselageOverlap = 0.2; % fraction of span
if strcmp(obj.Aircraft.Type,'BlendedWingBody')
    FuselageOverlap = 0.4; % fraction of span
end
maxTaper = 1.2;

for n = 1:length(Engines)
    
    E = Engines{n};
    E.getGeometry; % Generates the Nacelle and/or Centerbody

    refPart = obj.Aircraft.findPart(removeSpaces(E.Location));
    if isa(refPart,'Fuselage')
        if (strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')) && strcmpi(E.Type,'ElectroProp')
            %BLI fan is mounted on fuselage
            continue
        end
    end
    % Determine engine's attachment point
    if isempty(E.Centerbody)
        Radius = E.Nacelle.Middle;
        % mounted along 0-80% start of nacelle
        EnginePoint = E.Nacelle.Position + [E.FanOffsetX + E.FanMotorOffset,0,0];
        rootTE = E.Nacelle.Position(1) + 0.8*E.Nacelle.Length;
    else
        Radius = E.Centerbody.Middle;
        % mounted along 20-80% of centerbody
        EnginePoint = E.Centerbody.Position + [0.2*E.Centerbody.Length,0,0];
        rootTE = E.Centerbody.Position(1) + 0.8*E.Centerbody.Length;
    end
    RootChord  = rootTE - EnginePoint(1);
    
    if strcmpi(refPart.Type,'MainWing')
        
        % Get reference points on wing
        LE = refPart.getPosOnLeadingEdge(E.LocationFracs(2));
        TE = refPart.getPosOnTrailingEdge(E.LocationFracs(2));
        chord = refPart.ChordAtSpan(E.LocationFracs(2));
                
        closestPoint = refPart.getPosOnSurface(E.LocationFracs(1),...
                            E.LocationFracs(2), sign(E.LocationFracs(4)));
        offsetZ = EnginePoint(3)-closestPoint(3);
        YZvector = closestPoint(2:3)-EnginePoint(2:3); % Vector from engine to wing
        
%         % Front spar location
%         [xs,ys,~] = refPart.Spars(1).getGeometry;
%         pts = [ys(:,1),xs(:,1)];
%         pts = unique(pts,'rows');
%         sparPtFront = interp1(pts(:,1),pts(:,2),E.LocationFracs(2)*refPart.Span/2);
% 
%         % Rear spar location
%         [xs,ys,~] = refPart.Spars(end).getGeometry;
%         pts = [ys(:,1),xs(:,1)];
%         pts = unique(pts,'rows');
%         sparPtRear = interp1(pts(:,1),pts(:,2),E.LocationFracs(2)*refPart.Span/2);

        % Sweep, leading & trailing edge, forward and aft sweep
        pylonSweep = 1.05*refPart.SweepsLE(1);
        span = norm(YZvector);
        forSweepLE = EnginePoint(1) - span * tand(pylonSweep);
        aftSweepLE = EnginePoint(1) + span * tand(pylonSweep);
        forSweepTE = rootTE + span * tand(pylonSweep);
        aftSweepTE = rootTE - span * tand(pylonSweep);

        % Fan-pylon clearance
        if ~isempty(E.Centerbody) && ~isempty(E.Fan)
            fanSweep = atand((EnginePoint(1)-E.Fan.Position(1))/(E.FanDiameter/2))*0.9; % Positive if tractor configuration
            fanPt = EnginePoint(1) - span * tand(fanSweep);
            if forSweepLE < fanPt % && ~E.Pusher % Puller configuration (pylon aft prop)
                % Forward sweep is not feasible
                forSweepLE = fanPt;
            end
%             if sweepTEaft > fanPt && E.Pusher % Pusher configuration (pylon fore prop)
%                 % Backward sweep is not feasible
%                 sweepTEaft = fanPt;
%             end
        else
            fanPt = NaN;
        end
        
        
        % Positioning logic
%         mu = (E.Position(1) - LE(1))/chord;                   % Engine Position
%         mu = (E.Position(1)+E.FanOffsetX - LE(1))/chord;      % Fan position
        mu = (EnginePoint(1) - LE(1))/chord;                    % Leading edge of pylon at the engine

        if mu<=0 % Engine is in front of leading edge
            mountFront = LE(1);
            if LE(1)+RootChord < TE(1)
                mountRear = LE(1)+RootChord;
            else
                mountRear = TE(1);
            end
        elseif mu>0 && mu<=1 % Engine is above/below wing
            % Implement if-statements for pusher/puller configurations
            % around the min/max functions to determine whether the fanPt
            % should be used as limiting case! (Only puller is supported at
            % this time, so the fanPt is always in front of mountRear)
            
            if aftSweepTE < TE(1) % Pylon swept back from engine
                if aftSweepLE > LE(1) % Taper = 1
                    mountFront = aftSweepLE;
                elseif aftSweepTE-RootChord/maxTaper > LE(1) % Max taper
                    mountFront = aftSweepTE-RootChord/maxTaper;
                else
                    mountFront = LE(1); % Limited to LE of wing
                end
                mountRear = min(mountFront+RootChord); %%%%%%%%%%%%%%%%%%%% Implement fanPt here for pusher config!
            elseif forSweepLE > LE(1) % Pylon swept forwards from engine
                if forSweepTE < TE(1) % Taper = 1
                    mountRear = forSweepTE;
                elseif forSweepLE+RootChord/maxTaper < TE(1)  % Max taper
                    mountRear = forSweepLE+RootChord/maxTaper;
                else
                    mountRear = TE(1); % Limited to TE of wing
                end
                mountFront = max(mountRear-RootChord, fanPt);
            end
        else % Engine is behind trailing edge
            mountRear = TE(1);
            if TE(1)-RootChord > LE(1)
                mountFront = TE(1)-RootChord;
            else
                mountFront = LE(1);
            end
        end
        
        % Limit taper of pylon for feasible structure
        taper = (mountRear - mountFront)/RootChord;
        if taper > maxTaper
            taper = maxTaper;
        end

        ParentPoint = [mountFront, LE(2:3)];
        YZvector = ParentPoint(2:3) - EnginePoint(2:3);
        
    elseif isa(refPart,'Fuselage') % on the fuselage, using hull geometry
        if strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')
            %BLI fan is mounted on fuselage
        continue
        else
            % Set mounting point of pylon within the fuselage
            [xf,yf,zf] = refPart.getGeometry;                                   % Get fuselage geometry
            id1 = find(xf(1,:)>EnginePoint(1),1);                               % Closest element in X on fuselage
            [offsetZ,id2] = min(sqrt((yf(:,id1)-EnginePoint(2)).^2 + ...
                                    (zf(:,id1)-EnginePoint(3)).^2));
            SurfacePoint = [yf(id2,id1), zf(id2,id1)];                          % Closest element in Y,Z on fuselage
            YZvector = SurfacePoint-EnginePoint(2:3);                           % Vector along pylon span, from engine to fuselage
            ParentPoint = EnginePoint + [0, YZvector.*(1+FuselageOverlap)];     % Fuselage-side root of pylon
        end
        
        taper = 1;
        
    elseif ismember(refPart.Type,{'VerticalTail','HorizontalTail'})         % no Pylon when it's in the VT or HT
        continue
    else
        error('Parent of Pylon not recognized!')
    end
    
    % Check necessity of a pylon
%     if offsetZ>Radius/2
        pylon = makePylon(obj,E);
%     else
%         if ~isempty(E.Pylon)
%             delete(E.Pylon)
%         end
%         continue
%     end

    % Set mounting point of pylon within the engine
    pylon.ParentPoint = ParentPoint;
    if YZvector(:) ~= 0
        pylon.Position = EnginePoint + [0, Radius * YZvector/norm(YZvector)];
    else
        pylon.Position = EnginePoint;
    end
    pylon.RootChord = RootChord;
    pylon.Tapers = taper;
    pylon.Twists = zeros(size(pylon.SectionPositions));
    pylon.Dihedral = atand((pylon.Position(3)-pylon.ParentPoint(3))/abs(pylon.Position(2)-pylon.ParentPoint(2)));

end

end

function pylon = makePylon(obj,E)
    pylon = Pylon('Pylon',obj.Controller);
    if ~isempty(E.Pylon)
        delete(E.Pylon)
    end
    E.Pylon = pylon;
    pylon.Location = E.Name;
    pylon.Parent = E.Location;
    
    % Define pylon airfoil
    pylonAirfoil = obj.Controller.getSetting('PylonEstimationAirfoil');
    for i = 1:length(pylon.SectionPositions)
        pylon.Sections(i) = Airfoil(obj.Controller,pylonAirfoil);
    end
end
