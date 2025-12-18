function sectionFn = InterpolatorGenerator(airfoils, epsList, nPoints)
%INTERPOLATORGENERATOR Returns a function which interpolates airfoils linearly

if nargin == 2
    nPoints = 100;
end

nFoils = numel(airfoils);

if nFoils ~= length(epsList)
    error('Number of airfoils does not match length(eta).');
end

if epsList(1) ~= 0
    error('eta(1) should be 0.');
end

if epsList(end) ~= 1
    error('eta(end) should be 1.');
end

nHalf = ceil(nPoints/2);

airfoilX = zeros(2*nHalf, nFoils);
airfoilZ = zeros(2*nHalf, nFoils);
for idx = 1:nFoils
    % split airfoil
    [upper, lower] = airfoils(idx).resampleAirfoil(nHalf, true);
    
    % concatenate upper & lower curves
    airfoilPoints = [flipud(upper); lower];
    airfoilX(:, idx) = airfoilPoints(:,1);
    airfoilZ(:, idx) = airfoilPoints(:,2);
end

controllerHandle = airfoils(1).Controller;

sectionFn = @(epsilon) Airfoil(controllerHandle,[interp1(epsList, airfoilX', epsilon)'...
    interp1(epsList, airfoilZ', epsilon)']);

end