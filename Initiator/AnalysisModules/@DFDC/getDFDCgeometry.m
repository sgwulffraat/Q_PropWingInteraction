function [DFDCgeometry] = getDFDCgeometry(obj)
%% Function Description
% This function is used to convert the engine object of the Initiator to
% a geometry as required for DFDC

% Mainly the spinner and centerbody of the engine object should be combined
% to a single centerbody, and the duct airfoil should be translated 
% properly for DFDC

% -- REFERENCE FRAME --
% The LE of the duct is taken as the origin

% Nick van den Dungen (2016)

%% Input 

% Get the engine parts from the main object
EngineParts = obj.Aircraft.findPart('Engine',true);
% Get the engine object. It is assumed that all engines are the same, so
% therefore take the first engine object
E = EngineParts{1};

% Define Engine sub-objects
Fan         = E.Fan;
Nacelle     = E.Nacelle;
Centerbody  = E.Centerbody;
Pylon       = E.Pylon;

%% Duct Coordinates
% Get geometry
duct.X = Nacelle.Section.Data(:,1);
duct.Y = ones(size(duct.X))*E.Position(2);
duct.Z = Nacelle.Section.Data(:,2)+Nacelle.RevolutionRadius;

X0 = Nacelle.Position(1);

%% Hub Coordinates
% The hub includes the spinner and cententerbody

% Original spinner coordinates
Xspinner    = Fan.Spinner.X(1,1); % Get LE spinner coordinate
Xfan        = Fan.Spinner.X(1,2); % Get Fan.Position
Xcb         = Fan.Spinner.X(1,3); % Get Centerbody.Position

if Xfan ~= Fan.Position(1)
    error('The spinner coordinates do not match Fan.Position(1)')
end
if Xcb ~= Centerbody.Position(1)
    error('The spinner coordinates do not match Centerbody.Position(1)')
end
    
%% Combine Spinner and Centerbody

% % Spinner
% FanX = getGeometry(Fan);      % Get Fan geometry. The first elements are the X-coordinates of all individual blades, the last entry are the X-coordinates for the spinner
% 
% % Implement elips here to ensure that DFDC does not do any weird stuff with
% % the straight-edged spinner
% Spinner.X = linspace(0,E.Fan.SpinnerLength,20);
% Spinner.Z = fliplr(sqrt((E.Fan.SpinnerDiameter/2)^2*(1-Spinner.X.^2/E.Fan.SpinnerLength^2)));
% % Spinner.X = FanX{:,end}(1,1:end-1); % Get actual spinner X-coordinates. Do not include the final element, since this coordinate corresponds to a centerline point
% % Spinner.X = Spinner.X-Spinner.X(1);
% Spinner.Y = ones(size(Spinner.X))*E.Position(2);
% % Spinner.Z = ones(size(Spinner.X))*E.Fan.SpinnerDiameter/2;
% % Spinner.Z(1) = 0;
% 
% % Centerbody coordinates, NOTE that only the upper side is relevant
% hub.X = Centerbody.Section.Upper(:,1)';
% hub.Y = ones(size(hub.X))*E.Position(2)';
% hub.Z = Centerbody.Section.Upper(:,2)'+Centerbody.Radius;
% 
% % Default hub diameter
% hub.X = linspace(0, E.Nacelle.Length-E.Fan.SpinnerLength, 50);
% hub.Y = ones(size(hub.X))*E.Position(2)';
% hub.Z = ones(size(hub.X))*E.Fan.SpinnerDiameter/2';
% 
% % Combine Spinner and Centerbody to new centerbody object
% centerbody.X = [Spinner.X hub.X+Spinner.X(end)*1.001]';
% centerbody.Y = ones(size(centerbody.X))*E.Position(2)';
% centerbody.Z = [Spinner.Z hub.Z]';

%% Default Centerbody Geometry

    % LE (spinner)
    N           = 0.45;                                         % LE shape factor                                   [-]
    xl          = linspace(0,1,30)';                            % xl-coordinates                                    [-]         
    zrmax       = min(Fan.RadialPositions);                     % Max thickness/length ratio of the centerbody      [-]
    zr          = flipud(zrmax*(1-xl.^2).^N);                   % zr-coordinates                                    [-]
    lmax        = E.FanOffsetX;                                 % Max length of the centerbody LE                   [m]
    rmax        = zrmax*Fan.Diameter/2;                         % Max thickness of the centerbody                   [m]
    % Store data in centerbody coordinates structs              
    centerbody.LE.X = xl*lmax;                           % x-coordinates                                     [m]
    centerbody.LE.Y = ones(size(centerbody.LE.X))*E.Position(2)';   % y-coodinates  
    centerbody.LE.Z = zr./zrmax*rmax;                               % z-coodinates                                      [m]  
    
    % TE (aft part)
    % The centerbody needs to have an open TE, otherwise DFDC crashes for
    % some reason...
    xl          = linspace(0,1,2)';                             % xl-coordinates                                    [-]             
    yrmaxTE     = 0.80;                                         % Max tr ratio at the TE                            [-]          
    zr          = [zrmax; yrmaxTE*zrmax];                       % tr-coordinates                                    [-]
    lmax        = 0.1* E.Centerbody.Length;                     % Max length of the centerbody TE                   [m]
    % Store data in centerbody coordinates structs
    centerbody.TE.X = xl*lmax + E.Nacelle.Length-lmax;              % x-coordinates                                     [m]
    centerbody.TE.Y = ones(size(centerbody.TE.X))*E.Position(2)';   % y-coodinates  
    centerbody.TE.Z = zr./zrmax*rmax;                               % z-coodinates                                      [m]  

    % Center part
    x = linspace(max(centerbody.LE.X)+0.015, min(centerbody.TE.X)-0.015, 40)';
    Z = rmax*ones(size(x));
    % Store data in centerbody coordinates structs [m]
    centerbody.Center.X = x;
    centerbody.Center.Y = ones(size(centerbody.Center.X))*E.Position(2)';  
    centerbody.Center.Z = Z;
    
    % Connect LE, Center, TE
    centerbody.X = [centerbody.LE.X; centerbody.Center.X; centerbody.TE.X];
    centerbody.Y = [centerbody.LE.Y; centerbody.Center.Y; centerbody.TE.Y];
    centerbody.Z = [centerbody.LE.Z; centerbody.Center.Z; centerbody.TE.Z];



%% Make Final Geometry
DFDCgeometry.Coordinates.duct       = duct;
DFDCgeometry.Coordinates.centerbody = centerbody;
DFDCgeometry.propeller              = Fan;
DFDCgeometry.centerbody             = Centerbody;
DFDCgeometry.duct                   = Nacelle;
DFDCgeometry.pylon                  = Pylon;

%% Plot Ducted Fan Geometry
DFDC.plotDFDCgeometry(DFDCgeometry);
   

end

