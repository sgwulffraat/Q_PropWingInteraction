function [RevProperties] = getRevProperties(obj)
%% Function Description
% This function is used to determine the volume, projected, and  outside 
% surface (wetted area) of arbritrary shapes, such as ducts and 
% centerbodies. Therefore this function assumes that a 2D shape (airfoil) 
% will be rotated over 360deg along its center axis, such that you get a 
% tube-ish object. 

% The user should provide actual X,Y coordinates in [m]. Via a numerical
% integration procedure, the volume and surfaces are determined. 

% Nick van den Dungen (2016)

%% Input
% Define the X,Y coordinates of the airfoil object, and include the
% revolution radius!
Xup     = obj.Section.Upper(:,1) + obj.Radius;
Xlow    = obj.Section.Lower(:,1) + obj.Radius;
Yup     = obj.Section.Upper(:,2) + obj.Radius;
Ylow    = obj.Section.Lower(:,2) + obj.Radius;

%% Determine Revolution Results 
% Based on upper and lower airfoil coordinates
RevResultsUp    = getRevResults(Xup, Yup);
RevResultsLow   = getRevResults(Xlow, Ylow);

RevProperties.Sproj         = RevResultsUp.Sproj;
RevProperties.Swet          = RevResultsUp.Swet + RevResultsLow.Swet;
RevProperties.Length        = RevResultsUp.Length;
RevProperties.DiameterRef   = RevProperties.Sproj/RevProperties.Length;
RevProperties.ARdes         = obj.Controller.getSetting('NacelleAspectRatio');
RevProperties.ARref         = RevProperties.DiameterRef/RevProperties.Length;
RevProperties.ARmean        = obj.Inner*2/RevProperties.Length;
RevProperties.ArcLength     = RevResultsUp.ArcLength + RevResultsLow.ArcLength;
RevProperties.Volume        = RevResultsUp.Volume - RevResultsLow.Volume;
RevProperties.Upper         = RevResultsUp;
RevProperties.Lower         = RevResultsLow;

% NOTE that the revolution properties strongly depend on the
% airfoil shape. To make a generalized definition on the revolution
% diameter, it is defined that this can be calculated by
% normalizing the projected area with the revolution chord length.

%%  Function
    function [RevResults] = getRevResults(x,y)
%         %% Make Spline
%         dX = 1e-3;  % Preferred distance between two airfoil coordinate points  [m]
%         Ngrid = 100;
% 
%         Spline = fit(x, y,'splineinterp'); % Make spline for orignial coordinates
% %         X = min(x):dX:max(x); % Redefine X-coordinates, based on preferred dX
%         X = linspace(min(x), max(x), Ngrid); % Redefine X-coordinates, based on preferred number of grid points
%         for i = 1:length(X)
%             Y(i) = feval(Spline,X(i)); % Redefine Y-coordinates, based on new X
%         end
%         X = X'; % Make column vector
%         Y = Y'; % Make column vector
        
        X = x;
        Y = y;
        
        %% Determine Disk Geometry
        n = length(X);
        % Determine local disk dimensions with trapezoidal rule
        for i = 1:n-1
            dX(i) = X(i+1)-X(i);                                % Distance between two x-coordinates    [m]
            dY(i) = Y(i+1)-Y(i);                                % Distance between two y-coordinates    [m]
            R(i)  = (Y(i+1)+Y(i))/2;                            % Local disk radius                     [m]     
            dA(i) = pi*R(i)^2;                                  % Local disk area                       [m^2]     
            dV(i) = dA(i)*dX(i);                                % Local disk volume                     [m^3]
            dS(i) = 2*pi*R(i)*dX(i);                            % Local disk wetted area                [m^2]
            dL(i) = sqrt(dX(i)^2 + dY(i)^2);                    % Local arc length                      [m]  
        end

        %% Results
        RevResults.Volume       = sum(dV);                              % Volume                    [m^3]
        RevResults.Swet         = sum(dS);                              % Wetted surface area       [m^2]
        RevResults.Sproj        = trapz(X,Y)*2;                         % Project surface area      [m^2]
        RevResults.ArcLength    = sum(dL);                              % Arclength                 [m]
        RevResults.Length       = obj.Section.Chord;                    % Revolution chord length   [m]
    end % End of function



end % End of GetSutfaceVolume.m
