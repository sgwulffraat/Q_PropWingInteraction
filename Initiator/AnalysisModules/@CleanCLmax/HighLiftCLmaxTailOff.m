  function [CLmaxTO,AstallTO] = HighLiftCLmaxTailOff(obj,Input,FlapGeom)  
% This is the HighLift CLmax Tail Off function. Valerzo & Chin's Pressure difference
% rule is implemented to find the maximum lift of a high lift wing.

% Module outputs are:
% - Tail Off CLmax
% - Tail Off Stall angle    
%%  Pressure Difference Rule

        ATM = Atmosphere(Input.altitude);                                          % Get Atmospheric properties
        Beta =0:pi/20:pi;
        Span_Loc = 0.5*(1-cos(Beta))';                                             % Cosine distribution for spanwise sections

        % Prelocate Arrays
        AOA_vec = zeros(1,4);
        CL_Polariter = zeros(1,4);
        CPcrit2 = zeros(1,length(Span_Loc));
        CPdiff2 = zeros(1,length(Span_Loc));
        Chords = zeros(1,length(Span_Loc));
        Twists = zeros(1,length(Span_Loc));
        Claf = zeros(1,length(Input.Surface.Section));


        NumofSweep = length(Input.Surface.SweepQC);

        % Collect spanwise constants
        Chordsi = Input.Surface.Chords;

        
                % Chords at each spanwise station
                for m = 1:length(Span_Loc)                                                 % Chords at each spanwise station
                    Chords(m) = interp1(Input.SectionPosition,Chordsi,Span_Loc(m),'linear','extrap');
                end
                
                % Twist at each spanwise station
                for mm = 1:length(Span_Loc)                                                % Twist at each spanwise station
                    Twists(mm) = interp1(Input.SectionPosition,Input.Surface.Twists,Span_Loc(mm),'linear','extrap');
                end

                % Clean Airfoil Coordinates Matrix
                for i = 1:length(Input.SectionPosition)
                    AF = Airfoil(obj.Controller,Input.airfoilList{i});
                    AFdata = AF.SourceData; % Clean airfoil                                   
                    AFmat_clean(:,[2*i-1,2*i]) = AFdata;
                end
                FlapGeom.AFmat_clean  = AFmat_clean;
                
                xix_clean = size(AFmat_clean);
                xix_FlapMain = size(FlapGeom.AFdata_FlapMain);
                xix_Flap =  size(FlapGeom.AFdata_Flap); 
                
                % Make row vector from FlapPosition Matrix to use it in the interpolation scheme
                FlapPositionReshape = reshape(FlapGeom.FlapPosition',1,size(FlapGeom.FlapPosition,1)*2);
                
                %Create Cell arrays
                AFPanel = cell(1,length(Span_Loc));
                AFPanel_flap = cell(1,length(Span_Loc));
                InfluenceMatrices = cell(1,length(Span_Loc));

                % Influence Matrix at each spanwise station
                for jj = 1:length(Span_Loc)
                    SpanwiseLocation = Span_Loc(jj);
                    AirfoilType = any(SpanwiseLocation>=FlapGeom.FlapPosition(:,1) & SpanwiseLocation<=FlapGeom.FlapPosition(:,2));
                    
                    if AirfoilType==1 % High Lift Section
                        
                                    % Empty vectors for the next loop cycle - Main element of flap
                                    AFmat2y  = zeros(1,xix_FlapMain(1));
                                    AFmat2x  = zeros(1,xix_FlapMain(1));
                                    for kk = 1:xix_FlapMain(1)
                                        Vec2 = FlapGeom.AFdata_FlapMain(kk,2:2:end);
                                        AFmat2y(kk) = interp1(FlapPositionReshape,Vec2,SpanwiseLocation,'linear','extrap');
                                        Vec3 = FlapGeom.AFdata_FlapMain(kk,1:2:end);
                                        AFmat2x(kk) = interp1(FlapPositionReshape,Vec3,SpanwiseLocation,'linear','extrap');
                                    end

                                    % Scale for thickness ratios
                                    if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
                                        V = AFmat2y';
                                        %Calculate Airfoil Thickness
                                        if mod(length(V),2) == 0
                                            t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
                                        else
                                            t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
                                        end
                                        TcRatio = interp1(Input.SectionPosition,Input.TcRatios,SpanwiseLocation,'linear','extrap');
                                        AFmat2y = (V * (TcRatio/t_c))';
                                    end
                                    AFmat_MainFlap = [AFmat2x'   AFmat2y'];
                                    
                                    % Empty vectors for the next loop cycle - Flap element
                                    AFmat2y_flap  = zeros(1,xix_Flap(1));
                                    AFmat2x_flap  = zeros(1,xix_Flap(1));
                                    for kk = 1:xix_Flap(1)
                                        Vec2 = FlapGeom.AFdata_Flap(kk,2:2:end);
                                        AFmat2y_flap(kk) = interp1(FlapPositionReshape,Vec2,SpanwiseLocation,'linear','extrap');
                                        Vec3 = FlapGeom.AFdata_Flap(kk,1:2:end);
                                        AFmat2x_flap(kk) = interp1(FlapPositionReshape,Vec3,SpanwiseLocation,'linear','extrap');
                                    end
                                    
                                    % Scale for thickness ratios
                                    if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
                                        V = AFmat2y_flap';
                                        %Calculate Airfoil Thickness
                                        if mod(length(V),2) == 0
                                            t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
                                        else
                                            t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
                                        end
                                        AFmat2y_flap = (V * (TcRatio/t_c))';
                                    end
                                    AFmat_Flap = [AFmat2x_flap'   AFmat2y_flap'];
                                    
                                                if NumofSweep == 1
                                                    SweepQC = Input.Surface.SweepQC(1);
                                                else
                                                    %Check position on span
                                                    if SpanwiseLocation <= Input.SectionPosition(2)
                                                        SweepQC = Input.Surface.SweepQC(1);
                                                    else
                                                        SweepQC = Input.Surface.SweepQC(2);
                                                    end
                                                end
                                   
                                    AFmat_MainFlap(:,2) = AFmat_MainFlap(:,2)/cosd(SweepQC);
                                    AFmat_Flap(:,2)  = AFmat_Flap(:,2)/cosd(SweepQC);
                                    
                                    AFPanel{jj}  = AFmat_MainFlap;
                                    AFPanel_flap{jj}  = AFmat_Flap;
                                    
                                    [MatrixFlap] = obj.InfluenceMatrixFlap(AFmat_MainFlap,AFmat_Flap);
                                    InfluenceMatrices{jj} = MatrixFlap;
                        
                    else              % Clean Section
                        
                                    % Empty vectors for the next loop cycle
                                    AFmat2y  = zeros(1,xix_clean(1));
                                    AFmat2x  = zeros(1,xix_clean(1));
                                    for kk = 1:xix_clean(1)
                                        Vec2 = AFmat_clean(kk,2:2:end);
                                        AFmat2y(kk) = interp1(Input.SectionPosition,Vec2,SpanwiseLocation,'linear','extrap');
                                        Vec3 = AFmat_clean(kk,1:2:end);
                                        AFmat2x(kk) = interp1(Input.SectionPosition,Vec3,SpanwiseLocation,'linear','extrap');
                                    end 
                                   
                                    % Scale for thickness ratios
                                    if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
                                        V = AFmat2y';
                                        %Calculate Airfoil Thickness
                                        if mod(length(V),2) == 0
                                            t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
                                        else
                                            t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
                                        end
                                        TcRatio = interp1(Input.SectionPosition,Input.TcRatios,SpanwiseLocation,'linear','extrap');
                                        AFmat2y = (V * (TcRatio/t_c))';
                                    end  
                                    AFmat_Clean = [AFmat2x'   AFmat2y'];
                                    
                                                if NumofSweep == 1
                                                    SweepQC = Input.Surface.SweepQC(1);
                                                else
                                                    %Check position on span
                                                    if SpanwiseLocation <= Input.SectionPosition(2)
                                                        SweepQC = Input.Surface.SweepQC(1);
                                                    else
                                                        SweepQC = Input.Surface.SweepQC(2);
                                                    end
                                                end
                                   
                                    AFmat_Clean(:,2) = AFmat_Clean(:,2)/cosd(SweepQC);
                                    AFPanel{jj}  = AFmat_Clean;
                                    [MatrixA] = obj.InfluenceMatrix(AFmat_Clean);
                                    InfluenceMatrices{jj} = MatrixA;
                    end                    
                end
              
                % Clean Section lift curve slope of input airfoils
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
                    AFdataCla = AFmat_clean(:,[2*bb-1,2*bb]);
                    AFdataCla(:,2) = AFdataCla(:,2)/cosd(SweepQC);
                    M = Input.Mach * cosd(SweepQC);
                    Vinf = M*ATM.SpeedOfSound;
                    Rc=(ATM.Density * Vinf * Chordsi(bb)*cosd(SweepQC)/ ATM.DynamicViscosity)*10^-6;
                    [Cla] = obj.AirfoilLiftCurveSlope(AFdataCla,Rc,M);
                    Claf(bb) = Cla;
                end
                
                % High Lift Section lift curve slope of High Lift wing sections
                Claf_Clean = interp1(Input.SectionPosition,Claf,FlapPositionReshape,'linear','extrap');
                Chord_Clean = interp1(Input.SectionPosition,Input.Surface.Chords,FlapPositionReshape,'linear','extrap');
                
                FlapGeom.Chord_Clean =  Chord_Clean;
                FlapGeom.Claf_Clean  =  Claf_Clean; 
                
                Claf_HighLift = zeros(1,length(FlapPositionReshape));
                FlapXCoordinates = FlapGeom.AFdata_Flap(:,1:2:end);
                
                for vv  = 1:length(FlapPositionReshape)
                c_dash = max(FlapXCoordinates(:,vv)) * Chord_Clean(vv);  % Multiply with clean chords since flap coordinates is normalized with local clean  chord
                Claf_HighLift(vv) = Claf_Clean(vv)  * c_dash/Chord_Clean(vv) *  (1- (FlapGeom.FlapChords(vv)/c_dash * (sind(FlapGeom.FlapDeflection(vv)))^2));    
                end

                
             bla=1;   
                
                
                
                % Start Pressure Difference Rule
                iter = 0;
                difference2 = 100;
                AOA_init = [0 30];
                while difference2 > 0.1                    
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
                            
                            %Run High Lift AVL
                            if iter < 5
                                [Yle_wing,Spanloading,CL_Polar] = obj.AVLHighLift(Input,Claf,AOA,FlapGeom,Claf_HighLift);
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

%                           figure(11)
%                           plot(Ynorm,Spanloading)
%                           hold all
%                           title('Spanloading ')

                            % Reset Span_vec and ai_vec for every angle of attack iteration
                            if iter<5
                                Span_vec = 0;
                                ai_vec = 0;

                                % Determine effective angle of attack and associated pressure differennce
                                for zz = 1:length(Span_Loc)
                                    RunType = any(Span_Loc(zz)>=FlapGeom.FlapPosition(:,1) & Span_Loc(zz)<=FlapGeom.FlapPosition(:,2));
                                        % Adjust sweep  if section under consideration is outboard of a wing kink since sweep changes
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
                                InfluenceMatrix = InfluenceMatrices{zz};                                        % Local Influence Matrix at considered  Span_Loc(zz)
                                AFdata_flap = AFPanel_flap{zz};

                                % Find aerodynamic parameters perpendicular to wing
                                Clp = Cl/cosd(SweepQC)^2;
                                Mp = Input.Mach * cosd(SweepQC);
                                c =  Chords(zz);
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
                                                
                                                % Run 2D Panel method once and save Clbase and Cdbase
                                                if iteration ==1                                                 
                                                    if RunType ==1 %High Lift wing section
                                                        [~,Clbase,Cdbase] = obj.LinearVortex(AFdata,AFdata_flap,[],[],InfluenceMatrix);
                                                        Cl = Clbase * (1/sqrt(1-Meff^2));
                                                        Cd = Cdbase * (1/sqrt(1-Meff^2));                                                     
                                                        a_eff = interp1(Cl,[0 5],Cleff,'linear','extrap');
                                                        CDeff = interp1([0 5],Cd,a_eff,'linear','extrap');
                                                    else % Clean Wing section
                                                        [~,Clbase,Cdbase]  = obj.ConstantVortex(AFdata,[],[],InfluenceMatrix);                                                      
                                                        Cl = Clbase * (1/sqrt(1-Meff^2));
                                                        Cd = Cdbase * (1/sqrt(1-Meff^2));                                                        
                                                        a_eff = interp1(Cl,[0 5],Cleff,'linear','extrap');
                                                        CDeff = interp1([0 5],Cd,a_eff,'linear','extrap');
                                                    end                                                                                                      
                                                else
                                                    Cl = Clbase * (1/sqrt(1-Meff^2));
                                                    Cd = Cdbase * (1/sqrt(1-Meff^2));
                                                    a_eff = interp1(Cl,[0 5],Cleff,'linear','extrap');
                                                    CDeff = interp1([0 5],Cd,a_eff,'linear','extrap');
                                                end
                                            ai = -a_eff + (AOA + Twists(zz))/cosd(SweepQC);
                                            Store_ai(iteration) = ai;
                                            Store_diff = abs(diff(Store_ai));

                                            % Check for loop convergence
                                                if iteration > num_prev && all(sign(Store_diff))   % the slope of the previous five results is positive, so exit
                                                    if length(Span_vec) == 1                       % Check number of preceding spanwise iterations
                                                        ai = 0;
                                                    else                                           % The preceding amount of spanwise iteration conducted are sufficient to perform an extrapolation of data.
                                                        ai =nan;
                                                    end
                                                else
                                                    continue
                                                end
                                        end
                                Cleffvec(zz) = Cleff;                                                      % Save effective lift coefficient
                                [CPcrit] = obj.CritCPdiff(Reinf,Input.Mach);
                                CPcrit2(zz) = CPcrit;
                                a_eff_zz = (Twists(zz)+AOA)/cosd(SweepQC) - ai;
                                % Save computed data
                                loc = Span_Loc(zz);
                                Span_vec(zz) = loc;
                                a_eff_vec(zz) = a_eff_zz;
                                ai_vec(zz) = ai;
                                   
                                    % Get pressure difference and translate it back to freestream direction
                                    if RunType ==1 %High Lift wing section
                                        [CPdiff,~,~] = obj.LinearVortex(AFdata_main,AFdata_flap,a_eff_zz,Meff,InfluenceMatrix);
                                    else % Clean wing  section
                                        [CPdiff,~,~] = obj.ConstantVortex(AFdata,a_eff_zz,Meff,InfluenceMatrix);
                                    end
                                    CPdiff2(zz) = CPdiff * cosd(SweepQC)^2;
                                end
                                CPcrit_mat(iter,:) = CPcrit2;
                                CPdiff_mat(iter,:) = CPdiff2;
                                AOA_interp(iter) = AOA;
                            else % Interpolate from known data which have been generated in the previous runs.
                                     
                                    % Pressure Difference
                                    for vv = 1:length(Span_Loc)
                                        CL3d = interp1(AOA_interp,CPdiff_mat(:,vv)',AOA,'linear','extrap');
                                        CPdiff2(:,vv) = CL3d;
                                    end 
                                    
                                    % Critical  Pressure Difference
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

                % figure(33)
                % plot(Span_vec,a_eff_vec)
                % hold all
                % title('effective angle of attack')

                %             AOAstr = num2str(AOA);
                %             figure(44)
                %             pl = plot(Span_Loc,CPcrit2,'r');
                %             legendStrs = {'Critical |CPpeak-CPte|'};
                %             set(pl,'linewidth',1.5);
                %             hold all
                %             pl2 = plot(Span_Loc,CPdiff2);
                %             set(pl2,'linewidth',1);
                %             legendStrs = [legendStrs, {strcat('Local |CPpeak-CPte|','-','AOA=',AOAstr)}];
                %             xlabel('semi-span')
                %             ylabel('|CPpeak-CPte|')
                %             legend('boxon')
                %             legend(legendStrs,'Location','NorthWest');
                
            CPcrit2(isnan(CPcrit2)) = [];
            CPdiff2(isnan(CPdiff2)) = [];

            % Find Kreisseilmeier-Steinhauser Functions
            fmax_crit = max(abs(CPcrit2));
            KScrit =  fmax_crit + (1/80)*log(sum(exp(80*(CPcrit2 - fmax_crit))));
            fmax = max(abs(CPdiff2));
            KS = fmax + (1/80)*log(sum(exp(80*(CPdiff2 - fmax))));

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
                                    if iter >= 30
                                        disp('Golden Bi-section method did not converge: Pressure Difference Rule failed')
                                        CL_Polar = nan;
                                        break
                                    end
                end
CLmaxTO =CL_Polar;
AstallTO = AOA;
  end