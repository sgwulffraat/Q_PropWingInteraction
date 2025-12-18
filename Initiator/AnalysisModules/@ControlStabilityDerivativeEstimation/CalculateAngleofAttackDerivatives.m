function [AOAD] = CalculateAngleofAttackDerivatives(obj,imp,aero)

%% The lift-due-to-angle-of-attack derivative CL_alpha
% Call the various objects in imp
EqWing = imp.EqWing;
Fuselage = imp.Fuselage;

% Get fuselage geometry
X = Fuselage.Geometry.X ;
Y = Fuselage.Geometry.Y ;

% Get the fuselage diameter:
df = Fuselage.Diameter;
Kwf = 1+0.025*(df/EqWing.Span)-0.25*(df/EqWing.Span)^2;                     % Eqn 8.44

% Wing-fuselage lift curve slope
CL_alpha_wf = Kwf*aero.CL_alpha_wing;                                       % Eqn 8.43

% Wing lift curve slopes
CL_alpha_wing = aero.CL_alpha_wing;                                         % wing lift curve slope at Mach Cruise
CL_alpha_wing_M0 = aero.CL_alpha_wing_M0;                                   % wing lift curve slope at 0 Mach

% Horizontal tail lift-curve slope
if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    HTail = imp.HTail;                                                      % Call the HTail in imp
    KA = (1/EqWing.AR)-1/(1+EqWing.AR^1.7);                                 % Eqn 8.46
    Klamda = (10-3*EqWing.Tapers)/7;                                        % Eqn 8.47
    lh = imp.lh;
    Kh = imp.Kh;
    DGHT = 4.44*(KA*Klamda*Kh*sqrt(cosd(EqWing.SweepQC)))^1.19*...          % Eqn 8.45
        (CL_alpha_wing/CL_alpha_wing_M0); 
    CL_alpha_ht = aero.CL_alpha_ht*imp.eta_ht*...
        (HTail.Area/EqWing.Area)*(1-DGHT);
else
    CL_alpha_ht = 0 ;
end

if ~isempty(obj.Aircraft.findPart('canard'))   
    Canard = imp.Canard;                                                    % Call the Canard in imp
    CanardDistance = imp.lhc/EqWing.RootChord;                              % Distance forward of the wing AC normalized by the wing rootchord
    CanardAR = Canard.AR;                                                   % Call the canard aspect ratio
    UGC = FigUGC(obj,CanardAR,CanardDistance);                              % Fig 8.67
    CL_alpha_canard = aero.CL_alpha_c*imp.eta_c* ...
        (Canard.Area/EqWing.Area)*(1+UGC); 
else
    CL_alpha_canard = 0 ;
end

CL_alpha = CL_alpha_wf+CL_alpha_ht+CL_alpha_canard;                         % Eqn 8.42
AOAD.CLalpha = CL_alpha;
    
%% The drag-due-to-angle-of-attack derivative CD_alpha
AOAD.CDalpha = 2*aero.CL1/(pi*EqWing.AR*imp.e)*CL_alpha;                    % Eqn 10.17

%% The pitching-moment-due-to-angle-of-attack derivative Cm_alpha
% the location of the wing aerodynamic center relative to the wing apex   
n_ac_wing = EqWing.AC(1)-EqWing.Position(1);                                % Eqn 8.73

% % dM/dalpha
% % Discretize fuselage according to Fig 8.116
% Xf= X(size(X,1)/2,:);                                                       % Set up a single fuselage station vector in the middle of the fuselage
% 
% for n = 1:length(Xf)   
%     SectionWidth(n) = max(Y(:,n))-min(Y(:,n)) ;
% end
% 
% % Determine Wing Apex Positions
% x5= EqWing.Position(1);
% x7 = x5+EqWing.Chords(1);
% Cf = x7-x5;
% 
% % Get the new section lengths
% Deltax(1:5) = (x5-Xf(1))/5;
% Deltax(6:7) = (x7-x5)/2;
% Deltax(8:13) = (Xf(end)-x7)/6;
% 
% 
% % Create new xpoints
% NewXPoints(1) = 0;
% for i = 2:14                                                                % interpolate section number to 13
%     NewXPoints(i) = NewXPoints(i-1)+Deltax(i-1) ;
% end
% 
% % average width of a fuselage segment
% % check the points of Xfuselage
% reference = 1000 ;
% for i = 1:length(X(1,:))
%     if X(1,i) == reference ;
%        X(1,i) = X(1,i)+0.0001;
%     else
%        reference = X(1,i) ;
%     end
% end
% 
% % Assure that fuselage vector is monotonnically increasing
% Diff = find(~diff(X(26,:)));
% Xf(Diff) = [];
% SectionWidth(Diff) = [];
% 
% % Interpolate to obtain the section width at the newly defined sections
% wf = interp1(Xf,SectionWidth,NewXPoints);
% 
% % Determine x(i)
% for i=1:5
%     x(i) = (5.5-i)*Deltax(i);
% end
% for i=8:13
%     x(i) = (i-8)*Deltax(i)+Deltax(i)/2;                                     % Fig 8.116
% end
% 
% % Determine DEDA (change in downwash with angle of attack)
% for i = 1:4
%     DEDA(i) = FigFES(obj,x(i),Cf,i) ;                                       % Fig 8.115 curve 1
% end
% DEDA(5) = FigFES(obj,Deltax(5),Cf,5) ;                                      % Fig 8.115 curve 2
% DEDA(6:7)= 0;                                                               % See http://aeroclubnitte.org/aero/Airplane%20Performance%20Stability%20and%20Control.pdf pg 227
% 
% %Calculate Downwashgradient at the tail with hh=0  --> see RoskamVI pg326
% hh = 0;                                                                     
% Kh_0 = (1-abs(hh/EqWing.Span))/(2*lh/EqWing.Span)^(1/3);
% DGHT_0 = 4.44*(KA*Klamda*Kh_0*sqrt(cosd(EqWing.SweepQC)))^1.19*...          % eqn8.45
%         (CL_alpha_wing/CL_alpha_wing_M0);  
% 
% if  ~isempty(obj.Aircraft.findPart('horizontaltail'))   
%     xh = HTail.AC(1)-x7 ;                                                   % Fig 8.116
% elseif ~isempty(obj.Aircraft.findPart('canard'))
%     xh = x5-Canard.AC(1) ;
% end
%        
% for i = 8:13                                 
%     DEDA(i) = (x(i)/xh)*(1-DGHT_0) ;                                        % eqn8.87
% end
% 
% % Calculate last parameter in eqn 8.86
% parameter = zeros(1,13);
% for i = 1:13
%     parameter(i) = wf(i)^2*DEDA(i)*Deltax(i) ;
% end
% 
% % Get nacelle location and account for the necessary contributions
% NacelleLoc = obj.Aircraft.Parts.Engine1.Location;
% if strcmp(NacelleLoc,'Main Wing')
%     TotalPar = sum(parameter(1:5)) ;
% else
%     TotalPar= sum(parameter) ;
% end
% 
% dMdalpha = (aero.q/36.5)*(CL_alpha_wing/0.08)*TotalPar ;                    % eqn 8.86
% 
% % shift in aerodynamic center caused by adding the fuselage to the wing
% % deltax_ac_f = -dMdalpha/(aero.q*EqWing.Area*CL_alpha_wing);                 % CL_alpha_wing [1/deg]  from 8.2.5.3

% New method to determine shift in AC due to fuselage: (Diehl 1942)
L = Fuselage.Length;
X = EqWing.Position(1)+0.25*EqWing.Chords(1);
deltax_ac_f = -0.148*X/L;

% Calculate shift of fuselage and wing 
n_mgc_wing = EqWing.MACLE(1) - EqWing.Position(1) ;                         % from fig8.97a
x_ac_wing = n_ac_wing - n_mgc_wing ;                                        % Eqn 8.84
x_ac_wing_bar = x_ac_wing/EqWing.MAC ;                                      % Normalize with the MAC
x_ac_wf_bar = x_ac_wing_bar + deltax_ac_f ;                                 % eqn 8.83

if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    x_ac_ht_bar = (HTail.AC(1)-EqWing.MACLE(1))/EqWing.MAC ;     
    % location of airplane aerodynamic center in fractions of mgc, part1
    x_ac_Htail = imp.eta_ht*aero.CL_alpha_ht*(1-DGHT)*...
        (HTail.Area/EqWing.Area)*x_ac_ht_bar ;
else
    x_ac_Htail = 0;
end

if ~isempty(obj.Aircraft.findPart('canard'))
    x_ac_c_bar = (EqWing.MACLE(1)-Canard.AC(1))/EqWing.MAC ;   
    % location of airplane aerodynamic center in fractions of mgc, part 2
    x_ac_canard = imp.eta_c*aero.CL_alpha_c*(1+UGC)*...
        (Canard.Area/EqWing.Area)*x_ac_c_bar; 
else
    x_ac_canard = 0;
end

% location of airplane aerodynamic center in fractions of mgc
x_ac_aircraft_bar = (x_ac_wf_bar*CL_alpha_wf+x_ac_Htail- ...                % Eqn 8.82
    x_ac_canard)/CL_alpha ; 

% reference point
x_ref_bar = (imp.AircraftCG(1)-EqWing.MACLE(1))/EqWing.MAC ;
delCm_delCL = x_ref_bar-x_ac_aircraft_bar ;                                 % Eqn 8.81

AOAD.Cmalpha = delCm_delCL*CL_alpha;                                        % Eqn 10.19 

%% Rate of angle of attack derivatives CDalphadot, CLalphadot, Cmalphadot
% CDalphadot
AOAD.CDalphadot = 0;                                                        % Eqn 10.21

% CLalphadot
VH = (imp.HTail.AC(1)-imp.AircraftCG(1))*(imp.HTail.Area/imp.EqWing.Area);  % Eqn 10.23
AOAD.CLalphadot = 2*(CL_alpha_ht)*imp.eta_ht*VH*DGHT;                       % Eqn 10.22

% Cmalphadot
AOAD.Cmalphadot = -2*(CL_alpha_ht)*imp.eta_ht*VH*...                        % Eqn 10.24
    ((imp.HTail.AC(1)-imp.AircraftCG(1))/imp.EqWing.MAC)*DGHT;                 

end
