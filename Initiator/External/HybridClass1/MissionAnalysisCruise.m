function [A] = MissionAnalysisCruise(a,p,f,s,c,con,aircraft,A,R_target, ModuleInput)
%% Initialize variables

% Loop counter
k = 1;

% Time step
dt = s.dt.(con);

% Initial guess for delta eta_p
detap = 0;

% Altitude step size used to compute LD-derivative when flying at
% constant LD instead of constant altitude [m]
dh = 1; 

% Aircraft characteristics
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

% Initial guess for required propulsive power
[~,aa,~,rho] = atmosisa(A.h(1));
v = A.v(1);
Pp = 0.5*rho*v^3*Sw*(a.(con).CD0 + 0.5^2/pi/a.AR/a.(con).e);

% First value of array
A.dhdt(1) = 0;
A.M(1) = v/aa;


%% Loop over time steps until required range is reached
while A.R(k)-A.R(1) < R_target - 1e-6
    
    % Operating conditions
    h = A.h(k);
    [~,aa,~,rho] = atmosisa(h);
    v = A.v(k);
    M = v/aa;
    q = 0.5*rho*v^2;
    G = A.G(k);
    W = A.W(k);
    R = A.R(k);
    dvdt = A.dVdt(k);
    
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
    
    % Select power-control parameters
    if R-A.R(1) >= 0 && R-A.R(1) <= R_target
        xi = interp1([0 R_target],A.xi,R-A.R(1),'linear');
        phi = interp1([0 R_target],A.phi,R-A.R(1),'linear');
        Phi = interp1([0 R_target],A.Phi,R-A.R(1),'linear');
    else
        error('Range out of bounds')
    end
  
    % Calculate lift required and break down into delta CL and CLiso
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
        
        % Compute thrust (note: in first time step, the thrust requirement
        % is computed without A-P effects!)
        T = Pp/v;
        Tc1 = chi*T/p.N/rho/v^2/D2;
        Tc1_conv = (1-chi)*T/p.N_conv/rho/v^2/D2_conv;
        
        % Calculate required total lift coefficient
        CL = W/Sw/q*((1-G^2)^0.5-chi*sind(p.(con).Gamma)*T/W);
        
        % Obtain deltas
        if ~isfield(ModuleInput, 'Deltas') || isempty(fieldnames(ModuleInput.Deltas))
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
        else
            dCL = ModuleInput.Deltas.dCL;
            dCDi = ModuleInput.Deltas.dCD;
            dCD0 = 0;
            detap = 0;
        end
            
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
        
        % Update drag and required flight power
        CD_iso = f.CD(a.(con).CD0,CL_iso,a.(con).CL_minD,a.AR,a.(con).e);
        CD = (CD_iso + dCD0 + dCDi);
        D = CD*q*Sw;
        Pp = v*W*(q/W*Sw*CD + G + dvdt/g)/(1 - chi*(1-cosd(p.(con).Gamma)));
    end
    
    % Compute lift-to-drag ratio in actual cruise condition
    LD = CL/CD;
          
    % Update propulsive efficiency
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
    
    % Calculate how much power is required from each component (assuming
    % default thermal efficiency)
    [P_out,~,phi_out,Phi_out,~] = PowerTransmissionComputation_v2...
        (p.config,etas,phi,Phi,xi,Pp,[],[],Pa);
    
    % Compute xi_out seperately 
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e')
        xi_out = -P_out.e1/Pa;
    elseif strcmp(p.config,'e-2')
        xi_out = P_out.e2/Pa;
    else
        xi_out = P_out.gt/Pa;
    end
    
    % Correct fuel power for part-throttle efficiency lapse
    if s.ComputeEtaGt == 1
        xi_In = xi_out;
        xi_In(isnan(xi_In)) = 1;
        eta_GT = p.eta_GT * f.etagt(xi_In,M);
        P_out.f = P_out.f./f.etagt(xi_In,M);
    else
        eta_GT = p.eta_GT;
    end

    % Delta weight corresponding to this timestep
    deltaEbat = -P_out.bat*dt;% Energy consumed: negative if discharging
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e') ||...
            strcmp(p.config,'e-2')
        deltaEf = 0;
    else
        deltaEf = -P_out.f*dt;
    end
    deltaW = g*deltaEf/p.SE.f;
    
    % For flight at constant LD, compte the necessary altitude-step
    if s.CruiseMode == 2
        
        % Evaluate LD of next time step at two possible altitudes
        LD_dh = [NaN NaN];
        for kk = 1:2
            
            % Update flight condition
            W_dh = W + deltaW;
            [~,aa_dh,~,rho_dh] = atmosisa(A.h(k)+kk*dh);
            v_dh = M*aa_dh;
            q_dh = 0.5*rho_dh*v_dh^2;
            dvdt_dh = (v_dh-v)/dt;
            dhdt_dh = kk*dh/dt;
            G_dh = dhdt_dh/v_dh;
            
            % Use actual cruise solution for initial guess
            CL_iso0_dh = CL_iso;
            Tc0_dh = Tc1;
            Tc0_conv_dh = Tc1_conv;
            detap_dh = detap;
            Pp_dh = Pp;
            err = 1;
            counter = 0;
            while err > s.errmax
               counter = counter + 1;
                                
                % Recompute thrust share
                if p.DP == 1 && ~isnan(Phi)
                    chi = 1/(Phi/(1-Phi) * etap_conv/(etap+detap_dh) + 1);
                elseif (p.DP == 2 || p.DP == 0) && ~isnan(Phi)
                    chi = 1/((1-Phi)/Phi * etap_conv/(etap+detap_dh) + 1);
                else
                    chi = p.(con).chi(end);
                end
                
                % Compute thrust
                T = Pp_dh/v_dh;
                Tc1_dh = chi*T/p.N/rho_dh/v_dh^2/D2;
                Tc1_conv_dh = (1-chi)*T/p.N_conv/rho_dh/v_dh^2/D2_conv;
                
                % Calculate required total lift coefficient
                CL_dh = W_dh/Sw/q_dh*((1-G_dh^2)^0.5-chi*sind(p.(con).Gamma)*T/W_dh);
                
                % Obtain deltas
                oper.e = a.(con).e;
                oper.Gamma = p.(con).Gamma;
                oper.CL = CL_iso0_dh;
                oper.M = M;
                oper.etap = etap;
                oper.Tc = Tc1_dh;
                oper.Tc_conv = Tc1_conv_dh;
                oper.Rc = Rc;
                p.geom.J_conv = v/p.geom.nXd_main; % Main props advance ratio, V_inf/ (D_main *n_main) [-]// nXd = (D_main *n_main)
                p.geom.J_dp = v/p.geom.nXd_dp;     % DP props advance ratio, V_inf/D_dp/n_dp [-]
                [dCL_dh,dCD0_dh,dCDi_dh,detap_dh] = WingPropDeltas_v4(oper,a,p,f,s,c,0);
                
                % Check convergence of lift coefficient and propulsive efficiency
                % and update               
                CL_iso_dh = CL_dh-dCL_dh;
                err1 = abs((CL_iso_dh-CL_iso0_dh)/CL_iso0_dh);
                if (Tc1_dh ==0 && Tc0_dh == 0) || (isinf(Tc1_dh) && isinf(Tc0_dh)) || (isnan(Tc1_dh) && isnan(Tc0_dh))
                    err2 = 0;
                else
                    err2 = abs((Tc1_dh-Tc0_dh)/Tc0_dh);
                end
                if (Tc1_conv_dh ==0 && Tc0_conv_dh == 0) || (isinf(Tc1_conv_dh) && isinf(Tc0_conv_dh))|| (isnan(Tc1_conv_dh) && isnan(Tc0_conv_dh))
                    err3 = 0;
                else
                    err3 = abs((Tc1_conv_dh-Tc0_conv_dh)/Tc0_conv_dh);
                end
                err = err1 + err2 + err3;
                CL_iso0_dh = CL_iso_dh;
                Tc0_dh = Tc1_dh;
                Tc0_conv_dh = Tc1_conv_dh;

                % If the error becomes a NaN, the code
                % will crash or provide an unconverged solution. Note that 
                % err will never be complex because of the abs function
                if isnan(err)
%                     warning('Convergence error attained NaN value')
                    if counter <2
                        err = inf;
                    else
                        CL_iso_dh = NaN;
                        Tc1_dh = NaN;
                        Tc1_conv_dh = NaN;                        
                        break
                    end
                end
                
                % Update drag and required flight power
                CD_iso_dh = f.CD(a.(con).CD0,CL_iso_dh,a.(con).CL_minD,a.AR,a.(con).e);
                CD_dh = (CD_iso_dh + dCD0_dh + dCDi_dh);
                Pp_dh = v_dh*W_dh*(q_dh/W_dh*Sw*CD_dh + G_dh + dvdt_dh/g)/...
                    (1 - chi*(1-cosd(p.(con).Gamma)));
            end
            
            % Compute lift-to-drag ratio for an increase in height
            LD_dh(kk) = CL_dh/CD_dh;
        end
        
        % Interpolate/extrapolate to constant LD to get actual dh, assuming
        % linear dependency
        deltah = dh*(1 + (LD-LD_dh(1))/(LD_dh(2)-LD_dh(1)));
        
    % For constant altitude cruise
    else
        deltah = 0;
    end
    
    % Compute change in range for next step
    deltaR = v*dt*cos(G);
        
    % Scale down last timestep proportional to the amount of range 
    % over-flown. Difference is small, but may improve smoothness of sizing
    % output if mission parameters are varied in sensitivity study
    if (A.R(k)-A.R(1)+deltaR) > R_target
        SF = (R_target+A.R(1)-A.R(k))/(deltaR);
    else
        SF = 1;
    end
    
    % Update data for next iteration
    A.t(k+1) = A.t(k) + SF*dt;
    A.h(k+1) = A.h(k) + SF*deltah;
    A.W(k+1) = A.W(k) + SF*deltaW;
    A.R(k+1) = A.R(k) + SF*deltaR;
    [~,aa_next,~,~] = atmosisa(A.h(k+1));
    A.v(k+1) = M*aa_next;
    A.dVdt(k+1) = (A.v(k+1)-A.v(k))/dt;
    A.dhdt(k+1) = (A.h(k+1)-A.h(k))/dt;
    A.G(k+1) = A.dhdt(k+1)/v;
    A.M(k+1) = A.M(k);
    A.Ebat(k+1) = A.Ebat(k) + SF*deltaEbat;
    A.Ef(k+1) = A.Ef(k) + SF*deltaEf;
    
    % Save aerodynamic variables
    A.aero.CLiso(k) = CL_iso;
    A.aero.CL(k) = CL;
    A.aero.CDiso(k) = CD_iso;
    A.aero.CD(k) = CD;
    A.aero.LD(k) = LD;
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
    
    % Save powers
    A.P.x(k) = NaN;
    if strcmp(p.config,'e-1') || strcmp(p.config,'dual-e') ||...
            strcmp(p.config,'e-2')
        A.P.availableGT(k) = NaN;
    else
        A.P.availableGT(k) = Pa;
    end
    A.P.drag(k) = D*v;        
    A.P.acceleration(k) = W*A.dVdt(k)*v/g;  
    A.P.climb(k) = W*A.dhdt(k);        
    if k == 1; names = fieldnames(P_out); end
    for j = 1:size(names,1)
        A.P.(names{j})(k) = P_out.(names{j});
    end
    A.P.etagt(k) = eta_GT;
    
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
    if k > 10*s.itermax
        if strcmp(con,'Dcr')
            error('Reached max iterations during diversion cruise MA.')
        else
            error('Reached max iterations during cruise MA.')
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


