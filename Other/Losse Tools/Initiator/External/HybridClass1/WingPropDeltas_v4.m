function [dCL,dCD0,dCDi,detap] = WingPropDeltas_v4(oper,a,p,f,s,c,options)
% This function computes the lift, zero-lift drag, and thrust-induced drag
% increase of a wing featuring wing-mounted, leading-edge or over-the-wing
% distributed propulsion systems.
%
% Input:
%   - oper: structure containing current operating conditions: Thrust
%       coefficient, Mach number, airframe-only lift coefficient, iso prop
%       efficiency, and other variables which vary throughout the code such
%       as the propeller-radius-to-wing-chord ratio, thrust vectoring
%       angle, and oswald factor.
%   - a,p,f,s,c: structures from Input file
%   - options: plots will be shown for the selected aero-propulsive model
%       if set to 1.
%
% Output:
%   - dCL: lift coefficient increased due to DP w.r.t. clean wing. 
%   - dCD0: zero-lift/zero-thrust drag penalty due to e.g. pylons and
%       nacelles of DP system and increase in friction drag
%   - dCDi: thrust-induced drag, i.e. sectional drag coefficient increase
%       due to the DP system in power-on conditions.
%   - detap: change in propulsive efficiency, etap_installed - etap_iso.
%
%
%%% Reynard de Vries
%%% TU Delft
%%% Date created: 21-06-17
%%% Last modified: 19-11-19


%% Extract input data

% Operating conditions
e = oper.e;             % Oswald factor [-]
Gamma = oper.Gamma;     % DP-system thrust vectoring angle [deg]
CL = oper.CL;           % Isolated wing CL [-]
M = oper.M;             % Freestream mach number [-]
etap_iso_dp = oper.etap;% Isolated prop eta_p [-]
Tc = oper.Tc;           % DP props thrust coefficient, per prop, Tc = T_dp/(rho*v_inf^2*D*2) [-]
if isnan(Tc)
    Tc = 0;
end
Tc_conv = oper.Tc_conv; % Main props thrust coefficient, per prop, T_conv/rho/V_inf^2/D_conv^2 [-]
if isnan(Tc_conv)
    Tc_conv = 0;
end
% General geometrical parameters
Rc = oper.Rc;           % Ratio between propeller radius and wing chord [-]
b_dp = p.geom.b_dp;     % Wing span-fraction occupied by DP propulsor(s) [-]
N_dp = p.N;             % Number of DP propellers [-]
N_conv = p.N_conv;      % Number of non-DP propellers [-]
AR = a.AR;              % Wing aspect ratio [-]
Lambda = a.Lambda;      % Wing half-chord sweep angle [deg]

% LEDP parameters
dy = p.geom.dy;         % Clearance between adjacent props, as a fraction of prop diameter [-]
xc = p.geom.xp;         % Axial position of propeller, w.r.t wing LE (positive downstream), fraction of wing chord [-]

% BLI parameters
ARf = p.geom.ARf;       % Fuselage aspect ratio L_fus/D_fus [-]
bRatio = p.geom.bRatio; % Ratio between fuselage diameter and wing span [-]
L1 = p.geom.L1;         % Length of upstream tailcone, as a fraction of Dfus [-]
L3 = p.geom.L3;         % Length of downstream tailcone, as a fraction of Dfus [-]
L2 = p.geom.L2;         % Length of cylindrical part of tailcone, as a fraction of Dfus [-]
Dcyl = p.geom.Dcyl;     % Diameter of cylindrical of tailcone part, as a fraction of Dfus [-]
Re = p.geom.Re;         % Fuselage length & freestream-velocity based Reynolds number [-]

% LLM parameters
b_conv = p.geom.b_conv; % D_main_props / b [-]
J_conv = p.geom.J_conv; % Main props advance ratio, V_inf/D_main/n_main [-]
J_dp = p.geom.J_dp;     % DP props advance ratio, V_inf/D_dp/n_dp [-]
dy_tip = p.geom.dy_tip; % dy_tip / b_free [-], where dy_tip is distance between wing tip
                        %   and most outboard DP propsulor, and b_free is
                        %   the avaiable space for DP propulsors


%% Select aero-propulsive model
switch p.AeroPropModel
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 1. Leading-Edge Distributed Propulsion, usinng analytical model
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    case 'LEDP'
    
    % 1. Lift coefficient increase
    % This method is based on an AD + flat plate assumption, described in
    % Patterson & German (2015), Patterson et al. (2016) and Patterson's 
    % PhD disseration (2016). An empirical correction/surrogate model
    % for finite slipstream height based on a surrogate model is applied.    
   
    % Velocity INCREASE at propeller disk [m/s] (v_effective = v_inf + v_p)
    % (Veldhuis 2005, Appendix A)
    a_p = 0.5*(sqrt(1+8/pi*Tc)-1);
    
    % Axial position of propeller as a fraction of propeller radius,
    % POSITIVE if propeller is ahead of LE. 
    %   Old version: w.r.t. c/4 -> xr = -(xc-1/4)/Rc;
    xr = -(xc-0.0)/Rc;
    
    % Fraction between slipstream diameter and propeller diameter at wing 
    % LE (Veldhuis 2005, Appendix C)
    kSS = @(a,x) ((1+a)./(1+a.*(1+x./(x.^2+1).^0.5))).^0.5;
    k_LE = kSS(a_p,xr);
    
    % Conservation of mass: velocity at LE[m/s]
    a_LE = (1+a_p)/k_LE^2-1;

    % From Patteson PhD 2016 (p. 93/94).
    % Surrogate model is valid for SS velocity ratios of 1.25-2.25, i.e.
    % for v_p/v_inf values of 0.125-0.625, R/c values of 0.125-3, and xc
    % positions ranging from -0.25 to -3. Note: if the thrust coefficient
    % is too low, a < 0.125 may be obtained, which could lead to
    % unrealistically high beta values. In this case beta is limited to 1.
    % Column vector X. Uses the velocity ratio of the jet far downstream,
    % and according to AD theory a_farDownstream = 2*a_p. The model also
    % includes the position of the
    % propeller, supposedly to account for contraction of the slipstream
    % radius.
    X = [1 -xc (-xc)^2 -xc*(2*a_p+1) (2*a_p+1) (2*a_p+1)^2]';
    
    % Constants from surrogate model (Patterson, 2016)
    K0 = [0.378269 0.748135 -0.179986 -0.056464 -0.146746 -0.015255];
    K1 = [3.071020 -1.769885 0.436595 0.148643 -0.989332 0.197940];
    K2 = [-2.827730 2.054064 -0.467410 -0.277325 0.698981 -0.008226];
    K3 = [0.997936 -0.916118 0.199829 0.157810 -0.143368 -0.057385];
    K4 = [-0.127645 0.135543 -0.028919 -0.026546 0.010470 0.012221];

    % Beta factor
    Beta = K0*X + K1*X*Rc + K2*X*Rc^2 + K3*X*Rc^3 + K4*X*Rc^4;
    
    % Due to extrapolation/surrogate model, beta might be slightly larger 
    % than 1. Limit to 1.
    Beta = min([Beta 1]);
    
    % Wing AoA
    % Method for finite wings from Roskam: Methods for estimation drag
    % polars of subsonic airplanes, S. 3.3.1. Assuming 2D lift curve slope
    % of airfoil sections = 2*pi.
    Mcorr = (1-M^2)^0.5;
    CLalpha = 2*pi*AR/(2+(AR^2*Mcorr^2*(1+(tand(Lambda))^2/Mcorr^2)+4)^0.5);
    alfa = rad2deg(CL/CLalpha);
    
    % Angle between propeller axis and wing chord [deg]
    ip = Gamma-alfa;
    
    % Sectional lift coefficient increase (Patterson 2015)
    dCl = 2*pi*((sind(alfa)-Beta*a_LE*sind(ip))*...
        (Beta^2*a_LE^2+2*Beta*a_LE*cosd(alfa+ip)+1)^0.5 - sind(alfa));

    % Plot
    if options == 1
        figure('name','Lift coefficient increase, tractor configuration')
        
        % Streamtube contraction
        subplot(1,2,1)
        xp = -5:0.05:5;
        k_plot = kSS(a_p,xp);
        a_plot = (1+a_p)./k_plot.^2-1;
        grid on; hold on; box on
        plot(xp,k_plot,'b')
        plot(xp,a_plot,'r')
        for aa = [0 0.2 0.4 0.6 0.8 1]
            k_plot = kSS(aa,xp);
            a_plot = (1+aa)./k_plot.^2-1;
            plot(xp,k_plot,'--')
            plot(xp,a_plot,'-.')
        end
        xlabel('x/R')
        ylabel('Velocity & Area ratio')
        legend('Slipstream radius','V/V_\infty-1',...
            'Slipstream radius, a = 0.0','V/V_\infty-1, a = 0.0',...
            'Slipstream radius, a = 0.2','V/V_\infty-1, a = 0.2',...
            'Slipstream radius, a = 0.4','V/V_\infty-1, a = 0.4',...
            'Slipstream radius, a = 0.6','V/V_\infty-1, a = 0.6',...
            'Slipstream radius, a = 0.8','V/V_\infty-1, a = 0.8',...
            'Slipstream radius, a = 1.0','V/V_\infty-1, a = 1.0')
        plot(xr,k_LE,'ob')
        plot(xr,a_LE,'or')
        axis([min(xp) max(xp) 0 3])
        title(['x/R = ' num2str(xr,'%.3f') ', a = ' num2str(a_p,'%.3f') ...
            ', a_{p} = ' num2str(a_p,'%.3f') ', r_{c/4}/R = ' ...
            num2str(k_LE,'%.3f') ', R/c = ' num2str(Rc,'%.3f') ...
            ', T_c = ' num2str(Tc,'%.3f')])
        
        % Finite slipstream height correction
        subplot(1,2,2)
        rc_array = 0.125:0.125:3;
        a_array = 0.125:0.02:0.625;
        beta_array = zeros(length(rc_array),length(a_array));
        for i = 1:length(rc_array)
            for j = 1:length(a_array)
                X = [1 -xc (-xc)^2 -xc*(2*a_array(j)+1) (2*a_array(j)+1) (2*a_array(j)+1)^2]';
                beta_array(i,j) = K0*X + K1*X*rc_array(i) + K2*X*rc_array(i)^2 + K3*X*rc_array(i)^3 + K4*X*rc_array(i)^4;
                beta_array(i,j) = min([beta_array(i,j) 1]);
            end
        end
        hold on; box on; grid on
        h1 = surf(rc_array,a_array,beta_array');
        rc_array2 = 0:0.125:3.5;
        a_array2 = 0.005:0.02:0.705;
        beta_array2 = zeros(length(rc_array2),length(a_array2));
        for i = 1:length(rc_array2)
            for j = 1:length(a_array2)
                X = [1 -xc (-xc)^2 -xc*(2*a_array2(j)+1) (2*a_array2(j)+1) (2*a_array2(j)+1)^2]';
                beta_array2(i,j) = K0*X + K1*X*rc_array2(i) + K2*X*rc_array2(i)^2 + K3*X*rc_array2(i)^3 + K4*X*rc_array2(i)^4;
                beta_array2(i,j) = min([beta_array2(i,j) 1]);
            end
        end
        hold on; box on; grid on
        surf(rc_array2,a_array2,beta_array2','facecolor','none')
        h2 = scatter3(Rc,a_p,Beta,'markerfacecolor','r','markeredgecolor','r');
        xlabel('R/c')
        ylabel('a = v_p/v_\infty')
        zlabel('\beta = {\Delta}c_l/{\Delta}c_{l,h=\infty}')
        title(['{\Delta}C_l = ' num2str(dCl,'%.3f') ' (' num2str(100*dCl/CL,'%.3f') '%)'])
        legend([h1,h2],'Surrogate model limits','Design point')
    end

    % Convert to 3D lift coefficient
    dCL = dCl*(b_dp - 2*N_dp*dy/AR*Rc);
    
    % 2. Zero-lift drag coefficient increase
    Cf = 0.009; % Local skin friction coefficient (see Biber 2011) 
    dCd0 = Cf*a_LE^2;
    dCD0 = dCd0*(b_dp - 2*N_dp*dy/AR*Rc);
        
    % 3. Lift-induced drag increase. Two effects: increase in CDi due to
    % deltaCL, and increase in CDi due to change in oswald factor. Oswald 
    % factor penalty not considered at this stage.
    deltae=0;
    e_eff = e + deltae;
    dCDi = (CL + dCL)^2/pi/AR/e_eff - CL^2/pi/AR/e;
    
    % 4. Propulsive efficiency not affected
    detap = 0;
    
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 2. OTW configurations (based on Pepijn's VLM + BEM + Panel code)
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Note: This model is very conservative, to be replaced.
    case 'OTW'

    % Note: this model was only generated for xp/c = 0.85!
   
    % Limits of polynomial fit
    Tcmin = 0.01;
    Tcmax = 0.55;
    Dcmin = 0.2;
    Dcmax = 0.8;
    CLmin = 0.33;
    CLmax = 1.225;
    
    % Limit CL input values to the model
    if CL > CLmax; CL_in = CLmax; 
    elseif CL < CLmin; CL_in = CLmin;
    else; CL_in = CL; 
    end
    
    % Limit Diameter-to-chord ratio values to the model 
    Dc = 2*Rc;
    if Dc > Dcmax; Dc_in = Dcmax; 
    elseif Dc < Dcmin; Dc_in = Dcmin;
    else; Dc_in = Dc; 
    end
    
    % Limit Tc values. If below Tcmin, evaluate at Tcmin and then
    % interpolate manually to the actual Tc value, since at Tc = 0 all
    % deltas must be 0 per definition
    trigger = 0;
    if Tc > Tcmax; Tc_in = Tcmax; 
    elseif Tc < Tcmin; Tc_in = Tcmin; trigger = 1;
    else; Tc_in = Tc; 
    end
    
    % 1. dCL and dCD
    % Coefficients of 3D 5th-order polynomial fit (see GenerateOTWModel.m).
    % Generated based on results of OTW prop simulations using the method
    % described in Marcus, de Vries, Kulkarni & Veldhuis (2018).
    % Hard-coded here to decrease runtime
    b_DCL =  [-0.082664349260158
        1.021997022486946
        -0.315872006347963
        0.021928653814056
        -4.160731581941709
        2.792005489544739
        -0.268409869185227
        -0.203131673300200
        0.128715796494117
        0.014723257265402
        8.265409303887511
        -2.463978633170193
        1.103775576822413
        -0.164444046802579
        -0.170282234405349
        0.101856156309271
        1.908721712943637
        -0.623528532065738
        -0.073542175715446
        -0.055685976997422
        -7.980224450940398
        0.547041206662502
        -1.790348070358174
        -0.555631131314122
        0.358527714371732
        -0.057443074562002
        -0.473745154684066
        0.036094348212515
        0.039085473859235
        -0.062556880301509
        -4.867727784248540
        1.414621692022550
        0.059357945249923
        0.085437416460607
        0.051290345545744
        2.976713733187465
        0.553803735068477
        0.968082006779823
        0.692102184093565
        -0.259922465528144
        0.012608126466943
        -0.844025833704465
        0.022993283136744
        -0.038459823487575
        0.013053891777343
        1.443052853045002
        0.062311082698427
        -0.032795357503099
        0.015013412097295
        0.019040229057415
        3.703287637690083
        -0.902985404209014
        -0.236070088414795
        0.052467940154294
        -0.038982623399962
        -0.016736227030821];
    
    b_DCD = [-0.001275036836488
        0.013959771565696
        0.010071061699733
        0.001824500971402
        -0.021073319741933
        -0.083537314899836
        -0.007367938843354
        -0.043620322807668
        0.008092057558652
        0.001968655485872
        -0.061989696349592
        0.151008174517562
        0.024528234488645
        0.159036102201771
        0.024975421835910
        -0.002145122118051
        0.243251730664716
        -0.046963637515532
        0.009720448202953
        0.000596738145057
        0.168439960300322
        -0.171904367836134
        0.000662697280171
        -0.408824893650423
        -0.033448558061066
        -0.047387621064690
        -0.009690832996210
        0.047625438853131
        0.020865763603475
        0.028189792118774
        -0.659687886734271
        0.112917106710209
        -0.009728668840974
        -0.008489870807649
        -0.006267508638724
        -0.108057980566427
        0.080431095977112
        0.004427774230246
        0.262673257375346
        0.007153211906898
        -0.001067264771572
        0.001135175157443
        -0.061012516795263
        0.012105042439887
        0.019104376169370
        0.031118726086389
        0.005051338097243
        0.004711139035533
        -0.015938129300260
        -0.014812144219458
        0.555457155573579
        -0.091128959185217
        -0.002547840562664
        0.001525634541236
        0.006599931503553
        0.003501950443185];
        
    % Evaluate monomials (see mapFeature.m) for polynomial of degree 5
    monomials = NaN(1,length(b_DCL));
    counter = 0;
    for i = 0:5
        for j = 0:i
            for k = 0:j
                counter = counter + 1;
                monomials(:,counter) = (Dc_in.^(i-j)).*(Tc_in.^(j-k)).*(CL_in.^k);
            end
        end
    end
    
    % Multiply monomials by coefficients to obtain CL and CD deltas per
    % propulsor
    dCL_1P = monomials*b_DCL;
    dCD_1P = monomials*b_DCD;

    % 2. Detap
    % Due to the non-linear variation of detap with Tc, a 2D 5th order LLS 
    % fit is applied in CLiso and Dc, while the values are interpolated for
    % Tc. Resulting fit parameters for each Tc stored per column in array
    % below.
    TcFit = [0.01 0.05 0.1 0.2 0.35 0.55];
    %{
%     bP = [0.013213337674558   0.156239731777041   0.232886983965950     0.065088632914015   0.031718647678730   0.050931451907590
%          -0.238896163362127  -2.039488764674416  -3.138157362648113    -1.073616174679866  -0.520473040662194  -0.708358585482439
%           0.000530088443165  -0.083723875710700  -0.078061385559684    -0.068797273289222  -0.101867584867477  -0.077039186008375
%           0.777186438280149   8.644924456697176  14.295273646710450     4.991280044513391   2.158635377582433   2.811915234808626
%           0.128814326606429   0.463100846634411   0.145620883101422     0.081581648170671   0.230436251711915   0.218000739604155
%          -0.112053461385710  -0.046258067443855   0.006013184533692     0.018639723081220   0.099642777350994   0.048354063939306
%          -1.694057120241720 -18.265871431775643 -31.407070234834798   -11.557552694181814  -5.036633047895384  -6.097280981431259
%          -0.652897443883847  -1.312722253438671   0.180179115841641     0.623154988847851   0.212951930256531   0.039872928508041
%           0.019993687277747  -0.418394579372730  -0.562829036288839    -0.615216771556363  -0.696490816651010  -0.543047066777755
%           0.230154069221231   0.278524651158540   0.236168213022026     0.215750496903587   0.108350170599874   0.132235892395400
%           1.972655182231413  18.886912256519548  33.071386555424809    12.787957955963920   5.794240794784662   6.624979363452984
%           0.737388475852755   1.973272590534563  -0.213373744572660    -1.165927143148464  -0.720508259516377  -0.445859919397397
%          -0.037101303773301  -0.149814143870918   0.017770053205696     0.119543722862281   0.318753392679087   0.269358444567631
%           0.078461521739237   0.545363407875634   0.555888935368333     0.580845303603783   0.542077666849756   0.427002285298933
%          -0.212008588443940  -0.331274782520738  -0.304071028283854    -0.293479226813053  -0.209010733771406  -0.200370782083595
%          -0.938173288021674  -7.693480565464125 -13.460598671763764    -5.482231557503721  -2.625534237423300  -2.872016045375694
%          -0.032710292767544  -0.475538209341929   0.474492342196703     1.101922745115569   0.851782598778600   0.687544328179468
%          -0.364954992682985  -0.737953059822317  -0.670859120864105    -0.762604766570707  -0.736265857004296  -0.674327265672730
%           0.257392025571860   0.601912550605118   0.513981708646535     0.518253985275470   0.409630259514053   0.383172413503733
%          -0.123217788676282  -0.403828084287806  -0.380245863500946    -0.388336709932698  -0.333304708694441  -0.286790997034062
%           0.081717863866902   0.149371250884247   0.140847076681489     0.138225746307693   0.107756012040867   0.098391813731845];
    %}
    bP = [-0.002660370038055   0.010524382218487  -0.003616517194583  -0.023734466640512  -0.015805762804410  -0.004686704712011
          -0.041164540112082  -0.252309920961478  -0.197981229228726  -0.016845498002980  -0.054038107956117  -0.110536337869089
          -0.004614642925147  -0.037391689094065  -0.044452426135262  -0.036085805551409  -0.023533222387017  -0.021728447981299
          -0.081551215190507   0.430932538641367   0.415041946772451  -0.000087739310940   0.059057884159510   0.149212028125169
          -0.045236799399818  -0.091911109198282  -0.035150242224797  -0.019173019007223  -0.047397395834993  -0.038860871758952
          -0.002570144871676   0.028315180102992   0.021313036728693   0.016280899349914   0.015383072253468   0.013917259107543
           0.100342717070076  -0.247529754811298  -0.289579551657353  -0.012457448949228  -0.043418449516644  -0.089484795955123
          -0.002569327759727   0.120264608785364   0.093289957742339   0.061163808031683   0.077487297577054   0.069809848703127
          -0.008920841536205  -0.055166060251378  -0.064529604877720  -0.054564031312938  -0.046731458517219  -0.042977325307072
           0.013065211927666   0.014730780298431   0.018790394591000   0.016170892419829   0.012885508340927   0.011412667003521];
  
    % Interpolate manually (faster than interp1)
    if isnan(Tc_in)
        
        % Use NaN in case input is NaN
        pCoeffs(:,1) = NaN(size(bP(:,1)));
        
    elseif any(TcFit == Tc_in)
        
        % Directly select column if Tc coincides with one of the inputs
        pCoeffs(:,1) = bP(:,TcFit==Tc_in);
    else
        
        % If not, find first column whose TcArray value is higher than the
        % query point
        idxNum = 1:length(TcFit);
        idxNum = idxNum(TcFit > Tc_in);
        
        % Perform 1D interpolation
        bPHi = bP(:,idxNum(1));
        bPLo = bP(:,idxNum(1)-1);
        pCoeffs(:,1) = bPLo + (bPHi - bPLo)*(Tc_in - TcFit(idxNum(1)-1))/...
                                       (TcFit(idxNum(1)) - TcFit(idxNum(1)-1));
    end
  
    % Evaluate monomials for detap
    counter = 0;
    monomialsP = NaN(1,size(bP,1));
    for i = 0:3
        for j = 0:i
            counter = counter + 1;
            monomialsP(:,counter) = (Dc_in.^(i-j)).*(CL_in.^j);
        end
    end
    % Propulsive efficiency change
    detap = monomialsP*pCoeffs;  
    
    % If Tc is very low (< Tcmin), interpolate assuming linear evolution
    % with Tc from 0 to Tcmin
    if trigger == 1
       Tc_in = Tc;
       detap = detap*Tc/Tcmin; 
       dCL_1P = dCL_1P*Tc/Tcmin;
       dCD_1P = dCD_1P*Tc/Tcmin;        
    end
    
    % Convert to complete wing reference area
    dCL = dCL_1P*b_dp;
    dCDi = dCD_1P*b_dp;
    
    % No change in friction drag: effect of nacelles/ducts is neglected;
    % friction drag on the wing doesn't change much for this xp
    dCD0 = 0;

    % Generate plots if requested
    if options == 1
        
        % Generate CL-Dc meshes for several Tc values
        TcArray = linspace(Tcmin,Tcmax,5);
        DcArray = linspace(Dcmin,Dcmax,7);
        CLArray = linspace(CLmin,CLmax,12);
        [DcMesh,CLMesh] = meshgrid(DcArray,CLArray);
        DCLMesh = NaN(length(TcArray),length(DcArray),length(CLArray));
        DCDMesh = NaN(length(TcArray),length(DcArray),length(CLArray));
        DetapMesh = NaN(length(TcArray),length(DcArray),length(CLArray));
        for i = 1:length(TcArray)
            for j = 1:length(DcArray)
                for k = 1:length(CLArray)
                    
                    % dCL and dCD
                    counter = 0;
                    monomial = NaN(1,length(b_DCL));
                    for ii = 0:5
                        for jj = 0:ii
                            for kk = 0:jj
                                counter = counter + 1;
                                monomial(:,counter) = (DcArray(j).^(ii-jj))...
                                           .*(TcArray(i).^(jj-kk)).*(CLArray(k).^kk);
                            end
                        end
                    end
                    DCLMesh(i,j,k) = monomial*b_DCL*b_dp;
                    DCDMesh(i,j,k) = monomial*b_DCD*b_dp;
                    
                    % Detap
                    pCoeffs = NaN(size(bP,1),1);
                    for ii = 1:size(bP,1)
                        pCoeffs(ii,1) = interp1(TcFit,bP(ii,:),TcArray(i));
                    end
                    counter = 0;
                    monomialsP = NaN(1,size(bP,1));
                    for ii = 0:3
                        for jj = 0:ii
                            counter = counter + 1;
                            monomialsP(:,counter) = (DcArray(j).^(ii-jj))...
                                                    .*(CLArray(k).^jj);
                        end
                    end
                    DetapMesh(i,j,k) = monomialsP*pCoeffs;
                end
            end
        end
        
        % Create figure, one delta per subplot
        cols = {'r','g','b','c','m',[1 0.7 0],[0.5 0.5 0.5],'k','y'};
        figure('name','Wing-Prop Deltas, OTW configuration')
        subplot(2,2,1); hold on; grid on; box on;
        for i = 1:length(TcArray)
            H(i) = surf(DcMesh,CLMesh,squeeze(DCLMesh(i,:,:))',...
                        'edgecolor',cols{i});
            Lstrings{i} = ['T_c = ' num2str(TcArray(i),'%.3f')];
        end
        H(end+1) = scatter3(Dc_in,CL_in,dCL,'ok');
        Lstrings{i+1} = ['Selected point (T_c = ' num2str(Tc_in,'%.3f') ')'];
        xlabel('D/c [-]'); ylabel('C_{L,iso} [-]'); zlabel('\DeltaC_L')
        legend(H,Lstrings)
        subplot(2,2,2); hold on; grid on; box on;
        for i = 1:length(TcArray)
            surf(DcMesh,CLMesh,squeeze(DCDMesh(i,:,:))','edgecolor',cols{i})
        end
        scatter3(Dc_in,CL_in,dCDi,'ok')
        xlabel('D/c [-]'); ylabel('C_{L,iso} [-]'); zlabel('\DeltaC_D')
        subplot(2,2,3); hold on; grid on; box on;
        for i = 1:length(TcArray)
            surf(DcMesh,CLMesh,squeeze(DetapMesh(i,:,:))','edgecolor',cols{i})
        end
        scatter3(Dc_in,CL_in,detap,'ok');
        xlabel('D/c [-]'); ylabel('C_{L,iso} [-]'); zlabel('\Delta\eta_p [-]')
        subplot(2,2,4); hold on; grid on; box on;
        for i = 1:length(DcArray)
            H2(i) = surf(TcArray,CLArray,squeeze(DetapMesh(:,i,:))',...
                        'edgecolor',cols{i});
            Lstrings2{i} = ['D/c = ' num2str(DcArray(i),'%.2f')];
        end
        scatter3(Tc_in,CL_in,detap,'ok');
        xlabel('T_c [-]');ylabel('C_{L,iso} [-]');zlabel('\Delta\eta_p [-]')
        legend(H2,Lstrings2)
    end

    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 3. Boundary-Layer Ingestion (can also work with LLM for main wing)
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    case {'BLI','BLIandLLM'}
        
        % 0. Check input settings
        
        % Propeller diameter over fuselage diameter Dp/Dfus [-]. Since N
        % must be 1, and dy is ignored, it can be related to b_dp = Dp/b
        Dp = b_dp/bRatio;         
        
        % Program settings
        N = 50;                 % Number of points in BL to compute average velocity
        Nx = 100;               % Number of points along tailcone to integrate loads
        
        % Avoid indeterminates
        L1(L1 == 0) = 1e-20;
        L2(L2 == 0) = 1e-20;
        L3(L3 == 0) = 1e-20;
        Dcyl(Dcyl == 0) = 1e-20;

        
        % 1. Compute boundary layer thickness & pressure coefficient at fuselage TE
        
        % Ratio between BL thickness and fuselage length
        % Based on data of ESDU 79020. Last subplot of Fig. 7 (effect of Re) & Fig.
        % 5 (effect of ARf). Effect of M neglected; this whole method assumes
        % incompressible flow anyway. See FitESDUd99Data.m for the calculation of
        % the fitting function
        d99L = 0.03715*(0.4951*(ARf/10)^-1.051 + 0.4841) ...
            *(36.12*exp(-7.6200*log10(Re)/7) + ...
            1.939*exp(-0.6801*log10(Re)/7));
        
        % Ratio between boundary layer thickness (delta99) and fuselage RADIUS [-]
        dRatio = 2*ARf*d99L;
        
        % Tail cone aspect ratio; Ltc/Df = L1 + L2 + L3
        ARtc = L1 + L2 + L3;
        
        % Ratio between BL edge velocity at fuselage TE and FS velocity
        % Based on data of ESDU 78037, Figs. 6 and 7b. Effect of Re neglected, only
        % has small effect for typical bodies considered. See FitESDUvEdgeData.m
        % for the calculation of the fitting function
        vEdge = 1 + 0.5*(1-sign(-1 + 0.916*(-0.1044*(ARtc/2.56)^-1.032 + 1.109) ...
            *(-0.09516*(ARf/5)^-1.676 + 1.094)))*...
            (-1 + 0.916*(-0.1044*(ARtc/2.56)^-1.032 + 1.109) ...
            *(-0.09516*(ARf/5)^-1.676 + 1.094));
        
        % Fuselage pressure coefficient in prop-off conditions, at fuselage
        % trailing edge
        Cp = 1-vEdge^2;
        
        
        % 2. Process boundary layer velocity distribution
        
        % Create y-array in the propeller interval
        % y is expressed as fraction of fuselage radius! (N.B: Dp/Df = Rp/Rf)
        y = linspace(0,Dp,N);
        
        % Evaluate boundary-layer profile, with y as a fraction of BL thickness
        % (w.r.t. edge velocity!)
        u = f.BLprofile(y/dRatio);
        
        % Outside boundary-layer limits, substitute with 1 (still w.r.t. edge
        % velocity!)
        u(y > dRatio) = 1;
        
        % MEAN propeller inflow velocity w.r.t. edge velocity. Note cylindrical
        % coordinates!
        dr = diff(y);
        rMean = 0.5*(y(1:end-1) + y(2:end));
        uMean = 0.5*(u(1:end-1) + u(2:end));
        uInt = sum(uMean.*rMean.*dr);
        vIn = 2*uInt/Dp^2;
        
        % Express vIn w.r.t freestream velocity instead if edge velocity
        vIn = vIn*vEdge;
        
        % Correct to EQUIVALENT inflow velocity (which accounts for static pressure
        % differences), as a fraction of FS velocity
        vEq = (vIn^2 + Cp)^0.5;
        
        % Generate array for plotting, if requested
        if options == 1
            
            % Create y-array, normalized with fuselage radius
            yMax = 1.5*max([1 Dp dRatio]);
            yArray = linspace(0,yMax,floor(N/2));
            
            % Create velocity profile, normalized w.r.t FS velocity
            uArray = f.BLprofile(yArray/dRatio);
            uArray(yArray > dRatio) = 1;
            uArray = uArray*vEdge;
        end
        

        % 3. Propulsive efficiency change
        
        % Equivalent AD radius, for same disk loading as annular AD, as fraction of
        % fuselage diameter
        Req = 0.5*(Dp^2 - Dcyl^2)^0.5;
        
        % Propulsive effciency of reference configuration (with same disk loading
        % -> correct Tc)
        etap_iso = f.etap(Tc*Dp^2/Req^2/4);
        
        % Make sure thrust coefficient is expressed w.r.t. local inflow for BLI,
        % and w.r.t equivalent disk area, for the same total thrust
        Tceq = Tc/vEq^2*Dp^2/Req^2/4;
        
        % Compute isolated propeller efficiency in uniform inflow, eta_p = T*V_inf/Ps [-]
        etap = f.etap(Tceq);
        
        % Change in propulsive efficiency
        detap = etap/vEq - etap_iso;        
        
        % 4. Fuselage drag change. Numerical integration. x = 0 -> location of prop. All
        % geometrical dimensions are non-dimensionalized with fuselage diameter.
        
        % Compute friction drag coefficient: Prandtl-Schlichting formula,
        % Schlichting Ch. XXI, p. 369-641, flat-plate turbulent BL (incompressible)
        Cf = 0.455/(log10(Re))^2.58;
                
        % Compute induction at AD based on equivalent thrust coefficient
        a = 0.5*((1+8/pi*Tceq)^0.5-1);
        
        % Create x-array. Add extra points near propeller to capture pressure jump
        % correctly. Make sure the edge points are always included
        x = linspace(-(L1+L2),L3,Nx);
        x = [x -1e-20 -L2];
        if L3 > 0
            x = [x +1e-20];
        end
        x = unique(x);
        
        % Compute fuselage radius distribution
        r = 0.25*(2*Dcyl - (1+sign(x)).*Dcyl/L3.*x -...
            (1+sign(-x-L2)).*(1-Dcyl)/L1.*(x+L2));
        
        % Velocity distribution induced by propeller, normalized with equivalent
        % inflow velocity
        dv = a*(1+x/Req./(1+(x/Req).^2).^0.5);
        
        % Pressure distribution shape induced by propeller
        s = sign(x) - x/Req./(1 + (x/Req).^2).^0.5;
        
        % Width of x-step for integration. For N points, we have N-1 intervals
        dx = x(2:end)-x(1:end-1);
        
        % Average quantities in each interval
        rMid = (r(2:end)+r(1:end-1))/2;
        dvMid = (dv(2:end)+dv(1:end-1))/2;
        sMid = (s(2:end)+s(1:end-1))/2;
        
        % Slope
        drdx = (r(2:end)-r(1:end-1))./dx;
        
        % Friction drag distribution, dCfdx
        dCfdx = 2*pi*Cf*AR*bRatio^2*rMid.*(2*vEdge*vEq*dvMid + vEq^2*dvMid.^2);
        
        % Pressure drag distribution, dCpdx (NB: not a pressure coefficient)
        dCpdx = 8*AR*bRatio^2*Tceq*rMid.*drdx.*sMid;
        
        % Total drag
        dCDf = sum(dCfdx.*dx);
        dCDp = sum(dCpdx.*dx);
        dCD0 = dCDf + dCDp;
              
        % 5. Plotting
        if options == 1
            
            % Create figure
            fig = figure; fig.Name = 'BLI model';
            fig.Position = [1921 31 1920 973];
            
            % Subplot 1: fuselage shape and BL velocity profile
            subplot(2,1,1)
            hold on; grid on; box on;
            xlabel('x/D_f, v/V_\infty [-]'); ylabel('y/D_f [-]')
            
            % Draw velocity profile
            H1(1) = quiver(zeros(size(yArray)),yArray/2,uArray,zeros(size(uArray)),0,'b');
            plot(uArray,yArray/2,'-b')
            
            % Draw inflow/equivalent velocity
            H1(2) = quiver(0,Dp/4,vIn,0,0,'r','linewidth',2);
            plot([vIn vIn],[-Dp/2 Dp/2],'--r')
            H1(3) = quiver(0,Dp/3,vEq,0,0,'m','linewidth',2);
            plot([vEq vEq],[-Dp/2 Dp/2],'--m')
            
            % Draw propeller diameter
            H1(4) = plot([0 0],[-Dp/2 Dp/2],'k','linewidth',5);
            
            % Draw fuselage tail cone
            xPlot = [-(L1+L2) -L2     0         L3      0       -L2      -(L1+L2)];
            yPlot = [0.5      Dcyl/2  Dcyl/2    0       -Dcyl/2 -Dcyl/2  -0.5];
            H1(5) = plot(xPlot,yPlot,'k','linewidth',2);
            
            % Set axes
            plot([-(L1+L2+L3) 1.5],[0 0],'--k')
            axis equal
            
            % Title with info
            title(['C_{p,TE} = ' num2str(Cp) ...
                ', V_{edge}/V_\infty= ' num2str(vEdge) ...
                ',.V_{in}/V_\infty = ' num2str(vIn)...
                ', V_{eq}/V_\infty = ' num2str(vEq) ...
                ', \delta_{99}/R_f = ' num2str(dRatio) ...
                ', {\Delta}\eta_p = ' num2str(detap)])
            
            % Add legend
            legend(H1,'BL velocity/V_{inf}','Inflow velocity/V_{inf}','Equivalent velocity/V_{inf}',...
                'Propeller','Tail cone');
            
            % Subplot 2: propeller-induced quantities
            subplot(2,1,2)
            hold on; grid on; box on;
            xlabel('x/D_f [-]'); ylabel('Variable [-]')
            xMid = (x(2:end)+x(1:end-1))/2;
            
            % Fuselage radius & propeller-induced quantities
            H2(1) = plot(x,r,'r');
            H2(2) = plot(x,dv,'g');
            H2(3) = plot(x,s/2,'b');
            plot(xMid,rMid,'.r')
            plot(xMid,dvMid,'.g');
            plot(xMid,sMid/2,'.b');
            H2(4) = plot(xMid,drdx,'.-c');
            
            % Loading distributions
            H2(5) = plot(xMid,100*dCfdx,'-','color',[0.5 0.5 0.5]);
            H2(6) = plot(xMid,100*dCpdx,'--','color',[0.5 0.5 0.5]);
            H2(7) = plot(xMid,100*dCpdx+100*dCfdx,'-k');
            
            % Set axes
            axis equal
            
            % Title with info
            title(['C_f = ' num2str(Cf) ...
                ', {\Delta}C_{Dp} = ' num2str(dCDp)...
                ', {\Delta}C_{Df} = ' num2str(dCDf)...
                ', {\Delta}C_{D0} = ' num2str(dCD0)])
            
            % Add legend
            legend(H2,'R/D_f','\Delta{v}','\Delta{p} shape','slope',...
                'Sectional friction drag (x100)','Sectional pressure drag (x100)',...
                'Total sectional drag (x100)');
        end
     
        % For BLI only, there is no change in lift or lift-induced drag
        if strcmp(p.AeroPropModel,'BLI')
            dCL = 0;
            dCDi = 0;
           
        % 6. IF MAIN PROPS ARE ALSO MODELLED USING LLM
        %    (For detailed comments see LLM section below)
        else
            
            % 6.1. Prepare input data & check bounds
            Rfus = 0.05;
            dy_dp = 0.05;
            dy_main = 0.025;
            SM = p.geom.SM;
            if N_conv == 0
                b_conv = 0;
                Tc_conv = 0;
            elseif N_conv ~= 0 && N_conv ~= 2
                error('LLM surrogate model only applicable to zero or two main, non-DP propulsors')
            end
            D_main = b_conv/2;
            K = 0.5 - Rfus - dy_main - D_main;
            dY = b_dp*(0.5 - (0.5 + dy_dp)/N_dp/(1 + dy_dp))/ ...
                (K - b_dp/N_dp*dy_dp/(1+dy_dp)) + dy_tip; 
            if AR > 16;             AR = 16;            
            elseif AR < 8;          AR = 8;             end 
            if D_main > 0.2;        D_main = 0.2;       
            elseif D_main < 0;      D_main = 0;         end
            if Tc_conv > 1;         Tc_conv = 1;        
            elseif Tc_conv < 0;     Tc_conv = 0;        end
            if J_conv > 2.5;        J_conv = 2.5;       
            elseif J_conv < 0.25;   J_conv = 0.25;      end
            if CL > 2.89;           CL = 2.89;          
            elseif CL < -0.075;     CL = -0.075;        end 
        
            % 6.2. Evaluate surrogate model
            if isnan(Tc_conv); Tc_conv_in = 0; else; Tc_conv_in = Tc_conv;  end
            if Tc_conv_in == 0 || b_conv == 0
                dCL = 0;
                dCD = 0;
            else
                x = [AR D_main Tc_conv_in J_conv CL];
                X = (x - SM.input.mean{1})./SM.input.range{1};
                dCLout = EvaluateSurrogateModel(SM.dCL.coeff{1},SM.dCL.exponents{1},X);
                dCDout = EvaluateSurrogateModel(SM.dCD.coeff{1},SM.dCD.exponents{1},X);
                dCL = dCLout*SM.dCL.range{1} + SM.dCL.mean{1};
                dCD = dCDout*SM.dCD.range{1} + SM.dCD.mean{1};
            end
            dCDi = dCD;
            
            % 6.3. Plotting
            if options == 1
                D_dp = (K*(dY - dy_tip) / ((N_dp/2) - 0.5 + dy_dp*((N_dp/2) - 1 + dY -dy_tip)));
                b_free = 0.5 - Rfus - D_main - dy_main - dy_dp*D_dp;
                fig = figure;
                fig.Color = [ 1 1 1];
                fig.Position = [1921          31        1920         973]; % TEMP
                hold on; grid on; box on
                theta = linspace(-90,90,50);
                h(1) = plot([0 0.5],[0 0],'color',[0.8 0.8 0.8],'linewidth',7);
                h(2) = plot(Rfus*cosd(theta),Rfus*sind(theta),'-','color',[0.8 0.8 0.8],'linewidth',2);
                plot([Rfus, Rfus+dy_main, Rfus+dy_main+D_main, Rfus+dy_main+D_main+dy_dp*D_dp],...
                    [0 0 0 0],'+k');
                theta = linspace(0,360,100);
                xcMain = Rfus+dy_main+D_main/2;
                xxMain = xcMain + D_main/2*cosd(theta);
                yyMain = D_main/2*sind(theta);
                h(3) = plot(xxMain,yyMain,'--k');
                plot(xcMain,0,'xk')
                xcDP = 0;
                h(4) = plot(NaN,NaN,'-k');
                h(5) = plot([0.5 0.5-b_free],[0 0],'b');
                h(6) = plot([0.5 0.5-b_free*dY],[0 0],'--r');
                h(7) = plot([xcDP(1)+0.5*D_dp*(1+dy_dp) xcDP(1)+0.5*D_dp*(1+dy_dp) ...
                    xcDP(end)-0.5*D_dp*(1+dy_dp) xcDP(end)-0.5*D_dp*(1+dy_dp) ...
                    xcDP(1)+0.5*D_dp*(1+dy_dp)],[-0.5*D_dp*(1+dy_dp) 0.5*D_dp*(1+dy_dp) ...
                    0.5*D_dp*(1+dy_dp) -0.5*D_dp*(1+dy_dp) -0.5*D_dp*(1+dy_dp)],':g');
                legend(h,'Wing','Fuselage','Main prop','Distr. props','b_{free}','b_{used}','b_{dp}')
                title(['C_{L,iso} = ' num2str(CL,'%.4f') ', ' ...
                    'T_{c,main} = ' num2str(Tc_conv,'%.4f') ', ' ...
                    'T_{c,dp} = ' num2str(Tc,'%.4f') ', ' ...
                    'J_{main} = ' num2str(J_conv,'%.4f') ', ' ...
                    'J_{dp} = ' num2str(J_dp,'%.4f') '       >>>       ' ...
                    '\Delta{C_L} = ' num2str(dCL,'%.4f') ', ' ...
                    '\Delta{C_D} = ' num2str(dCD,'%.6f')]);
                axis equal
                xlabel('y/b');ylabel('z/b')
            end
        end
     
        
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 4. Lifting line method for LEDP and/or tip mounted propulsion. Includes primary propulsors!
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Note that this method assumes:
    %   - Taper ratio = 1 (just like the LEDP method)
    %   - Wing thickness-to-chord ratio = 0.12
    %   - Clearance between DP props dy/D_dp = 0.05
    %   - DP props are one DP-prop-radius upstream of LE 
    %   - Main props are one main-prop-radius upstream of LE 
    % This might be inconsistent with the p.geom.dy, a.tc, p.geom.xc, and 
    % a.TR variables in the input file, which are not used here.
    % The props rotate inboard up.
    
    case 'LLM'
     
        % 1. Prepare input data & check bounds
        
        % Constants used in the LLM
        Rfus = 0.05;            % Fuselage radius over wing span, Rfus/D [-]
        dy_dp = 0.05;           % DP prop clearance over DP prop diameter [-], is actually the same as geom.dy!
        dy_main = 0.025;        % Clearance between main prop and fuselage, as a fraction of wing span [-]

        % Load surrogate model data (data obtained from .mat file in
        % CheckInput.m)
        SM = p.geom.SM;
        
        % For zero main props, set b_conv to zero, so zero diameter
        if N_conv == 0
            b_conv = 0;
            Tc_conv = 0;
            
        % If neither zero nor two is specified, the model can't be applied
        elseif N_conv ~= 0 && N_conv ~= 2
            error('LLM surrogate model only applicable to zero or two main, non-DP propulsors')
        end
        
        % Check number of DP props is even and within bounds
        if N_dp > 20; error('LLM surrogate model is only applicable to 0 to 10 DP-props per semi-wing'); end
        if N_dp/2 ~= round(N_dp/2); error('An even number of DP propulsors is required for the LLM surrogate model'); end
        
        % Ratio between ONE main prop diameter and wing span
        % (assuming N_main = 2! if no main props, set b_conv to zero)
        D_main = b_conv/2;
        
        % Compute ratio between used DP space (b_used) and available DP space (b_free)
        K = 0.5 - Rfus - dy_main - D_main;
        dY = b_dp*(0.5 - (0.5 + dy_dp)/N_dp/(1 + dy_dp))/ ...
            (K - b_dp/N_dp*dy_dp/(1+dy_dp)) + dy_tip;
        
        % Check input variables are not out of bounds
        if AR > 16;             AR = 16;            %               % warning('AR is too high for SM. Limiting to 16')
        elseif AR < 8;          AR = 8;             end             % warning('AR is too low for SM. Limiting to 8'); end
        if D_main > 0.2;        D_main = 0.2;       %               % warning('D_main is too high for SM. Limiting to 0.2')
        elseif D_main < 0;      D_main = 0;         end             % warning('D_main is too low for SM. Limiting to 0'); end
        if Tc_conv > 1;         Tc_conv = 1;        %               % warning('Tc_conv is too high for SM. Limiting to 1')
        elseif Tc_conv < 0;     Tc_conv = 0;        end             % warning('Tc_conv is too low for SM. Limiting to 0'); end
        if J_conv > 2.5;        J_conv = 2.5;       %               % warning('Tc_conv is too high for SM. Limiting to 2.5')
        elseif J_conv < 0.25;   J_conv = 0.25;      end             % warning('Tc_conv is too low for SM. Limiting to 0.25'); end
        if CL > 2.89;           CL = 2.89;          %               % warning('CL_iso is too high for SM. Limiting to 2.89')
        elseif CL < -0.075;     CL = -0.075;        end             % warning('CL_iso is too low for SM. Limiting to -0.075'); end
        if dy_tip > 0.5;        dy_tip = 0.5;       %               % warning('dy_tip is too high for SM. Limiting to 0.5')
        elseif dy_tip < 0;      dy_tip = 0;         end             % warning('dy_tip is too low for SM. Limiting to 0'); end
        if Tc > 1;              Tc = 1;             % Happens often % warning('Tc_dp is too high for SM. Limiting to 1')
        elseif Tc < 0;          Tc = 0;             end             % warning('Tc_dp is too low for SM. Limiting to 0'); end
        if J_dp > 2.5;          J_dp = 2.5;         %               % warning('J_dp is too high for SM. Limiting to 2.5')
        elseif J_dp < 0.25;     J_dp = 0.25;        end             % warning('J_dp is too low for SM. Limiting to 0.25'); end
        
        % Separate warning for span fraction, to tell the corresponding b_dp value
        if dY > 1
            dY = 1;
            b_dp_lim = 2*K*(1-dy_tip)/(1 + 2/N_dp/(1 + dy_dp)* ...
                (dy_dp*(1 - dy_tip) - dy_tip - 0.5));
%             warning(['Ratio between DP span and available span is ' ...
%                 'too high for SM. Limiting to 1 (b_dp = ' num2str(b_dp_lim) ')'])
            
        elseif dY < 0
            dY = 0;
%             warning(['Ratio between DP span and available span is '...
%                 'too low for SM. Limiting to 0 (b_dp = 0)']);
        end
              
        
        % 2. Evaluate surrogate model
        
        % If thrust coefficient is NaN (often because D2W is zero and then Matlab
        % gets a 0/0), set to zero instead, to provide zero deltas. Be careful with
        % error "propagation", since now the NaN will not be propagated.
        if isnan(Tc_conv); Tc_conv_in = 0; else; Tc_conv_in = Tc_conv;  end
        if isnan(Tc); Tc_dp_in = 0; else; Tc_dp_in = Tc; end
        
        % If DP array thrust is zero or span fraction is zero, model as if
        % no DP props were used
        if Tc ==0 || b_dp == 0
            N_dp_in = 0;
        else
            N_dp_in = N_dp/2;
        end
        
        % Distinguish between zero-DP case and positive DP case
        if N_dp_in == 0
            
            % For zero thrust, provide zero deltas
            if Tc_conv_in == 0 || b_conv == 0
                dCL = 0;
                dCD = 0;
                
                % For a positive Tc, evaluate surrogate model
            else
                
                % Gather input array & scale
                x = [AR D_main Tc_conv_in J_conv CL];
                X = (x - SM.input.mean{1})./SM.input.range{1};
                
                % Evaluate dCL & dCD
                dCLout = EvaluateSurrogateModel(SM.dCL.coeff{1},SM.dCL.exponents{1},X);
                dCDout = EvaluateSurrogateModel(SM.dCD.coeff{1},SM.dCD.exponents{1},X);
                
                % De-scale
                dCL = dCLout*SM.dCL.range{1} + SM.dCL.mean{1};
                dCD = dCDout*SM.dCD.range{1} + SM.dCD.mean{1};
            end
            
        % Generic number of DP propulsors
        else
            
            % For zero or undefined thrust, provide zero deltas
            if Tc_conv_in == 0 && Tc_dp_in == 0
                dCL = 0;
                dCD = 0;
                
            % For a positive Tc, evaluate surrogate model
            else
                
                % Index corresponding to N props
                idx = N_dp_in + 1;
                
                % Gather input array & scale
                x = [AR D_main Tc_conv_in J_conv CL dY dy_tip Tc_dp_in J_dp];
                X = (x - SM.input.mean{idx})./SM.input.range{idx};
                
                % Evaluate dCL & dCD
                dCLout = EvaluateSurrogateModel(SM.dCL.coeff{idx},SM.dCL.exponents{idx},X);
                dCDout = EvaluateSurrogateModel(SM.dCD.coeff{idx},SM.dCD.exponents{idx},X);
                
                % De-scale
                dCL = dCLout*SM.dCL.range{idx} + SM.dCL.mean{idx};
                dCD = dCDout*SM.dCD.range{idx} + SM.dCD.mean{idx};
            end
            
        end
        
        
        % 3. Plotting
        if options == 1
            
            % Ratio between single DP prop diameter and wing span (for plotting)
            D_dp = (K*(dY - dy_tip) / ((N_dp/2) - 0.5 + dy_dp*((N_dp/2) - 1 + dY -dy_tip)));
            
            % Ratio between free space per semi span, and wing span (for plotting)
            b_free = 0.5 - Rfus - D_main - dy_main - dy_dp*D_dp;
            
            % Create figure showing position of props
            fig = figure;
            fig.Color = [ 1 1 1];
            fig.Position = [1921          31        1920         973]; % TEMP
            hold on; grid on; box on
            
            % Plot wing and fuselage
            theta = linspace(-90,90,50);
            h(1) = plot([0 0.5],[0 0],'color',[0.8 0.8 0.8],'linewidth',7);
            h(2) = plot(Rfus*cosd(theta),Rfus*sind(theta),'-','color',[0.8 0.8 0.8],'linewidth',2);
            
            % Plot locations of fuselage radius, main prop inside, main prop outside,
            % and end of used main space
            plot([Rfus, Rfus+dy_main, Rfus+dy_main+D_main, Rfus+dy_main+D_main+dy_dp*D_dp],...
                [0 0 0 0],'+k');
            
            % Draw main prop
            theta = linspace(0,360,100);
            xcMain = Rfus+dy_main+D_main/2;
            xxMain = xcMain + D_main/2*cosd(theta);
            yyMain = D_main/2*sind(theta);
            h(3) = plot(xxMain,yyMain,'--k');
            plot(xcMain,0,'xk')
            
            % Draw DP props
            xStart = 0.5-dy_tip*b_free; % center of most outboard prop
            if N_dp_in ~= 0
                xcDP = zeros(1,N_dp/2);
            else
                xcDP = 0;
                h(4) = plot(NaN,NaN,'-k');
            end
            for i = 1:N_dp_in/2          % loop over DP props
                xcDP(i) = xStart - (i-1)*(D_dp + dy_dp*D_dp);
                xxDP = xcDP(i) + D_dp/2*cosd(theta);
                yyDP = D_dp/2*sind(theta);
                h(4) = plot(xxDP,yyDP,'-k');
                plot(xcDP(i),0,'xk')
            end
            
            % Add lines to show b_free and b_dp
            h(5) = plot([0.5 0.5-b_free],[0 0],'b');
            h(6) = plot([0.5 0.5-b_free*dY],[0 0],'--r');
            h(7) = plot([xcDP(1)+0.5*D_dp*(1+dy_dp) xcDP(1)+0.5*D_dp*(1+dy_dp) ...
                xcDP(end)-0.5*D_dp*(1+dy_dp) xcDP(end)-0.5*D_dp*(1+dy_dp) ...
                xcDP(1)+0.5*D_dp*(1+dy_dp)],[-0.5*D_dp*(1+dy_dp) 0.5*D_dp*(1+dy_dp) ...
                0.5*D_dp*(1+dy_dp) -0.5*D_dp*(1+dy_dp) -0.5*D_dp*(1+dy_dp)],':g');
            
            % Legend
            legend(h,'Wing','Fuselage','Main prop','Distr. props','b_{free}','b_{used}','b_{dp}')
            
            % Add data in title
            title(['C_{L,iso} = ' num2str(CL,'%.4f') ', ' ...
                'T_{c,main} = ' num2str(Tc_conv,'%.4f') ', ' ...
                'T_{c,dp} = ' num2str(Tc,'%.4f') ', ' ...
                'J_{main} = ' num2str(J_conv,'%.4f') ', ' ...
                'J_{dp} = ' num2str(J_dp,'%.4f') '       >>>       ' ...
                '\Delta{C_L} = ' num2str(dCL,'%.4f') ', ' ...
                '\Delta{C_D} = ' num2str(dCD,'%.6f')]);
            
            % Format axis
            axis equal
            xlabel('y/b');ylabel('z/b')
        end
    
        % No effect on propulsive efficiency
        detap = 0;
        
        % All drag included as  dCDi, even though it also contains a dCD0
        % component
        dCDi = dCD;
        dCD0 = 0;
        
     
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 5. No effect of propeller on wing 
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    case 'none'
    dCL = 0;
    dCDi = 0;
    dCD0 = 0;
    detap = 0;
   
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % 6. Wrongly specified configuration
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    otherwise
    error('The specified aero-propulsive model does not exist')
end



