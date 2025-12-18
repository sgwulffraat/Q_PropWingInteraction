function [X,Y,Z] = outerPoints(obj)
%OUTERPOINTS returns the wing planform's outer points.
% Output is given in a X Y Z mesh, with columns representing
% separate sections, while the 2 rows indicate the LE and TE.

% Generate geometry (to position Sections)
obj.getGeometry;

% Get points in global reference frame
N = length(obj.Sections);
X = zeros(2,N); Y=X; Z=X;
for i = 1:N
    X(:,i) = [obj.Sections(i).Position(1) + obj.Sections(i).Upper(1,1);  ...
              obj.Sections(i).Position(1) + obj.Sections(i).Upper(end,1)];
    Y(:,i) = [obj.Sections(i).Position(2);  obj.Sections(i).Position(2)];
    Z(:,i) = [obj.Sections(i).Position(3);  ...
              obj.Sections(i).Position(3)];
end


end

% Jelle Boersma (2016)