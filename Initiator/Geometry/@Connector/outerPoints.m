function [X,Y,Z] = outerPoints(obj)
%OUTERPOINTS returns the connectors' outer points in a X Y Z mesh

% Generate geometry (to position Sections)
obj.getGeometry;

% Get points in global reference frame
N = length(obj.Sections);
X = zeros(2,N); Y=X; Z=X;
for i = 1:N
    X(:,i) = [obj.Sections(i).Position(1) + obj.Sections(i).Upper(1,1);  ...
              obj.Sections(i).Position(1) + obj.Sections(i).Upper(end,1)];
    Y(:,i) = [obj.Sections(i).Position(2);  obj.Sections(i).Position(2)];
    Z(:,i) = [obj.Sections(i).Position(3) + obj.Sections(i).Upper(1,2);  ...
              obj.Sections(i).Position(3) + obj.Sections(i).Upper(end,2)];
end

if obj.Mirror
    X = fliplr(X);
    Y = fliplr(-Y);
    Z = fliplr(Z);
end

end

% Jelle Boersma (2016)