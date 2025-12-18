function calc_aero(obj,aero,geo)

% This function handles the two-distinct Tornado solver routines and their results.


% Reference point in first analysis at origin [0 0 0], as CG is unknown at this stage.
ref_point   = [0 0 0];

% Prepare Tornado geometry settings
% geo         = obj.torn_Geo;



if strcmp(aero.AnalysisType,'All')
    Run     = {'Tornado_fd','Tornado'};                                 	% This order (finite difference first) ensures full Tornado data is saved as total result
else
    Run     = {aero.AnalysisType}; 
end


for k = 1:length(Run)
    
    clear ref lattice cp                                                    % Clear parameters that cause problems when switching between methods
    
    switch Run{k}
        
        % Full Tornado analysis
        case 'Tornado'
            
            tic;                                                            % Time measurement

            if aero.CC == 2
                obj.calc_aero_empirical('Corrections',0,aero.mach,aero);       	% Empirical methods from Roskam and Raymer (not available for Prandtlplane)
                geo.wing_corr = obj.Aero.Tornado.geo.wing_corr;
            end
            
            % Tornado loop for specified angle of attack range
            for i = 1:length(aero.alpha)
%                 disp('Tornado run: Aero')

                [results,ref{i},lattice{i}] = obj.run_Tornado(geo,aero.wake,aero.alt,aero.mach,aero.alpha(i),aero.beta,aero.P,aero.Q,aero.R,aero.CC,ref_point);
                
                CL(i)       = results.CL;
                CL_wi(:,i)  = results.CL_wings';
                CM(i)   	= results.Cm;
                
                CDind(i)  	= results.Trefftz_drag_Coeff;
                CD(i)     	= aero.cd0 + CDind(i);                
                K(i)        = CDind(i) / CL(i)^2;
                
                cp{i}    	= results.cp;
                
                NP(i,:)     = results.NP;

                %Lift distribution
                CL_local{i} = results.CL_local;
                Lift{i}     = results.Lift;
                ystation    = results.ystation;
                
            end
            
            %Constructing polynomials
            pCL             = polyfit( aero.alpha * pi/180 , CL , 1 );
            pCM             = polyfit( aero.alpha * pi/180 , CM , 1 );
            pCD             = polyfit( aero.alpha * pi/180 , CD , 2 );
            
            p               = polyfit( CL , CDind , 2);
            K               = p(1);

            % Lift polars of individual wings
            pCL_wi  = zeros(size(CL_wi,1),2);   %Preallocation
            for j = 1:size(CL_wi,1)
                pCL_wi(j,:) = polyfit( aero.alpha * pi/180 , CL_wi(j,:) , 1 );
            end
            
            aoa             = aero.alpha;
            
            
            %Solutions specific to analysis type
            obj.Aero.Tornado.CL      = pCL;
            obj.Aero.Tornado.CD      = pCD;
            obj.Aero.Tornado.CM      = pCM;
            obj.Aero.Tornado.K       = K;
            
            obj.Aero.Tornado.CL_wi   = pCL_wi;
            obj.Aero.Tornado.NP      = NP;
            obj.Aero.Tornado.time    = toc;
        
            
            if aero.CC == 2
                obj.calc_aero_empirical('PostProcess','Tornado',aero.mach,aero);       		% Empirical post-processing
            end
            
            
            
        % Single Tornado analysis using finite difference and assumed constant Oswald efficiency
        case 'Tornado_fd'
            
            tic;                                                                        % Time measurement
            
            if aero.CC == 2
                obj.calc_aero_empirical('Corrections',0,aero.mach,aero);                     % Empirical methods from Roskam and Raymer (not available for Prandtlplane)
                geo.wing_corr = obj.Aero.Tornado.geo.wing_corr;
            end
            
            aoa         = aero.alpha_fd;
            
%             disp('Tornado run: Aero - Finite Difference')
            [results,ref{1},lattice{1}]   =obj.run_Tornado(geo,aero.wake,aero.alt,aero.mach,aero.alpha_fd,aero.beta,aero.P,aero.Q,aero.R,aero.CC,ref_point);
            
            CL          = results.CL;
            CL_wi       = results.CL_wings;
            CM          = results.Cm;

            CDind       = results.Trefftz_drag_Coeff;
            CD          = aero.cd0 + CDind;
            K           = CDind / CL ^2;
        
            cp{1}       = results.cp;
                      
            
            %Stability derivatives (Tornado)
            CL_a        = results.CL_a;
            CM_a        = results.Cm_a;
            CL_wi_a     = results.CL_wings_a;
            
            
            %Geometry
            NP          = results.NP;
            
            %Lift distribution
            CL_local{1} = results.CL_local;
            Lift{1}     = results.Lift;
          	ystation    = results.ystation;

            
            %Constructing polynomials
            pCL         = [ CL_a        ( CL    - CL_a      * aero.alpha_fd * pi/180 ) ];
            
            pCM         = [ CM_a        ( CM    - CM_a      * aero.alpha_fd * pi/180 ) ];
            
            pCD         = [ pCL(1)^2*K 	2*pCL(2)*pCL(1)*K     pCL(2)^2*K+aero.cd0       ];      %Assuming constant lift efficiency (does not apply to non-conventional wings, such as Prandtl)
            
            pCL_wi      = [ CL_wi_a     ( CL_wi - CL_wi_a   * aero.alpha_fd * pi/180 ) ];

            
            %Solutions specific to analysis type
            obj.Aero.Tornado_fd.CL       = pCL;
            obj.Aero.Tornado_fd.CD       = pCD;
            obj.Aero.Tornado_fd.CM       = pCM;
            
            obj.Aero.Tornado_fd.CL_wi    = pCL_wi;
            obj.Aero.Tornado_fd.NP       = NP;
            obj.Aero.Tornado_fd.K        = K;
            obj.Aero.Tornado_fd.time     = toc;
            
            
            if aero.CC == 2
                obj.calc_aero_empirical('PostProcess','Tornado_fd',aero.mach,aero);                 % Empirical post-processing
            end

    end
end


%% Write data

% Save results in obj. (in form of polynomials, use polyval for given alpha to find result)
obj.Results.polyCL              = pCL;                          % Lift coefficient       
obj.Results.polyCD              = pCD;                          % Drag coefficient
obj.Results.polyCM              = pCM;                          % Moment coefficient

obj.Results.polyCL_wi           = pCL_wi;                       % Wing-specific lift coefficient
obj.Results.NeutralPoint              = [NP(1) 0 0];                   % Neutral point
obj.Results.dragEffFactor               = K;                            % Drag efficiency factor



% Wake plot data
obj.Aero.Tornado.ref        = ref;
obj.Aero.Tornado.lattice    = lattice;
obj.Aero.Tornado.aoa        = aoa;                         
obj.Aero.Tornado.cp         = cp;

% Lift distribution data
obj.Aero.Tornado.cl         = CL_local;                     % Local c_l
obj.Aero.Tornado.lift       = Lift;                         % Local lift force
obj.Aero.Tornado.y          = ystation;                     % Local y-position of above vectors (x-axis in lift distribution plot)





end
