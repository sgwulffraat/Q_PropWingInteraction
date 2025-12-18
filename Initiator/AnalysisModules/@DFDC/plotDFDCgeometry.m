function plotDFDCgeometry(obj,DFDCgeometry)
%% Function Description
% This function visualizes the propeller geometry used in DFDC

% Nick van den Dungen (2016)

%% Inputs

% Objects
Fan         = DFDCgeometry.propeller;
Centerbody  = DFDCgeometry.centerbody;
Duct        = DFDCgeometry.duct;
Pylon       = DFDCgeometry.pylon;

% Airfoil shapes
CBcoordinates   = DFDCgeometry.Coordinates.centerbody;
Ductcoordinates = DFDCgeometry.Coordinates.duct;

%% Coordinate system
% Ducted fan position is the origin
OriginX = Duct.Position(1);

%% Center Body 
Xcb = CBcoordinates.X;           % x-coordinates                 [m]
Zcb = CBcoordinates.Z;           % z-coordinates                 [m]

%% Propeller 
R       = Fan.Diameter/2;           % Fan radius                                    [m]
Rcb     = Centerbody.Radius;        % Center body radius                            [m]
rR      = Fan.RadialPositions;      % r/R, radial coordinate                        [-]          
cR      = Fan.ChordDistribution;    % c/R, chord normalized with blade length       [-]
Beta    = Fan.PitchDistribution;    % beta with respect to the 3/4R position        [deg]

% Quarter chord line
Xloc            = Fan.Position(1)-OriginX;  % Position measured from the center body LE     [m]
ThicknessFit    = fit(Xcb, Zcb,'splineinterp');
Yloc            = feval(ThicknessFit,Xloc); % line starts at the hub radius
c025            = [Xloc Yloc; Xloc R];      % [hor ver] = [z y]
LE              = -0.25*cR*R+Xloc;          % LE measured from the c025 line                [m]
TE              = 0.75*cR*R+Xloc;           % TE measured from the c025 line                [m]
Yp              = rR*R;                     % Radial locations                              [m]

% Close the ends of the propeller
Ptip            = [LE(end) Yp(end); TE(end) Yp(end)];
Proot           = [LE(1) Yp(1); TE(1) Yp(1)];

%% Duct
Xd = Ductcoordinates.X;
Zd = Ductcoordinates.Z;

%% Plot Propeller Geometry

figDFDC = obj.Controller.getFigure(300);
clf(figDFDC);
set(figDFDC,'name','Ducted Fan Geometry')
 % Propeller betas 
subplot(2,2,1);
    plot(rR, Beta, 'bo-')
    xlabel('r/R [-]')
    ylabel('\beta_{0.75} [deg]')
    xlim([0 1])
    title('Blade angle distribution')
    grid on
% Propeller chords
subplot(2,2,2);     
    plot(rR, cR, 'bo-')
    xlabel('r/R [-]')
    ylabel('c/R [-]')
    xlim([0 1])
    title('Blade chord distribution')
    grid on
% Propeller side view
subplot(2,2,3); 
    hold on
    plot([0 0],[Yloc R], 'k--');   % Quarter chord line
    plot(LE-Xloc,Yp, '.b-');       % Propeller LE    
    plot(TE-Xloc,Yp,'.b-');        % Propeller TE     
    plot(Ptip(:,1)-Xloc, Ptip(:,2), '.b-');
    xlabel('x [m]');
    ylabel('z [m]');
    axis equal
    hold off
    title('Propeller non-twisted planform');
    grid on    
% Ducted fan cross section
subplot(2,2,4); 
    hold on
    plot(Xcb,Zcb, 'k.-');               % Center body
    plot(c025(:,1),c025(:,2), 'k--');   % Quarter-chord line
    plot(LE,Yp, '.b-');                 % Propeller LE    
    plot(TE,Yp,'.b-');                  % Propeller TE
    plot(Ptip(:,1), Ptip(:,2), '.b-');  % Propeller tip
    plot(Xd,Zd,'.r-');                  % Duct
    hold off 
    axis equal
    xlabel('x [m]');
    ylabel('z[m]');
    title('System cross sectional view');
    grid on    

%% Plot Ducted Fan Propuslive 
% This plot is used to indicate the horizontal project surface area. The
% reason why this plot is hidden here, is because at this location the DFS
% is plotted anyways, so this prevents that code is located at multiple
% locations. 

% Origin is located at duct LE centerline
Origin = Duct.Position;

% Duct Coordinates
duct.Upper.Outer.X = Duct.Section.Upper(:,1) + Duct.Position(1) - Origin(1);
duct.Upper.Outer.Z = Duct.Section.Upper(:,2) + Duct.RevolutionRadius + Duct.Position(3) - Origin(3);
duct.Upper.Inner.X = Duct.Section.Lower(:,1) + Duct.Position(1) - Origin(1);
duct.Upper.Inner.Z = Duct.Section.Lower(:,2) + Duct.RevolutionRadius + Duct.Position(3) - Origin(3);
duct.Lower.Outer.X = Duct.Section.Upper(:,1) + Duct.Position(1) - Origin(1);
duct.Lower.Outer.Z = -(Duct.Section.Upper(:,2)+Duct.RevolutionRadius) + Duct.Position(3) - Origin(3);
duct.Lower.Inner.X = Duct.Section.Lower(:,1) + Duct.Position(1) - Origin(1);
duct.Lower.Inner.Z = -(Duct.Section.Lower(:,2)+Duct.RevolutionRadius) + Duct.Position(3) - Origin(3);
% Centerbody Coordinates
centerbody.Upper.Outer.X = Centerbody.Section.Upper(:,1) + Centerbody.Position(1) - Origin(1);
centerbody.Upper.Outer.Z = Centerbody.Section.Upper(:,2) + Centerbody.RevolutionRadius + Centerbody.Position(3) - Origin(3);
centerbody.Upper.Inner.X = Centerbody.Section.Lower(:,1) + Centerbody.Position(1) - Origin(1);
centerbody.Upper.Inner.Z = Centerbody.Section.Lower(:,2) + Centerbody.RevolutionRadius + Centerbody.Position(3) - Origin(3);
centerbody.Lower.Outer.X = Centerbody.Section.Upper(:,1) + Centerbody.Position(1) - Origin(1);
centerbody.Lower.Outer.Z = -(Centerbody.Section.Upper(:,2)+Centerbody.RevolutionRadius) + Centerbody.Position(3) - Origin(3);
centerbody.Lower.Inner.X = Centerbody.Section.Lower(:,1) + Centerbody.Position(1) - Origin(1);
centerbody.Lower.Inner.Z = -(Centerbody.Section.Lower(:,2)+Centerbody.RevolutionRadius) + Centerbody.Position(3) - Origin(3);
% Pylon Coordinates
% NOTE that the centerbody is neatly attached to the centerbody
pylon.Upper.X = [min(Pylon.Sections(1).Upper(:,1)) max(Pylon.Sections(1).Upper(:,1))] + Pylon.Position(1) - Origin(1);
pylon.Upper.Z = max(centerbody.Lower.Outer.Z).*[1 1];
pylon.Lower.X = [min(Pylon.Sections(1).Upper(:,1)) max(Pylon.Sections(1).Upper(:,1))] + Pylon.Position(1) - Origin(1);
pylon.Lower.Z = max(centerbody.Lower.Outer.Z).*[1 1]-Pylon.Span;

% Fan Coordinates
FanX = getGeometry(Fan);      % Get Fan geometry. The first elements are the X-coordinates of all individual blades, the last entry are the X-coordinates for the spinner
spinner.Upper.X = FanX{:,end}(1,1:end); % Get actual spinner X-coordinates. Do not include the final element, since this coordinate corresponds to a centerline point
spinner.Upper.X = spinner.Upper.X-spinner.Upper.X(1);
spinner.Upper.X = spinner.Upper.X + (centerbody.Upper.Outer.X(1)-spinner.Upper.X(end));
spinner.Upper.Z = ones(size(spinner.Upper.X))*Fan.SpinnerDiameter/2;
spinner.Upper.Z(1) = 0;
spinner.Upper.Z(end) = 0;

figDFPE = obj.Controller.getFigure(301);
clf(figDFPE);
set(figDFPE,'name','DFPEgeometry')
hold on
grid on
    % Plot Pylon Outlines
%     plot(pylon.Upper.X , pylon.Upper.Z, 'r--')
%     plot(pylon.Lower.X , pylon.Lower.Z, 'r--')
    % Fill Pylon Horizontal Projected Surface Area
    FillX.Pylon = [centerbody.Lower.Outer.X; fliplr(pylon.Lower.X)']; 
    FillY.Pylon = [centerbody.Lower.Outer.Z; fliplr(pylon.Lower.Z)']; 
    P1 = fill(FillX.Pylon, FillY.Pylon, 'c', 'DisplayName', 'S_{H_{pylon}}');
    
    % Plot Duct Outer Profiles
    P2 = plot(duct.Upper.Outer.X, duct.Upper.Outer.Z,'k-');  % Upper profile 
    P3 = plot(duct.Lower.Outer.X, duct.Lower.Outer.Z,'k-');  % Lower profile
    % Fill Duct Horizontal Projected Surface Area
    FillX.Duct = [duct.Upper.Outer.X; flipud(duct.Lower.Outer.X)];
    FillY.Duct = [duct.Upper.Outer.Z; flipud(duct.Lower.Outer.Z)];
    P4 = fill(FillX.Duct, FillY.Duct, 'b', 'DisplayName', 'S_{H_{DFS}}');

    % Plot Duct Inner Profiles
    plot(duct.Upper.Inner.X, duct.Upper.Inner.Z,'k-');  % Upper profile
    plot(duct.Lower.Inner.X, duct.Lower.Inner.Z,'k-');  % Lower profile
    % Plot Duct Centerline
    plot([min(duct.Upper.Outer.X)-0.2*Duct.Section.Chord max(centerbody.Upper.Outer.X )+0.2*Duct.Section.Chord], [0 0], 'k-.');       
   
    % Plot Centerbody Outer Profiles
    plot(centerbody.Upper.Outer.X, centerbody.Upper.Outer.Z,'k-');  % Upper profile
    plot(centerbody.Lower.Outer.X, centerbody.Lower.Outer.Z,'k-');  % Lower profile
    % Plot Centerbody Inner Profiles
%     plot(centerbody.Upper.Inner.X, centerbody.Upper.Inner.Z,'k:');  % Upper profile
%     plot(centerbody.Lower.Inner.X, centerbody.Lower.Inner.Z,'k:');  % Lower profile

    % Plot Upper Fan
    plot(c025(:,1),c025(:,2), 'k--');       % Quarter-chord line
    plot(LE,Yp, 'k-');                      % Propeller LE    
    plot(TE,Yp,'k-');                       % Propeller TE
    plot(Ptip(:,1), Ptip(:,2), 'k-');       % Propeller tip
    plot(Proot(:,1), Proot(:,2), 'k-');     % Propeller root
    % Plot Lower Fan
    plot(c025(:,1),-c025(:,2), 'k--');      % Quarter-chord line
    plot(LE,-Yp, 'k-');                     % Propeller LE    
    plot(TE,-Yp,'k-');                      % Propeller TE
    plot(Ptip(:,1), -Ptip(:,2), 'k-');      % Propeller tip
    plot(Proot(:,1), -Proot(:,2), 'k-');    % Propeller root
    % Plot Spinner
    plot(spinner.Upper.X, spinner.Upper.Z, 'k-')
    plot(spinner.Upper.X, -spinner.Upper.Z, 'k-')

    % Connection lines for upper and lower profiles
    plot([centerbody.Upper.Inner.X(1) centerbody.Lower.Inner.X(1)], [centerbody.Upper.Inner.Z(1) centerbody.Lower.Inner.Z(1)], 'k-')
    plot([centerbody.Upper.Inner.X(end) centerbody.Lower.Inner.X(end)], [centerbody.Upper.Inner.Z(end) centerbody.Lower.Inner.Z(end)], 'k-')
    % Connection Line for Pylon
    plot([pylon.Upper.X(1) pylon.Lower.X(1)], [pylon.Upper.Z(1) pylon.Lower.Z(1)], 'k-')
    plot([pylon.Upper.X(end) pylon.Lower.X(end)], [pylon.Upper.Z(end) pylon.Lower.Z(end)], 'k-')
    
xlabel('x [m]')
ylabel('y [m]')
axis equal
legend([P1 P4], 'Location', 'SouthEast')

    
end % End of function

