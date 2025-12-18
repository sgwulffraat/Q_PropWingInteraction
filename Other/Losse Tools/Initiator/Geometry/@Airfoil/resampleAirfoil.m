function [UpperOut,LowerOut,Shared,Data] = resampleAirfoil(obj,n,forceSampling)
% Function to resample the upper and lower curves of a section
% with 'n' points (grid size). A cosine distribution is used
% to guarantee proper details at leading and trailing edge.

[UpperOut,LowerOut] = obj.separateAirfoil;
[Shared, Data] = obj.formatAirfoil(UpperOut,LowerOut);

% % Resampling is performed with equal or greater number of existing points
% if exist('forceSampling','var') && forceSampling
%     n = n;
% else
%     n = max( [n,size(Upper,1),size(Lower,1)] );
% end
% 
% %% Remove blunt trailing edge (wont be captured by a spline fit)
% % Check for a high slope at the last station of the thickness distribution
% 
% slopes = diff(Shared(:,4))./diff(Shared(:,1));
% if abs(slopes(end)) > 2*mean(abs(slopes(end-5:end)))
%     % Last slope is far higher than the average, so its a blunt end.
%     element = 1; % Ignore 1 element
%     n = n-1;
% else
%     element = 0; % Ignore 0 elements
% end
%     
% %% Fit through camber line
% p = 10^-5;
% camberFit = csaps(Shared(:,1),Shared(:,5),1-p);    
% sides{1} = Upper(1:end-element,:);
% sides{2} = [Lower(1:end-element,1), -Lower(1:end-element,2)];
% sidesOut = cell(2,1);
% 
% signs = [1,-1]; % camber is subtracted from both sides, but lower side is inversed.
% for i = [1,2];
%     side = sides{i};
% 
%     %% Subtract camber line
%     reduction = fnval(camberFit,side(:,1));
%     reduction(1) = 0; reduction(end) = 0;
%     
%     % Scale the reduction with 0 towards the leading edge, to prevent
%     % numerical errors from the vertical asymptotes of both sides.
%     id = round(length(reduction)/2);
%     reduction = reduction.*[linspace(0,1,id),ones(1,length(reduction)-id)]';
%     side(:,2) = side(:,2) - reduction*signs(i);
% 
%     %% Transform to polar coordinates
% 
%     % Centroid of area below y-coordinates is used to locate origin of
%     % the radial coordinate system of the spline fit.
%     shift = 1 - trapz(side(:,1),side(:,2).*side(:,1)) / ...
%                 trapz(side(:,1),side(:,2)); 
%     scale = max(side(:,2))*2;
%     side_x = side(:,1) - shift;
%     side_y = side(:,2) ./ scale;
%     thetaIn = atan2(side_x,side_y);
%     radiusIn = sqrt(side_x.^2 + side_y.^2);
% 
%     %% Fit through radius distribution    
%     % End conditions: first derivative 0 at LE, Radius of TE is fixed
%     spline = csape(thetaIn,radiusIn,[1 0],[0 radiusIn(end)]);
%     thetaOut = linspace(-pi/2,thetaIn(end),n)';
%     radiusOut = fnval(spline,thetaOut);
% 
%     % force end conditions
%     radiusOut(1) = radiusIn(1); 
%     radiusOut(end) = radiusIn(end);
% 
%     %% Transform to cartesian coordinates
%     sideOut(:,1) = radiusOut.*sin(thetaOut)+shift;
%     sideOut(:,2) = radiusOut.*cos(thetaOut)*scale;
% 
%     %% Add camber back and store result
%     addition = interp1(side(:,1),reduction,sideOut(:,1),'spline',0);
%     sideOut(:,2) = sideOut(:,2) + addition*signs(i);
%     sidesOut{i} = sideOut;
% 
% end
% UpperOut = sidesOut{1};
% UpperOut(end+element,:) = Upper(end,:);
% LowerOut = sidesOut{2};
% LowerOut(end+element,:) = Lower(end,:);
% LowerOut(:,2) = -LowerOut(:,2);
% 
% %% Plots
% % plot(Shared(:,1),Shared(:,2:3),UpperOut(:,1),UpperOut(:,2),'-o',LowerOut(:,1),LowerOut(:,2),'-o'); axis equal
% 
% %% Extra data
% [Shared,Data] = formatAirfoil(obj,UpperOut,LowerOut);

end
