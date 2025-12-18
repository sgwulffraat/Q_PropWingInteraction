function [Res] = Run_AVL(INPUT)

addpath('./matlab-jsystem-master/src');

AC = INPUT;

AC.AVL.nchord  = 12;             % # of vortices along chord in VLM 
AC.AVL.nspan   = 30;             % # of vortices along span in VLM  

%AC.Q3D.n_wing  = 8;             % Number of equidistant airfoil sections along the span

                                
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
    V   = AC.Aero.V;
    M   = AC.Aero.M;
    rho = AC.Aero.rho;

    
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
    %AFsections = AVL_airfoil_gen(n_sec,b,AC);
    
    % Make a 3-dimensional wing grid model that will be used to find the
    % airfoil section perpendicular to the (local) quarterchord sweep line.
      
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
            fprintf(fid,'%s\n',AC.airfoil);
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
    AVL.strip.area      = AVLstrip{4};
    AVL.strip.ccl       = AVLstrip{5};          % chord * cl
   AVL.strip.ai        = AVLstrip{6}*180/pi;   % induced angle of attack
   % AVL.strip.cl_norm   = AVLstrip{7};
    AVL.strip.cdi        = AVLstrip{9};
  %  AVL.strip.cdv       = AVLstrip{10};
    AVL.strip.cm_c4     = AVLstrip{11};
    AVL.strip.cm_le     = AVLstrip{12};
  %  AVL.strip.CPxc      = AVLstrip{13};
    
  
  %Deleting the airfoil because of the further 2D-nalysis
    if isunix || ismac
        ! rm AFsection*.dat
    elseif ispc
        [~,~] = jsystem('del AFsection*.dat');
    end
    
    % Browse back to Opitmizer folder
    

    
%     Remove airfoil data files
    if isunix || ismac
        ! rm AFsection*.dat
    elseif ispc
        [~,~] = jsystem('del AFsection*.dat');
    end
    
    
    
    Res.Alpha = Alphawing;
    Res.CLwing   = CLwing;
    Res.CDiwing   = CDi;
    Res.CMwing   = CMwing;
       
    Res.Wing = AVL.strip;
      
    
 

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

       
    
 
