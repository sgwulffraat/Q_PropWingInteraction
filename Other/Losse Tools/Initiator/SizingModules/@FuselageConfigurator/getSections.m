function [Sections] = getSections(obj,x0,w,CabinHeight,CenterAirfoil,Cabin)
% Create sections structure with all section's data for the outside-in method.

% Compute height definitions on center of cross-sections by
% interpolation of the center airfoil
h1 =  interp1(CenterAirfoil(:,1),CenterAirfoil(:,2),x0)-CabinHeight;
h2 = ones(1,length(x0))*CabinHeight;
h3 = -interp1(CenterAirfoil(:,1),CenterAirfoil(:,3),x0);

% Produce sections
L = length(x0);
SectionArray = cell(1,L);
for i = 1:L
    SectionArray{i} = FuselageConfigurator.getSection(h1(i),h2(i),h3(i),w(i));
end

% Sort sections in proper order
FN = fieldnames(SectionArray{1});
for i = 1:length(FN)
    values = zeros(1,L);
    for j = 1:L
        values(j) = SectionArray{j}.(FN{i});
    end
    Sections.(FN{i}) = values;
end

Sections.x0 = x0;

end