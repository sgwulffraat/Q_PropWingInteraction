function write_Airfoil(Aupp,Alow, sf)

    % Number of points along upper/lower curve
    Nx   = 100;
    x    = [1 1-sin(pi/2/Nx:pi/2/Nx:pi/2)];
    
    Aupp_s = Aupp * sf; % scale airfoil thickness
    Alow_s = Alow*sf;
    
    yu = CSTairfoil(Aupp_s,x);
    yl = CSTairfoil(Alow_s,x);
    
    CSTtoDAT(x, yu, yl, 'Airfoil') 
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
    fOUT = sprintf('%s%s',OUT,'_cst.dat');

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