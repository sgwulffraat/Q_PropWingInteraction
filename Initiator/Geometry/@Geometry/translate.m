function [X,Y,Z] = translate(X,Y,Z,vector)
%TRANSLATE Translates XYZ-data with by vector
X = X + vector(1);
Y = Y + vector(2);
Z = Z + vector(3);
end

