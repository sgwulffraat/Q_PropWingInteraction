function [Upper,Lower] = separateAirfoil(obj,Data,SourceData,split)
% Function separates the airfoil 'Data' into the
%  'Upper' and 'Lower' surfaces by separating the
%  coordinates at index 'split'.
% Upper and Lower are given in LE to TE format.

% Extract data from airfoil object if not given
if nargin < 4
    split = obj.split;
end
if nargin < 3
    SourceData = obj.SourceData;
end
if nargin < 2
    Data = obj.SourceData;
end

% Identify sides
try
    SwitchStep = round(SourceData(split,1)-SourceData(split+1),8);
catch
    keyboard
end
if SwitchStep==0 || SwitchStep==1
    split2 = split+1;
else
    split2 = split;
end

side{1} = Data(1:split,:);
sourceSide{1} = SourceData(1:split,:);
side{2} = Data(split2:end,:);
sourceSide{2} = SourceData(split2:end,:);

%% Identify and sort sides

% Identify the upper side by integrating the areas below the points
area = [0 0];
for i=1:2
    reversed = sign( trapz(sourceSide{i}(:,1),1:length(sourceSide{i}(:,1))) ); % -1 if data is from 1 to 0
    area(i) = trapz(sourceSide{i}(:,1),sourceSide{i}(:,2))*reversed;
end
[~,upperIndex] = max(area);

for i=1:2
    if upperIndex == i % Upper side
        if sourceSide{i}(1,1) > sourceSide{i}(end,1) % Starts at TE
            Upper = flipud(side{i});
        else % Starts at LE
            Upper = side{i};
        end
    else % Lower side
        if sourceSide{i}(1,1) > sourceSide{i}(end,1) % Starts at TE
            Lower = flipud(side{i});
        else % Starts at LE
            Lower = side{i};
        end
    end
end

if ~exist('Lower','var')
    keyboard
end

%% Check for blunt trailing edge
% Sides do not meet at 1 point, so close the airfoil while being monotonic
% increasing in X (so not at X=1, but slightly further at 1+10^-6).

% RE: This is moronic
% if round(Upper(end,2)-Lower(end,2),5) > 0
%     Upper(end+1,:) = [1+10^-6, 0];
%     Lower(end+1,:) = [1+10^-6, 0];
% end

%% Remove repeated x-coordinates
% Guarantees monotonic increasing x
Upper = Upper([true; diff(Upper(:,1))~=0], :);
Lower = Lower([true; diff(Lower(:,1))~=0], :);


end