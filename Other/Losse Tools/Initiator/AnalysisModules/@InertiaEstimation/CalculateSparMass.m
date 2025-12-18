% function M = CalculateSparMass(obj,su,sv,SparPosition,Thickness,Span,Density)
function M = CalculateSparMass(obj,nr,Thickness,Density,Surface)
% Function to determine the spar mass at spanwise stations, based on the
% work of T. Mutluay
% (D. Decloedt,2016)

%% Calculate the Height
% MainWing = obj.Aircraft.findPart('MainWing');
[~,Yspar,Zspar] = Surface.Spars(nr).getGeometry;

% Geometry includes both sides of the wing
half = size(Zspar,1)/2;
L = diff(Zspar(half+1:end,:)');                                             % All spar heights at defined sections
Y = Yspar(half+1:end,1)/Yspar(end,1);                                           % Locations of defined sections

% Call the EMWET results and set stations equal to those of EMWET
EMWETResults = obj.Controller.getModuleResults('EMWETWeight').(removeSpaces(Surface.Name)) ;   
Stations = [0 EMWETResults.SpanPos 1]; 
Nstations = length(Stations);
L = interp1(Y,L,Stations,'linear','extrap');

%% Get the Thickness
H = Thickness ;                                                             % [m]
H = [H(1),H,H(end)];                                                        % Add sections root-->station1, endstation-->tip


%% Calculate the Volume
Volume = zeros(1,Nstations-1);
for i = 1:Nstations-1
    % Calculate the Length
    h = Surface.Span/(2*Nstations);                                                 % [m]
    % Calculate the Volume
    Volume(i) = h/6*(L(i)*H(i)+(L(i)+L(i+1))*(H(i)+H(i+1))+L(i+1)*H(i+1));  % Eqn 3.36 Thesis T. Mutluay
end

TotalVolume = 2*sum(Volume) ;
M = TotalVolume*Density ;

end
