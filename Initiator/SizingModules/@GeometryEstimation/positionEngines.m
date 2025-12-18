function positionEngines(obj)
%POSITIONENGINE Positions the engines

% Get all engines
EngineParts = obj.Aircraft.findPart('Engine');
engineCount = length(EngineParts);
engineLocations = removeSpaces(cellfun(@(E) E.Location, EngineParts,'UniformOutput',false));

AllParts = obj.Aircraft.findPart('AllParts');

% Expand boxwing
for i = 1:length(AllParts)
    if isa(AllParts{i},'BoxWing')
        [~,~,~,Components] = AllParts{i}.getGeometry;
        AllParts = [AllParts Components(1:2)];
    end
end

for i = 1:engineCount
    E = EngineParts{i};
    parent = obj.Aircraft.findPart(engineLocations{i});
    switch engineLocations{i}
        case {'MainWing','HorizontalTail','VerticalTail','HorizontalStabiliser','VerticalStabiliser','FrontWing','RearWing'}
            % Get reference point
            closestPoint = parent.getPosOnSurface(E.LocationFracs(1),...
                           E.LocationFracs(2), sign(E.LocationFracs(4)));

            % Compute normal vector along which to offset the engine
            [x,y,z] = parent.outerPoints;
            id = find(y(1,:) >= abs(E.LocationFracs(2))*parent.Span/2 ,1);
            if id==1
                id=2; 
            end
            SpanLine = diff([x(1,id-1:id)', y(1,id-1:id)', z(1,id-1:id)']);
            ChordLine = diff([x(:,id), y(:,id), z(:,id)]);
            % Normal vector is perpendicular to the span & chord, but
            % downwards for vertical tail and upwards for the rest.
            if strcmpi(engineLocations{i},'VerticalTail')
                normal = cross(SpanLine,ChordLine);
            else
                normal = cross(ChordLine,SpanLine);
            end
            normal = normal/norm(normal);
            % If the engine is placed on the mirrored wing, mirror the
            % normal vector.
            if E.LocationFracs(2) < 0
                normal(2) = -normal(2);
            end
            
            % Compute offset from point on the wing surface
            dX = E.LocationFracs(3)*E.Length;
            WingClearance = obj.Controller.getSetting('WingClearance');
            if isnan(WingClearance)
                WingClearance = 0;
            end
            dYZ = normal*(E.LocationFracs(4)*E.Diameter + WingClearance);
            dY = dYZ(2);
            dZ = dYZ(3);
            
            % Compute engine position
            engX = closestPoint(1) + dX;
            engY = closestPoint(2) + dY;
            engZ = closestPoint(3) + dZ;
            
            
        case 'Fuselage'
            % place engine on a fuselage
            E.getGeometry; % make sure engine is generated for Nacelle properties
            % engine X location is fraction of fuselage length
            engX = parent.Position(1) + parent.Length * E.LocationFracs(1) ...
                                             + E.Length * E.LocationFracs(3);
            
            if ~strcmp(obj.Aircraft.Type,'BlendedWingBody')
                % Z position based on input positioning
                engZ = parent.Position(3) + parent.Diameter * E.LocationFracs(4);
                
                % Y position based on input positioning
                sn = sign(E.LocationFracs(2));
                engY = parent.Position(2) +  sn*(E.Diameter * abs(E.LocationFracs(2)) + parent.Diameter/2);
                
                FuselageClearance = obj.Controller.getSetting('FuselageClearance');
                if isnan(FuselageClearance)
                    FuselageClearance = 0.0; % [m] minimum clearance (in case not set in settings)
                end
                
                [xf,yf,zf] = parent.getGeometry;
                if E.Ducted
                    % Nacelle outer radius is widest point applied at the X location at which this radius is determined
                    engXwidest = engX+E.Nacelle.RadiusPoint;
                    radius = E.Nacelle.Outer;
                else
                    % fan/prop is widest point applied at the X location of the fan (is engine X location)
                    engXwidest = engX;
                    radius = E.FanDiameter/2;
                end
                int = intersectPlaneSurf([engXwidest,0,0],[1 0 0],xf,yf,zf); % intersect fus geometry at widest engine point
                
                RollAngle = 5; % maximum roll angle for engine ground strike
                % place engine for roll and fuselage clearance requirements
                yDes = fzero(@(p) fuselagePlacer(p,sn,int,radius,RollAngle,FuselageClearance),engY);
                zDes = abs(yDes)*tand(RollAngle) + min(int(:,3)) + radius;
                
                if strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')
                    zDes = zf(end) - 0.5*E.Fan.SpinnerDiameter;
                    engX = xf(end);
                    E.Centerbody = Revolution.empty;
                end

                if zDes > engZ
                    obj.showMessage(['Input engine Z location for ',  E.Name, ' too low for runway scrape, updating Z location'])
                    engZ = zDes;
                end

                if abs(yDes) > abs(engY)
                    obj.showMessage(['Input engine Y location for ',  E.Name, ' too close for fuselage clearance, updating Y location'])
                    engY = yDes;
                end
                                          
            else
                % Blended wing body fuselage has different definition and a wing based positioning is more logical
                engY = E.LocationFracs(2) * parent.Diameter/2;
                LE = interp1(parent.LEcurve(:,2),[parent.LEcurve(:,1),parent.LEcurve(:,3)],abs(engY));
                LE = [LE(1), engY, LE(2)];
                TE = interp1(parent.TEcurve(:,2),[parent.TEcurve(:,1),parent.TEcurve(:,3)],abs(engY));
                TE = [TE(1), engY, TE(2)];               
                chord = TE(1) - LE(1);
                
                engX = LE(1) + E.LocationFracs(1)*chord + E.LocationFracs(3)*E.Length;
                
                engZ = LE(3) + E.LocationFracs(4)*E.Diameter;
                
                WingClearance = obj.Controller.getSetting('WingClearance');
                if ~isnan(WingClearance)
                    sn = sign(E.LocationFracs(4));
                    if E.Ducted
                        E.getGeometry; % generate engine so that Nacelle properties are available
                        offset = sn*(WingClearance + E.Nacelle.Outer);
                        engXwidest = engX + E.Nacelle.RadiusPoint;
                    else
                        offset = + sn*(WingClearance + E.FanDiameter/2);
                        engXwidest = engX;
                    end
                    [xw,yw,zw] = parent.getGeometry;
                    int = intersectPlaneSurf([LE(1),LE(2),0],[0 1 0],xw,yw,zw); % intersect fus geometry at widest engine point
                    int = unique(int,'rows','stable');
                    k = convhull(int(:,1),int(:,3));
                    int = int(k,:);
                    [~,LEid] = min(int(:,1));
                    [~,TEid] = max(int(:,1));
                    if int(LEid,1) <= engXwidest && engXwidest <= int(TEid,1) && E.LocationFracs(4) >= 0
                        % upper surface of wing for clearance at engine widest point (prop or nacelle radius point)
                        xup = int(TEid:LEid,1);
                        zup = int(TEid:LEid,3);
                        zWing = interp1(xup,zup,engXwidest);
                    elseif int(LEid,1) <= engXwidest && engXwidest <= int(TEid,1) && E.LocationFracs(4) < 0
                        % lower surface of wing for clearance
                        xlo = int(LEid:TEid,1);
                        zlo = int(LEid:TEid,3);
                        zWing = interp1(xlo,zlo,engXwidest);
                    elseif E.LocationFracs(4) >= 0
                        zWing = max(int(:,3));
                    else
                        zWing = min(int(:,3));
                    end
                    
                    engZ = zWing + offset;
                end
                
            end
    end
    E.Position(1) = engX;
    E.Position(2) = engY;
    E.Position(3) = engZ;  
end
end

function b = fuselagePlacer(yDes,sn,int,radius,RollAngle,clearance)
% RollAngle = 5;
engZ = abs(yDes)*tand(RollAngle) + min(int(:,3)) + radius;

an = linspace(0,360,50);
ye = radius.*cosd(an)+yDes;
ze = radius.*sind(an)+engZ;

yyf = repmat(int(:,2),1,length(ye));
yye = repmat(ye,length(int),1);
yyd = yye-yyf;
zzf = repmat(int(:,3),1,length(ze));
zze = repmat(ze,length(int),1);
zzd = zze-zzf;
d = sn.*sign(yyd).*sqrt(yyd.^2+zzd.^2);
dmin = min(min(d));

b = dmin - clearance;

end
