function [lambda, lambdas] = directionCosines(Model)
% directionCosines determines the 12x12 direction cosine matrices between the local and global beam element coordinate systems 

lambda = cell(length(Model.l),1); % Initiate the 3x3 direction cosine matrices
lambdas = cell(length(Model.l),1); % Initiate the 12x12 direction cosine matrices

for i = 1:length(Model.l)

NodePositions = getBeamNodePos(Model,i);
LEPositions = getBeamNodeLEPos(Model,i);
vector = NodePositions(2,:)-NodePositions(1,:); % Determine the vector between to subsequent beam nodes

% NodeStart = getBeamNodePos(Model,1);
% NodeEnd = getBeamNodePos(Model,length(Model.l));
% vector = NodeEnd(2,:)-NodeStart(1,:);


lambdaOX = [vector(1) vector(2) vector(3)]./norm(vector); % Determine the unit vector in local x direction, which points from one node to the next
% for j = 1:3
%     if abs(lambdaOX(j))<1e-12
%         lambdaOX(j) = 0;
%     end
% end

B = zeros(3,1);
B(abs(lambdaOX) == max(abs(lambdaOX))) = lambdaOX(abs(lambdaOX) == max(abs(lambdaOX)))/abs(lambdaOX(abs(lambdaOX) == max(abs(lambdaOX))));
if all(B == [1; 0 ;0])
    if abs(vector(3))>(abs(vector(2)))
        if vector(3) > 0
            B = [0; 0 ;1]; %% FOR LATERAL WINGS WITH MORE X-DISTANCE THAN Z-DISTANCE
        else
            B = [0;0;-1];
        end
    else 
        if vector(2)>0
            B = [0; 1 ;0];
        else
            B = [0; -1;0];
        end
    end
end
% B = [0 1 0]';
A = lambdaOX';

if all(A == B)
    Tg = [ 1 0 0; 0 1 0; 0 0 1];
else
    GG = [dot(A,B) -norm(cross(A,B)) 0; norm(cross(A,B)) dot(A,B) 0; 0 0 1];
    FF = [A (B-dot(A,B)*A)/norm(B-dot(A,B)*A) cross(B,A)];
    Tg = FF*GG*inv(FF);
end

lambdaOY = Tg'*[-1 0 0]';
lambdaOY = lambdaOY';
% lambdaOY = LEPositions(1,:)-NodePositions(1,:); % Determine the unit vector in local y direction, which points in the airfoil leading edge direction
% lambdaOY = lambdaOY./norm(lambdaOY);
% 
% if (abs(vector(2)) > 1e-6) && (abs(vector(2)) > abs(vector(3)))
%     if vector(2) > 0 % Rotate the local y vector to account for the sweep angle of the beam element for outboard pointing elements
%         lambdaOY = lambdaOY*[vector(2)/sqrt(vector(1)^2 + vector(2)^2), -vector(1)/sqrt(vector(1)^2 + vector(2)^2) 0; vector(1)/sqrt(vector(1)^2 + vector(2)^2), vector(2)/sqrt(vector(1)^2 + vector(2)^2) 0; 0 0 1]./norm(lambdaOY);
%     else % Rotate the local y vector to account for the sweep angle of the beam element for inboard pointing elements
%         lambdaOY = lambdaOY*[-vector(2)/sqrt(vector(1)^2 + vector(2)^2), vector(1)/sqrt(vector(1)^2 + vector(2)^2) 0; vector(1)/sqrt(vector(1)^2 + vector(2)^2), -vector(2)/sqrt(vector(1)^2 + vector(2)^2) 0; 0 0 1]./norm(lambdaOY); 
%     end
% end
% 
% if (abs(vector(3)) > 1e-6) && (abs(vector(3)) > abs(vector(2)))  % Rotate the local y vector to account for the dihedral angle of the beam element
%     if vector(3) > 0
%         lambdaOY = lambdaOY*[vector(3)/sqrt(vector(1)^2 + vector(3)^2), 0, -vector(1)/sqrt(vector(1)^2 + vector(3)^2); 0 1 0 ; vector(1)/sqrt(vector(1)^2 + vector(3)^2), 0, vector(3)/sqrt(vector(1)^2 + vector(3)^2)]./norm(lambdaOY);
%     else
%         lambdaOY = lambdaOY*[-vector(3)/sqrt(vector(1)^2 + vector(3)^2), 0, vector(1)/sqrt(vector(1)^2 + vector(3)^2); 0 1 0 ; vector(1)/sqrt(vector(1)^2 + vector(3)^2), 0, -vector(3)/sqrt(vector(1)^2 + vector(3)^2)]./norm(lambdaOY);
%     end
% end

% for j = 1:3
%     if abs(lambdaOY(j))<1e-12
%         lambdaOY(j) = 0;
%     end
% end

lambdaOZ = cross(lambdaOX,lambdaOY); % Compute the unit vector in local z direction to complete the right handed coordinate system

lambda{i} = [lambdaOX ; lambdaOY ; lambdaOZ]; % Insert the three unit vectors into the 3x3 direction cosine matrix
lambdas{i} = [lambda{i} , zeros(3,9); zeros(3,3), lambda{i}, zeros(3,6); zeros(3,6), lambda{i}, zeros(3,3); zeros(3,9), lambda{i}]; % Insert the 3x3 matrices in the complete 12x12 direction cosine matrices for all beam elements

end

end
