function generate(obj)
%GENERATE Generates the prandtl-wing connector

pointA1 = obj.FromPart.getPosOnLeadingEdge(1);
pointA2 = obj.FromPart.getPosOnTrailingEdge(1);

pointB1 = obj.ToPart.getPosOnLeadingEdge(1);
pointB2 = obj.ToPart.getPosOnTrailingEdge(1);

dihedralA = obj.FromPart.Dihedrals(end);
dihedralB = obj.ToPart.Dihedrals(end);

twistA = obj.FromPart.Twists(end) + obj.FromPart.Orientation(2);
twistB = obj.ToPart.Twists(end) + obj.ToPart.Orientation(2);

% distance between tips 1=LE 2=TE
distance1 = pointB1 - pointA1;
distance2 = pointB2 - pointA2;

fromSection = obj.FromPart.Sections(end).copy;
toSection = Airfoil.invert(obj.ToPart.Sections(end));

obj.Position = pointA1;

switch obj.Shape
    case 'Bezier'
        
        % lines which intersect at circle centre
        l1 = [pointA1(2) pointA1(3) ...
            pointA1(2)+distance1(3)/tand(dihedralA) pointB1(3)];
        l2 = [pointB1(2) pointB1(3) ...
            pointB1(2)+distance1(3)/tand(-dihedralB) pointA1(3)];
        
        % get third bezier point
        [pointC1(2),pointC1(3)] = obj.lineintersect(l1,l2);
        pointC1(1) = mean([pointA1(1) pointB1(1)]);
        
        % same for TE
        l1 = [pointA2(2) pointA2(3) ...
            pointA2(2)+distance2(3)/tand(dihedralA) pointB2(3)];
        l2 = [pointB2(2) pointB2(3) ...
            pointB2(2)+distance2(3)/tand(-dihedralB) pointA2(3)];
        
        [pointC2(2),pointC2(3)] = obj.lineintersect(l1,l2);
        pointC2(1) = mean([pointA2(1) pointB2(1)]);
        
        P1 = [pointA1' pointC1' pointB1'];
        P2 = [pointA2' pointC2' pointB2'];
        A = [0.005 0.005 1];
        
        % Create bezier curves of edges
        LeadingEdge = obj.generateBezier(P1,A,100);
        TrailingEdge = obj.generateBezier(P2,A,100);
        
        % Resample edges of Connector to the grid size
        [XLE,YLE,ZLE] = Geometry.interpS(LeadingEdge,obj.vGridSize);        
        [XTE] = Geometry.interpS(TrailingEdge,obj.vGridSize);
        
        chords = XTE - XLE;
        twists = linspace(twistA,-twistB,obj.vGridSize);
        phi = linspace(dihedralA,180+dihedralB,obj.vGridSize);
        
        partOrientation = [phi(1) 0 0];
        
        sectionGenerator = Airfoil.InterpolatorGenerator([fromSection toSection],...
            [0 1], size(fromSection.Data,1));
        
        sections = Airfoil.empty;
        for idx = 1:obj.vGridSize
            epsilon = (idx-1)*(1/(obj.vGridSize-1));
            section = sectionGenerator(epsilon);
            section.Chord = chords(idx);
            section.Twist = twists(idx);
            section.Position = [XLE(idx),YLE(idx),ZLE(idx)];
            section.Orientation = [phi(idx) 0 0];
            sections(idx) = section;
        end
        
    case 'Straight'
        diffA = pointA2 - pointA1;
        diffB = pointB2 - pointB1;
        
        connectorAngle = atand(distance1(3)/distance1(2));
        partOrientation = obj.Orientation + [connectorAngle 0 0];
        chords = [norm(diffA) norm(diffB)];
        twists = [0 0];
        Points = [pointA1 ; pointB1];
        obj.vGridSize = 2;
        
        % Generate airfoil objects 
        sections = [fromSection toSection];
        for idx = 1:2
            sections(idx).Chord = chords(idx);
            sections(idx).Twist = twists(idx);
            sections(idx).Position = Points(idx,:);
            sections(idx).Orientation = partOrientation;
        end
        
    case 'StraightFillet'
        diffA = pointA2 - pointA1;
        diffB = pointB2 - pointB1;
        
        connectorAngle = atand(distance1(3)/distance1(2));
        tipChords = [norm(diffA) norm(diffB)];
        tipTwists = [twistA -twistB];
        
        % Fillet radius equal to the tip chord * ratio
        rRatio = obj.Controller.getSetting('ConnectorFilletRatio');
        filletRadii = rRatio * [norm(diffA) norm(diffB)];
        
        % extend leading edge curves
        [Xf, Yf, Zf] = obj.FromPart.outerPoints; % front
        [Xa, Ya, Za] = obj.ToPart.outerPoints; % aft
        
        frontLeLine = createLine3d([Xf(1,end-1) Yf(1,end-1) Zf(1,end-1)], ...
            [Xf(1,end), Yf(1,end), Zf(1,end)]);
        frontTipVector = normalizeVector3d(frontLeLine(4:6));
        
        aftLeLine = createLine3d([Xa(1,end-1) Ya(1,end-1) Za(1,end-1)], ...
            [Xa(1,end), Ya(1,end), Za(1,end)]);
        aftTipVector = normalizeVector3d(aftLeLine(4:6));
        
        straightConnectorLine = createLine3d(pointA1, pointB1);
        connectorVector = normalizeVector3d(straightConnectorLine(4:6));
        
        % calculate spherical angles (vectors should point away from corner)
        angles = [vectorAngle3d(-1*frontTipVector, connectorVector) ...
            vectorAngle3d(-1*connectorVector, -1*aftTipVector)];
        
        % add length for fillet
        extraLength = filletRadii .* cot(angles/2);
        
        frontExtentLength = extraLength(1) * frontTipVector;
        aftExtentLength = extraLength(2) * aftTipVector;
        
        frontExtentLine = createLine3d(pointA1, ...
            frontExtentLength(1), frontExtentLength(2), frontExtentLength(3));
        
        aftExtentLine = createLine3d(pointB1, ...
            aftExtentLength(1), aftExtentLength(2), aftExtentLength(3));
        
        % create connector line
        connectorLine = createLine3d(pointA1 + frontExtentLength,...
            pointB1 + aftExtentLength);
        
        % create fillets
        frontFillet = createFillet3d(frontExtentLine, connectorLine, ...
            filletRadii(1), 100);
        aftFillet = createFillet3d(connectorLine, aftExtentLine, ...
            filletRadii(2), 100);
        
        % use intermediate foil for the middle part of the connector
        sectionGenerator = Airfoil.InterpolatorGenerator([fromSection toSection],...
            [0 1], size(fromSection.Data,1));
        
        % calculate curve lengths
        frontFilletLength = sum(sqrt(sum(diff(frontFillet).^2,2)));
        aftFilletLength = sum(sqrt(sum(diff(aftFillet).^2,2)));
        connectorLength = sqrt(sum((aftFillet(end,:)-frontFillet(end,:)).^2));
        
        totalLength = frontFilletLength + aftFilletLength + connectorLength;
        
        % calculate chord lengths
        connectorChords = interp1([0 totalLength], tipChords, ...
            [frontFilletLength totalLength-aftFilletLength]);
        
        connectorTwists = interp1([0 totalLength], tipTwists, ...
            [frontFilletLength totalLength-aftFilletLength]);
        
        % front fillet sections
        nSections = ceil(obj.vGridSize/2);
        sectionEpsilons = linspace(0,0.5,nSections);
        lePositions = interp1(linspace(0,1,size(frontFillet,1)),frontFillet,linspace(0,1,nSections));
        dihedral = linspace(dihedralA, connectorAngle, nSections);
        chords = linspace(tipChords(1), connectorChords(1), nSections);
        twists = linspace(tipTwists(1), connectorTwists(1), nSections);
        
        sections = Airfoil.empty;
        for idx = 1:nSections
            section = sectionGenerator(sectionEpsilons(idx));
            section.Chord = chords(idx);
            section.Twist = twists(idx);
            section.Position = lePositions(idx,:);
            section.Orientation = [dihedral(idx) 0 0];
            sections(idx) = section;
        end
        nFront = length(sections);
        
        partOrientation = obj.Orientation + sections(1).Orientation;
        
        % aft fillet sections
        sectionEpsilons = linspace(0.5,1,nSections);
        lePositions = interp1(linspace(0,1,size(aftFillet,1)),aftFillet,linspace(0,1,nSections));
        dihedral = linspace(connectorAngle, 180+dihedralB, nSections);
        chords = linspace(tipChords(2), connectorChords(2), nSections);
        twists = linspace(tipTwists(2), connectorTwists(2), nSections);
        for idx = 1:nSections
            section = sectionGenerator(sectionEpsilons(idx));
            section.Chord = chords(idx);
            section.Twist = twists(idx);
            section.Position = lePositions(idx,:);
            section.Orientation = [dihedral(idx) 0 0];
            sections(idx+nFront) = section;
        end
        
    otherwise
        error('Unknown connector shape!');
        
end

obj.Sections = sections;
obj.Location = obj.FromPart;
% Build Loft out of section
obj.Surface = Loft(obj.Controller);
obj.Surface.Sections = sections;
obj.Surface.Orientation = partOrientation;
obj.Surface.uGrid = obj.uGridSize;
obj.Surface.vGrid = 2;
[X,Y,Z] = obj.Surface.getGeometry;

obj.X = X;
obj.Y = Y;
obj.Z = Z;

generate@Part(obj);

end

