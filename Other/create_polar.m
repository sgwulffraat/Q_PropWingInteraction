function data = create_polar(airfoil, Re, M,alpha_lst, method)


type = 'alfa';

data = [];

%airfoil ='NACA663-418';
if strcmp(method, 'xfoil') 
    % for xfoil, use original airfoil from database
    %airfoil = 'N663418_or';
    afile = sprintf('%s.dat', airfoil);
    if strcmp(type,'alfa')
        type = 'aseq';
    end
    value = [0 max(alpha_lst) 0.1];
    res = run_xfoil(afile,M,value,Re,type);
    data = [data; res.Alfa res.Cl res.Cd res.Cdp res.Cm]; 
    
    value = [0 min(alpha_lst) 0.1];
    res = run_xfoil(afile,M,value,Re,type);
    data = [data; res.Alfa res.Cl res.Cd res.Cdp res.Cm]; 
    
    data = sortrows(data,1);
    nans = find(isnan(data(:,3)));
    for n = min(nans):max(nans)
        data(n,:) = [data(n,1) NaN NaN NaN NaN];
    end 
    
    folder = 'xfoil';
    
elseif strcmp(method,  'vgk')
    
    k=0;
    z=0;
    for alfa = alpha_lst

        k=k+1;
       
        %for vgk, use parameterized airfoil
        %airfoil = 'N663418_cst';
        afile = sprintf('%s_cst.dat', airfoil);
        res = run_VGK(afile,M,alfa,0,Re,type,k,z); 
        
        if isnan(res.CL) || abs(res.Alpha - alfa) > 1e-6
            data = [data; alfa NaN NaN NaN NaN];
        else
            data = [data; res.Alpha res.CL res.CD res.CDp res.CM]; 
            z = res.z;
        end
        
        folder = 'vgk';
    end
        
    

end

%airfoil_name = 'NACA663-418';
airfoil_name=airfoil;
file_name =  sprintf('%s/%s/%s_Re%i_M%.2f.txt', folder, airfoil_name,airfoil_name, Re, M);

fid = fopen(file_name,'w+');

        fprintf(fid, '%s\n', airfoil);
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


