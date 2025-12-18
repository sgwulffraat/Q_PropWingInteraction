function [Res] = Q3D_solver_V2(INPUT)

addpath('./matlab-jsystem-master/src');

AC = INPUT;

AC.AVL.nchord  = 8;             % # of vortices along chord in VLM 
AC.AVL.nspan   = 14;             % # of vortices along span in VLM  

AC.Q3D.n_wing  = 8;             % Number of equidistant airfoil sections along the span
AC.Q3D.interp  = 1;             % interpolation option
AC.Q3D.FlagOut = AC.Aero.MaxIterIndex;           % number of maximum iteration in 2D section analysis
AC.Q3D.DiffMaxAbs = 0.05;       %Absolute value of the diffence between two 
                                %consectuvie values of the Ai calculation for 
                                % termination criteria

AC.Q3D.Mach_tr = 0.55;          % 2D aerodynamic tool selection criteria
                                  % based on Mach number:
                                  %      Xfoil     for M <= 0.55
                                  %      VGK       for M >  0.55
AC.Q3D.Tran    = 'FreeT';      % Free transition - 'FreeT'                         
                                % Fixed transition at 5% - 'ForceT'
                                % This option is available only for low
                                % speed case (M<=AC.Q3D.Mach_tr)
                                
                                
    % Input number of airfoils/spanwise sections that are given as inputs
    [n_sec,~] = size(AC.Wing.Geom);
    
    % Wingspan
    b         = 2 * ( AC.Wing.Geom(end,2) - AC.Wing.Geom(1,2) );
    
    % Wing area
    Sw        = sum( ( AC.Wing.Geom(1:end-1,4)+AC.Wing.Geom(2:end,4) ) .* ...
                     ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) )   );
            
    % Mean aerodynamic chord
    MAC       = MAC_calculation(Sw,b,n_sec,AC);
    
    
    % Freestream Reynolds number and dynamic viscosity determination at
    % cruise altitude
    if ~ ( isfield(AC.Aero,'Re') && isfield(AC.Aero,'rho') )
        [Re,V,rho,~,~] = Reynolds_determination(AC.Aero.M, AC.Aero.alt, MAC);
        M   = AC.Aero.M;
    else
        V   = AC.Aero.V;
        M   = AC.Aero.M;
        Re  = AC.Aero.Re;
        rho = AC.Aero.rho;
    end
    
    %% Generation of AVLinput.AVL

    % Browse to AVL folder
    cd('Storage');
    
%Check the existence of previous AVL files and deleting them
    if isfile('AVLaero.dat')
        if isunix || ismac
            ! rm AVLaero.dat
         elseif ispc
            [~,~] = jsystem('del AVLaero.dat');
         end
    end
    
    if isfile('AVLinput.avl')
        if isunix || ismac
            ! rm AVLinput.avl
         elseif ispc
            [~,~] = jsystem('del AVLinput.avl');
         end
    end
    
    if isfile('AVLload.dat')
        if isunix || ismac
            ! rm AVLload.dat
         elseif ispc
            [~,~] = jsystem('del AVLload.dat');
         end
    end
    
    if isfile('AVLrun.dat')
        if isunix || ismac
            ! rm AVLrun.dat
         elseif ispc
            [~,~] = jsystem('del AVLrun.dat');
         end
    end
    
    if isfile('AVLstrip.dat')
        if isunix || ismac
            ! rm AVLstrip.dat
         elseif ispc
            [~,~] = jsystem('del AVLstrip.dat');
         end
    end
    
    % Airfoil .dat generation of coefficient at given spanwise locations
    AFsections = AVL_airfoil_gen(n_sec,b,AC);
    
    % Make a 3-dimensional wing grid model that will be used to find the
    % airfoil section perpendicular to the (local) quarterchord sweep line.
    wing       = wing_model(AFsections,n_sec,AC);
    
    try
        fid = fopen('AVLinput.avl', 'wt');   % Create and open new file test.dat

        fprintf(fid,'Wing\n');

        fprintf(fid,'# AVL input file\n\n');
        fprintf(fid,'# Mach\n%g\n\n',M);
        fprintf(fid,'# iYsym iZsym Zsym\n0 0 0 \n');
        fprintf(fid,'# Sref Cref Bref\n%g %g %g\n', Sw, MAC, b);
        fprintf(fid,'# Xref Yref Zref\n0 0 0\n');
        fprintf(fid,'\n# ==========================================================\n');
        fprintf(fid,  '#                         WING \n');
        fprintf(fid,  '# ==========================================================\n');

        fprintf(fid,'SURFACE\n');
        fprintf(fid,'MainWing\n');
        fprintf(fid,'# Nchord Cspace [ Nspan Sspace ] \n');     % Sspace 0 means equal spacing - read avl_doc.txt
        fprintf(fid,'%g 1.0 %g 0\n', AC.AVL.nchord, AC.AVL.nspan);
        fprintf(fid,'# Wing is symmetrical to y=0\n');
        fprintf(fid,'YDUPLICATE\n');
        fprintf(fid,'0\n');
        fprintf(fid,'INDEX\n1\n');
        fprintf(fid,'ANGLE\n');
        fprintf(fid,'%g\n',AC.Wing.inc);

        for i = 1:n_sec
            fprintf(fid,  '# ----------------------------------------------------------\n');
            fprintf(fid,'SECTION\n');
            fprintf(fid,'# Xle Yle Zle Chord Ainc\n');
            fprintf(fid,'%g %g %g %g %g\n', AC.Wing.Geom(i,1), AC.Wing.Geom(i,2),...
                              AC.Wing.Geom(i,3),AC.Wing.Geom(i,4), AC.Wing.Geom(i,5));
            fprintf(fid,'AFILE\n');         
            fprintf(fid,'%s\n',AFsections{i});
            fprintf(fid,'CLAF\n');
            fprintf(fid,'%g\n',1);  % Clalpha = 1
        end

        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end
    
    %% Running AVL with AVLinput.avl
    try

        fid = fopen('AVLrun.dat', 'wt');   

        fprintf(fid,'load AVLinput.avl\n');
        fprintf(fid,'oper\n');
        fprintf(fid,'m\n');
        fprintf(fid,'mn %g\n',AC.Aero.M);
        fprintf(fid,'v %g\n' ,V);
        fprintf(fid,'d %g\n' ,rho);
    %     fprintf(fid,'x %g\n' ,xcg);
    %     fprintf(fid,'y %g\n' ,ycg);
    %     fprintf(fid,'z %g\n' ,zcg);

        fprintf(fid,'\n');

        if isfield(AC.Aero,'Alpha')
            fprintf(fid,'a a %g\n',AC.Aero.Alpha);
        elseif isfield(AC.Aero,'CL') 
            fprintf(fid,'a c %g\n',AC.Aero.CL);
        end

        fprintf(fid,'x\n');
        fprintf(fid,'st AVLaero.dat\n');
        fprintf(fid,'vm AVLload.dat\n');
        fprintf(fid,'fs AVLstrip.dat\n');
        fprintf(fid,'\n');
        fprintf(fid,'\n');
        fprintf(fid,'quit\n');

        fclose(fid);
    
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end    
    
    if ispc % Windows machine
        [~,~] = jsystem('avl.exe< AVLrun.dat');
    elseif ismac % Mac machine
        [~,~] = jsystem('avl.exe < AVLrun.dat');
    else % Linux machine (check path on linux machine where AVL is located)
        [~,~] = jsystem('/data/apps/Avl/bin/avl.exe < AVLrun.dat');
    end
    
    %% Reading AVL output files
    
    % Open AVLaero.dat
    try   
        fid     = fopen('AVLaero.dat', 'r');
        AVLaero = textscan(fid, '%s', 'headerlines', 15);
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'                
                error('Invalid file identifier, AVLaero.dat file does not exist. AVL did not generate output; either invalid geometry or invalid flight conditions! Check if you can manually run the AVLrun.dat in avl.exe, also make sure that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory. Otherwise, you are likely evaluating someting that is not realistic, check flight conditions and check for sufficient sweep, thickness etc.')
            otherwise
                error(ME.message)
        end
    end    
        
    
    aero = AVLaero{1};
    
    Alphawing = str2double(aero(3));
    CLwing    = str2double(aero(51));
    CMwing    = str2double(aero(39));

%     AVL.aero.Flight_cond.Alpha          = str2double(aero(3));
%     AVL.aero.Flight_cond.Beta           = str2double(aero(12));
%     AVL.aero.Flight_cond.Mach           = str2double(aero(18));
%     AVL.aero.Flight_cond.Beta           = str2double(aero(12));
%     AVL.aero.Flight_cond.V              = V;
%     AVL.aero.Flight_cond.rho            = rho;
%     
%     AVL.aero.Aero_coef.CL               = str2double(aero(51));
%    % CLwing                              = str2double(aero(51));
%     AVL.aero.Aero_coef.CD               = str2double(aero(54));
%     AVL.aero.Aero_coef.CDi              = str2double(aero(66));
    CDi                                 = str2double(aero(66));
    
    % Open AVLstrip.dat
    try   
        fid      = fopen('AVLstrip.dat', 'r');
        AVLstrip = textscan(fid, '%f %f %f %f %f %f %f %f %f %f %f %f %f', 'headerlines', 20);
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, AVLstrip.dat file does not exist. AVL did not generate output; either invalid geometry or invalid flight conditions! Check if you can manually run the AVLrun.dat in avl.exe, also make sure that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory. Otherwise, you are likely evaluating someting that is not realistic, check flight conditions and check for sufficient sweep, thickness etc.')
            otherwise
                error(ME.message)
        end
    end          

    AVL.strip.Yst       = AVLstrip{2};
    AVL.strip.chord     = AVLstrip{3};
    AVL.strip.cl        = AVLstrip{8};
  %  AVL.strip.area      = AVLstrip{4};
    AVL.strip.ccl       = AVLstrip{5};          % chord * cl
   % AVL.strip.ai        = AVLstrip{6}*180/pi;   % induced angle of attack
   % AVL.strip.cl_norm   = AVLstrip{7};
    AVL.strip.cdi        = AVLstrip{9};
  %  AVL.strip.cdv       = AVLstrip{10};
    AVL.strip.cm_c4     = AVLstrip{11};
  %  AVL.strip.cm_le     = AVLstrip{12};
  %  AVL.strip.CPxc      = AVLstrip{13};
    
  
  %Deleting the airfoil because of the further 2D-nalysis
    if isunix || ismac
        ! rm AFsection*.dat
    elseif ispc
        [~,~] = jsystem('del AFsection*.dat');
    end
    
    % Browse back to Opitmizer folder
    
    %% Two dimensional aerodynamic analysis of #n_wing airfoil sections
if AC.Visc ==1
    
    n_wing  = AC.Q3D.n_wing;
    
    
    % Function to make the airfoil sections perpendiculat to the sweep line
    [AFsweep, c, c_sweep, span_loc, sweep] = airfoil_sweep(wing,n_sec,n_wing,AC);
    
    cl_avl = NaN*ones(length(AFsweep),1);
    epsilon_geom = NaN*ones(length(AFsweep),1);
    Cl_sec = NaN*ones(length(AFsweep),1);
    Cd_sec = NaN*ones(length(AFsweep),1);
    Cm_sec = NaN*ones(length(AFsweep),1);
    
    
    %Calculation for each of the airfoil sections
    warning on
    for i = 1:length(AFsweep)
        
        cl_avl(i) = interp1(AVL.strip.Yst, AVL.strip.cl, span_loc(i),'linear','extrap');
        epsilon_geom(i)    = interp1(AC.Wing.Geom(:,2), AC.Wing.Geom(:,5), span_loc(i),'linear','extrap');
        
        % Sweep theory - effective cl and V wrt to quarter-chord
        % sweepline
        cl_avl_ss = cl_avl(i) / cosd(sweep(i))^2;
        V_inf_ss  = V * cosd(sweep(i));
        
        % Initialize of a_i, a_eff and cd_ss
        a_i       = 0;
        %a_eff     = 0;
        cd_ss     = 0;
        
        % Setting initial value of the difference (absolute value of the
        % AoA in degree)
        diff      = 10;
        
        %Setting initial value for the iteration counter
        CountLoop = 0;
        
%         for iter = 1:AC.Q3D.Itermax
        while diff > AC.Q3D.DiffMaxAbs
           
            %Renovation of the Counter
            CountLoop = CountLoop + 1;
            
            % Local lift coefficient
            cl_ss     = ( cl_avl_ss*cosd(a_i)^2 + cd_ss*sind(a_i) ) / cosd(a_i);
            
            % Local effective velocity
            Veff_ss   = V_inf_ss / cosd(a_i);
           
            % Effective Reynolds number
            Re_eff    = Re * Veff_ss / V * c_sweep(i) / MAC;
            
            % Effectie Mach number
            M_eff     = AC.Aero.M * cosd(sweep(i))/cosd(a_i);
            
            if M_eff <= AC.Q3D.Mach_tr
                
                [a_eff,~,Cd,Cm,Cdp] = Xfoil('cl', cl_ss, Re_eff, M_eff, AFsweep{i},AC.Q3D.Tran);

                Cdf      = Cd - Cdp;
                cd_ss = Cd;
                
                 if isnan(a_eff)
                    a_i_new = nan;
                    break
                 end

            else
                
                       OUT     = VGK(AFsweep{i},M_eff,0.2,cl_ss,Re_eff,'cl',AC.Q3D.Tran);
                       
                    a_eff   = OUT.Alpha;
                    %Cl      = OUT.CL;
                    Cdf     = OUT.CDf;
                    Cdp     = OUT.CDp;
                    Cm      = OUT.CM;
                    
                    cd_ss = Cdp + Cdf;
 
                    if isnan(a_eff)
                        a_i_new = nan;
                        break
                    end

            
                
            end
            
            % Calculating the new induced angle of attack
            a_i_new   = Alphawing + AC.Wing.inc - a_eff + epsilon_geom(i);
            
            % Update the while-loop criteria
            diff      = abs(a_i_new - a_i);
            
            % Assign the newly calculated induced AoA to current
            a_i       = a_i_new;
            
            %Break the loop when reaching maximum iteration number
            if CountLoop> AC.Q3D.FlagOut
                warning('Attention!:2D aerodynamic analysis did not converge in section %d ! Values are mantained to continue the optimization iteration.Aerodynamic results should be checked at the end.',i)
                break             

            end
            
        end
        
        if diff > AC.Q3D.DiffMaxAbs
           %a_eff = nan;
           %Cl = nan;
           Cdf = nan;
           Cdp = nan;
           Cm = nan;
        end
         
        a_i       = a_i_new;
        cdp       = Cdp;
        cdf       = Cdf;
        cl        = cl_ss;
        
        Clnew_ss  =  ( cl*cosd(a_i) - (cdp+cdf)*sind(a_i) ) / cosd(a_i)^2;
        
        Cdpnew_ss =  ( cdp * cosd(a_i) ) / cosd(a_i)^2;
        Cdfnew_ss =  ( cdf * cosd(a_i) ) / cosd(a_i)^2;
                            
        % Apply sweep theory: from local (effective) back to the freestream
        % direction
        Cl_sec(i) =    Clnew_ss  * cosd(sweep(i))^2;    
        Cd_sec(i) =    Cdpnew_ss * cosd(sweep(i))^3  + Cdfnew_ss ;             
        Cm_sec(i) =    Cm * cosd(sweep(i))^2;
    end
   
    % interpolationg for nan values
    
    if AC.Q3D.interp ==1
        
        Nnan = sum(isnan(Cd_sec));

        if Nnan>=1 && Nnan <= round(AC.Q3D.n_wing/4)

            ii=1;

            Yint = NaN*ones(1,length(Cd_sec)-Nnan);
            Clint = NaN*ones(1,length(Cd_sec)-Nnan);
            Cdint = NaN*ones(1,length(Cd_sec)-Nnan);
            Cmint = NaN*ones(1,length(Cd_sec)-Nnan);
            
            for i=1:n_wing
               if ~isnan(Cd_sec(i))
                   Yint(ii) = span_loc(i);
                   Clint(ii) = Cl_sec(i);
                   Cdint(ii) = Cd_sec(i);
                   Cmint(ii) = Cm_sec(i);
                   ii = ii+1;
               end        
            end

            if isnan(Cd_sec(1)) || isnan(Cd_sec(end))

                for i=1:n_wing
                    if isnan(Cd_sec(i))
                        Cl_sec(i) = interp1(Yint,Clint,span_loc(i),'pchip');
                        Cd_sec(i) = interp1(Yint,Cdint,span_loc(i),'pchip');
                        Cm_sec(i) = interp1(Yint,Cmint,span_loc(i),'pchip');
                    end
                end
            else
                for i=1:n_wing
                    if isnan(Cd_sec(i))
                        Cl_sec(i) = interp1(Yint,Clint,span_loc(i));
                        Cd_sec(i) = interp1(Yint,Cdint,span_loc(i));
                        Cm_sec(i) = interp1(Yint,Cmint,span_loc(i));
                    end
                end
            end

        end
    end
    
    % Calculating the wing pressure drag coefficient
    dy     = b / 2 / (n_wing-1);

    tempCD = NaN*ones(length(n_wing-1),1);
    tempCL = NaN*ones(length(n_wing-1),1);
    
    for i = 1:n_wing-1
        
        tempCD(i) = ( Cd_sec(i) * c(i) + Cd_sec(i+1) * c(i+1) ) * dy/2;
        tempCL(i) = ( Cl_sec(i) * c(i) + Cl_sec(i+1) * c(i+1) ) * dy/2;
    
    end
    
%     Remove airfoil data files
    if isunix || ismac
        ! rm AFsection*.dat
    elseif ispc
        [~,~] = jsystem('del AFsection*.dat');
    end
    
    
    CDprof   = ( 2 / Sw ) * sum(tempCD);
%    CL       = ( 2 / Sw ) * sum(tempCL);
    
    Res.Alpha = Alphawing;
    Res.CLwing   = CLwing;
    Res.CDwing   = CDi + CDprof;
    Res.CMwing   = CMwing;
       
    Res.Wing = AVL.strip;
    
    Res.Section.Y = span_loc;
    Res.Section.Cl = Cl_sec;
    Res.Section.Cd = Cd_sec;
    Res.Section.Cm = Cm_sec;
    
elseif AC.Visc ==0
    
    Res.Alpha = Alphawing;
    Res.CLwing   = CLwing;
    Res.CDiwing   = CDi;
    Res.CMwing   = CMwing;
       
    Res.Wing = AVL.strip;
    
end    
    
    cd ..;

 end


function MAC = MAC_calculation(Sw,b,n_sec,AC)
% Function that calculates the Mean Aerodynamic Chord of a wing based on
% following inputs: 
%    - Sw    (calculated wing surface)
%    - b     (wing span) 
%    - n_sec (# of defined wing sections (rows) in matrix AC.Wing.Geom)
%    - AC    (global structure containing geometry matrix of wing)

    % Dividing 300 equidistant parts over half wing for calculation of MAC
    y_loc   = ( AC.Wing.Geom(2:end,2)-AC.Wing.Geom(1:end-1,2) ) ./ (b/2);
    y_elem  = round(y_loc .* 300);
    
    emptyLength = cell(1,n_sec-1);
    temp = struct('y', emptyLength, 'cy', emptyLength);
    
    temp_y  = [];
    temp_cy = [];
    
    % Postprocessing data required for calculation MAC
    for i = 1:n_sec-1
        temp(i).y     = linspace(AC.Wing.Geom(i,2), AC.Wing.Geom(i+1,2), y_elem(i));
        temp(i).cy    = (  AC.Wing.Geom(i,4) - (AC.Wing.Geom(i,4)-AC.Wing.Geom(i+1,4)) * ...
                          temp(i).y / (AC.Wing.Geom(i+1,2)-AC.Wing.Geom(i,2))  ) .^2;
        temp_y        = [temp_y  temp(i).y];
        temp_cy       = [temp_cy temp(i).cy];
    end
    
    % Calculation of the MAC
    MAC     =  2 / Sw * trapz(temp_y,temp_cy);
    
end

function [Re,V,rho,a,mu] = Reynolds_determination(Mach,height,mac)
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
    
    [T, a, ~, rho] = atmosisa(height);
    
    mu     = mu_0 * (T_0 + C) / (T + C) * (T/T_0)^(3/2); % Sutherland's law
    
    V      = Mach * a;

    Re     = rho * V / mu * mac;
    
end

function wing  = wing_model(AFsections,n_sec,AC)
    
    emptyLength = cell(1,n_sec);
    AF = struct('xu', emptyLength, 'zu', emptyLength,'xl', emptyLength, 'zl', emptyLength);

    for i = 1:n_sec
        
        AFtemp_    = importdata(AFsections{i});
        AFtemp = AFtemp_;%.data;
        cross = find(AFtemp(:,1) == 0); % where from upper to lower
        len = length(AFtemp);
        
        % Upper curve of airfoil
        AF(i).xu  = AFtemp(1:cross,1)   * AC.Wing.Geom(i,4) + AC.Wing.Geom(i,1);
        AF(i).zu  = AFtemp(1:cross,2)   * AC.Wing.Geom(i,4);
        
        % Lower curve of airfoil
        AF(i).xl  = AFtemp(cross+1:len,1) * AC.Wing.Geom(i,4) + AC.Wing.Geom(i,1);
        AF(i).zl  = AFtemp(cross+1:len,2) * AC.Wing.Geom(i,4);
        
        wing.up_x(i,:) = AF(i).xu;
        wing.up_z(i,:) = AF(i).zu;
        wing.up_y(i,:) = ones(cross,1)*AC.Wing.Geom(i,2);
        
        wing.lo_x(i,:) = AF(i).xl;
        wing.lo_z(i,:) = AF(i).zl;
        wing.lo_y(i,:) = ones(len-cross,1)*AC.Wing.Geom(i,2);
        
    end
    
end

function AFsections = AVL_airfoil_gen(n_sec,b,AC)
% % Function interpolates between airfoils 
% % 
% %       AFsections = AVL_airfoil_gen(n_sec )
% % 
% % * INPUT:
% %    
% % 
% % * OUTPUT:
% %        
%     % Number of points along upper/lower curve
%     Nx   = 100;
%     x    = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];
% 
%     % Coefficients of upper and lower curve of the airfoil
%     [n_af, n_coeff] = size(AC.Wing.Airfoils);
%     
%     % Airfoil .dat generation of given user input airfoil coefficients
%     fOUT = cell(1,n_af);
%     AFin = cell(1,n_af);
%     SLin = NaN*ones(1,n_af);
%     for i = 1:n_af
%     
%         % Coefficients upper and lower curve
%         Au  = AC.Wing.Airfoils(i,[1:n_coeff/2]);
%         Al  = AC.Wing.Airfoils(i,[(n_coeff/2+1):end]);
%         
%         % Corresponding y values for the Bernstein polynomial coefficients
%         yu  = CSTairfoil(Au,x);
%         yl  = CSTairfoil(Al,x);
%         
%         % Name of the output airfoil coordinate data file
%         fOUT{i}  = sprintf('%s%g', 'AFinput', i);
%         
%         if exist(fOUT{i},'file')
%             delete(fOUT{i});
%         end
%         
%         % Writing the airfoil coordinates to .dat file
%         AFin{i}  = CSTtoDAT(x, yu, yl, fOUT{i});
%         
%         % Spanwise location of input airfoil sections
%         SLin(i)  = AC.Wing.eta(i,:);
%         
%     end 
%     
%     % Spanwise wing section location as to be found in the geom. matrix
%     SLws  = AC.Wing.Geom(:,2)'/(b/2);
%     AFsections = cell(1,n_sec);
     AFsections = cell(1,n_sec);
     for i = 1:n_sec
%         
         AFsections{i}  = sprintf('%s%g%s', 'AFsection', i,'.dat');
%         
%         if i==1
%             
%             % Copy the input airfoil section if wing section coincides
%             if ispc
%                 task   = sprintf('copy %s %s',AFin{1},AFsections{i});
%             else
%                 task   = sprintf('cp %s %s',AFin{1},AFsections{i});
%             end
%             [~,~]  = jsystem(task);
%                 
%         elseif i==n_sec
%             
%             % Copy the input airfoil section if wing section coincides
%             if ispc
%                 task   = sprintf('copy %s %s',AFin{end},AFsections{i});
%             else
%                 task   = sprintf('cp %s %s',AFin{end},AFsections{i});
%             end
%             [~,~]  = jsystem(task);
%             
%         else
%             
%             indice = find(SLin < SLws(i),1,'last');
%             
%             % Import airfoil data
%             af_a = importdata(AFin{indice});
%             af_b = importdata(AFin{indice+1});
% 
%             X_a = af_a(:,1);
%             Y_a = af_a(:,2);
%             Y_b = af_b(:,2);
            try
%                 fid        = fopen(AFsections{i}, 'wt');   % Create and open new file
%                 Y = NaN*ones(length(X_a),1);
%                 for j = 1:length(X_a)
% 
%                     Y(j) = interp1( [SLin(indice) SLin(indice+1)] , [Y_a(j) Y_b(j)] , SLws(i) );
% 
%                     fprintf(fid,'%.8f  %.8f\n',X_a(j),Y(j));
% 
%                 end
% 
%                 fclose(fid);
                name = sprintf('AFsection%i.dat', i);
                file = fullfile(name);
                input = "Aifoil.dat";
                copyfile(input, file)
            catch ME
                %move out of the storage folder again
                cd ..;
                switch ME.identifier
                    case 'MATLAB:badfid_mx'
                        error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
                    case 'MATLAB:FileIO:InvalidFid'
                        error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
                    otherwise
                        error(ME.message)
                end
            end                  

    end   
%         
%     end
    
    % Remove the airfoil coordinates files based on the user given input
    % coefficients
    if ispc
        if isfile('AFinput*.dat')
            [~,~] = jsystem('del AFinput*.dat');
        end
    else
        ! rm AFinput*.dat
    end
    
end

function y = CSTairfoil(A,x)

    N1 = 0.5;
    N2 = 1;

    C  = ((x.^N1)).*(1-x).^N2;

    % Create Bernstein polynomial
    n  = length(A);
    Sx = NaN*ones(n,length(x));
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
    try 
        fid = fopen(fOUT, 'wt');   % Create and open new file

        % If airfoil has no unity chord length, then change chord length to 1
        if max(x)~=1
            x  = x  ./ max(x);
            yu = yu ./ max(x);
            yl = yl ./ max(x);
        end

        for i = 1:length(x)
            fprintf(fid,'%.8f  %.8f\n',x(i),yu(i));
        end

        x  = flip(x,2);
        yl = flip(yl,2);

        for i = 2:length(x)
            fprintf(fid,'%.8f  %.8f\n',x(i),yl(i));
        end

        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end  
end

function [AFsweep, c, c_sweep, span_loc, angle_sweep] = airfoil_sweep(wing,n_sec,n_wing,AC)
% 
% 
% 
%  
    span_loc       = linspace(AC.Wing.Geom(1,2), AC.Wing.Geom(end,2),n_wing);
    
    % Calculation of the LE, TE and quarterchord sweep angles between the 
    % wing sections
    lambda_LE = NaN*ones(n_sec-1,1);
    lambda_TE = NaN*ones(n_sec-1,1);
    lambda_qc = NaN*ones(n_sec-1,1);
    for i = 1:n_sec-1
        
        lambda_LE(i)   = atand( (AC.Wing.Geom(i+1,1)-AC.Wing.Geom(i,1)) /...
                                (AC.Wing.Geom(i+1,2)-AC.Wing.Geom(i,2))  );
        lambda_TE(i)   = atand( ( (AC.Wing.Geom(i+1,1)+AC.Wing.Geom(i+1,4)) - ...
                                  (AC.Wing.Geom(i,1)  +AC.Wing.Geom(i,4)  ) ) /...
                                (AC.Wing.Geom(i+1,2)-AC.Wing.Geom(i,2))  );
        lambda_qc(i)   = atand( ( (AC.Wing.Geom(i+1,1)+AC.Wing.Geom(i+1,4)/4 ) - ...
                                  (AC.Wing.Geom(i,1)  +AC.Wing.Geom(i,4)/4 ) ) /...
                                (AC.Wing.Geom(i+1,2)-AC.Wing.Geom(i,2))  );
    end
    
    % Deriving the airfoils at n_wing sections perpendicular to the (local)
    % sweep line and writing these to .dat files.
    c_sweep = NaN*ones(length(span_loc),1);
    angle_sweep = NaN*ones(length(span_loc),1);
    c  = NaN*ones(length(span_loc),1);
    AFsweep = cell(1,length(span_loc));
    for k = 1:length(span_loc)
        
        % Local chord length (streamwise direction)
        c(k)     = interp1(AC.Wing.Geom(:,2),AC.Wing.Geom(:,4),span_loc(k));
        
        % Quarter chord position of local chord c
        qcp_x    = interp1(AC.Wing.Geom(:,2),AC.Wing.Geom(:,1)+AC.Wing.Geom(:,4)/4,span_loc(k));
        qcp_y    = span_loc(k);
        
        % Indice for Y-positions to be used for interpolation
        indice   = find(AC.Wing.Geom(:,2) > span_loc(k),1,'first');
        
        if isempty(indice)
            indice = n_sec;
        end
        
        % For root section
        if k == 1
            
            sweepLE  = lambda_LE(1);
            sweepTE  = lambda_TE(1);
            sweep    = lambda_qc(1);
            
        % ... for tip
        elseif k == length(span_loc)
            
            sweepLE  = lambda_LE(end);
            sweepTE  = lambda_TE(end);
            sweep    = lambda_qc(end);
            
        % ... and for the sections in between
        else
            
            sweepLE  = lambda_LE(indice-1);
            sweepTE  = lambda_TE(indice-1);
            sweep    = lambda_qc(indice-1);
            
        end
        
        % Calculating necessary angles to determine effective chord lengths
        c_front  = c(k)/4   * sind( 90 - sweepLE ) / sind( 90 + sweepLE - sweep );
        c_aft    = c(k)*3/4 * sind( 90 - sweepTE ) / sind( 90 + sweepTE - sweep );

        % x and y coordinates of current chord perpendicular to quarter
        % chord line
        LEpos_x  = qcp_x - c_front * cosd(sweep);
        LEpos_y  = qcp_y + c_front * sind(sweep);

        TEpos_x  = qcp_x + c_aft * cosd(sweep);
        TEpos_y  = qcp_y - c_aft * sind(sweep);
        
        % Chord length of airfoil perpendicular to quarter-chord sweep line
        c_sweep(k)  = c_front + c_aft;
        
        angle_sweep(k) = sweep;
        
        % Finding the points on the chord perpendicular to the sweep line
        % to find the corresponding interpolated z-coordinates at that same
        % point. 
        x_up = NaN*ones(1,length(wing.up_x));
        y_up = NaN*ones(1,length(wing.up_x));
        z_up = NaN*ones(1,length(wing.up_x));
        for j = 1:length(wing.up_x)
            
            [x_curr,y_curr] = line_intersect(LEpos_x,LEpos_y,TEpos_x,TEpos_y,...
                                    wing.up_x(indice-1,j), wing.up_y(indice-1,j),...
                                    wing.up_x(indice,j)  , wing.up_y(indice,j));
            
            x_up(j)         = x_curr;
            y_up(j)         = y_curr;
%             z_up(j)         = interp1( wing.up_x(:,j), wing.up_z(:,j), x_curr,'linear','extrap');
            z_up(j)         = interp1( wing.up_x(indice-1:indice,j), wing.up_z(indice-1:indice,j), x_curr,'linear','extrap');    
                                
        end
        
        x_lo = NaN*ones(1,length(wing.lo_x));
        y_lo = NaN*ones(1,length(wing.lo_x));
        z_lo = NaN*ones(1,length(wing.lo_x));
        for m = 1:length(wing.lo_x)

            [x_curr,y_curr] = line_intersect(LEpos_x,LEpos_y,TEpos_x,TEpos_y,...
                                    wing.lo_x(indice-1,m), wing.lo_y(indice-1,m),...
                                    wing.lo_x(indice,m)  , wing.lo_y(indice,m));
            
            x_lo(m)         = x_curr;
            y_lo(m)         = y_curr;
%             z_lo(m)         = interp1( wing.lo_x(:,m), wing.lo_z(:,m), x_curr,'linear','extrap');
            z_lo(m)         = interp1( wing.lo_x(indice-1:indice,m), wing.lo_z(indice-1:indice,m), x_curr,'linear','extrap');      
                                
        end
        
        x_temp     = [x_up x_lo] / cosd(sweep);
        z_temp     = [z_up z_lo];
        
        x_temp     = x_temp  / cosd(sweep);
        x_temp     = x_temp  - min(x_temp);
        
        z_new      = z_temp ./ max(x_temp);
        x_new      = x_temp ./ max(x_temp);
        
        % Assigning file name 
        AFsweep{k} = sprintf('%s%g%s', 'AFsection', k,'.dat');
        
        % Writing interpolated output file
        try
            fid        = fopen(AFsweep{k}, 'wt');   % Create and open new file

            for p = 1:length(x_new)

                    fprintf(fid,'%.8f  %.8f\n',x_new(p),z_new(p));

            end

            fclose(fid);
        catch ME
            %move out of the storage folder again
            cd ..;
            switch ME.identifier
                case 'MATLAB:badfid_mx'
                    error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
                case 'MATLAB:FileIO:InvalidFid'
                    error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
                otherwise
                    error(ME.message)
            end
        end                     
    end       
end


function [px,py] = line_intersect(x1, y1, x2, y2, x3, y3, x4, y4)
% Function that find the intersection (x,y coordinates) of line 1 described
% by (x1,y1)-(x2,y2) and line 2 described by (x3,y3)-(x4,y4).
% 
%       [px,py] = line_intersect(x1, y1, x2, y2, x3, y3, x4, y4)
% 

    px = ( (x1*y2-x2*y1)*(x3-x4) - (x1-x2)*(x3*y4-x4*y3) ) /...
                ( (x1-x2)*(y3-y4) - (y1-y2)*(x3-x4) );
    py = ( (x1*y2-x2*y1)*(y3-y4) - (y1-y2)*(x3*y4-x4*y3) ) /...
                ( (x1-x2)*(y3-y4) - (y1-y2)*(x3-x4) );

end

function OUT = VGK(afile,M,alfa,cl,Re,type,tran)
% Add function info
% 

    %% Create airfoil geometry file
    AF = importdata(afile);
    x  = AF(:,1);
    y  = AF(:,2);
    try 
        fid = fopen('Airfoil1.dat','w+');
        fprintf(fid,'Airfoil1\n');
        % 0 201 201 0.0 1.0
        % 0 for non-symmetrical section
        % 201 & 201 number of upper/lower surface (x,z) coordinate pairs
        % 0.0 x coordinate of LE
        % 1.0 x coordinate of TE
        fprintf(fid,'0 101 101 0.0 1.0\n'); % change accordingly
        fprintf(fid,'\n');
        for i = 1:101
            fprintf(fid,'%g %g\n',x(102-i),y(102-i));
        end
        for i = 101:201
            fprintf(fid,'%g %g\n',x(i),y(i));
        end
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end          

    %% Make a VGKconRUN file
    try
        fid = fopen('VGKconR.dat','w+');

        fprintf(fid,'ARUN\n');
        fprintf(fid,'ARUN\n');
        fprintf(fid,'1\n');             % 1 for viscous run
        fprintf(fid,'1\n');             % 1 for new run
        fprintf(fid,'Airfoil1.dat\n');   % name of airfoil geometry file
        fprintf(fid,'n\n');             % n for no aerofoil slopes etc. incl.
        fprintf(fid,'n\n');             % n for no file/grid data to be prod.
        fprintf(fid,'n\n');             % n for binary dump to be output
        fprintf(fid,'%g\n',round(M*100)/100);          % Mach number
        fprintf(fid,'%g\n',alfa);       % Enter AoA
        if strcmpi(type,'cl')
            fprintf(fid,'1\n');
            fprintf(fid,'%g\n',round(cl*100)/100);
        elseif strcmpi(type,'alfa')
            fprintf(fid,'0\n');
            fprintf(fid,'%g\n',alfa);
        end
        fprintf(fid,'%g\n',round(Re/(10^5))/10);% Reynolds number divided by 1 million
    %     if strcmpi(tran,'FreeT')
    %         fprintf(fid,'1\n');
    %         fprintf(fid,'1\n');
    %     elseif strcmpi(tran,'ForceT')
            fprintf(fid,'0.05\n');
            fprintf(fid,'0.05\n');
    %    end
        fprintf(fid,'\n');
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end          

    %% Running VGK program

    [~,~,] = jsystem('vgkcon.exe < VGKconR.dat');
    [~,~] = jsystem('vgk.exe < ARUN.SIR');

    %% Reading outputs
    try
        fid = fopen('ARUN.BRF','r');
        Res = textscan(fid,'%s','headerlines',0);
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, ARUN.BRF file does not exist. VGK did not generate output; either invalid geometry or invalid flight conditions! Make sure that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory. Otherwise, you are likely evaluating someting that is not realistic, check flight conditions and check for sufficient sweep, thickness etc.')
            otherwise
                error(ME.message)
        end
    end        

    R = Res{1};

    if strcmp(R(end),'DIVERGED') || length(R)<500
       warning ('airfoil transonic analysis diverged:no output produced')
        OUT.M     = NaN;
        OUT.Alpha = NaN;
        OUT.CL    = NaN;
        OUT.CM    = NaN;
        OUT.CD    = NaN;
        OUT.CDp   = NaN;
        OUT.CDf   = NaN;
        OUT.CDv   = NaN;
        jsystem('del Airfoil1.dat');
        jsystem('del VGKconR.dat');
        jsystem('del ARUN.NAM');
        jsystem('del ARUN.SIR');
        jsystem('del ARUN.VIN');
        jsystem('del ARUN.BRF');
        jsystem('del ARUN.FUL');
        jsystem('del ARUN.VEH');
        jsystem('del ARUN.SEP');
        jsystem('del ARUN.IEH');
        return
    end

    OUT.M     = str2double(R(end-27));
    OUT.Alpha = str2double(R(end-24));
    OUT.CL    = str2double(R(end-21));
    OUT.CM    = str2double(R(end-18));
    OUT.CD    = str2double(R(end));
    OUT.CDp   = str2double(R(end- 15));
    OUT.CDf   = str2double(R(end - 12));
    OUT.CDv   = str2double(R(end-6));
    
    OUT.Cpl   = str2double(R(end-30-(0:2:322)));
    OUT.Xl    = str2double(R(end-31-(0:2:322)));
    %figure; plot(OUT.Xl,-OUT.Cpl);
    
    %% Deleting outputs

    jsystem('del Airfoil1.dat');
    jsystem('del VGKconR.dat');
    
    jsystem('del ARUN.NAM');
    jsystem('del ARUN.SIR');
    jsystem('del ARUN.VIN');
    jsystem('del ARUN.BRF');
    jsystem('del ARUN.FUL');
    jsystem('del ARUN.VEH');
    jsystem('del ARUN.SEP');
    jsystem('del ARUN.IEH');

  
end

function [Alfa,Cl,Cd,Cm,Cdp] = Xfoil(type, value, Re, M, afile,tran)

    Flow.Re = Re;
    Flow.M  = M;
    
    res     = xfoil_analysis(value,type,Flow,afile,tran);

    
    if ~isempty(res{1})
        
        Alfa = res{1};
        Cl   = res{2};
        Cd   = res{3};
        Cdp  = res{4};
        Cm   = res{5};

    elseif strcmpi(type,'cl')==1

        CL    = value;
        c1    = CL-0.2;
        c2    = CL+0.2;
        c3    = 0.05;

        res   = xfoil_analysis([c1 c2 c3],'cseq',Flow,afile,tran);

        if ~isempty(res{1})

        alfas = res{1};
        cls   = res{2};
        cds   = res{3};
        cdps  = res{4};
        cms   = res{5};

        for i = 1:length(cls)
            
            if cls(i) == CL
                
                Cl   = cls(i);
                Alfa = alfas(i);
                Cd   = cds(i);
                Cdp  = cdps(i);
                Cm   = cms(i);
                break;
                
            elseif cls(i) > CL
                
                Cl    = CL;
                Palfa = polyfit([cls(i-1) cls(i)],[alfas(i-1) alfas(i)],1);
                Alfa  = polyval(Palfa,CL);
                Pcd   = polyfit([cls(i-1) cls(i)],[cds(i-1) cds(i)],1);
                Cd    = polyval(Pcd,CL);
                Pcdp  = polyfit([cls(i-1) cls(i)],[cdps(i-1) cdps(i)],1);
                Cdp   = polyval(Pcdp,CL);
                Pcm   = polyfit([cls(i-1) cls(i)],[cms(i-1) cms(i)],1);
                Cm    = polyval(Pcm,CL);
                break;
                
            end
            
        end

        else 
            
            a1    = 0;
            a2    = 10;
            a3    = 1;
            res   = xfoil_analysis([a1 a2 a3],'aseq',Flow,afile,tran);

            alfas = res{1};
            cls   = res{2};
            cds   = res{3};
            cdps  = res{4};
            cms   = res{5};

            for i = 1:length(cls)
                
                if cls(i) == CL
                    
                    Cl   = cls(i);
                    Alfa = alfas(i);
                    Cd   = cds(i);
                    Cdp  = cdps(i);
                    Cm   = cms(i);
                    break;
                    
                elseif cls(i) > CL
                    
                    Cl    = CL;
                    Palfa = polyfit([cls(i-1) cls(i)],[alfas(i-1) alfas(i)],1);
                    Alfa  = polyval(Palfa,CL);
                    Pcd   = polyfit([cls(i-1) cls(i)],[cds(i-1) cds(i)],1);
                    Cd    = polyval(Pcd,CL);
                    Pcdp  = polyfit([cls(i-1) cls(i)],[cdps(i-1) cdps(i)],1);
                    Cdp   = polyval(Pcdp,CL);
                    Pcm   = polyfit([cls(i-1) cls(i)],[cms(i-1) cms(i)],1);
                    Cm    = polyval(Pcm,CL);
                    break;
                    
                end
                
            end
            
        end

    elseif strcmpi(type,'alfa')==1

        AOA   = value;
        a1    = AOA-2;
        a2    = AOA+2;
        a3    = 0.5;

        res   = xfoil_analysis([a1 a2 a3],'aseq',Flow,afile,tran);
        alfas = res{1};
        cls   = res{2};
        cds   = res{3};
        cdps  = res{4};
        cms   = res{5};

        for i=1:length(cls)
            
            if alfas(i) == AOA
                
                Cl   = cls(i);
                Alfa = alfas(i);
                Cd   = cds(i);
                Cdp  = cdps(i);
                Cm   = cms(i);
                break;
                
            elseif alfas(i) > AOA
                
                Alfa = AOA;
                Pcl  = polyfit([alfas(i-1) alfas(i)],[cls(i-1) cls(i)],1);
                Cl   = polyval(Pcl,AOA);
                Pcd  = polyfit([alfas(i-1) alfas(i)],[cds(i-1) cds(i)],1);
                Cd   = polyval(Pcd,AOA);
                Pcdp = polyfit([alfas(i-1) alfas(i)],[cdps(i-1) cdps(i)],1);
                Cdp  = polyval(Pcdp,AOA);            
                Pcm  = polyfit([alfas(i-1) alfas(i)],[cms(i-1) cms(i)],1);
                Cm   = polyval(Pcm,AOA);
                break;
                
            end
            
        end
        
    end

%     dos('del Xfin.dat');

end


function [Xfout] = xfoil_analysis(value,type,Flow,afile,tran)

    if isfile('XFOILinput.dat')
        delete('XFOILinput.dat');
    end
    
    if isfile('Xfout.dat')
        delete('Xfout.dat');
    end
    
    warning off

%     n    = 200;
    iter_xfoil = 400;

    % Assemble input string for Xfoil
    try
        fid = fopen('XFOILinput.dat', 'wt');   %create and open new file test.dat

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
        fprintf(fid,'iter %g\n',iter_xfoil);
        fprintf(fid,'visc %g\n',Flow.Re); 
        fprintf(fid,'m %g\n', Flow.M);

        if strcmpi(tran,'ForceT')
            fprintf(fid,'vpar\n');
            fprintf(fid,'xtr 0.05 0.05\n');
            fprintf(fid,'\n');
        end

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
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, file may be deleted by antivirus or no write-access in the current folder. Check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory.')
            otherwise
                error(ME.message)
        end
    end        
    
    if ismac
        [~,~] = jsystem('/Applications/Xfoil.app/Contents/Resources/xfoil-intel < XFOILinput.dat');
    elseif ispc
        [~,~] = jsystem('xfoil.exe < XFOILinput.dat');
    else
        [~,~] = jsystem('/data/apps/Xfoil/bin/xfoil < XFOIL.input.dat');
    end
    
    try
        fid   = fopen('Xfout.dat', 'r');
        Xfout = textscan(fid, '%f %f %f %f %f %f %f', 'headerlines', 12);    
        fclose(fid);
    catch ME
        %move out of the storage folder again
        cd ..;
        switch ME.identifier
            case 'MATLAB:badfid_mx'
                error('Wrong file identifier generated; check that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc.')
            case 'MATLAB:FileIO:InvalidFid'
                error('Invalid file identifier, Xfout.dat file does not exist. xfoil did not generate output; either invalid geometry or invalid flight conditions! Check if you can manually run the Xfout.dat in xfoil, also make sure that code is not run on any cloud drive such as dropbox, google drive, one drive, iCloud, etc. and you have sufficient rights in the current directory. Otherwise, you are likely evaluating someting that is not realistic, check flight conditions and check for thickness etc.')
            otherwise
                error(ME.message)
        end
    end     
    warning on
    
end
            
    
 
