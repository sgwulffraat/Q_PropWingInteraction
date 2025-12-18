function [CLmaxTO,AstallTO] = CleanCLmaxTailOff(obj,Input)

% This is the CleanCLmax Tail Off function. The function is divided by two methods
% to calculate a wing's CLmax. For unswept wings (sweep quarter chord < 10deg) the
% Critical Section Method by DATCOM is implemented. For swept wings
% (sweep quarter chord > 10deg), Valerzo & Chin's Pressure difference
% rule is implememnted.

% Module outputs are:
% - Tail Off CLmax
% - Tail Off Stall angle

%% Select Analysis Method

SweepQC = mean(Input.Surface.SweepQC);

if SweepQC < 10
    AnalysisMethod = 'CriticalSection';
else
    AnalysisMethod = 'PDR';
end

switch AnalysisMethod
    
    case 'CriticalSection'
        %% Creates spanwise section CLmax with ESDU method
        [Clmax_dist,YClmax,Cla_mainsections] = obj.Clmax_spanwise(Input);
        Clmax_dist = Clmax_dist * cosd(SweepQC)^2;
        fmax_crit = max(abs(Clmax_dist));
        KScrit =  fmax_crit + (1/80)*log(sum(exp(80*(Clmax_dist - fmax_crit))));
        %% DATCOM CRITICAL SECTION METHOD
        iter = 0;
        difference2 = 100;
        AOA_init = [0 30];
        
        while difference2 > 0.001
            iter = iter+1;
            
            if iter ==1
                AOA= AOA_init(1);
            elseif iter==2
                AOA= AOA_init(2);
            else
                HOLDA= AOA(1);
                HOLDB= AOA(2);
                AOA = (AOA(1)+AOA(2))/2;
            end
            
            [Yle_wing,Spanloading,CL_Polar] = obj.AVLClean(Input,Cla_mainsections,AOA);
            Scalefunc = 1/(max(Yle_wing)-min(Yle_wing));                               % Scale function
            Ynorm= ((Yle_wing - min(Yle_wing)) .* Scalefunc)';                         % Normalize semi-span from 0 to 1
            fmax = max(abs(Spanloading));
            KS = fmax + (1/80)*log(sum(exp(80*(Spanloading - fmax))));
            
            %                             figure(100)
            %                             hold on
            %                             grid on
            %                             plot(Ynorm,Spanloading,'b-o')
            %                             plot(YClmax,Clmax_dist,'r')
            %
            %                             xlabel('2y/b')
            %                             ylabel('Cl')
            %                             legend('AVL Spanloading','Local Maximum lift coefficient','Location','Best')
            %                             hold off
            
            
            
            difference = KScrit -  KS;
            difference2 = abs(KScrit -  KS);
            
            if iter >= 3 && difference >0
                AOA = [AOA HOLDB];
            elseif iter >= 3 && difference <0
                AOA = [HOLDA AOA];
            elseif iter==2
                AOA = AOA_init;
            end
            
        end
    case 'PDR'
        ATM = Atmosphere(Input.altitude);                                          % Get Atmospheric properties
        Beta =0:pi/20:pi;
        Span_Loc = 0.5*(1-cos(Beta))';                                             % Cosine distribution for spanwise sections
        CL_Polariter = zeros(1,4);
        cl_matrix = zeros(4,20);
        AOA_vec = zeros(1,4);
        CPcrit2 = zeros(1,length(Span_Loc));
        CPdiff2 = zeros(1,length(Span_Loc));
        Chords = zeros(1,length(Span_Loc));
        Twists = zeros(1,length(Span_Loc));
        Claf = zeros(1,length(Input.Surface.Section));
        
        
        NumofSweep = length(Input.Surface.SweepQC);
        
        % Collect spanwise constants
        Chordsi = Input.Surface.Chords;
        ChordLoc = Input.SectionPosition;
        
        % Chords at each spanwise station
        for m = 1:length(Span_Loc)
            Chords(m) = interp1(ChordLoc,Chordsi,Span_Loc(m),'linear','extrap');
        end
        
        % Twist at each spanwise station
        for mm = 1:length(Span_Loc)
            Twists(mm) = interp1(Input.SectionPosition,Input.Surface.Twists,Span_Loc(mm),'linear','extrap');
        end
        
        % Scale spanwise airfoil coordinates with thickness ratios
        for i = 1:length(Input.Surface.Section)
            AF = Airfoil(obj.Controller,Input.airfoilList{i});
            AFdata = AF.SourceData;
            if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
                V = AFdata(:,2);
                if mod(length(V),2) == 0
                    t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
                else
                    t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
                end
                AFdata(:,2) = AFdata(:,2)*(Input.TcRatios(i)/t_c);
            end
            AFmat(:,[2*i-1,2*i]) = AFdata;
        end
        xix = size(AFmat);
        
        AFmat2y  = zeros(1,xix(1));
        AFmat2x  = zeros(1,xix(1));
        AFmat3 = zeros(xix(1),length(Span_Loc)*2);
        
        % Airfoil coordinates at each spanwise station
        for jj = 1:length(Span_Loc)
            SpanwiseLocation = Span_Loc(jj);
            for kk = 1:xix(1)
                Vec2 = AFmat(kk,2:2:end);
                AFmat2y(kk) = interp1(ChordLoc,Vec2,SpanwiseLocation,'linear','extrap');
                Vec3 = AFmat(kk,1:2:end);
                AFmat2x(kk) = interp1(ChordLoc,Vec3,SpanwiseLocation,'linear','extrap');
            end
            AFmat2 = [AFmat2x'   AFmat2y'];
            AFmat3(:,[2*jj-1,2*jj]) = AFmat2;
        end
        
        % Section lift curve slope of input airfoils
        for bb = 1:length(Input.Surface.Section)
            if NumofSweep == 1
                SweepQC = Input.Surface.SweepQC(1);
            else
                %Check position on span
                if Input.SectionPosition(bb) <= Input.SectionPosition(2)
                    SweepQC = Input.Surface.SweepQC(1);
                else
                    SweepQC = Input.Surface.SweepQC(2);
                end
            end
            AFdataCla = AFmat(:,[2*bb-1,2*bb]);
            M = Input.Mach * cosd(SweepQC);
            Vinf = M*ATM.SpeedOfSound;
            Rc=(ATM.Density * Vinf * Chordsi(bb) / ATM.DynamicViscosity)*10^-6;
            [Cla] = obj.AirfoilLiftCurveSlope(AFdataCla,Rc,M);
            Claf(bb) = Cla;
        end
        
        
        
        % Get spanwise Influence Matrices and save them in a cell array
        for bb =  1:length(Span_Loc)
            AFdata_Panel = AFmat3(:,[2*bb-1,2*bb]);
            if NumofSweep == 1
                SweepQC = Input.Surface.SweepQC(1);
            else
                %Check position on span
                if Span_Loc(bb) <= Input.SectionPosition(2)
                    SweepQC = Input.Surface.SweepQC(1);
                else
                    SweepQC = Input.Surface.SweepQC(2);
                end
            end
            AFdata_Panel(:,2) =  AFdata_Panel(:,2)/cosd(SweepQC);
            AFPanel{bb}  = AFdata_Panel;
            [MatrixA] = obj.InfluenceMatrix(AFdata_Panel);
            InfluenceMat{bb} = MatrixA;
        end
        
        
        % Bisection Loop
        iter = 0;
        difference2 = 100;
        AOA_init = [15 30];
        while difference2 > 0.01
            
            if iter > 500 
                warning('CLmaxEstimation did not converge but reached max iterations (500)')
                break
            end
            
            iter = iter+1;
            % Determine Angle of Attack
            %                                     if iter ==1
            %                                         AOA= AOA_init(1);
            %                                     elseif iter==2
            %                                         AOA= AOA_init(2);
            %                                     else
            %                                         AOA_vec22
            %                                         m  = diff(KS_vec)/diff(AOA_vec22);
            %                                         C = KS - m*AOA_vec22(2);
            %                                         AOA =  (KScrit - C)/m
            % %                                     else
            % %                                         C = KS_vec/(diff(KS_vec)*AOA);
            % %                                         AOA =  (KScrit - C)/diff(KS_vec);
            %                                     end
            
            % Determine Angle of Attack
            if iter ==1
                AOA= AOA_init(1);
            elseif iter==2
                AOA= AOA_init(2);
            else
                HOLDA= AOA(1);
                HOLDB= AOA(2);
                AOA = (AOA(1)+AOA(2))/2;
            end
            
            
            
            
            
            %Run AVL
            if iter < 50
                [Yle_wing,Spanloading,CL_Polar] = obj.AVLClean(Input,Claf,AOA);
                CL_Polariter(iter) =  CL_Polar;
                Scalefunc = 1/(max(Yle_wing)-min(Yle_wing));                               % Scale function
                Ynorm= ((Yle_wing - min(Yle_wing)) .* Scalefunc)';                         % Normalize semi-span from 0 to 1
                cl_matrix(iter,:) = Spanloading;                                           % Save spanloading
                AOA_vec(iter) = AOA;                                                       % Save angle of attack
            else
                
                % Interpolate if number of iterations exceeds 5
                for QQ = 1:length(Spanloading)
                    CL3d = interp1(AOA_vec,cl_matrix(:,QQ)',AOA,'linear','extrap');
                    Spanloading(:,QQ) = CL3d;
                end
                CL_Polar = interp1(AOA_vec,CL_Polariter,AOA,'linear');
            end
            
            %                             figure(11)
            %                             plot(Ynorm,Spanloading)
            %                             hold all
            %                             title('Spanloading ')
            
            % Reset Span_vec and ai_vec for every angle of attack iteration
            if iter<50
                Span_vec = 0;
                ai_vec = 0;
                
                
                
                % Determine induced  angle of attack
                for zz = 1:length(Span_Loc)
                    
                    
                    % Adjust sweep if section under consideration is outboard of a wing kink since sweep changes
                    if NumofSweep == 1
                        SweepQC = Input.Surface.SweepQC(1);
                    else
                        %Check position on span
                        if Span_Loc(zz) <= Input.SectionPosition(2)
                            SweepQC = Input.Surface.SweepQC(1);
                        else
                            SweepQC = Input.Surface.SweepQC(2);
                        end
                    end
                    
                    Cl = interp1(Ynorm,Spanloading,Span_Loc(zz),'linear','extrap');            % Local lift coefficient at Span_Loc(zz)
                    AFdata = AFPanel{zz};                                                      % Normal to the wing  AFdata_Panel(:,2)/cosd(SweepQC);
                    InfluenceMatrix = InfluenceMat{zz};                                        % Local Influence Matrix at considered  Span_Loc(zz)
                    
                    % Find aerodynamic parameters perpendicular to wing
                    Clp = Cl/cosd(SweepQC)^2;
                    Mp = Input.Mach * cosd(SweepQC);
                    Vp = Mp*ATM.SpeedOfSound;
                    
                    c =  Chords(zz);
                    cp = c * cosd(SweepQC);
                    
                    Vinf = Input.Mach*ATM.SpeedOfSound;
                    Reinf=(ATM.Density * Vinf * c / ATM.DynamicViscosity)*10^-6;
                    
                    
                    
                    % Initial while loop values  to get induced angle of attack
                    ai = 0;
                    num_prev = 10;  % how many previous results to check
                    ai_old = 100;
                    iteration = 0;
                    CDeff  = 0;
                    while  abs(ai - ai_old)>0.1
                        
                        iteration  = iteration +1;
                        ai_old = ai;
                        
                        Cleff = (Clp * cosd(ai)^2 + CDeff * sind(ai) )/cosd(ai);
                        Meff = Mp/cosd(ai);
                        
                        
                        if (1-Meff^2)<0         % Or else loop stops due to complex numbers
                            Meff  = 0;
                        end
                        
                        
                        % Run the 2D Panel method once at every spanwise location
                        if iteration ==1
                            
                            [~,Clbase,Cdbase]  = obj.ConstantVortex(AFdata,[],[],InfluenceMatrix);
                            
                            Cl = Clbase * (1/sqrt(1-Meff^2));
                            Cd = Cdbase * (1/sqrt(1-Meff^2));
                            
                            a_eff = interp1(Cl,[0 5],Cleff,'linear','extrap');
                            CDeff = interp1([0 5],Cd,a_eff,'linear','extrap');
                            
                            
                        else
                            Cl = Clbase * (1/sqrt(1-Meff^2));
                            Cd = Cdbase * (1/sqrt(1-Meff^2));
                            
                            a_eff = interp1(Cl,[0 5],Cleff,'linear','extrap');
                            CDeff = interp1([0 5],Cd,a_eff,'linear','extrap');
                            
                        end
                        
                        % Induced angle of attack
                        ai = -a_eff + (AOA + Twists(zz))/cosd(SweepQC);
                        Store_ai(iteration) = ai;
                        Store_diff = abs(diff(Store_ai));
                        
                        % Check for loop convergence
                        if iteration > num_prev && all(sign(Store_diff))       % the slope of the previous five results is positive, so exit
                            if length(Span_vec) == 1                           % Check number of preceding spanwise iterations
                                
                                ai = 0;
                                
                            else                                               % The preceding amount of spanwise iteration conducted are sufficient to perform an extrapolation of data.
                                ai = nan;
                            end
                        else
                            continue
                        end
                    end
                    
                    Cleffvec(zz) = Cleff;                                                      % Save effective lift coefficient
                    
                    % Get effective critical pressure difference
                    [CPcrit] = obj.CritCPdiff(Reinf,Meff);
                    CPcrit2(zz) = CPcrit;
                    a_eff_zz = (Twists(zz)+AOA)/cosd(SweepQC) - ai;
                    
                    % This is only for the plots
                    loc = Span_Loc(zz);
                    Span_vec(zz) = loc;
                    a_eff_vec(zz) = a_eff_zz;
                    ai_vec(zz) = ai;
                    
                    % Get pressure difference and translate it back to freestream direction
                    [CPdiff,~,~] = obj.ConstantVortex(AFdata,a_eff_zz,Meff,InfluenceMatrix);
                    CPdiff2(zz) = CPdiff * cosd(SweepQC)^2;
                end
                
                CPcrit_mat(iter,:) = CPcrit2;
                CPdiff_mat(iter,:) = CPdiff2;
                AOA_interp(iter) = AOA;
                
                
                
                
            else % Interpolate from known data which have been generated in the previous runs.
                
                for vv = 1:length(Span_Loc)
                    CL3d = interp1(AOA_interp,CPdiff_mat(:,vv)',AOA,'linear','extrap');
                    CPdiff2(:,vv) = CL3d;
                end
                
                for ww = 1:length(Span_Loc)
                    CL3d = interp1(AOA_interp,CPcrit_mat(:,ww)',AOA,'linear','extrap');
                    CPcrit2(:,ww) = CL3d;
                end
                
            end
            
            
            % figure(22)
            % plot(Span_vec,ai_vec)
            % hold all
            % title('induced angle of attack')
            % xlabel('2y/b')
            % ylabel('ai')
            %
            %
            % figure(33)
            % plot(Span_vec,a_eff_vec)
            % hold all
            % title('effective angle of attack')
            
            
            %                             AOAstr = num2str(AOA);
            %                             figure(44)
            %                             pl = plot(Span_Loc,CPcrit2,'r');
            %                             legendStrs = {'Critical |CPpeak-CPte|'};
            %                             set(pl,'linewidth',1.5);
            %                             hold all
            %                             pl2 = plot(Span_Loc,CPdiff2);
            %                             set(pl2,'linewidth',1);
            %                             legendStrs = [legendStrs, {strcat('Local |CPpeak-CPte|','-','AOA=',AOAstr)}];
            %                             xlabel('semi-span')
            %                             ylabel('|CPpeak-CPte|')
            %                             legend('boxon')
            %                             legend(legendStrs,'Location','NorthWest');
            %
            %                             pause(0.1)
            
            % Remove any NaN value from the data sets
            CPcrit2(isnan(CPcrit2)) = [];
            CPdiff2(isnan(CPdiff2)) = [];
            
            % Find Kreisseilmeier-Steinhauser Functions
            fmax_crit = max(abs(CPcrit2));
            KScrit =  fmax_crit + (1/80)*log(sum(exp(80*(CPcrit2 - fmax_crit))));
            fmax = max(abs(CPdiff2));
            KS = fmax + (1/80)*log(sum(exp(80*(CPdiff2 - fmax))));
            
            
            
            
            %                 if  iter<=2
            %                     KS_vec(iter) = KS;
            %                     AOA_vec22(iter) = AOA;
            %                 else
            %                     KS_vec(1) =  KS_vec(2);
            %                     KS_vec(2) = KS;
            %                     AOA_vec22(1)  =  AOA_vec22(2);
            %                     AOA_vec22(2)  =  AOA;
            %                 end
            
            
            
            
            % Find difference between Kreiselmeier-Steinhauser functions
            difference = KScrit -  KS;
            difference2 = abs(KScrit -  KS);
            
            if iter >= 3 && difference >0
                
                AOA = [AOA HOLDB];
                
            elseif iter >= 3 && difference <0
                
                AOA = [HOLDA AOA];
                
            elseif iter==2
                
                AOA = AOA_init;
            end
            
        end
    otherwise
end
CLmaxTO =CL_Polar;
AstallTO = AOA;
end



