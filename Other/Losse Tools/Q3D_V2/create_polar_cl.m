function data = create_polar_cl(Re, M)


type = 'cl';
method = 'vgk';
cl_lst = 0:0.05:1;

data = [];


if strcmp(method, 'xfoil') 
%     % for xfoil, use original airfoil from database
%     airfoil = 'N663418_or';
%     afile = sprintf('%s.dat', airfoil);
%     value = [min(alpha_lst) max(alpha_lst) 0.1];
%     if strcmp(type,'alfa')
%         type = 'aseq';
%     end
%     res = run_xfoil(afile,M,value,Re,type);
% 
%     data = [data; res.Alfa res.Cl res.Cd res.Cdp res.Cm]; 
%     folder = 'xfoil';
    
elseif strcmp(method,  'vgk')
    
    k=1;
    z=0;
    alfa = 0.2;
    
    for cl = cl_lst
        %for vgk, use parameterized airfoil
        airfoil = 'Airfoil12';
        afile = sprintf('%s.dat', airfoil);
        res = run_VGK(afile,M,0.2,cl,Re,type,k,z); 
        
        if isnan(res.CL)
            data = [data; alfa NaN NaN NaN NaN];
        else
            data = [data; res.Alpha res.CL res.CD res.CDp res.CM]; 
            z = res.z;
        end
        
        folder = 'vgkcl';
    end
        
    

end

airfoil_name = 'NACA663-418';
file_name =  sprintf('%s/%s_Re%i_M%.2f.txt', folder, airfoil_name, Re, M);

fid = fopen(file_name,'w+');

        fprintf(fid, '\n');
        fprintf(fid, '%i\n', Re);
        fprintf(fid,'%.2f\n', M);
        fprintf(fid,'.\n');             % 1 for viscous run
        fprintf(fid,'.\n'); 
        fprintf(fid,'.\n'); 
        fprintf(fid,'alpha,cl,cd,cdp,cm \n'); 
        for i = 1:size(data,1)
            res = data(i,:);
            alpha = res(1);
            cl = res(2);
            cd = res(3);
            cdp = res(4);
            cm = res(5);
            fprintf(fid, '%.1f, %f, %f, %f, %f\n', alpha,cl,cd,cdp,cm);
        end
  fclose(fid);

end 


