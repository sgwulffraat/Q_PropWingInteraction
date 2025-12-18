function CLmax = ESDU_89034(AC)
% Function that calculates the maximum wing lift coefficient using the
% procedure described in ESDU 89034.
%
%   by Jan Mariens
%
% Last modified on November 28, 2012
%
%          CLmax = ESDU_89034(AC)
%
% * INPUT:
%
%              AC = global structure containing the wing geometry and
%                   aerodynamic conditions
%
% * OUTPUT:
%
%           CLmax = maximum wing lift coefficient
%

% Latest modifications:
%    * none so far                                              26 Nov 2012
%

if exist('ESDU_89034_data.mat','file')
    load ESDU_89034_data.mat
else
    error('ErrorTests:convertTest',...
        '-> "ESDU_89034_data.mat" not found');
end

% Input number of airfoils/spanwise sections that are given as inputs
[n_sec,~]  = size(AC.Wing.Geom);


% Wingspan
b          = 2 * ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) );

% Wing area
Sw          = sum( ( AC.Wing.Geom(1:end-1,4)+AC.Wing.Geom(2:end,4) ) .* ...
    ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) )   );

AC.Wing.Sw  = Sw;

% Check if airfoil CST coefficients exist - if not and airfoil *.dat
% files are given, then calculate the CST coefficients first
if ~isfield( AC.Wing,'Airfoils' ) && isfield( AC.Wing,'af_dat' )
    %         if length(AC.Wing.af_dat) == length(AC.Wing.eta)
    airfoils = airfoil_CST(AC);
    AC.Wing.Airfoils = airfoils;
    %         else
    %              error('ErrorTests:convertTest',...
    %              '-> Number of defined airfoils differs with number of sections (eta).')
    %         end
elseif ~isfield( AC.Wing,'Airfoils' ) && ~isfield( AC.Wing,'af_dat' )
    error('ErrorTests:convertTest',...
        '-> Nor the airfoil files or the airfoil CST coefficients are defined.')
end

% Mean aerodynamic chord
MAC         = AC.Wing.MAC;
% AC.Wing.MAC = MAC;

% Freestream Reynolds number and dynamic viscosity determination at
% cruise altitude
if ~ ( isfield(AC.Aero,'Re') && isfield(AC.Aero,'rho') ) && isfield(AC.Aero,'alt') && ~isfield(AC.Aero,'V')
    [Re V rho a mu] = Reynolds_determination(AC.Aero.M, AC.Aero.alt, MAC);
    M            = AC.Aero.M;
    AC.Aero.Re   = Re;
    AC.Aero.rho  = rho;
    AC.Aero.V    = V;
elseif isfield(AC.Aero,'V') && isfield(AC.Aero,'M') && isfield(AC.Aero,'Re') && isfield(AC.Aero,'rho')
    V            = AC.Aero.V;
    M            = AC.Aero.M;
    Re           = AC.Aero.Re;
    rho          = AC.Aero.rho;
elseif isfield(AC.Aero,'V') && isfield(AC.Aero,'alt') && ~isfield(AC.Aero,'Re')
    V   = AC.Aero.V;
    [Re M rho a] = Reynolds_determination2(AC.Aero.alt, MAC, V);
    AC.Aero.Re   = Re;
    AC.Aero.rho  = rho;
    AC.Aero.M    = M;
else
    error('ErrorTests:convertTest',...
        '-> Make sure you defined:\n   Mach # and altitude\n    - OR - \n  Cruise speed, Mach #, Reynolds # and density.')
end

% LE sweep angle
lambda_LE = atand(  (  ( AC.Wing.Geom(end,1) + AC.Wing.Geom(end,4) * 0.0 ) - ...
    ( AC.Wing.Geom(1,1)   + AC.Wing.Geom(1,4)   * 0.0 ) ) / ...
    ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) )     );

% Quarter-chord sweep angle
lambda_c4 = atand(  (  ( AC.Wing.Geom(end,1) + AC.Wing.Geom(end,4) * 0.25 ) - ...
    ( AC.Wing.Geom(1,1)   + AC.Wing.Geom(1,4)   * 0.25 ) ) / ...
    ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) )     );

% Mid-chord sweep angle
lambda_c2 = atand(  (  ( AC.Wing.Geom(end,1) + AC.Wing.Geom(end,4) * 0.5 ) - ...
    ( AC.Wing.Geom(1,1)   + AC.Wing.Geom(1,4)   * 0.5 ) ) / ...
    ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) )     );

% Trailing edge sweep angle
lambda_1 = atand(  (  ( AC.Wing.Geom(end,1) + AC.Wing.Geom(end,4) * 1.0 ) - ...
    ( AC.Wing.Geom(1,1)   + AC.Wing.Geom(1,4)   * 1.0 ) ) / ...
    ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) )     );

% Taper
taper    = AC.Wing.Geom(end,4) / AC.Wing.Geom(1,4);

% Twist at tip section (negative downward)
delta_t  = AC.Wing.Geom(end,5);

% Calculate maximum upper surface ordinates and upper surface ordinates
% at 1.25% chord of both root and tip section
[xu_c_r, zu_c_r, zu_125_c_r] = find_max_ordinates( AC.Wing.Airfoils(1,:) );
[xu_c_t, zu_c_t, zu_125_c_t] = find_max_ordinates( AC.Wing.Airfoils(end,:) );


% Wingspan
b         = 2 * ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) );

% Wing area
Sw        = sum( ( AC.Wing.Geom(1:end-1,4)+AC.Wing.Geom(2:end,4) ) .* ...
    ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) )   );

% Aspect ratio
A         = b^2 / Sw;

% Calculate zero lift coefficient and angle with Xfoil
[cl_a_0, a_cl_0] = airfoil_calculations(AC);

% Section lift at zero incidence (at alpha = 0 degr.)
Cl_zero_r  = cl_a_0(1);        % root
Cl_zero_t  = cl_a_0(2);        % tip

% Sectional zero-lift angle of attack
alpha_zero_r = a_cl_0(1);
alpha_zero_t = a_cl_0(2);


% =========================================================================
%
%   Step 1: Determine the required wing planform parameters
%


A_tan_lambda_c2 =  A * tand(lambda_c4) - (1-taper)/(1+taper);

% kappa
kappa     = (1+2*taper) / (3*(1+taper));


% =========================================================================
%
%   Step 2: Determine eta_bar
%

% Using figures 1-5 of ESDU data item 83040
% and A_tan_lambda_c2, kappa, M, beta_A
beta_A    = A*sqrt(1-M^2);

% interpolation on figures 1-5 of ESDU data item 83040
eta_test = interp3( eta_index.dim1, eta_index.dim2, eta_index.dim3, eta , A_tan_lambda_c2 , kappa , beta_A ,'spline');


% =========================================================================
%
%   Step 3: Determine eta_p
%

% Determine eta_p using eta_bar, lambda and figure 1 from ESDU data item 89034
eta_p_test = interp2( eta_p_index.dim1, eta_p_index.dim2, eta_p, eta_test, taper ,'spline' );

% =========================================================================
%
%   Step 4: Determine mu_p
%

% Use figure 2 of ESDU data item 89034
mu_p_test = interp2( mu_p_index.dim1, mu_p_index.dim2, mu_p, eta_test, taper ,'spline' );


% =========================================================================
%
%   Step 5: Determine Rcp cos^2 lambda_0, zeta_p and if necessarry tan
%   tau_u sec lambda ...
%

% c_p / c_bar
cp_cbar    = 3/2 * ( (1+taper)/(1+taper+taper^2) ) * (1 - eta_p_test + taper*eta_p_test );

% Reynolds number at eta_p
Re_p       = Re * cp_cbar;

% Rcp * cos^2 lambda0
Re_cpcos   = Re_p * cosd(lambda_LE)^2;

% Upper ordinate location of section at eta_p
zu_125_c_p = interp1( [0 1] , [zu_125_c_r zu_125_c_t], eta_p_test );

%  zeta_p calculation
zeta_p     = zu_125_c_p * secd(lambda_LE);

% x and z position of normalized section at eta_p spanwise position
zu_c_p = interp1( [0 1] , [zu_c_r zu_c_t], eta_p_test );
xu_c_p = interp1( [0 1] , [xu_c_r xu_c_t], eta_p_test );

% tan tau_u calculation
tan_tau_u  = zu_c_p / ( 1 - xu_c_p );

% tan tau_u * sec lambda_LE calculation
tantau_sec = tan_tau_u * secd(lambda_1);


% =========================================================================
%
%   Step 6: Cl_zero at eta_p station
%

Cl_zero_p  = interp1( [0 1] , [Cl_zero_r Cl_zero_t], eta_p_test );


% =========================================================================
%
%   Step 7: Cl_max for eta_p
%

% Calculation of delta_CL
% Increment in maximum lift coefficient

warning off
if zu_125_c_p < 0.0175
    
    delta_CL = interp2( zu_125_smaller_index.dim1, zu_125_smaller_index.dim2, zu_125_smaller, Re_cpcos, zu_125_c_p ,'spline' );
    
elseif zu_125_c_p >= 0.0175
    
    delta_CL = interp2( zu_125_larger_index.dim1, zu_125_larger_index.dim2, zu_125_larger, Re_cpcos, tantau_sec ,'spline' );
    
end
warning on

% Airfoil section maximum lift coefficient at M about 0
CLm    = delta_CL + Cl_zero_p * secd( lambda_LE );


% =========================================================================
%
%   Step 8: Cl_max for swept wing
%

% CLmax  = CLm / mu_p + delta_CL + ....

% Determine delta_CLM using figure 3 of data item ESDU 89034
if M*cosd(lambda_LE) <= 0.16
    delta_CLM = 0;
else
    delta_CLM_cos4_lambda_0 = interp2( delta_Mach_index.dim2, delta_Mach_index.dim1, delta_Mach, zeta_p,M*cosd(lambda_LE) , 'spline' );
    delta_CLM               = delta_CLM_cos4_lambda_0 * cosd(lambda_LE)^4;
end

% Determine delta_CLR using figure 4 of data item ESDU 89034
if lambda_LE <= 37
    delta_CLR = 0;
else
    delta_CLR = interp2( delta_Reynolds_index.dim1, delta_Reynolds_index.dim2, delta_Reynolds, lambda_LE , Re_cpcos/10^6 );
end


% Determine delta_CLlambda using figure 5 of data item ESDU 89034
if zeta_p <= 0.017
    delta_CLlambda = interp2( delta_sweep_smaller_index.dim1,delta_sweep_smaller_index.dim2,...
        delta_sweep_smaller.dim1, zeta_p, lambda_LE,'spline' );
elseif zeta_p >= 0.018
    delta_CLlambda = interp2( delta_sweep_larger_index.dim1,delta_sweep_larger_index.dim2,...
        delta_sweep_larger, zeta_p, lambda_LE,'spline' );
end

% Calculate the effect twist (et)
delta_et = delta_t + alpha_zero_r - alpha_zero_t;

% Determine delta_CLtwist using figure 6 of data item ESDU 89034
delta_CLT_delta_et = interp3( delta_twist_index.dim2, delta_twist_index.dim1, delta_twist_index.dim3, ...
    delta_twist , taper,A  , tand(lambda_c2) ,'spline');

delta_CLT = delta_CLT_delta_et * delta_et;

% CLmax calculation
CLmax    = CLm / mu_p_test + delta_CLM + delta_CLR + delta_CLlambda + delta_CLT;


end


function [Re V rho a mu] = Reynolds_determination(Mach,height,mac)
% Function to determine the Reynolds number, freestream velocity and air
% density.
%
%      [Re V rho a mu] = Reynolds_determination(Mach,height,mac)
%
% * INPUT:
%         Mach = freestream Mach number
%       height = altitude in meters
%          mac = mean aerodynamic chord of wing
%
% * OUTPUT:
%           Re = Reynold's number
%            V = freestream velocity
%          rho = air density at given altitude
%
mu_0   = 1.716e-5;
T_0    = 273.15;
C      = 110.3;    % Constant, 120 K for air

[T, a, P, rho] = atmosisa(height);

mu     = mu_0 * (T_0 + C) / (T + C) * (T/T_0)^(3/2); % Sutherland's law

V      = Mach * a;

Re     = rho * V / mu * mac;

end

function [Re Mach rho a] = Reynolds_determination2(height, mac, V)

mu_0   = 1.716e-5;
T_0    = 273.15;
C      = 110.3;    % Constant, 120 K for air

[T, a, P, rho] = atmosisa(height);

mu     = mu_0 * (T_0 + C) / (T + C) * (T/T_0)^(3/2); % Sutherland's law

Mach   = V / a;

Re     = rho * V / mu * mac;

end

function airfoils = airfoil_CST(AC)

warning off

fmin_options = optimset('Display','off');

global xc yc

% Perform this step for each defined airfoil section
for i = 1:length(AC.Wing.af_dat)
    
    str = AC.Wing.af_dat{i};
    
    % Import airfoil data
    af_in = importdata( str );
    
    if isstruct(af_in)
        af_temp = af_in.data;
        af(:,1) = af_temp( af_temp(:,1) < 2.0 , 1 );
        af(:,2) = af_temp( af_temp(:,1) < 2.0 , 2 );
    else
        af = af_in;
    end
    
    % Order of Bezier curves
    N_b  = 4;
    
    A0   = 0.3 * ones(1,N_b);
    
    % Assigning the A coefficients to upper/lower curve
    Au =  A0;
    Al = -A0;
    
    X = af(:,1);
    Y = af(:,2);
    
    % X/Y coefficients for upper/lower curve
    x_u = X(1:length(X)/2);
    y_u = Y(1:length(Y)/2);
    x_l = X(length(X)/2+1:end);
    y_l = Y(length(Y)/2+1:end);
    
    % Error determination for upper curve
    xc  = x_u;
    yc  = y_u;
    Aua = fminunc(@Err_CST,Au,fmin_options);
    Eu  = Err_CST(Aua)
    
    % Error determination for lower curve
    xc  = x_l;
    yc  = y_l;
    Ala = fminunc(@Err_CST,Al,fmin_options);
    El  = Err_CST(Ala)
    
    airfoils(i,:) = [Aua Ala];
    
end

warning on

end

function rv = Err_CST(A)

global xc yc

n = length(xc);
e = 0;
y = CSTairfoil_simple(A,xc);

for i=1:n
    e = e+(yc(i)-y(i))^2;
end

rv = e;

end

function y = CSTairfoil_simple(A,x)

N1 = 0.5;
N2 = 1;

C  = ((x.^N1)).*(1-x).^N2;

% Create Bernstein polynomial
n  = length(A);

for v = 0:n-1
    Sx(v+1,:) = nchoosek(n-1,v)*x.^v.*(1-x).^(n-1-v);
end

yb = zeros(1,length(x));

for i = 1:n
    yb(1,:) = yb(1,:) + A(i).*Sx(i,:);
end

[r_C, ~] = size(C);
[r_yb,~] = size(yb);

if r_C == r_yb
    y = C  .* yb;
else
    y = C' .* yb;
end

end

function [x_max, z_max, z_125] = find_max_ordinates(cst_coef)

% Number of points along upper/lower curve
Nx    = 200;
x     = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];

sel   = length(cst_coef);

z     = CSTairfoil_simple( cst_coef(1:sel/2) ,x);

z_max = max(z);
x_max = x(find(z_max==z));



z_125 = interp1( x, z, 0.0125, 'spline');

%     figure
%     plot(x,z, 0.0125,z_125,'*')
%     axis equal

end

function fOUT = CSTtoDAT(x, yu, yl, OUT)
% Function that makes a .dat file of the fitted airfoil using CST
%
%  CSTtoDAT(Aua, Ala, x, yu, yl)
%
% * INPUT:
%          x = x coordinates of fitted curves
%         yu = y coordinates of upper curve CST fit
%         yl = y coordinates of lower curve CST fit
%        OUT = name of .dat output file (without extension)
%
%  * OUPUT:
%       fOUT = name of saved airfoil data file
%        -> writing the fitted airfoil data to fOUT file
%

fOUT = sprintf('%s%s',OUT,'.dat');

% Creating an .dat file of the CST fitted airoil

fid = fopen(fOUT, 'w');   % Create and open new file

% If airfoil has no unity chord length, then change chord length to 1
if max(x)~=1
    x  = x  ./ max(x);
    yu = yu ./ max(x);
    yl = yl ./ max(x);
end

for i = 1:length(x)
    fprintf(fid,'%.8f  %.8f\n',x(i),yu(i));
end

x  = flipdim(x,2);
yl = flipdim(yl,2);

for i = 2:length(x)
    fprintf(fid,'%.8f  %.8f\n',x(i),yl(i));
end

fclose(fid);

end

function [cl_a_0, a_cl_0] = airfoil_calculations(AC)

% cd Analysis
% cd ESDU89034
% Number of points along upper/lower curve
Nx   = 100;
x    = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];

% Coefficients of upper and lower curve of the airfoil
[n_af, n_coeff] = size(AC.Wing.Airfoils);

lst = [1 n_af];

% Airfoil .dat generation of given user input airfoil coefficients
for i = 1:2
    
    % Coefficients upper and lower curve
    Au  = AC.Wing.Airfoils( lst(i) ,1:n_coeff/2);
    Al  = AC.Wing.Airfoils( lst(i) ,(n_coeff/2+1):end);
    
    % Corresponding y values for the Bernstein polynomial coefficients
    yu  = CSTairfoil_simple(Au,x);
    yl  = CSTairfoil_simple(Al,x);
    
    keyboard
    
    if i == 1 
        
        aftemp = importdata('temp.dat');
        
        figure
        plot(x,yu,x,yl,'b',aftemp(:,1),aftemp(:,2))
        
    end
        
    
    % Name of the output airfoil coordinate data file
    fOUT{i}  = sprintf('%s%g', 'AFinput', i);
    
    if exist(fOUT{i},'file')
        delete(fOUT{i});
    end
    
    % Writing the airfoil coordinates to .dat file
    AFin{i}  = CSTtoDAT(x, yu, yl, fOUT{i});
    
    Flow.Re = AC.Aero.Re;
    Flow.M  = AC.Aero.M;
    
    % Run xfoil analysis to calculate cl_a_0
    Xfout = xfoil_analysis([-4 2 2],'aseq',Flow,AFin{i});
    
    cl_a_0(i) = interp1( Xfout{1}, Xfout{2}, 0 );
    a_cl_0(i) = interp1( Xfout{2}, Xfout{1}, 0 );
    
    clear Xfout
    
    if ispc
        [~,~] = jsystem('del Xfout.dat');
    else
        ! rm Xfout.dat
    end
    
end

if ispc
    [~,~] = jsystem('del XFOILinput.dat');
    %         [~,~] = jsystem('del Xfout.dat');
    [~,~] = jsystem('del AFinput*.dat');
else
    ! rm XFOILinput.dat
    %         ! rm Xfout.dat
    ! rm AFinput*.dat
end

% cd ..
% cd ..

end

function [Xfout] = xfoil_analysis(value,type,Flow,afile)

if exist('XFOILinput.dat','file')
    delete('XFOILinput.dat');
end

if exist('Xfout.dat','file')
    delete('Xfout.dat');
end

warning off

%     n    = 200;
iter = 400;

% Assemble input string for Xfoil
fid = fopen('XFOILinput.dat', 'w');   %create and open new file test.dat

fprintf(fid,'plop \n');
fprintf(fid,'g,f \n');
fprintf(fid,'\n');
fprintf(fid,'load %s\n',afile);
fprintf(fid,'\n');
%     fprintf(fid,'ppar\n');
%     fprintf(fid,'n %g\n',n);
fprintf(fid,'\n');
fprintf(fid,'\n');
fprintf(fid,'oper\n');
fprintf(fid,'iter %g\n',iter);
fprintf(fid,'visc %g\n',round(Flow.Re/1e4)*1e4);
fprintf(fid,'m %.2f\n', Flow.M);
fprintf(fid,'pacc\n');
fprintf(fid,'Xfout.dat\n');
fprintf(fid,'\n');

if length(value) == 1
    fprintf(fid,'%s %g\n',type,value);
else
    fprintf(fid,'%s %g %g %g\n',type,value);
end

fprintf(fid,'pacc\n');
fprintf(fid,'\n');
fprintf(fid,'quit\n');

fclose(fid);

if ismac
    [~,~] = jsystem('/Applications/Xfoil.app/Contents/Resources/xfoil-intel < XFOILinput.dat');
elseif ispc
    [~,~] = jsystem('xfoil.exe < XFOILinput.dat');
%     jsystem('xfoil.exe < XFOILinput.dat')
else
    [~,~] = jsystem('/data/apps/Xfoil/bin/xfoil < XFOILinput.dat');
    %         ! /data/apps/Xfoil/bin/xfoil < XFOILinput.dat
end

fid   = fopen('Xfout.dat', 'r');
Xfout = textscan(   fid, '%f %f %f %f %f %f %f', 'headerlines', 12);

fclose(fid);

warning on

end
