function [CLmax, eta_p_test] = ESDU_89034(AC)
% Function that calculates the maximum wing lift coefficient using the
% procedure described in ESDU 89034.
%
%   by Jan Mariens
%
% Last modified on January 29, 2013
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


if exist('ESDU_89034_data.mat','file')
    load ESDU_89034_data.mat
else
    error('ErrorTests:convertTest',...
        '-> "ESDU_89034_data.mat" not found');
end

% Wing area
Sw          = sum( ( AC.Wing.Geom(1:end-1,4)+AC.Wing.Geom(2:end,4) ) .* ...
                   ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) )   );

AC.Wing.Sw  = Sw;

% Mean aerodynamic chord
MAC         = AC.Wing.MAC;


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

% Wingspan
b         = 2 * ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) );

% Wing area
Sw        = sum( ( AC.Wing.Geom(1:end-1,4)+AC.Wing.Geom(2:end,4) ) .* ...
    ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) )   );

% Aspect ratio
A         = b^2 / Sw;

% Calculate zero lift coefficient and angle with Xfoil
[cl_a_0, a_cl_0, fOUT] = airfoil_calculations(AC,MAC);

% Calculate maximum upper surface ordinates and upper surface ordinates
% at 1.25% chord of both root and tip section
[xu_c_r, zu_c_r, zu_125_c_r] = find_max_ordinates( fOUT{1} );
[xu_c_t, zu_c_t, zu_125_c_t] = find_max_ordinates( fOUT{2} );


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
zu_125_c_p = interp1( [0 1] , [zu_125_c_r zu_125_c_t], eta_p_test, 'linear' , 'extrap');

%  zeta_p calculation
zeta_p     = zu_125_c_p * secd(lambda_LE);

% x and z position of normalized section at eta_p spanwise position
zu_c_p = interp1( [0 1] , [zu_c_r zu_c_t], eta_p_test, 'linear' , 'extrap');
xu_c_p = interp1( [0 1] , [xu_c_r xu_c_t], eta_p_test, 'linear' , 'extrap');

% tan tau_u calculation
tan_tau_u  = zu_c_p / ( 1 - xu_c_p );

% tan tau_u * sec lambda_LE calculation
tantau_sec = tan_tau_u * secd(lambda_1);


% =========================================================================
%
%   Step 6: Cl_zero at eta_p station
%

Cl_zero_p  = interp1( [0 1] , [Cl_zero_r Cl_zero_t], eta_p_test, 'linear' , 'extrap');


% =========================================================================
%
%   Step 7: Cl_max for eta_p
%

% Calculation of delta_CL
% Increment in maximum lift coefficient

% warning off
if zu_125_c_p < 0.0175
    
    delta_CL = interp2( zu_125_smaller_index.dim1, zu_125_smaller_index.dim2, zu_125_smaller, Re_cpcos, zu_125_c_p ,'spline' );
    
elseif zu_125_c_p >= 0.0175
    
    delta_CL = interp2( zu_125_larger_index.dim1, zu_125_larger_index.dim2, zu_125_larger, Re_cpcos, tantau_sec ,'spline' );
    
end
% warning on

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
if lambda_LE <= 37 || Re_cpcos/10^6 >= 6
    delta_CLR = 0;
else
    delta_CLR = interp2( delta_Reynolds_index.dim1, delta_Reynolds_index.dim2, delta_Reynolds, lambda_LE , Re_cpcos/10^6 );
end


% Determine delta_CLlambda using figure 5 of data item ESDU 89034
if zeta_p <= 0.017
    delta_CLlambda = interp2( delta_sweep_smaller_index.dim1,delta_sweep_smaller_index.dim2,...
        delta_sweep_smaller, zeta_p, lambda_LE,'spline' );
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
% Function to calculate the Reynolds number, Mach number, air density and
% speed of sound for a given altitude, mean aerodynamic chord and velocity.

mu_0   = 1.716e-5;
T_0    = 273.15;
C      = 110.3;    % Constant, 120 K for air

[T, a, P, rho] = atmosisa(height);

mu     = mu_0 * (T_0 + C) / (T + C) * (T/T_0)^(3/2); % Sutherland's law

Mach   = V / a;

Re     = rho * V / mu * mac;

end

function [x_max, z_max, z_125] = find_max_ordinates(af_file)
% Function to calculate the x/c, z/c positions of the maximum z location as
% well as the z position at 0.0125% chord of an airfoil (af_file).

af  = importdata(af_file);

sel = round(length(af(:,1))/2);

x = af(1:sel,1);
z = af(1:sel,2);


z_max = max( z );
x_max = x(z_max==z);


if exist(af_file,'file')
    delete(af_file)
end


z_125 = interp1( x, z, 0.0125, 'spline');


end

function [cl_a_0, a_cl_0, fOUT] = airfoil_calculations(AC,MAC)
% Function to calculate the zero-lift angle of attack and the lift
% coefficient at zero angle of attack for a both the root and tip sections
% of the given wing configuration. These output are calculated using XFOIL.


    % Number of points along upper/lower curve
    Nx   = 100;
    x    = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];

    % Coefficients of upper and lower curve of the airfoil
    [~,n_af] = size(AC.Wing.af_dat);

    lst = [1 n_af];

    % Airfoil .dat generation of given user input airfoil coefficients
    for t = 1:2

        str = AC.Wing.af_dat{lst(t)};

        % Import airfoil data
        af_in = importdata( str );

        if isstruct(af_in)
            af_temp = af_in.data;
            af(:,1) = af_temp( af_temp(:,1) < 2.0 , 1 );
            af(:,2) = af_temp( af_temp(:,1) < 2.0 , 2 );
        else
            af(:,1) = af_in( af_in(:,1) < 2.0 , 1 );
            af(:,2) = af_in( af_in(:,1) < 2.0 , 2 );
        end

        [ lngt , ~ ] = size(af(:,1));

        if mod(lngt ,2) == 0
            xu = af(1:lngt/2,1);
            yu = af(1:lngt/2,2);
            xl = af(lngt/2+1:end,1);
            yl = af(lngt/2+1:end,2);
        else
            xu = af(1:round(lngt/2),1);
            yu = af(1:round(lngt/2),2);
            xl = af(round(lngt/2)+1:end,1);
            yl = af(round(lngt/2)+1:end,2);
        end

        % Number of points along upper/lower curve
        Nx   = 100;
        x    = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];

        xu_new = fliplr(x);
        xl_new = x;

        yu_new = zeros(size(xu_new));
        yl_new = zeros(size(xl_new));

        for i=1:Nx
            yu_new(i) = interp1( xu, yu, xu_new(i),'spline','extrap' );
            yl_new(i) = interp1( xl, yl, xl_new(i),'spline','extrap' );
        end

        af_new(:,1) = [  fliplr(xu_new)   fliplr(xl_new(1:end-1)) ]';
        af_new(:,2) = [  fliplr(yu_new)   fliplr(yl_new(1:end-1)) ]';  

        af_new(end,2) = af_new(1,2);

        % Name of the output airfoil coordinate data file
        fOUT{t}  = sprintf('%s%g%s', 'AFinput', t, '.dat');

%         warning off
        if exist(fOUT{t},'file')
            delete(fOUT{t});
        end
%         warning on

        fid = fopen(fOUT{t}, 'w');   % Create and open new file

        % If airfoil has no unity chord length, then change chord length to 1
        if max(af_new(:,1))~=1
            af_new(:,1) = af_new(:,1) ./ max(af_new(:,1));
            af_new(:,2) = af_new(:,2) ./ max(af_new(:,1));
        end

        for i = 1:length(af_new(:,1))
            fprintf(fid,'%.8f  %.8f\n', af_new(i,1) , af_new(i,2) );
        end

        fclose(fid);


        Flow.Re = AC.Aero.Re * AC.Wing.Geom( lst(t), 4 ) / MAC ;
        Flow.M  = AC.Aero.M;

        Flow.Re = round(Flow.Re / 100000) * 100000;
        Flow.M  = round(Flow.M*100)/100;

    %     % Run xfoil analysis to calculate cl_a_0
    %     Xfout = Xfoil('alfa', -4, Flow, fOUT{t});
    %     
    %     a_lst(1)  = Xfout{1};
    %     cl_lst(1) = Xfout{2};
    %     
    %     clear Xfout
    %     
    %     Xfout = Xfoil( 'alfa', 2, Flow, fOUT{t} );
    %     
    %     a_lst(2)  = Xfout{1};
    %     cl_lst(2) = Xfout{2};

        Xfout = xfoil_analysis([-1 3 0.8],'aseq',Flow,fOUT{t});


        cl_a_0(t) = interp1( Xfout{1}, Xfout{2}, 0, 'linear','extrap' );
        a_cl_0(t) = interp1( Xfout{2}, Xfout{1}, 0, 'linear','extrap' );

        clear Xfout

    end

end

function [Xfout] = xfoil_analysis(value,type,Flow,afile)
% Function that calculates the aerodynamics of an airfoil using an
% interface with XFOIL.

%     warning off
    if exist('XFOILinput.dat','file')
        delete('XFOILinput.dat');
    end

    if exist('Xfout.dat','file')
        delete('Xfout.dat');
    end

    iter = 200;

    % Assemble input string for Xfoil
    fid = 0;
    while fid <= 0
        fid = fopen('XFOILinput.dat', 'w');   %create and open new file test.dat
    end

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
    fprintf(fid,'visc %g\n',Flow.Re);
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
        setenv('GFORTRAN_STDIN_UNIT', '5') 
        setenv('GFORTRAN_STDOUT_UNIT', '6') 
        setenv('GFORTRAN_STDERR_UNIT', '0')
        [~,~] = jsystem('./xfoil_maci64 < XFOILinput.dat');
        setenv('GFORTRAN_STDIN_UNIT', '-1') 
        setenv('GFORTRAN_STDOUT_UNIT', '-1') 
        setenv('GFORTRAN_STDERR_UNIT', '-1')
    elseif ispc
        [~,~] = jsystem('xfoil.exe < XFOILinput.dat');
    else
        [~,~] = jsystem('./xfoil_glnxa64 < XFOILinput.dat');
    %     ! /data/apps/Xfoil/bin/xfoil < XFOILinput.dat
    end

    fid   = fopen('Xfout.dat', 'r');
    Xfout = textscan(   fid, '%f %f %f %f %f %f %f', 'headerlines', 12);

    fclose(fid);

%     warning on


    if ispc
        [~,~] = jsystem('del Xfout.dat');
        [~,~] = jsystem('del XFOILinput.dat');
    else
        ! rm Xfout.dat
        ! rm XFOILinput.dat
    end
    

end
