function CLmax = airfoilCLmax(obj,Airfoil,Rc,M)
%AIRFOILCLMAX Calculates the Airfoil CLMax with the ESDU84026 method

% id = randstr(10);
% 
% XFDir = strcat('External',filesep,'Xfoil',filesep);


%% Lift at zero incidence

% U = Airfoil.SourceData(:,1);
% V = Airfoil.SourceData(:,2);

% xfoiln = 100;

% % write airfoil file
% fid = fopen([XFDir id '_airfoil.dat'],'w');
% for j = 1:length(U)
%     fprintf(fid,'%f %f\n',U(j),V(j));
% end
% fclose(fid);
% 
% % Create input for Xfoil
% fid = fopen([XFDir id '_XfoilInput.dat'],'w');
% 
% fprintf(fid,'plop\n');
% fprintf(fid,'g,f\n');
% fprintf(fid,'\n');
% fprintf(fid,'load %s_%s\n',id,'airfoil.dat');
% fprintf(fid,'\n');
% fprintf(fid,'\n');
% fprintf(fid,'gdes\n');
% fprintf(fid,'\n');
% % fprintf(fid,'ppar\n');
% % fprintf(fid,'N %i\n',xfoiln);
% % fprintf(fid,'\n\n');
% fprintf(fid,'oper\n');
% fprintf(fid,'pacc\n');
% fprintf(fid,'%s_out.dat\n',id);
% fprintf(fid,'\n');
% fprintf(fid,'a\n');
% fprintf(fid,'%g\n',0);
% fprintf(fid,'\nquit\n');
% fclose(fid);
% 
% cd(XFDir)
% 
% if ispc
%     [~,~] = jsystem(sprintf('xfoil.exe < %s_XfoilInput.dat > NUL',id));
% elseif ismac
%     [~, xfoilMac] = fileattrib('xfoil_Mac');
%     if xfoilMac.UserExecute == 0
%       % if xfoil is not executable by user make it executable
%       fileattrib('xfoil_Mac','+x','u')
%     end
%     setenv('GFORTRAN_STDIN_UNIT', '5') 
%     setenv('GFORTRAN_STDOUT_UNIT', '6') 
%     setenv('GFORTRAN_STDERR_UNIT', '0')
%     [~,~] = jsystem(sprintf('./xfoil_Mac < %s_XfoilInput.dat',id));
%     setenv('GFORTRAN_STDIN_UNIT', '-1') 
%     setenv('GFORTRAN_STDOUT_UNIT', '-1') 
%     setenv('GFORTRAN_STDERR_UNIT', '-1')
% else
%     [~,~] = jsystem(sprintf('./xfoil < %s_XfoilInput.dat',id));
% end
% fid = fopen(sprintf('%s_out.dat',id),'r');
% Xfout = textscan(fid,'%f %f %f %f %f %f %f','headerlines',12);
% fclose(fid);
% delete([id '*.dat']);
% 
% cd ..
% cd ..
% 
% CL0 = Xfout{2};

CL0 = 0; 

%% Calculate airfoil geometry parameters
Shared = Airfoil.Shared;

Zu125 = interp1(Shared(:,1),Shared(:,2),0.0125,'spline');
Zu05 = interp1(Shared(:,1),Shared(:,2),0.05,'spline');
Zu01 = interp1(Shared(:,1),Shared(:,2),0.01,'spline');

[zu_max,idx] = max(Shared(:,2));
xu_max = Shared(idx,1);
tan_tau_u = zu_max/(1-xu_max);

%% delta CL

% Load data from graphs
load('ESDU84026.mat');

LE_type = obj.Controller.getSetting('CLmaxLEtype');

switch lower(LE_type)
    case 'smooth'
        
        % max Reynolds number is 9 million
        if Rc > 9
            Rc = 9;
        end
        
        if Zu125 < 0.017
            dCL = interp2(Zu_smooth,Rc_Zu_smooth,dCL_Zu_smooth,Zu125,Rc,'spline');
        else
            dCL = interp2(tan_tu_smooth,Rc_tan_tu_smooth,dCL_tan_tu_smooth,tan_tau_u,Rc);
        end
    case 'rough'
        
        % max Reynolds number is 6 million
        if Rc > 6
            Rc = 6;
        end
        
        if Zu125 < 0.017
            dCL = interp1(dCL_Zu_rough(:,1),dCL_Zu_rough(:,2),Zu125,'spline');
        else
            dCL = interp2(tan_tu_rough,Rc_tan_tu_rough,dCL_tan_tu_rough,tan_tau_u,Rc);
        end
    otherwise
        error('Unkown LE type!')
end

%% FM

% Figure 6
F1 = interp1(M_F1(:,1),M_F1(:,2),M,'linear','extrap');
if M < 0.1
    F1 = 0; % avoid interpolation errors
end

% Figure 7
F2 = interp1(Z_F2(:,1),Z_F2(:,2),Zu05-Zu01,'spline',Z_F2(end,2));
if Zu05-Zu01 < Z_F2(1,1)
    F2 = 0; % avoid interpolation errors
end

FM = 1 - F1 * F2;

%% FS

FS = interp1(Rc_FS(:,1),Rc_FS(:,2),Rc,'spline');

%% CLmax

CLmax = (CL0 + dCL)*FS*FM;

end