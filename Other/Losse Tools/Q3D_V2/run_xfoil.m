function out = run_xfoil(afile,M,value,Re,type)

addpath('./matlab-jsystem-master/src')
    %% Create airfoil geometry file
    cd('Storage');
    AF_ = importdata(afile);
    AF = AF_.data;
   % x  = AF(:,1);
   % y  = AF(:,2);
    
    Flow.M = M;
    Flow.Re = Re;
    tran = 'ForceT';%'FreeT';%'ForceT'
    res = xfoil_analysis(value,type,Flow,afile,tran);
    
    if ~isempty(res{1})

        out.Alfa = res{1};
        out.Cl   = res{2};
        out.Cd   = res{3};
        out.Cdp  = res{4};
        out.Cm   = res{5};

    end
    
    cd ..; 
    
function [Xfout] = xfoil_analysis(value,type,Flow,afile,tran)

    if isfile('XFOILinput.dat')
        delete('XFOILinput.dat');
    end
    
    if isfile('Xfout.dat')
        delete('Xfout.dat');
    end
    
    warning off

%     n    = 200;
    iter_xfoil = 500;

    % Assemble input string for Xfoil
    try
        fid = fopen('XFOILinput.dat', 'wt');   %create and open new file test.dat

        fprintf(fid,'plop \n'); 
        fprintf(fid,'g,f \n'); 
        fprintf(fid,'\n');
        fprintf(fid,'load %s\n',afile);
        %fprintf(fid,'MDES\n');
        %fprintf(fid,'FILT\n');
        %fprintf(fid,'EXEC\n');
        %fprintf(fid,'\n');
        fprintf(fid,'pane\n');
        %fprintf(fid,'\n');
    %     fprintf(fid,'ppar\n');
    %     fprintf(fid,'n %g\n',n);
        %fprintf(fid,'\n');
        %fprintf(fid,'\n');
        fprintf(fid,'oper\n');
        fprintf(fid,'iter %g\n',iter_xfoil);
        fprintf(fid,'visc %g\n',Flow.Re); 
        fprintf(fid,'m %g\n', Flow.M);

        if strcmpi(tran,'ForceT')
            fprintf(fid,'vpar\n');
            fprintf(fid,'xtr 0.05 0.05\n');
            fprintf(fid,'\n');
            %fprintf(fid, '\n');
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

end