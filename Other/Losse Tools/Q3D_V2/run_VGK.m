
function OUT = run_VGK(afile,M,alfa,cl,Re,type,k,z)
% Add function info
% change number of upper and lower points if required

addpath('./matlab-jsystem-master/src')
    %% Create airfoil geometry file
    tran = 'ForceT';
    cd('Storage');
    AF_ = importdata(afile);
    AF = AF_;%.data;
    x  = AF(:,1);
    y  = AF(:,2);
    len = length(AF);
    a = (len+1)/2;
    try 
        fid = fopen('Airfoil1.dat','w+');
        fprintf(fid,'Airfoil1\n');
        % 0 201 201 0.0 1.0
        % 0 for non-symmetrical section
        % 201 & 201 number of upper/lower surface (x,z) coordinate pairs
        % 0.0 x coordinate of LE
        % 1.0 x coordinate of TE
        fprintf(fid,'0 %i %i 0 1.0\n', a, a);
        fprintf(fid,'\n');
        for i = 1:a
            fprintf(fid,'%g %g\n',x(a+1-i),y(a+1-i));
        end
        for i = a:len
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

        fprintf(fid,'ARUN%i\n',k);
        fprintf(fid,'ARUN%i\n',k);
        fprintf(fid,'1\n');             % 1 for viscous run
        if k~=1
            fprintf(fid,'0\n');             % 0 for continuation run
            fprintf(fid,'ARUN%i\n',z);    % name of previous converged run
            fprintf(fid,'y\n');             % for binary file
        else
            fprintf(fid,'1\n');             % 1 for new run
            fprintf(fid,'Airfoil1.dat\n');   % name of airfoil geometry file
            fprintf(fid,'n\n');             % n for no aerofoil slopes etc. incl.
            fprintf(fid,'n\n');             % n for no file/grid data to be prod.
            fprintf(fid,'y\n');             % y for binary dump to be output
        end
            fprintf(fid,'%g\n',round(M*100)/100);          % Mach number
        fprintf(fid,'%g\n',alfa);       % Enter AoA
        if strcmpi(type,'cl')
            fprintf(fid,'1\n');
            fprintf(fid,'%g\n',round(cl*100)/100);
        elseif strcmpi(type,'alfa')
            fprintf(fid,'0\n');
            %fprintf(fid,'%g\n',alfa);
        end
        fprintf(fid,'%g\n',round(Re/(10^5))/10);% Reynolds number divided by 1 million
         if strcmpi(tran,'FreeT')
             fprintf(fid,'1\n');
             fprintf(fid,'1\n');
         elseif strcmpi(tran,'ForceT')
            fprintf(fid,'0.05\n');
            fprintf(fid,'0.05\n');
        end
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
    [~,~] = jsystem(sprintf('vgk.exe < ARUN%i.SIR',k));

    %% Reading outputs
    try
        fid = fopen(sprintf('ARUN%i.BRF',k),'r');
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

    if strcmp(R(end),'DIVERGED') || length(R)<400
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
        jsystem(sprintf('del ARUN%i.NAM',k));
        jsystem(sprintf('del ARUN%i.SIR',k));
        jsystem(sprintf('del ARUN%i.VIN',k));
        jsystem(sprintf('del ARUN%i.BRF',k));
        jsystem(sprintf('del ARUN%i.FUL',k));
        jsystem(sprintf('del ARUN%i.VEH',k));
        jsystem(sprintf('del ARUN%i.SEP',k));
        jsystem(sprintf('del ARUN%i.IEH',k));
        jsystem(sprintf('del ARUN%i.UNF',k));
        cd ..;
        return
    end
    OUT.z = k;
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
    
    jsystem(sprintf('del ARUN%i.NAM',k));
    jsystem(sprintf('del ARUN%i.SIR',k));
    jsystem(sprintf('del ARUN%i.VIN',k));
    jsystem(sprintf('del ARUN%i.BRF',k));
    jsystem(sprintf('del ARUN%i.FUL',k));
    jsystem(sprintf('del ARUN%i.VEH',k));
    jsystem(sprintf('del ARUN%i.SEP',k));
    jsystem(sprintf('del ARUN%i.IEH',k));
    jsystem(sprintf('del ARUN%i.UNF',z));

    cd ..;
end

 
