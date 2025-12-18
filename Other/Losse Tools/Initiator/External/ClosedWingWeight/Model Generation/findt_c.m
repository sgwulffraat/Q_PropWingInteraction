function t_c = findt_c(AirfoilName,x_c)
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

y = zeros(2,1); % Initiate the vector containing a y coordinate for both the upper and lower side
for i = 1:2
    ixLocal = find(Data(ix(i,1):ix(i,2),1)>x_c,1); % Determine the local index at which x_c exceeds the required x_c
    ixAfter = ix(i,1)+ixLocal-1; % Find the global index of the element after the required x_c
    ixBefore = ix(i,1)+ixLocal-2; % Find the global index of the element before the required x_c
    Xafter = Data(ixAfter,1); % Find the x_c value of the element after the required x_c
    Xbefore = Data(ixBefore,1); % Find the x_c value of the element before the required x_c
    y(i,1) = Data(ixBefore,2)+(x_c-Xbefore)/(Xafter-Xbefore)*(Data(ixAfter,2)-Data(ixBefore,2)); % Interpolate to find the y value at the required x_c location 
end

t_c = abs(y(1)-y(2)); % Determine the t_c value at the required x_c location by taking the difference between the upper and lower airfoil side 

end
