function [AOSD] = CalculateAngleofSideslipDerivatives(obj,imp,aero)

% Call various objects in imp
EqWing = imp.EqWing;
Fuselage = imp.Fuselage;
VTail = imp.VTail;

% Call the fuselage geometry
X = Fuselage.Geometry.X ;
Y = Fuselage.Geometry.Y ;
Z = Fuselage.Geometry.Z ;

  for i = 1:length(X(1,:))     
      zcenter(i) = (max(Z(:,i))+min(Z(:,i)))/2;
      ycenter(i) = (max(Y(:,i))+min(Y(:,i)))/2;
      % for calculation of area, it is assumed to be elipse
      Atop(i) = pi*(max(Z(:,i))-zcenter(i))*(max(Y(:,i))-ycenter(i))/2 ;  
      Abot(i) = pi*(zcenter(i)-min(Z(:,i)))*(max(Y(:,i))-ycenter(i))/2 ;
      A_cs(i) = Atop(i)+Abot(i) ;  %area of the cross section 
  end

  
% Fuselage average cross section area
FCSA = mean(A_cs);

%% The sideforce-due-to-sideslip derivative Cy_beta
% Wing contribution % 
Cy_beta_w = -0.00573*abs(EqWing.Dihedrals) ;                                % Eqn 10.26

% Fuselage contribution %
% Find location where cross sectional area derivative first reaches it minimum 
ACsdiff = diff(A_cs);
mini = min(ACsdiff);
x1l = find(ACsdiff==mini,1,'first');
x1 = X(1,x1l);

% Find location where flow ceases to be potential
x0l = (0.378+0.527*(x1/X(1,end)))*X(1,end);                                  % Fig 10.11
tmp = abs(X(1,:)-x0l);
[~,x0] = min(tmp);

% Crossectional area at that point
So = A_cs(x0);

% wing fuselage interference factor, Ki 
Ki = FigKi(obj,imp) ;                                                       % Fig 10.8

% Get the fuselage contribution
Cy_beta_f = -2*Ki*So/EqWing.Area ;                                          % Eqn 10.27

% Vertical tail contribution %
% --> ASSUMPTION: Single Vertical Tail only!
parameter = 0.724+3.06*((VTail.Area/EqWing.Area)/ ...                       % Eqn 10.31
    (1+cosd(EqWing.SweepQC)))+0.4*imp.zw/imp.zf+0.009*EqWing.AR ;

% Empirical factor for estimating side-force due to sideslip of a single vertical tail
kv = FigKv(obj,VTail,Fuselage.Geometry);                                    % Fig 10.12
Cy_beta_vt = -kv*aero.CL_alpha_vt*parameter*VTail.Area/EqWing.Area ;        % Eqn 10.28
AOSD.Cybeta_vt = Cy_beta_vt;                                                % Store result

% The resultant derivative
AOSD.Cybeta = Cy_beta_w + Cy_beta_f + Cy_beta_vt ;

%% The rolling-moment-due-to-sideslip derivative Cl_beta
% lift coefficient of the wing-fuselage combination
CL_wf = aero.CL1 ;                                                          % Assumption made by RoskamVI PG. 392
% wing sweep contribution 
WSC = FigWSC(obj,EqWing);                                                   % Fig 10.20
% compressibility correction to sweep
Mach= aero.Mach;
KMS = FigKMS(obj,EqWing,Mach);                                              % Fig 10.21
% fuselage correction factor
Kf = FigKf(obj,EqWing);                                                     % Fig 10.22
% wing aspect ratio contribution             
WARC = FigWARC(obj,EqWing);                                                 % Fig 10.23 
% wing geometric dihedral contribution
WGDC = FigWGDC(obj,EqWing);                                                 % Fig 10.24
% compressibility correction to dihedral
KMD = FigKMD(obj,EqWing,Mach);                                              % Fig 10.25
% parameter
dfave = sqrt(FCSA/0.7854);                                                  % Eqn 10.36
% fuselage induced effect on the wing height
Ratio4 = -0.0005*EqWing.AR*(dfave/EqWing.Span)^2 ;                          % Eqn 10.35
% effect of wing height on derivative 
deltaclbzw = 0.042*sqrt(EqWing.AR)*(imp.zw/EqWing.Span)*...                 % Eqn 10.37
    (dfave/EqWing.Span); 
% wing twist correction factor 
WTC = FigWTC(obj,EqWing);                                                   % Fig 10.26
% wing-fuselage contribution 
Dihedral = EqWing.Dihedrals(end);
SweepQC = mean(EqWing.SweepQC);                                             % Assume straight wing --> use average QC sweep
Cl_beta_wf = 57.3*(CL_wf*(WSC*KMS*Kf+WARC)+Dihedral*...                     % Eqn 10.34
    (WGDC*KMD+Ratio4)+deltaclbzw+EqWing.Twist(end)*...
    tand(SweepQC)*WTC) ;

% horizontal tail contribution
if ~isempty(obj.Aircraft.findPart('horizontaltail')) 
    % horizontal tail sweep contribution
    HTail = imp.HTail;                                                      % Call the HTail
    HTSC = FigWSC(obj,HTail);                                               % Fig 10.20
    % compressibility correction to horizontal tail sweep
    HTKMS = FigKMS(obj,HTail,Mach);                                         % Fig 10.21
    % fuselage correction factor
    HTKf = FigKf(obj,HTail) ;                                               % Fig 10.22
    % horizontal tail aspect ratio contribution
    HTARC = FigWARC(obj,HTail);                                             % Fig 10.23
    % horizontal tail geometric dihedral contribution
    HTGDC = FigWGDC(obj,HTail) ;                                            % Fig 10.24
    % compressibility correction to dihedral
    HTKMD = FigKMD(obj,HTail,Mach);                                         % Fig 10.25
    % fuselage induced effect on the wing height
    Ratio_ht = -0.0005*HTail.AR*(dfave/HTail.Span)^2 ;                      % Eqn 10.35
    % parameter 
    deltaclbzw_ht = 0.042*sqrt(HTail.AR)*(HTail.Position(3)/HTail.Span)*... % Eqn 10.37
        (dfave/HTail.Span); 
    % horizontal tail twist correction factor 
    HTTC = FigWTC(obj,HTail);                                               % Fig 10.26
    % horizontal tail dihedral effect
    HT_Dihedral = HTail.Dihedrals(end);                        
    HT_SweepQC = HTail.SweepQC;                                   
    Cl_beta_hf = 57.3*(CL_wf*(HTSC*HTKMS*HTKf+HTARC)+HT_Dihedral*...        % Eqn 10.34 with HTail Parameters
        (HTGDC*HTKMD+Ratio_ht)+deltaclbzw_ht+HTail.Twist(end)*...
        tand(HT_SweepQC)*HTTC) ; 
    % Calculate the HTail Contribution
    Cl_beta_ht = Cl_beta_hf*(HTail.Area*HTail.Span)/...                     % Eqn 10.38
        (EqWing.Area*EqWing.Span) ; 
else
    Cl_beta_ht = 0;
end

% vertical tail contribution
Cl_beta_vt = Cy_beta_vt*(imp.zv*cosd(aero.alpha)- ...                       % Eqn10.39
    imp.lv*sind(aero.alpha))/EqWing.Span; 
% The resultant derivative
AOSD.Clbeta = Cl_beta_wf + Cl_beta_ht + Cl_beta_vt ;

%% The yawing-moment-due-to-sideslip derivative Cn_beta
% wing contribution  
Cn_beta_wing = 0;   % ASSUMPTION: important only at high angles of attack

% fuselage contribution
% factor accounting for wing-fuselage interference with directional stability
[KN,Sbs] = FigKN(obj,imp) ;                                                 % Fig 10.28
% factor dependent on Reynold's number 
KR = FigKR(obj,aero,Fuselage);                                              % Fig 10.29
Cn_beta_fuselage = -57.3*KN*KR*(Sbs*imp.Fuselage.Length)/...                % Eqn 10.42
    (EqWing.Area*EqWing.Span);          

% vertical tail contribution
Cn_beta_vt = -Cy_beta_vt*(imp.lv*cosd(aero.alpha)+imp.zv*...                % Eqn 10.43
    sind(aero.alpha))/EqWing.Span; %eqn10.43

% The resultant derivative
AOSD.Cnbeta = Cn_beta_wing + Cn_beta_fuselage + Cn_beta_vt ;                % Eqn 10.40
end