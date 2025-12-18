function [position] = getPosOnSurface(obj,chordFraction,spanFraction,side)
%POSONSURFACE Get X,Y,Z position on the surface of the wing.

if abs(spanFraction)>1 || chordFraction>1 || chordFraction<0
    error('fractions must be in domain 0-1!')
end
if nargin<4
    side = 0; % Default is planform surface
else
    if side~=-1 && side~=0 && side~=1
        error('side must be -1, 0 or 1!')
    end
end

if side==0
    % Simply interpolate between leading and trailing edge
    LE = getPosOnLeadingEdge(obj,spanFraction);
    TE = getPosOnTrailingEdge(obj,spanFraction);
    position = LE+chordFraction*(TE-LE);
else
    % Get surrounding airfoils
    id = find(abs(spanFraction)<=obj.SectionPositions,1);
    id = min(max(id,2),length(obj.SectionPositions)); % truncate to feasible values
    Airfoils = obj.Sections(id-1:id);
    
    % Interpolate the normalized airfoil data "Shared" for both airfoils
    points = zeros(2,3);
    for i=1:2
        column = (5-side)/2; % number trick using side=1 (or -1) to get column 2 (or 3)
        z = interp1(Airfoils(i).Shared(:,1), Airfoils(i).Shared(:,column), chordFraction);
        point = [chordFraction,0,z]*Airfoils(i).Chord;
        [x,y,z] = Geometry.rotate(point(1),point(2),point(3),Airfoils(i).Orientation);
        [x,y,z] = Geometry.translate(x,y,z,Airfoils(i).Position);
        points(i,:) = [x y z];
    end
    
    % Interpolate between airfoils
    position = interp1(points(:,2),points,abs(spanFraction)*obj.Span/2);
    if spanFraction<0
        position(2) = -position(2);
    end
end

end