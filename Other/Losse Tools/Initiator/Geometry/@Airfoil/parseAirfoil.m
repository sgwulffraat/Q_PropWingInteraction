function [Data,split] = parseAirfoil(obj,Data)
% Parses the data read from an airfoil data file to guarantee a consistent format. 
% Outputs are the coordinates normalized to the chord length, plus the last point
% of the first side given by Data.
% Blunt or open edges are allowed.

%% Transpose data
if size(Data,2) > 10
    Data = Data';
end

%% Remove large numbers not part of airfoil 
% (most of the time this is header info) and NaNs
Data(any(Data > 10,2),:) = [];
Data(:,any(Data > 10,1)) = [];
Data(all(isnan(Data),2),:) = [];
Data(:,all(isnan(Data),1)) = [];

%% Translate, rotate and normalize
% Places LE at (0,0) and TE at (1,0)

% LE at x=0
[translate_x,iLE] = min(Data(:,1));
Data(:,1) = Data(:,1)-translate_x;
% LE at y=0
translate_y = Data(iLE,2);
Data(:,2) = Data(:,2)-translate_y;
% TE at y=0
[~,iTE] = max(Data(:,1));
angle = atan(Data(iTE,2)/Data(iTE,1)); % counter-clockwise:positive
rotation = [cos(angle) sin(angle); -sin(angle) cos(angle)];
for i = 1:size(Data,1)
    Data(i,:) = (rotation*Data(i,:)')';
end
% TE at x=1
[scale,iTE] = max(Data(:,1));
Data = Data./scale;

%% Check for blunt or open trailing edge
% It is possible for the trailing edge to be two separate points, 
% only one of which is placed at (1,0).

% Get trailing edge of other side
notTE = true(size(Data,1),1);
notTE(iTE) = false;
[~,iTE2] = max(Data(notTE,1));
if iTE2>=iTE
    iTE2 = iTE2+1; % add 1 because we took out original TE
end

bluntness = sqrt(sum((Data(iTE,:)-Data(iTE2,:)).^2)); % absolute distance iTE and iTE2
if round(abs(bluntness),8) ~= 0
    % Rotate back so that both iTE and iTE2 points are symmetrical around y=0.
    angle = asin(bluntness/2 /Data(iTE2,1)) * sign(Data(iTE2,2)+Data(iTE,2));
    rotation = [cos(angle) sin(angle); -sin(angle) cos(angle)];
    for i = 1:size(Data,1)
        Data(i,:) = (rotation*Data(i,:)')';
    end
    scale = max(Data(:,1));
    Data = Data./scale;
    Data([iTE; iTE2],1) = 1; % Force both sides to end on x=1
end

%% Remove repeated points
% Does not yet guarantee monotonic increasing x
dataT = unique(Data(2:end-1,:),'rows','stable');
Data = [Data(1,:); dataT; Data(end,:)];

%% Find split point
% Index of point separating two sides (last point on first side)
split = find(Data(2:end-1,1)==0 | Data(2:end-1,1)==1, 1) + 1;

% Separation of data in Upper and Lower surface done in 'separateAirfoil.m'

end