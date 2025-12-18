function [Shared,Data] = formatAirfoil(obj,Upper,Lower)
% Formats coordinates of airfoil sides to usable form.
% 
% Outputs:
% 'Data' is the conventional TE>LE>TE, upper first, format.
% 'Shared' is a collection of properties at shared x-locations 
% in separate columns: [x,y_upper,y_lower,thickness,camber]

if nargin == 1
    Upper = obj.Upper;
    Lower = obj.Lower;
end

% Combine new points with original points and sort them
allX = unique([Upper(:,1); Lower(:,1)]);
allUpper = interp1(Upper(:,1),Upper(:,2),allX,'pchip',0);
allLower = interp1(Lower(:,1),Lower(:,2),allX,'pchip',0);

% Absolute distance between points
stepsUpper = sqrt(sum( diff([allX, allUpper]).^2 ,2));
% stepsLower = sqrt(sum( diff([allX, allLower]).^2 ,2));
csUpper = cumsum([0; stepsUpper]);
% csLower = cumsum([0; stepsLower]);

% Filter out overlapping points (panel codes wont work if you dont)
margin = 0.4*mean(stepsUpper); % tweaking variable
s = 0;
filter = false(size(allX));
filter(1) = true; filter(end) = true; % Force LE and TE to be included
for i = 2:length(allX)
    if csUpper(i)>=s+margin
        filter(i) = true;
        s = csUpper(i);
    end
end

% Fill in shared matrix
Shared = allX(filter);
Shared(:,2) = allUpper(filter);
Shared(:,3) = allLower(filter);

% Thickness distribution
Shared(:,4) = Shared(:,2)-Shared(:,3); 

%% Improve camber distribution
% First point of the camber line is removed and extrapolated instead. This
% replaces the leading edge and guarantees a smooth camber line.
% 
% camber = (Shared(:,2)+Shared(:,3))/2;
% yLE = interp1(Shared(2:3,1),camber(2:3),0,'linear','extrap');
% if yLE>0.001
%     Shared(1,2:4) = yLE;
%     Lower(1,2) = yLE;
% end

% Camber distribution
Shared(:,5) = (Shared(:,2)+Shared(:,3))/2;

% Remove duplicates
Shared = unique(Shared,'rows','stable');

% continuous TE>LE>TE format
Data = [flipud(Upper(2:end,:)); Lower]; % remove double LE point

%% Plot filter

% figure
% ids = 1:length(allX);
% plot(ids,csUpper,ids(filter),csUpper(filter),'o')
% legend('Distance of all points','Selected points')
% title('Filtering of points')
% xlabel('Index of points')
% ylabel('Cumulative surface length')


end