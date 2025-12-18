function [SeatsX,SeatsY,SeatsZ] = RowLogic(obj,ClassData,ArrClass)
% Converts CabinConfigurator seating coordinates in a loading order matrix
%   for center-of-gravity calculations.
%
% Input: A struct with multiple classes, each with a list of (x,y)
%   coordinates which indicate the individual seats. (y: longitudinal)
% Output: Cell array with back-to-front seating order coordinates.
%   Order only gives the longitudinal coordinates per seat to be filled in
%   the correct order. OrderXY gives the same list with coordinates in
%   [longitudinal,lateral] format
%
% Jelle Boersma 2015

%% Load class coordinates
% load(file)
% EC = SeatCoordinates.EC;
% BC = SeatCoordinates.BC;
% FC = SeatCoordinates.FC;
% clear SeatCoordinates

% figure
% plot(EC(:,1),EC(:,2),'ro')
% hold on
% plot(FC(:,1),FC(:,2),'bo')
% plot(BC(:,1),BC(:,2),'go')
% plot([0 0],[0 max(EC(:,2))],'k--')
% plot(-EC(:,1),EC(:,2),'ro');
% plot(-FC(:,1),FC(:,2),'bo')
% plot(-BC(:,1),BC(:,2),'go')
% hold off
% axis equal

% ClassData = EC;

%% Per class, load arrangement of a row
[yrows,idx,~] = unique(ClassData(:,1));
idx = [idx; length(ClassData(:,1))+1];
nr = length(yrows);
r=cell(nr,1); arr = r;
for i = 1:nr;
    r{i} = ClassData(idx(i):idx(i+1)-1,2).';
    [arr{i}] = arrangement(r{i},ArrClass);
end

%% Per class, implement seating order for a single row
% This part assumes each aisle can place one person on either side at the
% same time. Also, there are no aisles at the end or start of a row.

priority = cell(nr,1);
for i = 1:nr % loop over rows
    A = arr{i};
    % Divide seats to specific aisles
    aisles = A(1);
    for j = 2:length(A)-1
        split = A(j)/2;
        if mod(A(j),2) 	% if A(j) is odd
            split = split+0.5;
        end
        aisles = [aisles, split, A(j)-split];
    end
    if length(A)>1
        aisles = [aisles A(end)];
    else % only 1 seat in the row
        priority{i} = 1;
        continue
    end
    na = length(aisles)/2;
    
    % Make an aisle fill its seats in correct order
    seats = [];
    for j = 1:na;
        aisle = [1:aisles(j*2-1), aisles(j*2):-1:1];
        seats = [seats aisle];
    end
    priority{i} = seats;
end

%% Arrange data in class order
% List of longitudinal coordinates of seats, separated by seating order in
% the priority list (first all 1, then 2, then 3).
% Lateral position is ignored, but could be included for plots. Note:
% Assymmetrical loading is common if rows have odd-numbered seats abreast.

for order = 1:3
    priorityOrderX = [];
    priorityOrderY = [];
    for i = 1:nr;
        prioritySeats = priority{i}==order;
        longCoord = ones(sum(prioritySeats),1)*yrows(i);
        latCoord = r{i}(prioritySeats).';
        priorityOrderX = [priorityOrderX; longCoord];
        priorityOrderY = [priorityOrderY;  latCoord];
    end
    SeatsX{order} = priorityOrderX;
    SeatsY{order} = priorityOrderY;
    SeatsZ{order} = ones(length(priorityOrderX),1).*ClassData(1,3);
end

%% Plot test

% figure
% hold on
% plot(OrderXY{1}(:,2),OrderXY{1}(:,1),'x');
% plot(OrderXY{2}(:,2),OrderXY{2}(:,1),'kx');
% plot(OrderXY{3}(:,2),OrderXY{3}(:,1),'rx');
%plot(ClassData(:,1),ClassData(:,2),'ko');
% hold off

end

function [arrRow] = arrangement(rowIn,arrClass)
% Check if row uses the arrangement of the class
% Input: lateral seat coordinates in a row
%        arrangement used for this class
% Output: local arrangement of this row

% If all seats are placed, arrangement is good
if length(rowIn) == sum(arrClass);
    arrRow = arrClass;
    return
else % Find the local arrangement
    if length(rowIn)>1
        idR = find(round(diff(rowIn)-min(diff(rowIn)),4)); % Actual seat index to the left of aisle
        if isempty(idR) % Even spacing of all seats >> all spaces are aisles
            idR = 1:length(rowIn)-1;
        end
        arrRow = [idR(1) diff([idR length(rowIn)])]; % use idR to calculate arrangement
    else
        arrRow = [1];
    end
end

% % Hardcoded cases, since diff does not work properly for 1 or 2 values
% if length(rowIn) == 1; 
%     arrRow = [1 1];
%     rowOut = [-fliplr(rowIn) rowIn];
%     return
% elseif length(rowIn) == 2;
%     if rowIn(1) == 0;
%         arrRow = [1 1 1];
%         rowOut = [-rowIn(2) rowIn];
%     elseif rowIn(2)-rowIn(1) > 2*rowIn(1) % Aisle between seats 1 and 2
%         arrRow = [1 2 1];
%         rowOut = [-fliplr(rowIn) rowIn];
%     else % center aisle
%         arrRow = [2 2];
%         rowOut = [-fliplr(rowIn) rowIn];
%     end
%     return
% end
% 
% % seat index outboard from an aisle
% if diff([0 rowIn(1)])*2 > diff(rowIn(1:2)) % center aisle
%     aisles = find(round( (diff([-rowIn(1) rowIn])-min(diff([-rowIn(1) rowIn])))*100 ));
% else
%     aisles = find(round( (diff(rowIn)-min(diff(rowIn)))*100 ))+1;
% end
% % Logic explanation:
% % difference between seats is maximum over an aisle. A non-zero value 
% % is found for aisle jumps if minimum diff (including symmetry 
% % at 0 to row(1)) is substracted from all diff values. 
% % Find function will identify the index of the largest diff
% % Rounding these values after multiplying with 100 does not change 
% % the index, but prevents errors with aisles narrower than 0.5 m.
% 
% % % arrangement of half-fuselage 
% arrRow = [diff(aisles) length(rowIn)-aisles(end)+1];
% 
% % arrangement of full fuselage
% if rowIn(1) > min(diff(rowIn))                      % aisle in symmetry plane
%     arrRow = [fliplr(arrRow) arrRow];
%     rowOut = [-fliplr(rowIn) rowIn];
% elseif rowIn(1) == 0                              % seat on symmetry plane
%     arrRow = [fliplr(arrRow) (aisles(1)-1)*2-1 arrRow];
%     rowOut = [-fliplr(rowIn) rowIn(2:end)];
% else                                            % seats around symmetry plane
%     arrRow = [fliplr(arrRow) (aisles(1)-1)*2 arrRow];
%     rowOut = [-fliplr(rowIn) rowIn];
% end
end
