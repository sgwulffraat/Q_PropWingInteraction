function [Model] = internalLoads(Input,Model)
% This module retrieves the internal loads from the current cross-sectional design and applied external forces and moments

if strcmp(Model.CrossSection,'quad')
    Y = [Model.wAvg(:,1)/2 Model.wAvg(:,1)/2 ... 
        -Model.wAvg(:,1)/2 -Model.wAvg(:,1)/2]; % Define the local y coordinates of the hexagonal beam cross-section booms, see definitions
    Z = [-Model.hAvg(:,1)/2 Model.hAvg(:,1)/2 Model.hAvg(:,1)/2 -Model.hAvg(:,1)/2 ]; % Define the local z coordinates of the hexagonal beam cross-section booms, see definitions
    AAvg = Model.AAvg; % Define the boom areas of the hexagonal beam cross-sections
    tAvg = Model.tAvg; % Define the skin thicknesses in the hexagonal beam cross-section
    Ybar = sum(AAvg.*Y,2)./sum(AAvg,2); % Define the local y coordinate of the center of gravity of the hexagonal beam cross-section
    Ybars = [Ybar Ybar Ybar Ybar]; % Extend the centre of gravity vector
    Zbar = sum(AAvg.*Z,2)./sum(AAvg,2); % Define the local z coordinate of the center of gravity of the hexagonal beam cross-section
    Zbars = [Zbar Zbar Zbar Zbar]; % Extend the centre of gravity vector
    Iy = sum(AAvg.*(Z-Zbars).^2,2); % Determine the moment of intertia around the local y axis for the hexagonal beam elements
    Iz = sum(AAvg.*(Y-Ybars).^2,2); % Determine the moment of intertia around the local z axis for the hexagonal beam elements
    lAvg = zeros(length(Model.l),4); % Initiate the skin length array
    dA = zeros(length(Model.l),4); % Initiate the area array      
    for j = 1:3
        dA(:,j) = abs(Z(:,j).*(Y(:,j+1)-Ybar)+Z(:,j+1).*(Ybar-Y(:,j))+Zbar.*(Y(:,j)-Y(:,j+1)))/2; % Determine the area of the triangles between to succeeding booms and the centre of gravity
        lAvg(:,j) = sqrt((Y(:,j)-Y(:,j+1)).^2 + (Z(:,j)-Z(:,j+1)).^2); % Determine the length of the skin elements in the hexagonal beam elements
    end
    lAvg(:,4) = sqrt((Y(:,4)-Y(:,1)).^2 + (Z(:,4)-Z(:,1)).^2); % Determine the length of first skin element in the hexagonal beam elements
    dA(:,4) = abs(Z(:,4).*(Y(:,1)-Ybar)+Z(:,1).*(Ybar-Y(:,4))+Zbar.*(Y(:,4)-Y(:,1)))/2; % Determine the area of the triangle between booms 1, 6 and the centre of gravity 
    J = 4*sum(dA,2).^2./sum(lAvg./tAvg,2); % Determine the torsional moment of intertia of each hexagonal beam element
elseif strcmp(Model.CrossSection,'hex')
    Y = [zeros(length(Model.l),1) -Model.wAvg(:,1) -sum(Model.wAvg,2) ... 
        -sum(Model.wAvg,2) -Model.wAvg(:,1) zeros(length(Model.l),1)]; % Define the local y coordinates of the hexagonal beam cross-section booms, see definitions
    Z = [Model.hAvg/2 -fliplr(Model.hAvg)/2]; % Define the local z coordinates of the hexagonal beam cross-section booms, see definitions
    AAvg = Model.AAvg; % Define the boom areas of the hexagonal beam cross-sections
    tAvg = Model.tAvg; % Define the skin thicknesses in the hexagonal beam cross-section
    Ybar = sum(AAvg.*Y,2)./sum(AAvg,2); % Define the local y coordinate of the center of gravity of the hexagonal beam cross-section
    Ybars = [Ybar Ybar Ybar Ybar Ybar Ybar]; % Extend the centre of gravity vector
    Zbar = sum(AAvg.*Z,2)./sum(AAvg,2); % Define the local z coordinate of the center of gravity of the hexagonal beam cross-section
    Zbars = [Zbar Zbar Zbar Zbar Zbar Zbar]; % Extend the centre of gravity vector
    Iy = sum(AAvg.*(Z-Zbars).^2,2); % Determine the moment of intertia around the local y axis for the hexagonal beam elements
    Iz = sum(AAvg.*(Y-Ybars).^2,2); % Determine the moment of intertia around the local z axis for the hexagonal beam elements
    lAvg = zeros(length(Model.l),6); % Initiate the skin length array
    lAvg(:,1) = sqrt((Y(:,1)-Y(:,6)).^2 + (Z(:,1)-Z(:,6)).^2); % Determine the length of first skin element in the hexagonal beam elements
    dA = zeros(length(Model.l),6); % Initiate the area array      
    dA(:,1) = abs(Z(:,1).*(Y(:,6)-Ybar)+Z(:,6).*(Ybar-Y(:,1))+Zbar.*(Y(:,6)-Y(:,1)))/2; % Determine the area of the triangle between booms 1, 6 and the centre of gravity 
    for j = 2:6
        dA(:,j) = abs(Z(:,j).*(Y(:,j-1)-Ybar)+Z(:,j-1).*(Ybar-Y(:,j))+Zbar.*(Y(:,j-1)-Y(:,j)))/2; % Determine the area of the triangles between to succeeding booms and the centre of gravity
        lAvg(:,j) = sqrt((Y(:,j)-Y(:,j-1)).^2 + (Z(:,j)-Z(:,j-1)).^2); % Determine the length of the skin elements in the hexagonal beam elements
    end
    J = 4*sum(dA,2).^2./sum(lAvg./tAvg,2); % Determine the torsional moment of intertia of each hexagonal beam element
end

A = sum(Model.AAvg,2); % Determine the total boom area in each cross-section
E = Input.Variables.E; % Specify the Young's modulus of the material used in the primary wing structure 
G = Input.Variables.G; % Specify the shear modulus of the material used in the primary wing structure
Phiy = zeros(length(Iz),1); % Assume Phiy to be zero
Phiz = zeros(length(Iz),1); % Assume Phiz to be zero
l = Model.l; % Retrieve the length of each beam element

%% CHECK Computational error
% Iz(:) = ones(length(Iz),1)*Iz(1);
% Iy(:) = ones(length(Iy),1)*Iy(1);
% J(:) = ones(length(J),1)*J(1);
% l(1:length(Model.l)/3) = ones(length(Model.l)/3,1);
% l(length(Model.l)/3+1:2*length(Model.l)/3) = 0.25*ones(length(Model.l)/3,1);
% l(2*length(Model.l)/3+1:3*length(Model.l)/3) = ones(length(Model.l)/3,1);

StiffnessMatricesLocal = cell(length(Model.l),1); % Initiate a cell array for the local stiffness matrices of all beam elements
for i = 1:length(Model.l)
    StiffnessMatricesLocal{i,1} = [... 
        E*A(i)/l(i)    0    0    0    0    0    -E*A(i)/l(i)    0    0    0    0    0    ; ...
        0    12*E*Iz(i)/(l(i)^3*(1+Phiy(i)))    0    0    0   6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    -12*E*Iz(i)/(l(i)^3*(1+Phiy(i)))    0    0    0    6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    ;     
        0    0    12*E*Iy(i)/(l(i)^3*(1+Phiz(i)))    0    -6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    0    0    -12*E*Iy(i)/(l(i)^3*(1+Phiz(i)))    0    -6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    ;
        0    0    0    G*J(i)/l(i)    0    0    0    0    0    -G*J(i)/l(i)    0    0    ;
        0    0    -6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    (4+Phiz(i))*E*Iy(i)/(l(i)*(1+Phiz(i)))    0    0    0    6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    (2-Phiz(i))*E*Iy(i)/(l(i)*(1+Phiz(i)))    0    ;
        0    6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    0    0    (4+Phiy(i))*E*Iz(i)/(l(i)*(1+Phiy(i)))    0    -6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    0    0    (2-Phiy(i))*E*Iz(i)/(l(i)*(1+Phiy(i)))    ;
        -E*A(i)/l(i)    0    0    0    0    0    E*A(i)/l(i)    0    0    0    0    0    ;
        0    -12*E*Iz(i)/(l(i)^3*(1+Phiy(i)))    0    0    0    -6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    12*E*Iz(i)/(l(i)^3*(1+Phiy(i)))    0    0    0    -6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    ;
        0    0    -12*E*Iy(i)/(l(i)^3*(1+Phiz(i)))    0    6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    0    0    12*E*Iy(i)/(l(i)^3*(1+Phiz(i)))    0   6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    ;
        0    0    0    -G*J(i)/l(i)    0    0    0    0    0    G*J(i)/l(i)    0    0    ;
        0    0    -6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    (2-Phiz(i))*E*Iy(i)/(l(i)*(1+Phiz(i)))    0    0    0    6*E*Iy(i)/(l(i)^2*(1+Phiz(i)))    0    (4+Phiz(i))*E*Iy(i)/(l(i)*(1+Phiz(i)))    0    ;
        0    6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    0    0    (2-Phiy(i))*E*Iz(i)/(l(i)*(1+Phiy(i)))    0    -6*E*Iz(i)/(l(i)^2*(1+Phiy(i)))    0    0    0    (4+Phiy(i))*E*Iz(i)/(l(i)*(1+Phiy(i)))    
        ]; % Determine the local stiffness matrix for each beam element (Przemieniecki)
end

[~, lambdas]= directionCosines(Model); % Determine the direction cosine matrices for each beam element

StiffnessMatricesGlobal= cell(length(Model.l),1); % Initiate a cell array for the global stiffness matrices of all beam elements
for i = 1:length(Model.l)
    StiffnessMatricesGlobal{i,1} = lambdas{i}'*StiffnessMatricesLocal{i,1}*lambdas{i}; % Transform the local stiffness matrices to the global coordinate system using the direction cosine matrices
end

AssembledMatrix = zeros(6*length(Model.NodeTypes),6*length(Model.NodeTypes)); % Initiate the assembled full stiffness matrix
for i = 1:length(Model.l)
    Nodes = getBeamGlobalNodes(Model,i);
    loc = [1+(Nodes(1)-1)*6:(Nodes(1)-1)*6+6, 1+(Nodes(2)-1)*6:(Nodes(2)-1)*6+6 ];
    AssembledMatrix(loc,loc) = ...
        StiffnessMatricesGlobal{i,1} + AssembledMatrix(loc,loc); % Place the individual global stiffness matrices in the assembled matrix and sum the overlapping terms
end

Pext = zeros(6*length(Model.NodeTypes),1); % Initiate the forces and moments vectors [Fx, Fy, Fz, Mx, My, Mz]

for i =1:length(Model.NodeTypes)
    Pext((i-1)*6+1:(i-1)*6+3,1) = Model.ExtForces(i,:)'; % Place the external forces in the forces and moments vector
    Pext((i-1)*6+4:(i-1)*6+6,1) = Model.ExtMoments(i,:)'; % Place the external moments in the forces and moments vector
end

k = 0;
removed = []; % Initiate the array to keep track of the enforced boundary conditions
s = 1; 
rotFlag = 0;
for i = 1:length(Model.NodeTypes) % Check for every node if boundary conditions should be enforced
    if strcmpi(Model.NodeTypes{i},'Clamped') == 1 
        rows2remove = linspace((i-1)*6+1-k,(i-1)*6+6-k,6); % Find the six rows that should be removed for clamped boundary conditions
        cols2remove = linspace((i-1)*6+1-k,(i-1)*6+6-k,6); % Find the six columns that should be removed for clamped boundary conditions
        AssembledMatrix(rows2remove,:)=[]; % Remove the rows from the assembled stiffness matrix
        AssembledMatrix(:,cols2remove)=[]; % Remove the columns from the assembled stiffness matrix
        Pext(rows2remove,:)=[]; % Remove the rows from the external forces vector
        removed = cat(2,removed,k+rows2remove); % Add the removed indices to the 'removed' vector
        k = k + 6;
    elseif strcmpi(Model.NodeTypes{i},'Symmetry') == 1
        rows2remove = (i-1)*6+[2 4 6]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        cols2remove = (i-1)*6+[2 4 6]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        AssembledMatrix(rows2remove,:)=[]; % Remove the rows from the assembled stiffness matrix
        AssembledMatrix(:,cols2remove)=[]; % Remove the columns from the assembled stiffness matrix
        Pext(rows2remove,:)=[]; % Remove the rows from the external forces vector
        removed = cat(2,removed,k+rows2remove); % Add the removed indices to the 'removed' vector
        k = k + 3;
    elseif strcmpi(Model.NodeTypes{i},'Xfree') == 1
        rows2remove = (i-1)*6+[2 3 4 5]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        cols2remove = (i-1)*6+[2 3 4 5]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        AssembledMatrix(rows2remove,:)=[]; % Remove the rows from the assembled stiffness matrix
        AssembledMatrix(:,cols2remove)=[]; % Remove the columns from the assembled stiffness matrix
        Pext(rows2remove,:)=[]; % Remove the rows from the external forces vector
        removed = cat(2,removed,k+rows2remove); % Add the removed indices to the 'removed' vector
        k = k + 4;
    elseif strcmpi(Model.NodeTypes{i},'Yfree') == 1
        rows2remove = (i-1)*6+[1 3 4 5]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        cols2remove = (i-1)*6+[1 3 4 5]-k; % Find the rows corresponding to a displacement in y, rotation around x and rotation around z for symmetry boundary condition
        AssembledMatrix(rows2remove,:)=[]; % Remove the rows from the assembled stiffness matrix
        AssembledMatrix(:,cols2remove)=[]; % Remove the columns from the assembled stiffness matrix
        Pext(rows2remove,:)=[]; % Remove the rows from the external forces vector
        removed = cat(2,removed,k+rows2remove); % Add the removed indices to the 'removed' vector
        k = k + 4;
    elseif strcmpi(Model.NodeTypes{i},'Support') == 1
        rotFlag = 1;
        ROT = linspace((i-1)*6+1,(i-1)*6+6,6);
        rows2rotate = linspace((i-1)*6+1-k,(i-1)*6+6-k,6); % Find the six rows that should be rotated for support boundary conditions
        cols2rotate = linspace((i-1)*6+1-k,(i-1)*6+6-k,6); % Find the six rows that should be rotated for support boundary conditions
        B = [0 0 1]';
%         B = [0 0.5*sqrt(2) 0.5*sqrt(2)]';
        A = Model.SupportAngles(s,:)'/norm(Model.SupportAngles(s,:));
        if all(A == B)
            Tg = [ 1 0 0; 0 1 0; 0 0 1];
        else
            GG = [dot(A,B) -norm(cross(A,B)) 0; norm(cross(A,B)) dot(A,B) 0; 0 0 1];
            FF = [A (B-dot(A,B)*A)/norm(B-dot(A,B)*A) cross(B,A)];
            Tg = FF*GG*inv(FF);
        end
%         TgX = [1 0 0; 0 cosd(-Model.SupportAngles(s,1)) -sind(-Model.SupportAngles(s,1)) ; 0 sind(-Model.SupportAngles(s,1)) cosd(-Model.SupportAngles(s,1))]; % Determine the rotation matrix around the global x axis
%         TgY = [cosd(-Model.SupportAngles(s,2)) 0 sind(-Model.SupportAngles(s,2)) ; 0 1 0; -sind(-Model.SupportAngles(s,2)) 0 cosd(-Model.SupportAngles(s,2))]; % Determine the rotation matrix around the global y axis
%         TgZ = [cosd(-Model.SupportAngles(s,3)) -sind(-Model.SupportAngles(s,3)) 0 ; sind(-Model.SupportAngles(s,3)) cosd(-Model.SupportAngles(s,3)) 0 ; 0 0 1]; % Determine the rotation matrix around the global z axis
%         Tg = TgX*TgY*TgZ; % Define the total rotation matrix for the support angles
        Tg = [Tg zeros(3,3) ; zeros(3,3) Tg]; % Place the rotation matrices in a 6x6 matrix
        z = ones(1,size(AssembledMatrix,1));
        rot = diag(z,0);
        rot(rows2rotate,cols2rotate) = Tg;
        AssembledMatrix = rot*AssembledMatrix*rot'; % Rotate the elements in the assembled stiffness matrix corresponding to the support
        % Test
        Pext(rows2rotate) = Tg*Pext(rows2rotate);
        % Test
        rows2remove = (i-1)*6+[3]-k; % Determine the rows that should be removed from the assembled stiffness matrix
        cols2remove = (i-1)*6+[3]-k; % Determine the columns that should be removed from the assembled stiffness matrix
        AssembledMatrix(rows2remove,:)=[]; % Remove the rows from the assembled stiffness matrix
        AssembledMatrix(:,cols2remove)=[]; % Remove the columns from the assembled stiffness matrix
        Pext(rows2remove,:)=[]; % Remove the rows from the external forces vector
        removed = cat(2,removed,k+rows2remove); % Add the removed indices to the 'removed' vector
        k = k + 1;
        s = s+1;
    end
       
end

% Ured = AssembledMatrix \ Pext; % Determine the global displacements of the reduced model
Ured = linsolve(AssembledMatrix,Pext);

% Pcheck = AssembledMatrix*Ured;
% reldiff = abs(Pcheck-Pext)./Pext;
% absdiff = abs(Pcheck-Pext);
% 
% reldiff(isnan(reldiff)) = 0;
% reldiff(isinf(reldiff)) = 0;
% 
% figure
% plot(1:length(absdiff),absdiff)
% 
% figure
% plot(1:length(reldiff),reldiff)

U = []; % Initiate the complete global displacement vector
j = 1;
for i = 1:6*length(Model.NodeTypes)
    if any(removed(:) == i)
        U = cat(1,U,0); % Insert the zero displacements that were removed in the correct location in the complete global displacement vector
    else
        U = cat(1,U,Ured(j)); % Insert the elements from the reduced displacement vector in the correct location in the complete global displacement vector
        j = j + 1;
    end 
end

if rotFlag == 1
    U(ROT) = Tg^-1*U(ROT);
end

Model.InternalLoads = []; % Initiate the array of internal loads for the beam element model
Model.GlobalLoads = [];
for i = 1:length(Model.l) % Check signs in this loop, tension/compression
    Nodes = getBeamGlobalNodes(Model,i);
    Loads = StiffnessMatricesLocal{i,1}*lambdas{i}*U([(1:1:6)+((Nodes(1)-1)*6),(1:1:6)+((Nodes(2)-1)*6)]); % Determine the internal loads on both the start and end node for each beam element
    Model.InternalLoads = cat(1,Model.InternalLoads,Loads(1:6)'); % Write the internal loads on the start node of the beam element
    Model.InternalLoads = cat(1,Model.InternalLoads,Loads(7:12)'); % Write the internal loads on the end node of the beam element
    GlobalLoads = StiffnessMatricesGlobal{i,1}*U([(1:1:6)+((Nodes(1)-1)*6),(1:1:6)+((Nodes(2)-1)*6)]); % Determine the internal loads on both the start and end node for each beam element
    Model.GlobalLoads = cat(1,Model.GlobalLoads,GlobalLoads(1:6)'); % Write the internal loads on the start node of the beam element
    Model.GlobalLoads = cat(1,Model.GlobalLoads,GlobalLoads(7:12)'); % Write the internal loads on the end node of the beam element
end

end