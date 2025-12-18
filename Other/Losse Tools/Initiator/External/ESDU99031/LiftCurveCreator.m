function Output = LiftCurveCreator(Input)

    % Freestream Reynolds number and dynamic viscosity determination at
    % cruise altitude
    [Re M rho a] = Reynolds_determination2( Input.Aero.alt, Input.WingPart.meanAeroChord, Input.Aero.V_land );
    
    
    % Different flap type for leading edge and trailing edge of the wing
    LE_flaps.type = {'none' 'plain' 'kruger' 'slat'};
    TE_flaps.type = {'none' 'plain' 'slotted' 'double' 'triple'};
    
    % Flap deflections for both landing and take-off (in degr.)
    LE_flaps.delta_f_land = [ 0 40 40 40 ];
    LE_flaps.delta_f_to   = [ 0  0  0  0 ];
    TE_flaps.delta_f_land = [ 0 60 40 50 50 ];
    TE_flaps.delta_f_to   = [ 0 20 20 20 20 ];
    
    
    
    % Run initial test to determine fuselage lift
    initial  = ESDU99031(Input, 'none', 'none', 0,0,Re,'land',0);
    
    CLmax_no_fuse = max(initial.curve.CL);
    
    CLfuselage =  (Input.CLmax_plain.CLmax_wingfuselage - CLmax_no_fuse) ;
    
    % Calculate lift curve with CLfuselage for clean wing
    temp_land = ESDU99031(Input, 'none', 'none', 0,0,Re,'land',CLfuselage);
    temp_to   = ESDU99031(Input, 'none', 'none', 0,0,Re,'to'  ,CLfuselage);
    
    % CL max values of clean wings with presence of fuselage and CLfuselage
    CLmax_clean_land = max(temp_land.curve.CL);
    CLmax_clean_to   = max(temp_to.curve.CL);
    
    % Calculate the required deltaCLmax to be reached using high lift dev.
    req_delta_CLmax_land = Input.Performance.CLmaxLanding - ( CLmax_clean_land - Input.CLmaxSafetyMargin );
    req_delta_CLmax_to   = Input.Performance.CLmaxTakeoff - ( CLmax_clean_to   - Input.CLmaxSafetyMargin );
    
    
    % Analyse the flap settings for both the combined, TEonly and LEonly
    % case!
    if strcmpi(Input.flap_comb,'Combined')
       
        % Rating matrix used to select to flap configurations with lowest
        % complexity
        rating = [  20 19 18 17
                    16 15 14 13
                    12 11 10  9
                     8  7  6  5
                     4  3  2  1  ];
        
        for i = 1:length(TE_flaps.type)
        
            % Analyse each combination of LE and TE for landing - save the
            % lift curves and the deltaCLmax values
            for j = 1:length(LE_flaps.type)
                
                land.curves{i,j}(:)  = ESDU99031(Input, LE_flaps.type{j}, TE_flaps.type{i}, ...
                                          LE_flaps.delta_f_land(j),TE_flaps.delta_f_land(i),Re,'land',CLfuselage );
                land.CLmax(i,j) = max(land.curves{i,j}.curve.CL);
                
            end
            
            % For take-off only the TE flaps are analyzed - save the lift
            % curves and the deltaCLmax values
            to.curves{i}(:)  = ESDU99031(Input, 'none', TE_flaps.type{i}, 0,TE_flaps.delta_f_to(i),Re,'to',CLfuselage );
            to.CLmax(i)      = max(to.curves{i}.curve.CL);
            
        end
        
        % Check feasibility of HLD configuration for required deltaCLmax
        feas_land  = (land.CLmax - CLmax_clean_land) >= req_delta_CLmax_land;
        feas_to    = (to.CLmax   - CLmax_clean_to)   >= req_delta_CLmax_to;
        
        % Apply the rating to the feasbility matrix
        rated_conf = feas_land .* rating;
        
        % Select the winner (highest rating)
        winner     = max(max(rated_conf));
        
        if winner == 0
            Output.feasibility = false;
        else
            % Find the entry in the rated_conf matrix that is selected to
            % be optimal
            [r_sel, c_sel]             = find(rated_conf==winner);
            
            % Write output
            Output.feasibility         = true;
            Output.TE_flap_type        = TE_flaps.type{r_sel};
            Output.LE_flap_type        = LE_flaps.type{c_sel};
            
            Output.deltaCLmax_land     = (land.CLmax(r_sel, c_sel) - CLmax_clean_land);
            Output.deltaCLmax_to       = (to.CLmax(c_sel) - CLmax_clean_to);
            
            Output.land_lift_curve     = land.curves{r_sel,c_sel};
            Output.to_lift_curve       = to.curves{c_sel};
            
            Output.req_deltaCLmax_land = req_delta_CLmax_land;
            Output.req_deltaCLmax_to   = req_delta_CLmax_to;
        end
        
        % Write all the calculated data to Output.additional
%         Output.additional.land = land;
%         Output.additional.to   = to;
        
        
    elseif strcmpi(Input.flap_comb,'TEonly')
        
        rating = [ 5 4 3 2 1 ];
        
        for i = 1:length(TE_flaps.type)
        
            % Analyse each combination of TE for landing - save the
            % lift curves and the deltaCLmax values
            land.curves{i}(:)  = ESDU99031(Input, 'none', TE_flaps.type{i}, 0,TE_flaps.delta_f_land(i),Re,'land',CLfuselage );
            land.CLmax(i) = max(land.curves{i}.curve.CL);
                
            % For take-off only the TE flaps are analyzed - save the lift
            % curves and the deltaCLmax values
            to.curves{i}(:)    = ESDU99031(Input, 'none', TE_flaps.type{i}, 0,TE_flaps.delta_f_to(i),  Re,'to'  ,CLfuselage );
            to.CLmax(i)   = max(to.curves{i}.curve.CL);
            
        end
        
        feas_land  = (land.CLmax - CLmax_clean_land) >= req_delta_CLmax_land;
        feas_to    = (to.CLmax   - CLmax_clean_to)   >= req_delta_CLmax_to;
        
        % Apply the rating to the feasbility matrix
        rated_conf = feas_land .* rating;
        
        % Select the winner (highest rating)
        winner     = max(rated_conf);
        
        if winner == 0
            Output.feasibility = false;
        else
            % Find the entry in the rated_conf matrix that is selected to
            % be optimal
            [r_sel, c_sel]             = find(rated_conf==winner);
            
            % Write output
            Output.feasibility         = true;
            Output.TE_flap_type        = TE_flaps.type{c_sel};
            Output.LE_flap_type        = LE_flaps.type{r_sel};
            
            Output.deltaCLmax_land     = (land.CLmax(c_sel) - CLmax_clean_land);
            Output.deltaCLmax_to       = (to.CLmax(c_sel) - CLmax_clean_to);
            
            Output.land_lift_curve     = land.curves{c_sel};
            Output.to_lift_curve       = to.curves{c_sel};
            
            Output.req_deltaCLmax_land = req_delta_CLmax_land;
            Output.req_deltaCLmax_to   = req_delta_CLmax_to;
        end
        
        % Write all the calculated data to Output.additional
%         Output.additional.land = land;
%         Output.additional.to   = to;
        
        
    elseif strcmpi(Input.flap_comb,'LEonly')
        
        rating = [ 4 3 2 1 ];
        
        for i = 1:length(LE_flaps.type)
        
            % Analyse each combination of TE for landing - save the
            % lift curves and the deltaCLmax values
            land.curves{i}(:)  = ESDU99031(Input, LE_flaps.type{i},'none', LE_flaps.delta_f_land(i),0,Re,'land',CLfuselage );
            land.CLmax(i)      = max(land.curves{i}.curve.CL);
            
        end
        
        feas_land  = (land.CLmax - CLmax_clean_land) >= req_delta_CLmax_land;
%         feas_to    = (to.CLmax   - CLmax_clean_to)   >= req_delta_CLmax_to;
        
        % Apply the rating to the feasbility matrix
        rated_conf = feas_land .* rating;
        
        % Select the winner (highest rating)
        winner     = max(rated_conf);
        
        if winner == 0
            Output.feasibility = false;
        else
            % Find the entry in the rated_conf matrix that is selected to
            % be optimal
            [r_sel, c_sel]             = find(rated_conf==winner);
            
            % Write output
            Output.feasibility         = true;
            Output.TE_flap_type        = TE_flaps.type{r_sel};
            Output.LE_flap_type        = LE_flaps.type{c_sel};
            
            Output.deltaCLmax_land     = (land.CLmax(c_sel) - CLmax_clean_land);
            Output.land_lift_curve     = land.curves{c_sel};
            
            Output.req_deltaCLmax_land = req_delta_CLmax_land;
            Output.req_deltaCLmax_to   = req_delta_CLmax_to;
        end
        
        % Write all the calculated data to Output.additional
%         Output.additional.land = land;
%         Output.additional.to   = to;
        
    end
    
    % Plot the lift curves for the landing case
    figure
    plot(  temp_land.curve.alpha, temp_land.curve.CL);
    hold all
    if strcmpi(Output.TE_flap_type,'none') && strcmpi(Output.LE_flap_type,'none')
        legend('Clean wing','Location','Best');
    elseif strcmpi(Output.TE_flap_type,'none') && ~strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with LE ' Output.LE_flap_type ' flap'];
        plot(  Output.land_lift_curve.curve.alpha, Output.land_lift_curve.curve.CL );
        legend('Cean wing',strng,'Location','Best');
    elseif ~strcmpi(Output.TE_flap_type,'none') && strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with TE ' Output.TE_flap_type ' flaps'];
        plot(  Output.land_lift_curve.curve.alpha, Output.land_lift_curve.curve.CL );
        legend('Clean wing',strng,'Location','Best');
    elseif ~strcmpi(Output.TE_flap_type,'none') && ~strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with LE ' Output.LE_flap_type ' + TE ' Output.TE_flap_type ' flaps'];
        plot(  Output.land_lift_curve.curve.alpha, Output.land_lift_curve.curve.CL );
        legend('Clean wing',strng,'Location','Best');
    end
    
    xlabel('\alpha [deg.]');
    ylabel('C_L [-]');
    title('Lift curve for the landing configuration')
    hold off
    
    Output.clean_wing_to   = temp_to;
    Output.clean_wing_land = temp_land;
    
    
    % Plot the lift curves for the take-off case
    figure
    plot(  temp_to.curve.alpha, temp_to.curve.CL);
    hold all
    if strcmpi(Output.TE_flap_type,'none') && strcmpi(Output.LE_flap_type,'none')
        legend('Clean wing','Location','Best');
    elseif strcmpi(Output.TE_flap_type,'none') && ~strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with LE ' Output.LE_flap_type ' flap'];
        plot(  Output.to_lift_curve.curve.alpha, Output.to_lift_curve.curve.CL );
        legend('Clean wing',strng,'Location','Best');
    elseif ~strcmpi(Output.TE_flap_type,'none') && strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with TE ' Output.TE_flap_type ' flaps'];
        plot(  Output.to_lift_curve.curve.alpha, Output.to_lift_curve.curve.CL );
        legend('Clean wing',strng,'Location','Best');
    elseif ~strcmpi(Output.TE_flap_type,'none') && ~strcmpi(Output.LE_flap_type,'none')
        strng = ['Wing with LE ' Output.LE_flap_type ' + TE ' Output.TE_flap_type ' flaps'];
        plot(  Output.to_lift_curve.curve.alpha, Output.to_lift_curve.curve.CL );
        legend('Clean wing',strng,'Location','Best');
    end
    
    xlabel('\alpha [deg.]');
    ylabel('C_L [-]');
    title('Lift curve for the take-off configuration')
    hold off
    
    warning off
    if ispc
        [~,~] = jsystem('del *.dat');
        [~,~] = jsystem('del *.inp');
        [~,~] = jsystem('del *.outp');
    else
        [~,~] = jsystem('rm *.dat');
        [~,~] = jsystem('rm *.inp');
        [~,~] = jsystem('rm *.outp');
    end
    warning on
    

end


function [Re Mach rho a] = Reynolds_determination2(height, mac, V)

mu_0   = 1.716e-5;
T_0    = 273.15;
C      = 110.3;    % Constant, 120 K for air

[T, a, P, rho] = atmosisa(height);

% mu     = mu_0 * (T_0 + C) / (T + C) * (T/T_0)^(3/2); % Sutherland's law

b      = 1.458e-6;
S      = 110.4;
mu     = b*T^(3/2) / (T+S);

Mach   = V / a;

Re     = rho * V / mu * mac;

end