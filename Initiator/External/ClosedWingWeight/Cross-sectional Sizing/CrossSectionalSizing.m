function [Model] = CrossSectionalSizingQuadIterCoupled(Input,Model)
%CrossSectionalSizingQuad determines the required cross-sectional design to withstand the applied internal loads on the rectangular beam element 

%% UPDATE CONST 1&2 TO INCLUDE MZ AGAIN
% MinimumGauge = 1.29e-3; % Specify a minimum skin thickness gauge 1/16 in mm
MinimumGauge = 1e-4; % Specify a minimum skin thickness in mm
FoS = Input.Variables.fos; % Specify a factor of safety
sigma_alw = Input.Variables.sigma_alw; % Specify the maximum allowable normal stress of the material (AL 2024-T4)
tau_alw = Input.Variables.tau_alw; % Specify the maximum allowable shear stress of the material (AL 2024-T4)
sigma_alw = sigma_alw / FoS; % Update the maximum allowable normal stress with the factor of safety
tau_alw = tau_alw / FoS; % Update the maximum allowable shear stress with the factor of safety

count_max = 2000; % Specify the maximum number of iterations for the cross-sectional convergence loops
tol = 1e-10; % Specify the minimum relative convergence for the cross-sectional convergence loops

for i = 1:length(Model.l)
    wInit = getBeamNodeWidths(Model,i);
    wPerpInit = getBeamNodeWidthsPerp(Model,i);
    hInit = getBeamNodeHeights(Model,i);
    cInit = getBeamNodeChords(Model,i);
    y_cInit = getBeamNodey_c(Model,i);
    z_cUpInit = getBeamNodez_cUp(Model,i);    
    z_cLowInit = getBeamNodez_cLow(Model,i);

    for k = 1:2 % Loop through both nodes of each beam element
        if i ~= 1
            if k == 1
                hPrev = getBeamNodeHeights(Model,i-1);
                hPrev = hPrev(2);
            else
                hPrev = getBeamNodeHeights(Model,i);
                hPrev = hPrev(1);
            end
        else
            if k == 1
                hPrev = hInit(1);
            else
                hPrev = getBeamNodeHeights(Model,i);
                hPrev = hPrev(1);
            end
        end
            
            
        count = 0; % Initiate the iteration counter
        h = hInit(k);
        w = wInit(k);
        h_updated = 0;
        
        while (abs((h_updated - h)./h) > tol) && (count < count_max)  % Continue the boom sizing loop until convergence is achieved or the maximum number of iterations has occurred
            count = count + 1; % Increment the iteration counter
            if count ~= 1
                h = h_updated;
            end

            % Boom Model 
            
            factor(1) = abs(-Model.InternalLoads((i-1)*2+k,5)*(w/2)-Model.InternalLoads((i-1)*2+k,6)*h/2);
            factor(2) = abs(Model.InternalLoads((i-1)*2+k,5)*(w/2)-Model.InternalLoads((i-1)*2+k,6)*h/2);         

            A1 = (factor(1)/(4*(w/2)*(h/2))+abs(Model.InternalLoads((i-1)*2+k,1))/(2*(1+(factor(2)/factor(1)))))/sigma_alw;
            A2 = (factor(2)/(4*(w/2)*(h/2))+abs(Model.InternalLoads((i-1)*2+k,1))/(2*(1+(factor(1)/factor(2)))))/sigma_alw;

%             minA = 0.8e-3*w;
%             if (A1+A2)<minA;
%                 factor = (minA/(A1+A2));
%                 A_updated = factor*[A1 A2 A1 A2]; 
%             else
            A_updated = [A1 A2 A1 A2]; 
%             end
            
            % Curved SKIN
            t = sum(A_updated)/(2*w);
            yFoil = [y_cInit(k,:)*cInit(k)/wPerpInit(k)*w y_cInit(k,:)*cInit(k)/wPerpInit(k)*w];
            zFoil = [z_cUpInit(k,:)*cInit(k)/wPerpInit(k)*w z_cLowInit(k,:)*cInit(k)/wPerpInit(k)*w];
            yLoc = [];
            zLoc = [];
            for j = 1:length(z_cUpInit(k,:))-1
                distSec1(j) = sqrt((yFoil(j+1)-yFoil(j))^2+(zFoil(j+1)-zFoil(j))^2);
                yLoc = cat(2,yLoc,(yFoil(j+1)+yFoil(j))/2);
                zLoc = cat(2,zLoc,(zFoil(j+1)+zFoil(j))/2);
            end
            for j = 1:length(z_cLowInit(k,:))-1
                distSec2(j) = sqrt((yFoil(j+1)-yFoil(j))^2+(zFoil(length(z_cUpInit(k,:))+j+1)-zFoil(length(z_cUpInit(k,:))+j))^2);
                yLoc = cat(2,yLoc,(yFoil(j+1)+yFoil(j))/2);
                zLoc = cat(2,zLoc,(zFoil(length(z_cUpInit(k,:))+j+1)+zFoil(length(z_cUpInit(k,:))+j))/2);
            end
            dist = [distSec1 distSec2];
            dAFoil = dist*t;
            y_barFoil = sum(dAFoil.*yLoc,2)./sum(dAFoil,2);
            z_barFoil = sum(dAFoil.*zLoc,2)./sum(dAFoil,2);

            IyyFoil = sum(dAFoil.*(zLoc-z_barFoil).^2,2);
            IzzFoil = sum(dAFoil.*(yLoc-y_barFoil).^2,2);
%             IzzFoil = 0;
%             IyzFoil = sum(dAFoil.*(yFoil-y_barFoil).*(zFoil-z_barFoil));
            IyzFoil = 0; %just for emwet check
%             sigma_totFoil = abs((zFoil-z_barFoil)*(Model.InternalLoads((i-1)*2+k,5)*IzzFoil-(-1*Model.InternalLoads((i-1)*2+k,6))*IyzFoil)/(IyyFoil*IzzFoil-IyzFoil^2)...
%                     + (yFoil-y_barFoil)*((-1*Model.InternalLoads((i-1)*2+k,6))*IyyFoil-Model.InternalLoads((i-1)*2+k,5)*IyzFoil)/(IyyFoil*IzzFoil-IyzFoil^2)); % Determine the total normal stresses due to bending in each element (Megson)

%             const1Foil = Model.InternalLoads((i-1)*2+k,5)*IzzFoil + Model.InternalLoads((i-1)*2+k,6)*IyzFoil;
%             const2Foil = Model.InternalLoads((i-1)*2+k,6)*IyyFoil + Model.InternalLoads((i-1)*2+k,5)*IyzFoil;

            const1Foil = Model.InternalLoads((i-1)*2+k,5)*IzzFoil;
            const2Foil = 0;
            
            distFoil = abs(const1Foil*zLoc-const2Foil*yLoc-const1Foil*z_barFoil+const2Foil*y_barFoil)/sqrt(const1Foil^2+const2Foil^2);
            
            q = find(distFoil == max(distFoil),1);
     
            for p = 1:length(distFoil)
                sigma_totFoil(p) = sigma_alw*(distFoil(p)/distFoil(q));
            end
            
            MtotFoil = sum(sigma_totFoil.*dAFoil.*distFoil);
            
            y = [w/2 w/2 -w/2 -w/2]; % Define the local y coordinates of the rectangular beam cross-section booms, see definitions
            z = [-h/2 h/2 h/2 -h/2]; % Define the local z coordinates of the rectangular beam cross-section booms, see definitions

            Iyy = sum(A_updated.*z.^2,2);
            Izz = sum(A_updated.*y.^2,2);
            Iyz = sum(A_updated.*y.*z);
            
%             const1 = Model.InternalLoads((i-1)*2+k,5)*Izz + Model.InternalLoads((i-1)*2+k,6)*Iyz;
%             const2 = Model.InternalLoads((i-1)*2+k,6)*Iyy + Model.InternalLoads((i-1)*2+k,5)*Iyz;
            const1 = Model.InternalLoads((i-1)*2+k,5)*Izz;
            const2 = 0;
            
            C = sqrt(const1^2+const2^2)*MtotFoil/(2*sigma_alw);

            if abs(const1)<1e-10
                h_updated = hPrev; 
            elseif (const1 < 0) %&& (const1 < 0)
                h_updated = (0.5*w*(A_updated(2)-A_updated(1))*const2-C)/(0.5*const1*(A_updated(2)+A_updated(1)));
            elseif const1 > 0
                h_updated = (0.5*w*(A_updated(2)-A_updated(1))*const2+C)/(0.5*const1*(A_updated(2)+A_updated(1)));
            end    
%             h_updated = h;    
%             
                    
        end

        if count == count_max
            error('No convergence')
        end  
        
        Model.A((i-1)*2+k,:) = A_updated; % Write the converged boom area distribution to the model
        Model.h((i-1)*2+k,:) = h_updated;
        Areas = A_updated;
       
        y_bar = sum(Areas.*y,2)./sum(Areas,2);
        z_bar = sum(Areas.*z,2)./sum(Areas,2);

        Iyy = sum(Areas.*(z-z_bar).^2,2);
        Izz = sum(Areas.*(y-y_bar).^2,2);
        Iyz = sum(Areas.*(y-y_bar).*(z-z_bar));
                  
        q_i = zeros(1,4); % Initiate open section shear flow vector for the four skins

        for j = 2:4 % Assume the cross-section to be cut in skin 1 and shear centre at cg
            q_i(j) = q_i(j-1) - Areas(j)*y(j)*(Model.InternalLoads((i-1)*2+k,2)*Iyy - Model.InternalLoads((i-1)*2+k,3)*Iyz)/(Iyy*Izz-Iyz^2) ...
                - Areas(j)*z(j)*(Model.InternalLoads((i-1)*2+k,3)*Izz - Model.InternalLoads((i-1)*2+k,2)*Iyz)/(Iyy*Izz-Iyz^2); % Determine the open section shear flow in all skins (Megson)
        end

        dA = zeros(1,4); % Initiate the area array        
        for j = 1:3
            dA(j) = abs(z(j)*(y(j+1)-y_bar)+z(j+1)*(y_bar-y(j))+z_bar*(y(j+1)-y(j)))/2; % Determine the area of the triangles between to succeeding booms and the centre of gravity
        end
        dA(4) = abs(z(1)*(y(4)-y_bar)+z(4)*(y_bar-y(1))+z_bar*(y(4)-y(1)))/2; % Determine the area of the triangle between booms 1, 4 and the centre of gravity
        
        q_0 = -1*sum(2*q_i.*dA)/(2*sum(dA)); % Determine the closed-section shear flow (Megson)

        t = 1/tau_alw*(abs(q_i+q_0+Model.InternalLoads((i-1)*2+k,4)/(2*sum(dA)))); % Determine the required thickness for each skin element (Megson)
%         Model.t((i-1)*2+k,:) = [t(1) max([t(2) t(4)]) t(3) max([t(2) t(4)])];
%         Model.t((i-1)*2+k,:) = [max([t(1) t(3)]) t(2) max([t(1) t(3)]) t(4)];
%         Model.t((i-1)*2+k,:) = [max([t(1) t(3)]) max([t(2) t(4)]) max([t(1) t(3)]) max([t(2) t(4)])];
%         t(1) = 1e-5;
%         t(2) = 1e-7;
%         t(3) = 1e-5;
%         t(4) = 1e-7;
        Model.t((i-1)*2+k,:) = t; 
        for j = [1,2,3,4] % Now for spars and skins
            if Model.t((i-1)*2+k,j) < MinimumGauge
                Model.t((i-1)*2+k,j) = MinimumGauge;
            end
        end
        
    end
end

Model.AAvg = []; % Clear the beam element boom area design in the model structure
Model.tAvg = []; % Clear the beam element skin thickness design in the model structure
Model.hAvg = [];

for i = 1:length(Model.l)
    Elements = getBeamNodes(Model,i);
    Model.AAvg = cat(1,Model.AAvg,(Model.A((i-1)*2+1,:)+Model.A((i-1)*2+2,:))/2); % Update beam element boom area design in the model structure with the average values of the two nodes
    Model.tAvg = cat(1,Model.tAvg,(Model.t((i-1)*2+1,:)+Model.t((i-1)*2+2,:))/2); % Update beam element skin thickness design in the model structure with the average values of the two nodes
    Model.hAvg = cat(1,Model.hAvg,(Model.h(Elements(1),:)+Model.h(Elements(2),:))/2); % Update beam element skin thickness design in the model structure with the average values of the two nodes
end

% for i = 1:length(Model.l)
%     Elements = getBeamNodes(Model,i);
%     Model.AAvg = cat(1,Model.AAvg,Model.A((i-1)*2+1,:)); % Update beam element boom area design in the model structure with the average values of the two nodes
%     Model.tAvg = cat(1,Model.tAvg,Model.t((i-1)*2+1,:)); % Update beam element skin thickness design in the model structure with the average values of the two nodes
%     Model.hAvg = cat(1,Model.hAvg,Model.h(Elements(1),:)); % Update beam element skin thickness design in the model structure with the average values of the two nodes
% end


end