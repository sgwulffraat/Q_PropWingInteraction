function [Distance] = getDistance(x,y)
%% Functino Description
% This function determines the perpendicular distance between a line
% between points P2 and P1, and the origin point P0

% Nick van den Dungen (2016)

%% Input
% X = [x0 x1 x2]'
% Y = [y0 y1 y2]'
x0 = x(1); y0 = y(1);
x1 = x(2); y1 = y(2);
x2 = x(3); y2 = y(3);

%% Lengths
L12 = sqrt((x2-x1)^2 + (y2-y1)^2);  % Length between point 1 and 2
L01 = sqrt((x1-x0)^2 + (y1-y0)^2);  % Length between point 0 and 1
L02 = sqrt((x2-x0)^2 + (y2-y0)^2);  % Length between point 0 and 2

%% Angles
alpha12 = atand((y2-y1)/(x2-x1));   % Angle between points 1 and 2
alpha01 = atand((y1-y0)/(x1-x0));   % Angle between points 0 and 1
alpha02 = atand((y2-y0)/(x2-x0));   % Angle between points 0 and 2

beta1   = abs(alpha12-alpha01);          
beta2   = abs(alpha12-alpha02);

%% Distances
D1 = sind(beta1)*L01;
D2 = sind(beta2)*L02;

error = (D2-D1)/D1*100; % Error between distances
tolerance = 0.01; % Tolerance [%]  

if abs(error) < tolerance
    Distance = D1;
else
    disp(['Distance1 = ', num2str(D1)]);
    disp(['Distance2 = ', num2str(D2)]);
    disp(['error     = ', num2str(error)]); 
    warning('Something went wrong in GetDistance.m')
end

end % End of GetD.m

