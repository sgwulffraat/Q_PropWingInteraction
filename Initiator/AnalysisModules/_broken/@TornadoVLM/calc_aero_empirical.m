function calc_aero_empirical(obj,part,Run,M,aero,CG)

% Note: The methods used in this function (Raymer/Roskam) require finite wings with constant dihedral and a conventional tail configuration.

% Time measurement
if strcmp(part,'Full')
    tic;
end


% Only use cruise Mach number if no input Mach number is specified
try 
    M;
catch  
    M      	= aero.mach;
end


% Shift in aerodynamic center as a function of Mach number (valid for 0.4 < M < 1.1, Raymer 4th p.476)
if M >= 0.4
    dxac    = 0.26 * ( M - 0.4 ) ^ 2.5;
else
    dxac    = 0;
end


% Allocate wing index numbers
Wings       = obj.Aircraft.findPart('AllWings');
for w = 1:length(Wings)
    if      strcmp( Wings{w}.Type,'MainWing' )
        MW = w;
    elseif  strcmp( Wings{w}.Type,'HorizontalTail' )
        HT = w;
    elseif  strcmp( Wings{w}.Type,'Canard' )
        CN = w;
    elseif  strcmp( Wings{w}.Type,'VerticalTail' )
        VT = w;
    end
end


%Method only works for small angles of attack
try
alpha       = aero.alpha_fd;                                                %Angle of attack 	[deg]
catch
alpha = mean(aero.alpha);
end


% VERIFY, zero-lift angles depend on local wing geometry (twist, airfoil). Decide whether to use or not.
alpha_h_0   = 0;
alpha_w_0   = 0;
alpha_c_0   = 0;



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Aircraft geometry

%Fuselage
Fuselage    = obj.Aircraft.findPart('Fuselage');

L_f         = Fuselage.Length;                                              %FL length      [m]
H_f         = Fuselage.Height;                                              %FL height      [m]
W_f         = Fuselage.Diameter;                                            %FL width       [m]

FusZ  = Fuselage.Position(3);                                            %FL apex Z-position [m]


% VERIFY - improve volume method
%volume      = Fuselage.Volume;                                             %FL volume      [m^3 or L/1000]
volume      = pi * ((H_f+W_f)/4)^2 * L_f * 0.9;                             %Substitute method, based on cylinder volume of averaged height and width, and 0.9 to account for nose and tail




if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface') || strcmp(obj.Aircraft.Type,'Canard')
    
    %Main wing
    MainWing    = obj.Aircraft.findPart('MainWing');
    EqMW        = MainWing.equivalentWing;

    S_w         = EqMW.S;                                                       %MW surface area    [m^2]
    A_w         = EqMW.AR;                                                      %MW aspect ratio    [-]
    lambda_w    = EqMW.Taper;                                                   %MW taper ratio     [-]
    Lambda_w 	= EqMW.Sweep(0.25);                                             %MW c/4 sweep       [deg]
    b_w         = EqMW.Span;                                                    %MW span            [m]
    c_root_w    = EqMW.RootChord;                                               %MW root chord      [m]
    Gamma_w     = EqMW.Dihedral;                                                %MW dihedral        [deg]
    
    Lambda_c2w  = EqMW.Sweep(0.5);                                              % Equivalent wing c/2 sweep
    % Lambda_c2w  = 180/pi * atan( tan( Lambda_w   * pi/180 ) + 2 * c_root_w / b_w * ( lambda_w - 1) * ( 0.5  - 0.25 ) );     % Equivalent wing c/2 sweep
    
    
    % MAC related
    MAC         = EqMW.MAC;                                                     %MW/Global Mean Aerodynamic Chord
    acM         = 0.25 + dxac * sqrt( EqMW.S ) / EqMW.MAC;                  	%MW Mach-corrected chord percentage of aerodynamic center [-] (Raymer 4th p.476)
    xle         = EqMW.MACLEPosition(1);
    zle         = EqMW.MACLEPosition(3);                                        %MW MAC Leading-Edge coordinates
    xte         = EqMW.MACTEPosition(1);                                        %MW MAC Trailing-Edge coordinates
    zte         = EqMW.MACTEPosition(3);
    X_ac_w      = xle + ( xte - xle ) * acM;                                    %MW AC x-location   [m]
    Z_ac_w      = zle + ( zte - zle ) * acM;                                	%MW AC z-location   [m]
    i_w         = atan( (zle - zte) / (xte - xle) )*180/pi;                  	%MW incidence       [deg]
    
    WingZ = EqMW.ApexPosition(3);
	Z_wf        = WingZ - FusZ;                                                 % Vertical height of the wing above the fuselage centerline [m]

    
    
    %Vertical tail
    VerticalTail = obj.Aircraft.findPart('VerticalTail');
    EqVT        = VerticalTail.equivalentWing;

    S_v         = EqVT.S;                                                       %VT surface area    [m^2]
    A_v         = EqVT.AR;                                                      %VT aspect ratio    [-]
    lambda_v    = EqVT.Taper;                                                   %VT taper ratio     [-]
    Lambda_v 	= EqVT.Sweep(0.25);                                             %VT c/4 sweep       [deg]
    b_v         = EqVT.Span;                                                    %VT span            [m]
    c_root_v    = EqVT.RootChord;                                               %VT root chord      [m]
       
    Lambda_c2v  = 180/pi * atan( tan( Lambda_v * pi/180 ) + c_root_v / b_v * ( lambda_v - 1 ) * ( 0.5 - 0.25 ) );
    
	% MAC related
    acM         = 0.25 + dxac * sqrt( EqVT.S ) / EqVT.MAC;                    	%VT Mach-corrected chord percentage of aerodynamic center [-] (Raymer 4th p.476)
    xle         = EqVT.MACLEPosition(1);
    zle         = EqVT.MACLEPosition(3);                                        
    xte         = EqVT.MACTEPosition(1);                                       
    zte         = EqVT.MACTEPosition(3);
    X_ac_v      = xle + ( xte - xle ) * acM;                                    %VT AC x-location   [m]
    Z_ac_v      = zle + ( zte - zle ) * acM;                                	%VT AC z-location   [m]

end



if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface')
    
    %Horizontal tail
    HorizontalTail  = obj.Aircraft.findPart('HorizontalTail');
    EqHT        = HorizontalTail.equivalentWing;

    S_h         = EqHT.S;                                                       %HT surface area    [m^2]
    A_h         = EqHT.AR;                                                      %HT aspect ratio    [-]
    lambda_h    = EqHT.Taper;                                                   %HT taper ratio     [-]
    Lambda_h 	= EqHT.Sweep(0.25);                                             %HT c/4 sweep       [deg]
    b_h         = EqHT.Span;                                                    %HT span            [m]
    c_root_h    = EqHT.RootChord;                                               %HT root chord      [m]
    Gamma_h     = EqHT.Dihedral;                                                %HT dihedral        [deg]
    
    Lambda_c2h  = 180/pi * atan( tan( Lambda_h * pi/180 ) + 2 * c_root_h / b_h * ( lambda_h - 1 ) * ( 0.5 - 0.25 ) );

    % MAC related
    acM         = 0.25 + dxac * sqrt( EqHT.S ) / EqHT.MAC;                   	%HT Mach-corrected chord percentage of aerodynamic center [-] (Raymer 4th p.476)
    xle         = EqHT.MACLEPosition(1);
    zle         = EqHT.MACLEPosition(3);                                        
    xte         = EqHT.MACTEPosition(1);                                        
    zte         = EqVT.MACTEPosition(3);
    X_ac_h      = xle + ( xte - xle ) * acM;                                    %HT AC x-location   [m]
    Z_ac_h      = zle + ( zte - zle ) * acM;                                	%HT AC z-location   [m]
    i_h         = atan( (zle - zte) / (xte - xle) )*180/pi;                  	%HT incidence       [deg]
    
    WingZ = EqHT.ApexPosition(3);
	Z_hf        = WingZ - FusZ;                                                 % Vertical height of the horizontal tail above the fuselage centerline [m]
    

end



if strcmp(obj.Aircraft.Type,'Canard') || strcmp(obj.Aircraft.Type,'ThreeSurface')
    
    %Canard
    Canard      = obj.Aircraft.findPart('Canard');
    EqCN        = Canard.equivalentWing;

    S_c         = EqCN.S;                                                       %CN surface area    [m^2]
    A_c         = EqCN.AR;                                                      %CN aspect ratio    [-]
    lambda_c    = EqCN.Taper;                                                   %CN taper ratio     [-]
    Lambda_c 	= EqCN.Sweep(0.25);                                             %CN c/4 sweep       [deg]
    b_c         = EqCN.Span;                                                    %CN span            [m]
    c_root_c    = EqCN.RootChord;                                               %CN root chord      [m]
    Gamma_c     = EqCN.Dihedral;                                                %CN dihedral        [deg]
    
    Lambda_c2c  = 180/pi * atan( tan( Lambda_c * pi/180 ) + 2 * c_root_c / b_c * ( lambda_c - 1 ) * ( 0.5 - 0.25 ) );
    
    % MAC related
    acM         = 0.25 + dxac * sqrt( EqCN.S ) / EqCN.MAC;                   	%CN Mach-corrected chord percentage of aerodynamic center [-] (Raymer 4th p.476)
    xle         = EqCN.MACLEPosition(1);
    zle         = EqCN.MACLEPosition(3);                                        
    xte         = EqCN.MACTEPosition(1);                                        
    zte         = EqCN.MACTEPosition(3);                                          %CN MAC Trailing-Edge coordinates
    X_ac_c      = xle + ( xte - xle ) * acM;                                    %CN AC x-location   [m]
    Z_ac_c      = zle + ( zte - zle ) * acM;                                	%CN AC z-location   [m]
    i_c         = atan( (zle - zte) / (xte - xle) )*180/pi;                  	%CN incidence       [deg]
    
    WingZ = EqCN.ApexPosition(3);
	Z_cf        = WingZ - FusZ;                                                 % Vertical height of the canard above the fuselage centerline [m]
    

end








%% Lift slopes - Raymer 4th p.311


beta        = sqrt( 1 - M^2 );

% Preferred approach to determine 2D lift slope
% Cla2d_M0 = 2*pi;                        % 2D Lift slope at M = 0 
% Cla2d    = Cla2d_M0 / beta;             % 2D Lift slope at M
% eta      = Cla2d    / ( 2*pi / beta );  % Official

eta         = 1;        %0.95                % When airfoil lift slope (Cla2d) is unknown (Raymer 4th p.312)



if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface') || strcmp(obj.Aircraft.Type,'Canard')
    
    % 3D Lift slopes Roskam VI p.248
    C_L_alpha_w     = 2*pi * A_w / ( 2 + sqrt( 4 + A_w^2 * beta^2 / eta^2 * ( 1 + tan( Lambda_c2w * pi/180 ) ^ 2 / beta^2 )));
    C_L_alpha_w_M0  = 2*pi * A_w / ( 2 + sqrt( 4 + A_w^2          / eta^2 * ( 1 + tan( Lambda_c2w * pi/180 ) ^ 2          )));
    
    
    corr(MW)        = C_L_alpha_w / C_L_alpha_w_M0;
   

    C_L_alpha_v     = 2*pi * A_v / ( 2 + sqrt( 4 + A_v^2 * beta^2 / eta^2 * ( 1 + tan( Lambda_c2v * pi/180 ) ^ 2 / beta^2 )));
    C_L_alpha_v_M0  = 2*pi * A_v / ( 2 + sqrt( 4 + A_v^2          / eta^2 * ( 1 + tan( Lambda_c2v * pi/180 ) ^ 2          )));
    
    corr(VT)        = C_L_alpha_v / C_L_alpha_v_M0;
end


if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface')
    
    C_L_alpha_h     = 2*pi * A_h / ( 2 + sqrt( 4 + A_h^2 * beta^2 / eta^2 * ( 1 + tan( Lambda_c2h * pi/180 ) ^ 2 / beta^2 )));
    C_L_alpha_h_M0  = 2*pi * A_h / ( 2 + sqrt( 4 + A_h^2          / eta^2 * ( 1 + tan( Lambda_c2h * pi/180 ) ^ 2          )));
    
    corr(HT)     	= C_L_alpha_h / C_L_alpha_h_M0;
    

else
    C_L_alpha_h  = 0;
end


if strcmp(obj.Aircraft.Type,'Canard') || strcmp(obj.Aircraft.Type,'ThreeSurface')
    
    C_L_alpha_c     = 2*pi * A_c / ( 2 + sqrt( 4 + A_c^2 * beta^2 / eta^2 * ( 1 + tan( Lambda_c2c * pi/180 ) ^ 2 / beta^2 )));
    C_L_alpha_c_M0  = 2*pi * A_c / ( 2 + sqrt( 4 + A_c^2          / eta^2 * ( 1 + tan( Lambda_c2c * pi/180 ) ^ 2          )));
    
    corr(CN)    	= C_L_alpha_c / C_L_alpha_c_M0;
    
else
    C_L_alpha_c  = 0;
end






% Write stabilizer lift gradients to determine trim effectiveness
if strcmp(part,'Trim')
    if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        obj.Aero.Trim.CLih    = C_L_alpha_h * S_h / S_w;

    end
    if strcmp(obj.Aircraft.Type,'Canard') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        obj.Aero.Trim.CLic    = C_L_alpha_c * S_c / S_w;
        
    end
    
end




% Write wing-dependent corrections to global
if strcmp(part,'Corrections')
    
    nwing                           = obj.Aero.Tornado.nwing;
    obj.Aero.Tornado.geo.wing_corr  = corr(nwing)'; 
    
    
    % Note: Prandtlplane Tornado corrections are not available, as these are 'inter-wing' corrections. 
    % The current method does not allow the compound boxwing in Tornado to use such corrections. 
    % Two separate wings would need to be defined in Tornado.
    % Also, the above method for compressibility corrections assumes conventional wing planforms.
    % The effective aspect ratio of a prandtplane is so much larger that the method may not be suitable at all.
    
end





%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if strcmp(part,'Full') || strcmp(part,'PostProcess') || strcmp(part,'Stability')
    
    
    %% Neutral point
    
    % VERIFY - Update met CD0 methode
    % Main wing CD0
%     dragResults = obj.Controller.getModuleResults('EmpiricalDragEstimation');
%     CD0_w       = dragResults.MainWing.CD0;                                     % Main wing zero-lift drag coefficient
    
    CD0_w       = 0.01; % DUMMY VALUE
    
    
    
    
    % Wing root incidence wrt X-axis ( twist angle + wing incidence angle )
    inc_w       = i_w;
    

    % Find root trailing edge point
    LEroot = MainWing.getPosOnLeadingEdge(0);
    X_le_r = LEroot(1);
    Z_le_r = LEroot(3);

    
    % Find root trailing edge point
    TEroot = MainWing.getPosOnTrailingEdge(0);
    X_te_r = TEroot(1);
    Z_te_r = TEroot(3);
    
    
    % Find root quarter chord point
    X_c4_r      = ( X_te_r - X_le_r ) * 0.25 + X_le_r;
    Z_c4_r      = ( Z_te_r - Z_le_r ) * 0.25 + Z_le_r;
    
    perc_c4     = X_c4_r / L_f * 100;
    
    
    if strcmp(obj.Aircraft.Type,'Canard') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        % Canard parameters
        inc_c           = i_c;
        
        eta_c           = 1;                                            %Roskam, because at front of AC
        
        
        % Downwash gradient at canard due to main wing upwash
        drc             = ( ( Z_c4_r - Z_ac_c ) * sin( inc_c * pi/180 ) + ( X_c4_r - X_ac_c ) * cos( inc_c * pi/180 ) ) / c_root_w;
        
        depsda_c        = fdepsuda( A_w , drc );
        
        
        % Downwash gradient at wing due to canard (improvised method, combining AIAA-1992-284 and Roskam)  - checked
        l_cw            = ( ( Z_ac_w - Z_ac_c ) * sin( inc_c * pi/180 ) + ( X_ac_w - X_ac_c ) * cos( inc_c * pi/180 ) );
        
        h_cw            = ( ( Z_ac_w - Z_ac_c ) * cos( inc_c * pi/180 ) - ( X_ac_w - X_ac_c ) * sin( inc_c * pi/180 ) );
        
        K_A_cw          = 1 / A_c - 1 / ( 1 + A_c )^1.7;
        
        K_lambda_cw     = ( 10 - 3 * lambda_c ) / 7;
        
        K_h_cw          = ( 1 - h_cw / b_c ) / ( 2 * l_cw / b_c ) ^ (1/3);
        
        depsda_M0_cw    = 4.44 * ( K_A_cw * K_lambda_cw * K_h_cw * cos( Lambda_c * pi/180 )^(1/2) )^1.19;
        
        depsda_cw       = depsda_M0_cw * C_L_alpha_c / C_L_alpha_c_M0;
        
        kb              = fkb( b_w , b_c , h_cw );
        
        depsda_w        = kb * depsda_cw;
        
        
        % Routine to find angles of attack of canard and main wing, requiring iteration as they influence each other.
        k               = 1;
        alpha_w_it(1) 	= alpha + inc_w;
        var             = 1;
        
        while var > 0.001
            k               = k + 1;
            alpha_c_it(k)   = alpha + inc_c + depsda_c * alpha_w_it(k-1);
            alpha_w_it(k)   = alpha + inc_w - depsda_w * alpha_c_it(k);
            var             = abs( ( alpha_w_it(k) - alpha_w_it(k-1) ) / alpha_w_it(k) );
        end
        
        alpha_c         = alpha_c_it(end);
        alpha_w         = alpha_w_it(end);
        
        % Canard lift coefficient
        CL_c            = C_L_alpha_c * ( alpha_c - alpha_c_0 ) * eta_c * pi/180;
        
    else
        % In absence of a canard
        alpha_w         = alpha + inc_w;
    end
    
    
    % Main wing lift coefficient
    CL_w                = C_L_alpha_w * ( alpha_w - alpha_w_0 ) * pi/180;
    
    
    if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        inc_h           = i_h;
        
        % Method to determine dynamic pressure ratio at horizontal tail (Roskam VI p.269-270)
        x_h             = ( ( Z_ac_h - Z_te_r ) * sin( inc_w * pi/180 ) + ( X_ac_h - X_te_r ) * cos( inc_w * pi/180 ) );
        
        z_h             = ( ( Z_ac_h - Z_te_r ) * cos( inc_w * pi/180 ) - ( X_ac_h - X_te_r ) * sin( inc_w * pi/180 ) );
        
        gamma_h         = atan( z_h / x_h );
        
        eps_cl          = 1.62 * CL_w / (pi * A_w);
        
        z_h             = x_h * tan( gamma_h + eps_cl - alpha_w *pi/180 );           %Corrected for downwash
        
        z_w             = 0.68 * MAC * ( CD0_w * ( x_h / MAC + 0.15 ) )^(1/2);
        
        eta_h           = 1 - cos( pi * z_h / ( 2 * z_w ) )^2 * ( 2.52 * CD0_w )^ (1/2) / ( x_h / MAC + 0.30 );
        
        
        % Downwash gradient at horizontal tail (valid for b_h / b_w < 0.4)
        l_h             = ( ( Z_ac_h - Z_ac_w ) * sin( inc_w * pi/180 ) + ( X_ac_h - X_ac_w ) * cos( inc_w * pi/180 ) );
        
        h_h             = ( ( Z_ac_h - Z_ac_w ) * cos( inc_w * pi/180 ) - ( X_ac_h - X_ac_w ) * sin( inc_w * pi/180 ) );
        
        K_A             = 1 / A_w - 1 / ( 1 + A_w )^1.7;
        
        K_lambda        = ( 10 - 3 * lambda_w ) / 7;
        
        K_h             = ( 1 - h_h / b_w ) / ( 2 * l_h / b_w ) ^ (1/3);
        
        depsda_M0       = 4.44 * ( K_A * K_lambda * K_h * cos( Lambda_w * pi/180 )^(1/2) )^1.19;
        
        depsda_h        = depsda_M0 * C_L_alpha_w / C_L_alpha_w_M0;
        
        
        % Horizontal tail angle of attack
        alpha_h         = alpha + inc_h - depsda_h * alpha_w;
        
        % Horizontal tail lift coefficient
        CL_h            = C_L_alpha_h * ( alpha_h - alpha_h_0 ) * eta_h * pi/180;
        
    end
    
    
    % Fuselage pitching moment
    load K_F.mat
    
    K_f             = interp1( perc_rc , K_F , perc_c4 , 'pchip' );
    
    C_m_alpha_fus   = K_f * W_f^2 * L_f / ( MAC * S_w ) * 180 / pi;
    
             
        
    % Empirical corrections to lift slopes from Tornado (downwash and zero-lift conditions found from Tornado)
    if strcmp(part,'PostProcess')
 
        % Routine using wing lift slopes from Tornado, and adding the fuselage contribution and empirical corrections
        
        if strcmp(Run,'Tornado')
            pCL_T   = obj.Aero.Tornado.CL;
            pCM_T   = obj.Aero.Tornado.CM;
            pCL_wi  = obj.Aero.Tornado.CL_wi;
        elseif strcmp(Run,'Tornado_fd')
            pCL_T   = obj.Aero.Tornado_fd.CL;
          	pCM_T   = obj.Aero.Tornado_fd.CM;
          	pCL_wi  = obj.Aero.Tornado_fd.CL_wi;
        elseif strcmp(Run,'Trim')
            pCL_T   = obj.Aero.Trim.CL;
          	pCM_T   = obj.Aero.Trim.CM;
          	pCL_wi  = obj.Aero.Trim.CL_wi;
        end
        
        CL_0_tot_T  = pCL_T(2);
        CM_0_tot_T 	= pCM_T(2);
        
        nwing       = obj.Aero.Tornado.nwing;

                
        % Allocate Tornado wing slopes to corresponding wing parameters
        for i = 1:length(nwing)
            try
                if      nwing(i) == MW
                    C_L_alpha_w_T   = pCL_wi(i,1);
                    pCL_wi(i,1)     = C_L_alpha_w_T;
                end
            end
            try
                if  nwing(i) == HT
                    C_L_alpha_h_T   = pCL_wi(i,1) * eta_h;
                    pCL_wi(i,1)     = C_L_alpha_h_T;
                end
            end
            try
                if nwing(i) == CN
                    C_L_alpha_c_T   = pCL_wi(i,1) * eta_c;
                    pCL_wi(i,1)     = C_L_alpha_c_T;
                end
            end
        end
        
        
        switch obj.Aircraft.Type
            case 'Conventional'
                
                % Total lift slope
                C_L_alpha_tot       = C_L_alpha_w_T  +  C_L_alpha_h_T * S_h / S_w;
                pCL                 = [ C_L_alpha_tot   CL_0_tot_T ];
                
                % Neutral point
                X_np                = MAC * ( - C_m_alpha_fus  +  C_L_alpha_w_T * X_ac_w / MAC  +  C_L_alpha_h_T * S_h / S_w * X_ac_h / MAC ) / C_L_alpha_tot;
                
            case 'Canard'
                
                % Total lift slope
                C_L_alpha_tot       = C_L_alpha_c_T * S_c / S_w  +  C_L_alpha_w_T;
                pCL                 = [ C_L_alpha_tot   CL_0_tot_T ];
                
                % Neutral point
                X_np                = MAC * ( - C_m_alpha_fus  +  C_L_alpha_c_T * S_c / S_w * X_ac_c / MAC  +  C_L_alpha_w_T * X_ac_w / MAC ) / C_L_alpha_tot;
                
                
            case 'ThreeSurface'
                
                % Total lift slope
                C_L_alpha_tot       = C_L_alpha_c_T * S_c / S_w  +  C_L_alpha_w_T  +  C_L_alpha_h_T * S_h / S_w;
                pCL                 = [ C_L_alpha_tot   CL_0_tot_T ];
                
                % Neutral point
                X_np                = MAC * ( - C_m_alpha_fus  +  C_L_alpha_c_T * S_c / S_w * X_ac_c / MAC  +  C_L_alpha_w_T * X_ac_w / MAC  +  C_L_alpha_h_T * S_h / S_w * X_ac_h / MAC) / C_L_alpha_tot;
        end
        
        
        % Pitching moment slope at origin X = 0
        C_m_alpha               = - C_L_alpha_tot * X_np / MAC;
        pCM                     = [ C_m_alpha   CM_0_tot_T ];               %Fuselage is main contributor for different C_m_alpha, since C_m_alpha_fus is 0 at alpha = 0 it is assumed that the CM for alpha = 0 does not change.
        
        

        % Solutions (drag estimation unchanged):
        obj.Results.polyCL          = pCL;
        obj.Results.polyCM          = pCM;
        obj.Results.polyCL_wi       = pCL_wi;
        obj.Results.NP          = [X_np 0 0];
        
        
        %Solutions specific to analysis type
        if strcmp(Run,'Tornado')
              
            obj.Aero.Tornado.CL          = pCL;
            obj.Aero.Tornado.CM          = pCM;
            obj.Aero.Tornado.CL_wi       = pCL_wi;
            obj.Aero.Tornado.NP          = [X_np 0 0];
            
        elseif strcmp(Run,'Tornado_fd')
                        
            obj.Aero.Tornado_fd.CL   	 = pCL;
            obj.Aero.Tornado_fd.CM       = pCM;
            obj.Aero.Tornado_fd.CL_wi    = pCL_wi;      
            obj.Aero.Tornado_fd.NP       = [X_np 0 0];
            
        elseif strcmp(Run,'Trim')
            
            obj.Aero.Trim.CL             = pCL;
            obj.Aero.Trim.CM             = pCM;
            
        end
        
    end
    
end











%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%




if strcmp(part,'Stability')
    
    % Get X,Z-coordinates of CG
    [X_cg  index]   = max(CG(:,1));
    Z_cg            = max(CG(index,3));
    
    
    
    %% C_n_beta = yaw (n) derivative wrt sideslip (beta) - Raymer 4th p.490-499 - Flight Dynamics Reader p.318
    
    % Vertical tail lift slope [rad^-1]
    C_F_beta_v      = C_L_alpha_v;
    
    % Local dynamic pressure ratio and sideslip derivative - checked
    dbvdbmuv        = 0.724 + ( 3.06 * S_v / S_w ) / ( 1 + cos( Lambda_w * pi/180) ) - 0.4 * Z_wf / H_f + 0.009 * A_w;
    
    % Main wing contribution - checked
    C_n_beta_w      = CL_w^2 * ( 1/( 4 * pi * A_w) - ( tan( Lambda_w * pi/180) / (pi * A_w * (A_w + 4 * cos( Lambda_w * pi/180))))*( cos( Lambda_w * pi/180) - A_w / 2 - A_w^2 /( 8 * cos( Lambda_w * pi/180) ) + 6 * ( ( Z_ac_w - Z_cg ) * sin( alpha * pi/180 ) + ( X_ac_w - X_cg ) * cos( alpha * pi/180 ) ) / b_w * sin( Lambda_w * pi/180) / A_w));
    
    % Vertical tail contribution - checked
    C_n_beta_v      = C_F_beta_v * dbvdbmuv * S_v / S_w * ( ( Z_ac_v - Z_cg ) * sin( alpha * pi/180 ) + ( X_ac_v - X_cg ) * cos( alpha * pi/180 ) ) / b_w;
    
    % Fuselage contribution - checked
    C_n_beta_fus    = -1/3 * volume / (S_w * b_w) * ( H_f / W_f );
    
    % Total - checked
    C_n_beta        = C_n_beta_w + C_n_beta_fus + C_n_beta_v;
    
    
    
    
    %% C_l_beta = roll (l) derivative wrt to sideslip (beta) - Raymer 4th p.490-499 - Flight Dynamics Reader p.312
    
    % Dihedral effect - checked
    C_l_beta_Gamma  = - C_L_alpha_w * Gamma_w * pi/180 / 4 * ( 2 * ( 1 + 2 * lambda_w ) ) / ( 3 * ( 1 + lambda_w ) );
    
    % Wing/fuselage contribution - checked
    C_l_beta_wf     = - 1.2 * sqrt( A_w ) * Z_wf * ( H_f + W_f ) / b_w^2;
    
    % Wing dihedral effect due to sweep for a wing with no geometric dihedral (from Raymer 4th p.496, Fig. 16.21) - checked
    ClbwCL_w        = fClbwCL( Lambda_w , A_w , lambda_w );
    
    % Main wing contribution - checked
    C_l_beta_w      = ClbwCL_w * CL_w + C_l_beta_Gamma + C_l_beta_wf;
    
    % Vertical tail contribution - checked
    C_l_beta_v      = - C_F_beta_v * dbvdbmuv * S_v / S_w * ( ( Z_ac_v - Z_cg ) * cos( alpha * pi/180 ) - ( X_ac_v - X_cg ) * sin( alpha * pi/180 ) ) / b_w;
    
    
    % Horizontal tail
    if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        % Dihedral effect - checked
        C_l_beta_Gamma_h  = - C_L_alpha_h * Gamma_h * pi/180 / 4 * ( 2 * ( 1 + 2 * lambda_h ) ) / ( 3 * ( 1 + lambda_h ) );
        
        % Wing/fuselage contribution - checked
        C_l_beta_hf       = - 1.2 * sqrt( A_h ) * Z_hf * ( H_f + W_f ) / b_h^2;
        
        % Wing dihedral effect due to sweep for a wing with no geometric dihedral (from Raymer 4th p.496, Fig. 16.21) - checked
        ClbwCL_h          = fClbwCL( Lambda_h , A_h , lambda_h );
        
        % Main wing contribution - checked
        C_l_beta_h        = ( ClbwCL_h * CL_h + C_l_beta_Gamma_h + C_l_beta_hf ) * ( S_h * b_h ) / ( S_w * b_w );
        
    else
        C_l_beta_h        = 0;
    end
    
    
    % Canard
    if strcmp(obj.Aircraft.Type,'Canard') || strcmp(obj.Aircraft.Type,'ThreeSurface')
        
        % Dihedral effect - checked
        C_l_beta_Gamma_c  = - C_L_alpha_c * Gamma_c * pi/180 / 4 * ( 2 * ( 1 + 2 * lambda_c ) ) / ( 3 * ( 1 + lambda_c ) );
        
        % Wing/fuselage contribution - checked
        C_l_beta_cf       = - 1.2 * sqrt( A_c ) * Z_cf * ( H_f + W_f ) / b_c^2;
        
        % Wing dihedral effect due to sweep for a wing with no geometric dihedral (from Raymer 4th p.496, Fig. 16.21) - checked
        ClbwCL_c          = fClbwCL( Lambda_c , A_c , lambda_c );
        
        % Main wing contribution - checked
        C_l_beta_c        = ( ClbwCL_c * CL_c + C_l_beta_Gamma_c + C_l_beta_cf ) * ( S_c * b_c ) / ( S_w * b_w );
        
    else
        C_l_beta_c        = 0;
    end
    
    C_l_beta              = C_l_beta_w + C_l_beta_v + C_l_beta_h + C_l_beta_c;
    
    
    
    % Write data
    obj.Results.C_n_beta    = C_n_beta;
    obj.Results.C_l_beta    = C_l_beta;
    

end


end





%% Function for finding the downwash averaging correction factor for canard downwash on the main wing (AIAA-1992-284)
% Used only 1 plot from source, as plots do not differ significantly
function [kb] = fkb( b_w , b_c , h_cw )     %( Main wing span , Canard span , Height of wing wrt canard chord plane )

load kb.mat

spanratio       = b_w / b_c;         % Ratio of main wing span / canard span
zb              = 2 * h_cw / b_c;    % Normalized height of the wing wrt the canard chord plane

% In case spanratio is larger than chart domain (not larger than 4)
if spanratio <= 4
    kb_int  = interp1( bwbc , kb , spanratio , 'pchip' );
else
    kb_int  = kb(end,:);
end

% Handles spline interpolation/linear extrapolation for the height of the wing wrt the canard chord plane
if zb >= -0.4 && zb <= 1
    kb    = interp1( zb2 , kb_int , zb ,'spline');
elseif zb < -0.4
    zb_ex = zb2(1) + 0.01;
    kb_ex = interp1(  zb2           ,  kb_int           , zb_ex , 'spline' );
    kb    = interp1( [zb2(1) zb_ex] , [kb_int(1) kb_ex] , zb    , 'linear' , 'extrap');
elseif zb > 1
    zb_ex = zb2(4) - 0.01;
    kb_ex = interp1(  zb2           ,  kb_int           , zb_ex , 'spline' );
    kb    = interp1( [zb_ex zb2(4)] , [kb_ex kb_int(4)] , zb    , 'linear' , 'extrap');
end

end




%% Function for finding the upwash at the canard due to the main wing (Raymer 4th p.481, Fig. 16.11)
% Note: the source does not provide data for drc < 0.25 (overlap of canard aerodynamic center and main wing root leading edge)
function [depsuda_out] = fdepsuda( A_w , drc )     %( Main wing span , Canard span , Height of wing wrt canard chord plane )

load depsuda.mat

if drc <= 2
    depsuda_int         = interp1( xrc , depsuda , drc , 'pchip' );
elseif drc > 2
    depsuda_int         = depsuda(end,:);
    
else                                                                        %Not correct, but for the sake of program stability
    depsuda_int         = depsuda(1,:);
    disp('Upwash estimation incorrect, no data available for given situation. Canard may overlap main wing.')
end

% When aspect ratio is inside the defined bounds
if A_w <= 12
    depsuda_out         = pchip( AR , depsuda_int , A_w );
    
    % When aspect ratio is outside the defined bounds
else
    depsuda_test        = pchip( AR , depsuda_int , [A_w-0.1 A_w] );
    if diff(depsuda_test) >= 0                                              % When extrapolated function is increasing or has reached its asymptote
        depsuda_out     = depsuda_test(2);
    else                                                                    % When extrapolated function is past its asymptote and is thus declining
        AR_test         = 12:0.1:A_w;
        depsuda_test    = pchip( AR , depsuda_int , AR_test );
        [~,index]       = min( abs( diff( depsuda_test ) ) );               %Finds point where derivative is closest to zero
        depsuda_out     = depsuda_test(index);                              %Corresponding asymptotic value
    end
end

end






%% Function for finding the wing dihedral effect due to sweep for a wing with no geometric dihedral (from Raymer 4th p.496, Fig. 16.21)
% Note:  This function loses accuracy for aspect ratios lower than 2.
% Note2: This function linearly interpolates/extrapolates plot-data from taper ratios 0.5 and 1.
function [ClbwCL] = fClbwCL( Lambda , A , lambda )        %[ Sweep , Aspect ratio , Taper ratio ]

load Clbw_CL.mat

%% Find values for taper ratio = 0.5

% Find ClbwCL for all sweep angles
n      = length(taper_0_5.Sw);      % Pre-allocation
result = zeros(1,n);                % Pre-allocation
for i = 1:n
    % ClbwCL becomes constant above Aspect Ratio of 7
    if A >= 7
        result(1,i) = taper_0_5.ClbwCL(end,i);
    else
        result(1,i) = interp1( taper_0_5.AR(:,i) , taper_0_5.ClbwCL(:,i) , A , 'pchip' );
    end
end

ClbwCL_0_5  = interp1( taper_0_5.Sw , result , Lambda , 'pchip' );


%% Find values for taper ratio = 1

% Find ClbwCL for all sweep angles
n      = length(taper_1.Sw);        % Pre-allocation
result = zeros(1,n);                % Pre-allocation
for i = 1:n
    % ClbwCL becomes constant above Aspect Ratio of 7
    if A >= 7
        result(1,i) = taper_1.ClbwCL(end,i);
    else
        result(1,i) = interp1( taper_1.AR(:,i) , taper_1.ClbwCL(:,i) , A , 'pchip' );
    end
end

ClbwCL_1    = interp1( taper_1.Sw , result , Lambda , 'pchip' );


%% Linear interpolation/extrapolation for taper ratio
ClbwCL      = interp1( [0.5 1] , [ClbwCL_0_5 ClbwCL_1] , lambda , 'linear' , 'extrap');

end