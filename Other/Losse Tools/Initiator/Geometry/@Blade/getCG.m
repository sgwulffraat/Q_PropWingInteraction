function [CG] = getCG(obj)
%GETCG Calculates the centre of gravity of the wing

obj.getGeometry;

% Roskam
if strcmp(obj.Type,'MainWing')
    LEpos = obj.getPosOnLeadingEdge(0.35);
    TEpos = obj.getPosOnTrailingEdge(0.35);
    frontSparPos = LEpos + obj.SparPositions(1)*(TEpos - LEpos);
    rearSparPos = LEpos + obj.SparPositions(end)*(TEpos - LEpos);

    CG = frontSparPos + 0.7*(rearSparPos-frontSparPos);
else
    LEpos = obj.getPosOnLeadingEdge(0.38);
    TEpos = obj.getPosOnTrailingEdge(0.38);
    
    CG = LEpos + 0.42*(TEpos-LEpos);
end

% % CG at 0.40c point of MAC (Raymet page 398)
% fraction = 0.4;
% 
% [~,X,Y,Z] = obj.meanAeroChord;
% 
% [X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
% [X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);
% 
% CG(1) = X(1) + diff(X)*fraction;
% CG(2) = Y(1) + diff(Y)*fraction;
% CG(3) = Z(1) + diff(Z)*fraction;

if obj.Symmetric
    CG(2) = 0;
end

% [CG(1),CG(2),CG(3)] = obj.rotate(CG(1),CG(2),CG(3),obj.Orientation);
% [CG(1),CG(2),CG(3)] = obj.translate(CG(1),CG(2),CG(3),obj.Position);

end

