function [ForceDirection, MomentDirection] = rotateElement(NodePos)

ForceDirection = [0 0 1]; 
MomentDirection = [0 1 0]; 

% if abs(NodePos(end,3)-NodePos(1,3)) > 1e-6;
%     XAngle = acosd((NodePos(end,2)-NodePos(1,2))/(norm(NodePos(end,2:3)-NodePos(1,2:3))));
% else
%     XAngle = 0;
% end
% YAngle = 0;
% if abs(NodePos(end,2)-NodePos(1,2)) > 1e-6;
%     ZAngle = acosd((NodePos(end,2)-NodePos(1,2))/(norm(NodePos(end,1:2)-NodePos(1,1:2))));
% else 
%     ZAngle = 0;
% end
% TgX = [1 0 0; 0 cosd(XAngle) -sind(XAngle) ; 0 sind(XAngle) cosd(XAngle)]; % Determine the rotation matrix around the global x axis
% TgY = [cosd(YAngle) 0 sind(YAngle) ; 0 1 0; -sind(YAngle) 0 cosd(YAngle)]; % Determine the rotation matrix around the global y axis
% TgZ = [cosd(ZAngle) -sind(ZAngle) 0 ; sind(ZAngle) cosd(ZAngle) 0 ; 0 0 1]; % Determine the rotation matrix around the global z axis
% Tg = TgX*TgY*TgZ; % Define the total rotation matrix for the support angles
% 
% ForceDirection = ForceDirection*Tg;
% MomentDirection = MomentDirection*Tg;

vector = NodePos(end,:)-NodePos(1,:); 

if abs(vector(3)) > 1e-6
    ForceDirection = ForceDirection*[1, 0, 0; 0, vector(2)/sqrt(vector(2)^2 + vector(3)^2), vector(3)/sqrt(vector(2)^2 + vector(3)^2) ; 0, -vector(3)/sqrt(vector(2)^2 + vector(3)^2), vector(2)/sqrt(vector(2)^2 + vector(3)^2)]./norm(ForceDirection);
    MomentDirection = MomentDirection*[1, 0, 0; 0, vector(2)/sqrt(vector(2)^2 + vector(3)^2), vector(3)/sqrt(vector(2)^2 + vector(3)^2) ; 0, -vector(3)/sqrt(vector(2)^2 + vector(3)^2), vector(2)/sqrt(vector(2)^2 + vector(3)^2)]./norm(MomentDirection);
end

% lambdaOZ = cross(lambdaOX,lambdaOY);
% 
% Tg = [lambdaOX ; lambdaOY ; lambdaOZ];
% 
% ForceDirection = ForceDirection*Tg;
% MomentDirection = MomentDirection*Tg;

end