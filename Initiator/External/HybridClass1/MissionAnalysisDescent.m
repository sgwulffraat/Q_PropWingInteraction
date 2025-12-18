function [AFlipped] = MissionAnalysisDescent(a,p,f,s,c,con,aircraft,A,h_target,M_target)
%% Initialize variables

% Loop counter
k = 1;

% Time step
dt = s.dt.(con);

% Initial guess for delta eta_p
detap = 0;

% aircraft characteristics
D2 = aircraft.D2;
D2_conv = aircraft.D2_conv;
Sw = aircraft.Sw;
Rc = aircraft.Rc;

% Powertrain component efficiencies
etas.GT = p.eta_GT;     % Gas turbine
etas.GB = p.eta_GB;     % Gearbox
etas.EM1 = p.eta_EM1;   % Primary electrical machine
etas.PM = p.eta_PM;     % PMAD (power management and distribution)
etas.EM2 = p.eta_EM2;   % Secondary electrical machine

% Gravity
g = c.g;

% First value of array
[~,aa,~,~] = atmosisa(A.h(1));
A.dhdt(1) = A.G(1)*A.v(1);
A.M(1) = A.v(1)/aa;

% Loop over time steps until cruise altitude and speed are reached
[~,aa_target,~,~] = atmosisa(h_target);
while (A.h(k) < h_target - 1e-6 || A.v(k) < M_target*aa_target - 1e-6)
    
    % Operating conditions
    h = A.h(k); 
    v = A.v(k); 
    [~,aa,~,rho] = atmosisa(h);
    M = v/aa;
    q = 0.5*rho*v^2;
    G = A.G(k);
    W = A.W(k);
    
    % Select power-control parameters
    if h >= 0 && h <= h_target
        xi = interp1([0 h_target],A.xi,h_target-h,'linear');
        phi = interp1([0 h_target],A.phi,h_target-h,'linear');
        Phi = interp1([0 h_target],A.Phi,h_target-h,'linear');
    else
        error('Altitude out of bounds')
    end
    
    % Compute available power at altitude
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e')
        Pa = aircraft.Pdes.EM1;
    elseif strcmp(p.config,'e-2')
        Pa = aircraft.Pdes.EM2;
    else
        Pa = aircraft.Pdes.GTM.*f.AlphaPower(h,M);
        if isnan(Pa) %no data available, try density based lapse
            Pa = aircraft.Pdes.GTM.*f.Alpha(rho,M,c);
        end        
    end
    
    % Update gas turbine efficiency if required. If xi is NaN, use default
    % gas turbine efficiency
    if s.ComputeEtaGt == 1
        xi_In = xi;
        xi_In(isnan(xi)) = 1;
        etas.GT = p.eta_GT * f.etagt(xi_In,M);
    end
    
    % Calculate lift required and break down into delta CL and CLiso
    % Iterate on lift and DP thrust coefficient
    if k == 1
        CL_iso0 = 0.5;
        Tc0 = 0.1;
        Tc0_conv = 0.1;
    else
        CL_iso0 = A.aero.CLiso(k-1);
        Tc0 = A.aero.Tc(k-1);
        Tc0_conv = A.aero.Tc_conv(k-1);
    end
    err = 1;
    counter = 0;
    while err > s.errmax
       counter = counter + 1;
        % Estimate isolated prop efficiency based on Tc, if requested
        if s.ComputeEtap == 1 
            etap = f.etap(Tc0); 
            etap_conv = f.etap(Tc0_conv); 
        else  
            if p.DP == 2
                etap = p.(con).etap2; 
                etap_conv = p.(con).etap1;
            elseif  p.DP == 1
                etap = p.(con).etap1; 
                etap_conv = p.(con).etap2;
            else
                if strcmp(p.config,'conventional') || strcmp(p.config,'parallel') ||...
                        strcmp(p.config,'e-1')
                    etap = p.(con).etap2;
                    etap_conv = p.(con).etap1;
                elseif strcmp(p.config,'serial') || strcmp(p.config,'turboelectric') ||...
                        strcmp(p.config,'e-2')
                    etap = p.(con).etap1;
                    etap_conv = p.(con).etap2;
                else
                    etap = p.(con).etap2;
                    etap_conv = p.(con).etap1;
                end
            end
        end
        
        % Recompute thrust share
        if p.DP == 1 && ~isnan(Phi)
            chi = 1/(Phi/(1-Phi) * etap_conv/(etap+detap) + 1);
        elseif (p.DP == 2 || p.DP == 0) && ~isnan(Phi)
            chi = 1/((1-Phi)/Phi * etap_conv/(etap+detap) + 1);
        else
            chi = p.(con).chi(end);
        end
        
        % Update propulsive efficiency (use delta from previous iteration)
        if p.DP == 2
            etas.P1 = etap_conv;
            etas.P2 = etap + detap;
        elseif p.DP == 1
            etas.P1 = etap + detap;
            etas.P2 = etap_conv;
        else
            if strcmp(p.config,'conventional') || strcmp(p.config,'parallel') ||...
               strcmp(p.config,'e-1')
                etas.P1 = etap_conv;
                etas.P2 = etap;
            elseif strcmp(p.config,'serial') || strcmp(p.config,'turboelectric') ||...
                   strcmp(p.config,'e-2')
                etas.P1 = etap;
                etas.P2 = etap_conv;
            else
                etas.P1 = etap_conv;
                etas.P2 = etap;
            end
        end
        
        % Compute thrust
        [P_out,xi_out,phi_out,Phi_out,~] = ...
                PowerTransmissionComputation_v2(p.config,...
                                        etas,phi,Phi,xi,[],[],[],Pa);
        T = P_out.p/v;
        
        % Update thrust coefficients
        Tc1 = chi*T/p.N/rho/v^2/D2;
        Tc1_conv = (1-chi)*T/p.N_conv/rho/v^2/D2_conv;
        
        % Calculate required total lift coefficient
        CL = W/Sw/q*((1-G^2)^0.5-chi*sind(p.(con).Gamma)*T/W);
        
        % Obtain deltas
        oper.e = a.(con).e;
        oper.Gamma = p.(con).Gamma;
        oper.CL = CL_iso0;
        oper.M = M;
        oper.etap = etap;
        oper.Tc = Tc1;
        oper.Tc_conv = Tc1_conv;
        oper.Rc = Rc;        
        p.geom.J_conv = v/p.geom.nXd_main; % Main props advance ratio, V_inf/ (D_main *n_main) [-]// nXd = (D_main *n_main)
        p.geom.J_dp = v/p.geom.nXd_dp;     % DP props advance ratio, V_inf/D_dp/n_dp [-]
        [dCL,dCD0,dCDi,detap] = WingPropDeltas_v4(oper,a,p,f,s,c,0);
                                
        % Check convergence of lift coefficient and propulsive efficiency
        % and update
        CL_iso = CL-dCL;
        err1 = abs((CL_iso-CL_iso0)/CL_iso0);
        if (Tc1 ==0 && Tc0 == 0) || (isinf(Tc1) && isinf(Tc0))|| (isnan(Tc1) && isnan(Tc0))
            err2 = 0;
        else
            err2 = abs((Tc1-Tc0)/Tc0);
        end
        if (Tc1_conv ==0 && Tc0_conv == 0) || (isinf(Tc1_conv) && isinf(Tc0_conv))|| (isnan(Tc1_conv) && isnan(Tc0_conv))
            err3 = 0;
        else
            err3 = abs((Tc1_conv-Tc0_conv)/Tc0_conv);
        end
        err = err1 + err2 + err3;
        CL_iso0 = CL_iso;
        Tc0 = Tc1;
        Tc0_conv = Tc1_conv;  
        
        % If the error becomes a NaN, the code
        % will crash or provide an unconverged solution. Note that
        % err will never be complex because of the abs function
        if isnan(err)
%             warning('Convergence error attained NaN value')
            if counter <2
                err = inf;                
            else
                CL_iso = NaN;
                Tc1 = NaN;
                Tc1_conv = NaN;                
                break
            end
        end
    end
    
    % Compute drag
    CD_iso = f.CD(a.(con).CD0,CL_iso,a.(con).CL_minD,a.AR,a.(con).e);
    D = (CD_iso + dCD0 + dCDi)*q*Sw;
    
    % Compute excess power
    SEP = ((1-chi*(1-cosd(p.(con).Gamma)))*T - D)*v/W;
    if SEP > 0
        disp(['Warning: Positive SEP found during descent (iteration '...
                num2str(k) '). Lower thrust settings.'])
    end
    
    %{
    % Interpolate share between climb- and accelerate SEP
    x = interp1(h_array,x_array,(h_target-h),'linear');
    if isnan(x); x = 0.5; end
    %}
    
    % METHOD 2: specified dM/dh
    % Altitude lapse of speed of sound
    dh = 0.1;
    [~,a1,~,~] = atmosisa(h);
    [~,a2,~,~] = atmosisa(h+dh);
    dadh = (a2-a1)/dh;
    
    % dM/dh gradient required to reach targets simultaneously
    dMdh = s.SFde*(M_target-v/a1)/(h_target-h);
    
    % Corresponding X-share
    x = 1/(1 + a1*v/g*(dMdh + v/a1^2*dadh));
    
    % Limit X-share to [0,1]
    if x > 1
        x = 1;
    elseif x < 0
        x = 0;
    elseif isnan(x)
        error('Power share attained NaN value')
    end    

    % Calculate climb rate and horizontal acceleration
    dhdt = SEP*x;
    dVdt = SEP*(1-x)*g/v;
  
    % Deltas corresponding to this timestep
    deltah = dhdt*dt;
    deltav = dVdt*dt;
    deltaR = v*dt*cos(G);
    deltaEbat = -P_out.bat*dt;% Energy consumed: negative if discharging
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e') ||...
            strcmp(p.config,'e-2')
        deltaEf = 0;
    else
        deltaEf = -P_out.f*dt;
    end
    deltaW = g*deltaEf/p.SE.f;
    if deltaW > 0; error('Fuel mass has increased'); end
    
    % Scale down last timestep proportional to the amount of range 
    % over-flown. Difference is small, but may improve smoothness of sizing
    % output if mission parameters are varied in sensitivity study
    if (A.h(k)-deltah) > h_target && ...
       (A.v(k)-deltav)/aa > M_target
        SF1 = (h_target-A.h(k))/(-deltah);
        SF2 = (M_target-A.M(k))/(-deltav/aa);
        SF = max([SF1 SF2]);
    else
        SF = 1;
    end
    
    % Update data for next iteration
    A.t(k+1) = A.t(k) - SF*dt;
    A.h(k+1) = min([h_target (A.h(k)-SF*deltah)]);
    A.W(k+1) = A.W(k) - SF*deltaW;
    [~,aa_next,~,~] = atmosisa(A.h(k+1)); 
    A.v(k+1) = min([M_target*aa_next A.v(k)-SF*deltav]);
    A.G(k+1) = dhdt/v;
    A.dVdt(k+1) = dVdt;
    A.dhdt(k+1) = dhdt;
    A.R(k+1) = A.R(k) - SF*deltaR;
    A.M(k+1) = A.v(k+1)/aa_next;
    A.Ebat(k+1) = A.Ebat(k) - SF*deltaEbat;
    A.Ef(k+1) = A.Ef(k) - SF*deltaEf;
    
    % Save aerodynamic variables
    A.aero.CLiso(k) = CL_iso;
    A.aero.CL(k) = CL_iso + dCL;
    A.aero.CDiso(k) = CD_iso;
    A.aero.CD(k) = CD_iso + dCD0 + dCDi;
    A.aero.LD(k) = A.aero.CL(k)/A.aero.CD(k);
    A.aero.Tc(k) = Tc1;
    A.aero.Tc_conv(k) = Tc1_conv;
    if p.DP == 1
        A.aero.etap1(k) = etap + detap;
        A.aero.etap2(k) = etap_conv;
        A.aero.etap1iso(k) = etap;
        A.aero.etap2iso(k) = etap_conv;
    elseif p.DP == 2
        A.aero.etap1(k) = etap_conv;
        A.aero.etap2(k) = etap + detap;
        A.aero.etap1iso(k) = etap_conv;
        A.aero.etap2iso(k) = etap;
    else
        if strcmp(p.config,'conventional') || ...
                strcmp(p.config,'parallel') ||...
                strcmp(p.config,'e-1')
            A.aero.etap1(k) = etap_conv;
            A.aero.etap2(k) = etap;
            A.aero.etap1iso(k) = etap_conv;
            A.aero.etap2iso(k) = etap;
        elseif strcmp(p.config,'serial') || ...
                strcmp(p.config,'turboelectric') ||...
                strcmp(p.config,'e-2')
            A.aero.etap1(k) = etap;
            A.aero.etap2(k) = etap_conv;
            A.aero.etap1iso(k) = etap;
            A.aero.etap2iso(k) = etap_conv;
        else
            A.aero.etap1(k) = etap_conv;
            A.aero.etap2(k) = etap;
            A.aero.etap1iso(k) = etap_conv;
            A.aero.etap2iso(k) = etap;
        end
    end
    
    % Save power-related variables
    A.P.x(k) = x;
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e') ||...
            strcmp(p.config,'e-2')
        A.P.availableGT(k) = NaN;
    else
        A.P.availableGT(k) = Pa;
    end
    A.P.drag(k) = D*v;
    A.P.acceleration(k) = W*dVdt*v/g;
    A.P.climb(k) = W*dhdt;
    if k == 1; names = fieldnames(P_out); end
    for j = 1:size(names,1)
        A.P.(names{j})(k) = P_out.(names{j});
    end 
    A.P.etagt(k) = etas.GT;
    
    % Save power-control variables
    A.P.xi(k) = xi_out;
    if strcmp(p.config,'serial') || strcmp(p.config,'parallel') ||...
            strcmp(p.config,'SPPH')
        A.P.phi(k) = phi_out;
    else
        A.P.phi(k) = NaN;
    end
    if strcmp(p.config,'PTE') || strcmp(p.config,'SPPH') || ...
            strcmp(p.config,'dual-e')
        A.P.Phi(k) = Phi_out;
    else
        A.P.Phi(k) = NaN;
    end
    A.P.chi(k) = chi;
    
    % Store effective propulsive efficiency
    if A.P.Phi(k) == 1 || strcmp(p.config,'turboelectric') || ...
            strcmp(p.config,'serial') || strcmp(p.config,'e-2')
        A.aero.etapAvg(k) = A.aero.etap2(k); 
    elseif A.P.Phi(k) == 0 || strcmp(p.config,'conventional') || ...
            strcmp(p.config,'parallel') || strcmp(p.config,'e-1')
        A.aero.etapAvg(k) = A.aero.etap1(k); 
    else
        A.aero.etapAvg(k) = (A.aero.etap1(k) + A.aero.etap2(k)*...
                             (A.P.Phi(k)/(1-A.P.Phi(k)))) / ...
                             (1 + (A.P.Phi(k)/(1-A.P.Phi(k)))); 
    end    
    
    % Update counter, avoid excessive iterations
    k = k+1;
    if k > 5*s.itermax
        if strcmp(con,'Dde')
            error('Could not reach diversion altitude/Mach number during descent')
        else
            error('Could not reach cruise altitude/Mach number during descent')
        end
    end
end

% Add last element to aerodynamic/power variables to make plotting arrays 
% same length
aeronames = fieldnames(A.aero);
for i = 1:size(aeronames,1)
    A.aero.(aeronames{i})(k) = NaN;
end
Pnames = fieldnames(A.P);
for i = 1:size(Pnames,1)
    A.P.(Pnames{i})(k) = NaN;
end

% Flip all output arrays so that first element is first interval of flight
% segment
aux = rmfield(A,{'xi','phi','Phi','aero','P'});
AFlipped = structfun(@(x) flip(x),aux,'UniformOutput',0);
PFlipped = structfun(@(x) flip(x),A.P,'UniformOutput',0);
aeroFlipped = structfun(@(x) flip(x),A.aero,'UniformOutput',0);
AFlipped.P = PFlipped;
AFlipped.aero = aeroFlipped;




