function x_c = findPosMaxThickness(AirfoilName)
% This function determines the x_c ratio of an airfoil at the position of maximum thickness

AirfoilDIR = './Input/AirfoilData/'; % Specify the airfoil input file directory

Data = importdata(strcat(AirfoilDIR,AirfoilName,'.dat')); % Import the airfoil coordinate data 

for i = 1:length(Data(:,1));
    if Data(i+1,1) > Data(i,1)
        ix = [1, i-1 ; i, length(Data(:,1))]; % Determine the indices at which the upper and lower side start and end
        break
    end
end

Data(ix(1,1):ix(1,2),:) = flip(Data(ix(1,1):ix(1,2),:),1); % Flip the lower side of the airfoil coordinates, such that they run from aft to nose

x_cs = Data(ix(1,1):ix(1,2),1); % Determine the x_c locations at which the airfoil thickness will be evaluated
t_cs = Data(ix(1,1):ix(1,2),2) - interp1(Data(ix(2,1):ix(2,2),1),Data(ix(2,1):ix(2,2),2),x_cs,'spline'); % Use an interpolation to define the t_c at each x_c location

x_c = x_cs(t_cs==max(t_cs)); % Determine at which x_c location the thickness is maximum

end