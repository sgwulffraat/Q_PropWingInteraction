function [y_c, z_cUp, z_cLow] = findt_cBetweenSpars(AirfoilName,x_cStart,x_cEnd)
% This function determines the t_c ratio of an airfoil at a specific x_c location

AirfoilDIR = './Input/AirfoilData/'; % Specify the airfoil input file directory

Data = importdata(strcat(AirfoilDIR,AirfoilName,'.dat')); % Import the airfoil coordinate data 

for i = 1:length(Data(:,1));
    if Data(i+1,1) > Data(i,1)
        ix = [1, i-1 ; i, length(Data(:,1))]; % Determine the indices at which the upper and lower side start and end
        break
    end
end

Data(ix(1,1):ix(1,2),:) = flip(Data(ix(1,1):ix(1,2),:),1); % Flip the lower side of the airfoil coordinates, such that they run from aft to nose

y_c = linspace(x_cStart,x_cEnd,100);
z_c = zeros(2,100); % Initiate the vector containing a y coordinate for both the upper and lower side
for j = 1:100
    for i = 1:2
        ixLocal = find(Data(ix(i,1):ix(i,2),1)>y_c(j),1); % Determine the local index at which x_c exceeds the required x_c
        ixAfter = ix(i,1)+ixLocal-1; % Find the global index of the element after the required x_c
        ixBefore = ix(i,1)+ixLocal-2; % Find the global index of the element before the required x_c
        Xafter = Data(ixAfter,1); % Find the x_c value of the element after the required x_c
        Xbefore = Data(ixBefore,1); % Find the x_c value of the element before the required x_c
        z_c(i,j) = Data(ixBefore,2)+(y_c(j)-Xbefore)/(Xafter-Xbefore)*(Data(ixAfter,2)-Data(ixBefore,2)); % Interpolate to find the y value at the required x_c location 
    end
end

y_mid = (x_cStart+x_cEnd)/2;
y_c = y_mid-y_c;
z_cUp = z_c(1,:);
z_cLow = z_c(2,:);

% y_c = linspace(y_cData(1),y_cData(end),100);
% z_cUp = interp1(y_cData,z_cUpData,y_c,'spline');
% z_cLow = interp1(y_cData,z_cLowData,y_c,'spline');

end
