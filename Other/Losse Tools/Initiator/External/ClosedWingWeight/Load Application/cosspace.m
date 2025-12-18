function x = cosspace(startPoint, endPoint, numPoints)
% Create a cosine spaced vector between a start and end point
x(numPoints)=endPoint; % Define the first entry of the vector
x(1)=startPoint; % Define the last entry of the vector
midPoint = (endPoint-startPoint)/2; % Determine the mid point of the vector, the spacing is symmetry around this mid point

angleInc = pi/(numPoints-1); % Define the angle increments in the vector

curAngle=angleInc; % Start at the first angle
for idx = 2:ceil(numPoints/2)
    x(idx)=startPoint+midPoint*(1-cos(curAngle)); % Define the vector entry between the start and mid point
    x(end-(idx-1))=x(end-(idx-2))-(x(idx)-x(idx-1)); % Define the entry between the mid and end point using the symmtry characteristic
    curAngle=curAngle+angleInc; % Update to the next angle
end
